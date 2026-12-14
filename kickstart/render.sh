#!/usr/bin/env bash
# Prints the kickstart with claude's public key filled in. The key is derived
# from claude_ssh_private_key in the vault, so both halves live in one place.
# Usage: render.sh <kickstart> <vault file> <vault password file>
set -euo pipefail

kickstart=$1
vault_file=$2
vault_password_file=$3
placeholder=CLAUDE_SSH_PUBLIC_KEY_PLACEHOLDER

template=$(<"$kickstart")
[[ $template == *"$placeholder"* ]] || { echo "No $placeholder in $kickstart" >&2; exit 1; }

# The private key goes through pipes only, never to disk. ssh-keygen refuses
# to read from /dev/stdin directly - OpenSSH's permission check sees the
# underlying pipe as mode 0660 ("too open") and rejects it. A fifo we create
# and chmod ourselves passes that check while still never touching disk.
fifo_dir=$(mktemp -d)
trap 'rm -rf "$fifo_dir"' EXIT
fifo="$fifo_dir/claude_key"
mkfifo -m 600 "$fifo"

"$(dirname "$0")/../scripts/vault-claude-key.sh" "$vault_file" "$vault_password_file" > "$fifo" &
public_key=$(ssh-keygen -y -f "$fifo")
wait

printf '%s\n' "${template//$placeholder/$public_key}"
