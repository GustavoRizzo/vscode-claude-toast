#!/usr/bin/env bash
# Claude Code hook (Stop / Notification): show a Windows toast from WSL.
# Reads the hook payload (JSON with cwd, session_id, ...) on stdin.
# Clicking the toast opens or focuses VS Code on the project folder (WSL remote).
#
# Usage: notify-stop.sh [message]
# Env:   CLAUDE_TOAST_LAUNCH  URI opened on click instead of VS Code ("none" disables it)
set -uo pipefail

payload="$(cat)"
cwd="$(printf '%s' "$payload" | jq -r '.cwd // empty' 2>/dev/null)"
cwd="${cwd:-$PWD}"
project="$(basename "$cwd")"

launch="${CLAUDE_TOAST_LAUNCH:-}"
if [[ -z "$launch" && -n "${WSL_DISTRO_NAME:-}" ]]; then
  # Percent-encode each path segment (spaces, accents), keeping the slashes.
  enc_path="$(jq -rn --arg p "$cwd" '$p | split("/") | map(@uri) | join("/")')"
  enc_distro="$(jq -rn --arg d "$WSL_DISTRO_NAME" '$d | @uri')"
  launch="vscode://vscode-remote/wsl+${enc_distro}${enc_path}"
fi
[[ "$launch" == "none" ]] && launch=""

# Resolve symlinks so Windows gets the real path of the PowerShell script.
script_dir="$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")"
ps1="$(wslpath -w "$script_dir/notify-toast.ps1")"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ps1" \
  -Title "Claude Code — $project" \
  -Message "${1:-Run finished.}" \
  -Launch "$launch" >/dev/null 2>&1

# Never fail the hook: a missing toast must not disturb Claude Code.
exit 0
