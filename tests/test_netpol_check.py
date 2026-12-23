import json
import runpy
import unittest
from pathlib import Path
from unittest.mock import patch


class ProbeSelectionTest(unittest.TestCase):
    def test_skip_terminating_and_unready_pods(self):
        select = runpy.run_path(Path(__file__).parents[1] / "scripts/netpol-check.py")["guarded_pod_on"]
        policy = {"metadata": {"namespace": "app"}, "spec": {"policyTypes": ["Egress"]}}
        pods = [
            {"metadata": {"namespace": "app", "name": name}, "spec": {"nodeName": "node"},
             "status": {"phase": "Running", "conditions": [{"type": "Ready", "status": ready}]}}
            for name, ready in [("old", "True"), ("starting", "False"), ("live", "True")]
        ]
        pods[0]["metadata"]["deletionTimestamp"] = "2026-12-11T22:38:08Z"
        responses = [json.dumps({"items": [policy]}), json.dumps({"items": pods})]
        with patch.dict(select.__globals__, kubectl=lambda *args: responses.pop(0)):
            self.assertEqual(select(None, "node")[:2], ("app", "live"))
