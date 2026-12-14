#!/usr/bin/env bash
# Prints claude_ssh_private_key from the vault.
# Usage: vault-claude-key.sh <vault file> <vault password file>
set -euo pipefail

ansible-vault view "$1" --vault-password-file "$2" \
  | python3 -c 'import sys, yaml; print(yaml.safe_load(sys.stdin)["claude_ssh_private_key"])'
