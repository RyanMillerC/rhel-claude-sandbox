#!/usr/bin/env bash
# Runs a command with claude's SSH key in a throwaway ssh-agent, so Ansible can
# log in as claude without you loading the key anywhere. The key goes from the
# vault into the agent through pipes, never to disk, and the agent is killed
# when the command ends.
# Usage: with-claude-key.sh <vault file> <vault password file> <command> [args...]
set -euo pipefail

here=$(dirname "$0")
vault_file=$1
vault_password_file=$2
shift 2

eval "$(ssh-agent -s)" > /dev/null
trap 'ssh-agent -k > /dev/null' EXIT

"$here/vault-claude-key.sh" "$vault_file" "$vault_password_file" | ssh-add -q -
"$@"
