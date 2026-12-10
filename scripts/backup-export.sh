#!/usr/bin/env bash
# network-lab / RouterOS configuration backup
#
# Exports the running configuration with /export file=..., downloads it over
# scp and checks every exit code and the resulting file.
#
# Usage:
#   ROUTER_HOSTS="10.10.99.1 10.10.99.2" ./scripts/backup-export.sh
#
# Environment:
#   ROUTER_USER   SSH user (default: netadmin)
#   ROUTER_HOSTS  space-separated hosts (default: 10.10.99.1 10.10.99.2)
#   SSH_PORT      SSH port (default: 22)
#   OUT_DIR       local output directory (default: .tmp/backups)
#   SCP_OPTS      extra scp options (default: -O, legacy SCP protocol)
#
# Requirements: ssh and scp in PATH, key-based auth for ROUTER_USER.
# The lab configs restrict SSH to VLAN 99, so run this from the management
# network. RouterOS does not provide SFTP, while OpenSSH 9 uses SFTP by
# default; -O forces the legacy SCP protocol. Backups may contain sensitive
# data, so files are created with umask 077.

set -u
set -o pipefail

umask 077

ROUTER_USER="${ROUTER_USER:-netadmin}"
ROUTER_HOSTS="${ROUTER_HOSTS:-10.10.99.1 10.10.99.2}"
SSH_PORT="${SSH_PORT:-22}"
OUT_DIR="${OUT_DIR:-.tmp/backups}"

SSH_OPTS=(-o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new)
read -r -a SCP_OPTS <<< "${SCP_OPTS:--O}"

for cmd in ssh scp; do
  if ! command -v "$cmd" > /dev/null 2>&1; then
    echo "error: $cmd not found in PATH" >&2
    exit 1
  fi
done

if ! mkdir -p "$OUT_DIR"; then
  echo "error: cannot create output directory $OUT_DIR" >&2
  exit 1
fi

stamp="$(date +%Y%m%d-%H%M%S)"
ok=0
failed=0

# Intentional word splitting: ROUTER_HOSTS is a space-separated list.
for host in $ROUTER_HOSTS; do
  safe_host="$(printf '%s' "$host" | tr -c 'A-Za-z0-9._-' '_')"
  remote_name="backup-${safe_host}-${stamp}"
  local_file="${OUT_DIR}/${remote_name}.rsc"

  echo "== ${host}: /export file=${remote_name}"
  if ! ssh "${SSH_OPTS[@]}" -p "$SSH_PORT" "${ROUTER_USER}@${host}" "/export file=${remote_name}"; then
    echo "error: export command failed on ${host}" >&2
    failed=$((failed + 1))
    continue
  fi

  # RouterOS may not propagate command errors over SSH, so the file is
  # verified after download instead of trusting the exit code alone.
  echo "== ${host}: scp ${remote_name}.rsc"
  if ! scp "${SCP_OPTS[@]}" -P "$SSH_PORT" "${ROUTER_USER}@${host}:${remote_name}.rsc" "$local_file"; then
    echo "error: download failed for ${host}" >&2
    failed=$((failed + 1))
    continue
  fi

  if [[ ! -s "$local_file" ]]; then
    echo "error: ${local_file} is missing or empty" >&2
    failed=$((failed + 1))
    continue
  fi

  echo "ok: ${local_file} ($(wc -c < "$local_file") bytes)"
  ok=$((ok + 1))
done

echo "== summary: ${ok} ok, ${failed} failed"
[[ "$failed" -eq 0 ]]
