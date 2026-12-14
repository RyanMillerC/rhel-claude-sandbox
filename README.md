# rhel-claude-sandbox

Builds a single RHEL VM for running Claude Code sessions outside your
laptop. Everything is rebuildable from code: this repo bootstraps the VM
(Hyper-V, OS, Node.js, Claude Code CLI).

## Prerequisites

- Ansible core 2.21+ with the `community.general` and `ansible.posix`
  collections
- An Ansible Vault password at `~/ansible/rhel-claude-sandbox.pw` (or pass
  `VAULT_PASS_FILE=<path>` to `make`), protecting
  `~/ansible/rhel-claude-sandbox.yml` (or pass `VAULT_FILE=<path>`),
  which holds `rhsm_username`, `rhsm_password`, and `claude_ssh_private_key`
  (an ed25519 private key for the `claude` user)
- SSH access to `beef.taco.moe`, the Hyper-V host (VM lifecycle only)
- The public half of `claude_ssh_private_key` added to GitHub, with access to
  the private `claude-config` repo. `make configure` clones it with that key
- Your SSH key in `kickstart/claude.taco.moe.ks` for `ryan` (your admin login).
  Ansible logs in as `claude` with `claude_ssh_private_key`, which `make` loads
  into a throwaway ssh-agent for each run. `make sandbox-create` derives its
  public half from the vault and writes it into the kickstart

## Usage

```
make help            # show all targets
make sandbox-create  # create and boot the ai-sandbox VM, wait for SSH
make configure       # Host Prep + Claude Code setup, idempotent
make vault-edit      # edit the Ansible Vault file
```

`sandbox-create` is **not** idempotent - it errors if the VM already exists
(run `make sandbox-delete` first for a clean rebuild). `configure` **is**
idempotent - safe to rerun against a live VM.

Remote Control (steer the sandbox's session from claude.ai/code or the Claude
app) starts at boot from the systemd service `claude-remote-control`, which
runs `claude remote-control` as `claude` in `~/workspace` and restarts it 30
seconds after it exits. `make configure` enables it.

It needs a one-time sign-in first; see [Manual steps](#manual-steps).
Logs: `sudo journalctl -u claude-remote-control -f`.

## Manual steps

For a rebuild:

1. Set up the vault, GitHub key and your SSH key (see Prerequisites).
2. `make sandbox-delete` (if the VM exists), `make sandbox-create`, then
   `make configure`.
3. SSH in as `ryan`, then `sudo -iu claude` and `cd ~/workspace`.
4. Run `claude`, sign in, and accept the workspace trust prompt.
5. Run `claude remote-control`, answer `y` to "Enable Remote Control?", then
   press Ctrl+C. The service connects within 30 seconds.
6. Check that the machine shows up in the Claude app.

Only `claude-config` is cloned for you. Clone any other repos into
`~/workspace`, and copy over files that are not in git (such as `KUBECONFIG`).

## Claude config

`CLAUDE.md`, skills, and memory live in the private `claude-config` repo.
`make configure` clones it to `~/workspace/claude-config` and runs its
`setup.sh`. The clone is never updated by reruns.

The `claude` user's vault key also lets it push to GitHub and log into other
machines. To rotate it, replace it in the vault, update GitHub, and rerun
`make configure`.

## SkillSpector

`make configure` also installs NVIDIA's SkillSpector, which the
`skill-inspector` skill uses to scan third-party skills. Each run installs the
newest release, so rerunning it also upgrades.

## Ponytail

`make configure` installs the Ponytail Claude Code plugin at the commit in
`ponytail_commit`, with auto-update and its task ledger off. To upgrade, review
the new code, change the commit, and rerun.

## Layout

- `hyperv/` - PowerShell scripts run on `beef.taco.moe` to create/delete the
  VM
- `scripts/` - read `claude`'s key from the vault; run a command with it in a
  throwaway ssh-agent
- `kickstart/` - RHEL kickstart template and `render.sh`, which fills in
  `claude`'s public key from the vault; the result is delivered via OEMDRV
- `inventory/` - Ansible inventory, group/host vars, and the encrypted
  vault
- `roles/`, `playbooks/` - Ansible: Host Prep, Claude Code setup
- `Makefile` - the only interface meant for day-to-day use; wraps the above
