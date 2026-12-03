#!/usr/bin/env bash
# Install (or uninstall) the Claude Code -> Windows toast hooks for WSL.
#
#   ./install.sh              link the scripts into ~/.claude/scripts and register the hooks
#   ./install.sh --uninstall  remove the links and the hooks this tool added
#
# Safe to run again: it replaces only its own hook entries and keeps every other
# setting and hook in settings.json. Update later with `git pull`; the links follow.
# shellcheck disable=SC2016  # the jq filters use jq variables ($cmd, $msg), not shell ones
set -euo pipefail

repo_dir="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
claude_dir="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"
scripts_dir="$claude_dir/scripts"
settings="$claude_dir/settings.json"
scripts=(notify-stop.sh notify-toast.ps1)

# Keep "~" in the hook command when possible, so settings.json stays portable.
if [[ "$claude_dir" == "$HOME/.claude" ]]; then
  # shellcheck disable=SC2088  # literal "~": expanded by the shell that runs the hook
  hook_cmd="~/.claude/scripts/notify-stop.sh"
else
  hook_cmd="$scripts_dir/notify-stop.sh"
fi
notification_msg="Claude needs your attention."

die() { echo "error: $*" >&2; exit 1; }
info() { echo "==> $*"; }

# Drops this tool's entries (any command running notify-stop.sh) from a hook list.
jq_strip='def strip: map(.hooks |= map(select((.command // "") | test("notify-stop\\.sh") | not)))
                   | map(select((.hooks // []) | length > 0));'

write_settings() { # $1 = jq filter; args after it go to jq
  local filter="$1" tmp
  shift
  tmp="$(mktemp)"
  jq "$@" "$filter" "$settings" >"$tmp" && mv "$tmp" "$settings"
}

install() {
  command -v jq >/dev/null || die "jq is required (sudo apt install jq)"
  [[ -n "${WSL_DISTRO_NAME:-}" ]] || echo "warning: not running in WSL; the toast needs WSL and Windows" >&2
  command -v powershell.exe >/dev/null || echo "warning: powershell.exe not found on PATH (WSL interop off?)" >&2

  mkdir -p "$scripts_dir"
  chmod +x "$repo_dir/scripts/notify-stop.sh"
  for name in "${scripts[@]}"; do
    target="$scripts_dir/$name"
    if [[ -e "$target" && ! -L "$target" ]]; then
      mv "$target" "$target.bak"
      info "existing $target moved to $target.bak"
    fi
    ln -sfn "$repo_dir/scripts/$name" "$target"
    info "linked $target -> $repo_dir/scripts/$name"
  done

  [[ -s "$settings" ]] || echo '{}' >"$settings"
  cp "$settings" "$settings.bak"
  write_settings "$jq_strip"'
    .hooks //= {}
    | .hooks.Stop = ((.hooks.Stop // []) | strip)
        + [{"hooks": [{"type": "command", "command": $cmd, "timeout": 10}]}]
    | .hooks.Notification = ((.hooks.Notification // []) | strip)
        + [{"hooks": [{"type": "command", "command": ($cmd + " \"" + $msg + "\""), "timeout": 10}]}]
  ' --arg cmd "$hook_cmd" --arg msg "$notification_msg"
  info "hooks Stop and Notification registered in $settings (previous copy: $settings.bak)"

  cat <<EOF

Done. Restart your Claude Code session (or VS Code) so it loads the hooks.
Test it now:
  echo '{"cwd":"$HOME"}' | $scripts_dir/notify-stop.sh "Test: click to open VS Code"
EOF
}

uninstall() {
  for name in "${scripts[@]}"; do
    target="$scripts_dir/$name"
    if [[ -L "$target" && "$(readlink -f "$target")" == "$repo_dir/scripts/$name" ]]; then
      rm "$target"
      info "removed $target"
    fi
  done

  if [[ -s "$settings" ]] && command -v jq >/dev/null; then
    cp "$settings" "$settings.bak"
    write_settings "$jq_strip"'
      if .hooks then
        .hooks |= (with_entries(.value |= strip) | with_entries(select(.value | length > 0)))
        | if .hooks == {} then del(.hooks) else . end
      else . end
    '
    info "hooks removed from $settings (previous copy: $settings.bak)"
  fi
}

case "${1:-}" in
  "") install ;;
  --uninstall) uninstall ;;
  -h | --help) sed -n '2,8p' "$0" | sed 's/^# \{0,1\}//' ;;
  *) die "unknown option: $1 (try --help)" ;;
esac
