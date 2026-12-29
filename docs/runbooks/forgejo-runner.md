# Forgejo Actions runner

Jobs for git.lokilabs.net run on the VM `forgejo-runner` on `hightower`
(Proxmox), not in the cluster. It runs one job at a time.

## What a job can reach

- Every job gets the VM's Docker socket, which is full control of the VM. Only
  run code you trust.
- The Proxmox firewall allows the internet, DNS on the router (`10.0.40.1`) and
  `10.0.40.100:443`, and drops the rest of the home network. That address serves `git.lokilabs.net` **and** the
  other production apps, so a job can reach their sign-in pages.
- If the home network gets global IPv6 addresses, add an `OUT DROP` rule for
  that prefix to `/etc/pve/firewall/<vmid>.fw`.

## Create the VM

In the Proxmox shell, with your public key (`ssh-add -L` prints it):

```sh
curl -fsSLO https://raw.githubusercontent.com/ronaldlokers/homelab/main/scripts/forgejo-runner/create-vm.sh
SSH_KEY="ssh-ed25519 AAAA..." bash create-vm.sh
```

It uses VMID 110 unless `VMID` says otherwise. It also switches the Proxmox
datacenter firewall on, accepting everything, so only this VM is restricted. It
stops if there are other firewall settings it would change or activate.

## Register and install

1. In Forgejo, open <https://git.lokilabs.net/user/settings/actions/runners>,
   choose **Create new runner** and keep the UUID and token on screen.
2. From a checkout of this repository on your machine:

   ```sh
   scp scripts/forgejo-runner/install.sh runner-admin@<address>:
   ssh -t runner-admin@<address> sudo bash install.sh
   ```

3. Paste the UUID and token when asked. The runner should show as idle. If you
   mistyped them, remove `/home/runner/runner-config.yml` in the VM and run the
   script again.
4. Repositories made while Actions was off do not have it yet: in the
   repository, **Settings**, **Units**, turn on **Actions**.

## Update

Renovate raises the version in `install.sh`. After merging, copy the script to
the VM and run it again as above; it keeps the registration. System packages
update themselves.

## Remove

`qm stop 110 && qm destroy 110`, delete `/etc/pve/firewall/110.fw`, and remove
the runner in Forgejo.
