#!/usr/bin/env bash
# Prints claude_ssh_private_key from the vault.
# Usage: vault-claude-key.sh <vault file> <vault password file>
set -euo pipefail

# Plain "python3" may not have PyYAML (e.g. Homebrew's standalone Python
# doesn't). ansible-vault's own shebang always points at an interpreter that
# does, since Ansible requires PyYAML itself.
python=$(sed -n '1s/^#!//p' "$(command -v ansible-vault)")

ansible-vault view "$1" --vault-password-file "$2" \
  | "$python" -c 'import sys, yaml; print(yaml.safe_load(sys.stdin)["claude_ssh_private_key"])'
