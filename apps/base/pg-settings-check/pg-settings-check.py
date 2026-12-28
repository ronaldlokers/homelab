#!/usr/bin/env python3
"""Find credential-bearing values in CNPG role settings without printing them."""

import json
import os
import subprocess
import sys
import urllib.request

QUERY = r"""
SELECT COALESCE(r.rolname, '*'), COALESCE(d.datname, '*'),
       CASE
         WHEN setting ~* '(^|[;[:space:]])[^=]*(password|passwd|secret|token|api[_-]?key|credential)[^=]*='
           THEN 'credential assignment'
         ELSE 'credential URL'
       END
FROM pg_db_role_setting s
LEFT JOIN pg_roles r ON r.oid = s.setrole
LEFT JOIN pg_database d ON d.oid = s.setdatabase
CROSS JOIN LATERAL unnest(s.setconfig) AS config(setting)
WHERE setting ~* '(^|[;[:space:]])[^=]*(password|passwd|secret|token|api[_-]?key|credential)[^=]*='
   OR setting ~* '[a-z][a-z0-9+.-]*://[^/@[:space:]]+:[^/@[:space:]]+@'
ORDER BY 1, 2, 3
""".strip()


def kubectl(*args):
    result = subprocess.run(["kubectl", *args], capture_output=True, text=True, timeout=180)
    if result.returncode:
        raise RuntimeError("Kubernetes command failed")
    return result.stdout


def rows(output):
    # The query returns only role, database, and a fixed category; setting
    # values are filtered inside PostgreSQL and never leave the server.
    return [tuple(line.split("\t")) for line in output.splitlines() if line]


def self_test():
    assert rows("app\tmain\tcredential assignment\n") == [
        ("app", "main", "credential assignment")]
    assert "setting ~*" in QUERY and "password|passwd|secret|token" in QUERY
    assert "SELECT COALESCE(r.rolname" in QUERY and "setting\nFROM" not in QUERY


def report(url, cluster, findings):
    body = json.dumps({"check": "pg-settings-check", "cluster": cluster,
                       "findings": findings}).encode()
    request = urllib.request.Request(url, data=body,
                                     headers={"Content-Type": "application/json"})
    with urllib.request.urlopen(request, timeout=15) as response:
        if response.status >= 300:
            raise RuntimeError("finding report failed")


def main():
    if sys.argv[1:] == ["--self-test"]:
        self_test()
        return 0
    ctx = os.environ.get("KUBECTL_CONTEXT")
    prefix = [f"--context={ctx}"] if ctx else []
    bridge = os.environ.get("CHECK_BRIDGE_URL")
    cluster_label = os.environ.get("CLUSTER", "")
    try:
        clusters = json.loads(kubectl(*prefix, "get", "clusters.postgresql.cnpg.io",
                                      "-A", "-o", "json"))["items"]
    except Exception:
        print("FAIL could not list CNPG clusters")
        if bridge:
            try:
                report(bridge, cluster_label, ["could not list CNPG clusters"])
            except Exception:
                print("FAIL could not report findings to Campfire")
        return 1

    failed = False
    checked = 0
    findings = []
    for cluster in clusters:
        ns = cluster["metadata"]["namespace"]
        name = cluster["metadata"]["name"]
        try:
            pod = kubectl(*prefix, "get", "pods", "-n", ns, "-l", f"cnpg.io/cluster={name}",
                          "--field-selector=status.phase=Running", "-o",
                          "jsonpath={.items[0].metadata.name}").strip()
            if not pod:
                raise RuntimeError("no running database pod")
            result = kubectl(*prefix, "exec", "-n", ns, pod, "-c", "postgres", "--",
                             "psql", "-X", "-U", "postgres", "-d", "postgres", "-A", "-t",
                             "-F", "\t", "-c", QUERY)
            matches = rows(result)
            checked += 1
            for role, database, category in matches:
                detail = f"{name} role={role} database={database}: {category}"
                print(f"FAIL {detail}")
                findings.append(detail)
                failed = True
            if not matches:
                print(f"ok   {name}: no credential-bearing settings")
        except Exception:
            print(f"FAIL {name}: could not inspect role settings")
            findings.append(f"{name}: could not inspect role settings")
            failed = True

    if not clusters:
        print("ok   no CNPG clusters found")
    if bridge:
        try:
            report(bridge, cluster_label, findings)
        except Exception:
            print("FAIL could not report findings to Campfire")
            failed = True
    print(f"Checked {checked}/{len(clusters)} CNPG clusters")
    return int(failed)


if __name__ == "__main__":
    sys.exit(main())
