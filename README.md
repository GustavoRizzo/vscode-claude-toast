# vscode-claude-toast

Windows toast notifications for [Claude Code](https://docs.claude.com/en/docs/claude-code) running in WSL.
Click the toast and VS Code comes to the front on that project.

- A toast pops up when Claude finishes a turn (`Stop` hook) and when it needs your attention
  (`Notification` hook), titled with the project's folder name.
- **Clicking it opens or focuses the VS Code window for that project**, connected to WSL, through a
  `vscode://vscode-remote/wsl+<distro>/<path>` URI.
- It works the same for the Claude Code CLI and the VS Code extension, in every project, because the hooks
  live in your user-level `~/.claude/settings.json`.
- No extra Windows software: it uses the Windows PowerShell 5.1 that ships with Windows.

## Requirements

- Windows 10/11 with WSL 2, interop on (the default: `powershell.exe` runs from inside the distro)
- `jq` in the distro (`sudo apt install jq`)
- VS Code with the [WSL extension](https://marketplace.visualstudio.com/items?itemName=ms-vscode-remote.remote-wsl)
- Claude Code running **inside WSL** (a native Windows install of Claude Code is not supported)

## Install

```bash
git clone https://github.com/GustavoRizzo/vscode-claude-toast.git ~/vscode-claude-toast
~/vscode-claude-toast/install.sh
```

The installer:

1. links `notify-stop.sh` and `notify-toast.ps1` into `~/.claude/scripts/` (an existing file with the
   same name is kept as `.bak`);
2. registers the `Stop` and `Notification` hooks in `~/.claude/settings.json`, keeping every other
   setting and hook (the previous file is saved as `settings.json.bak`).

It is safe to run again. Restart your Claude Code session (or VS Code) afterwards so it loads the hooks.

Update with `git pull` in the clone: the links pick up the new scripts. Keep the clone where it is,
since the links point to it. If you move it, run `install.sh` again from the new place.

## Test

```bash
echo "{\"cwd\":\"$HOME\"}" | ~/.claude/scripts/notify-stop.sh "Test: click to open VS Code"
```

A toast titled `Claude Code — <your user>` should appear with a sound. Clicking it opens VS Code on
your home folder in WSL.

## Configuration

| Variable | Effect |
| --- | --- |
| `CLAUDE_TOAST_LAUNCH` | URI opened on click instead of VS Code, e.g. `cursor://vscode-remote/wsl+Ubuntu/home/me/project`. `none` disables the click. |
| `CLAUDE_CONFIG_DIR` | Honoured by the installer if you keep Claude Code's config somewhere other than `~/.claude`. |

Export these in `~/.bashrc` (or wherever Claude Code inherits its environment from).

## Uninstall

```bash
~/vscode-claude-toast/install.sh --uninstall
```

This removes the links and only the hook entries that run `notify-stop.sh`.

## Troubleshooting

| Symptom | Cause | Fix |
| --- | --- | --- |
| No toast at all | Notifications for "Windows PowerShell" are off, or Do Not Disturb is on | Windows Settings → System → Notifications |
| No toast, and `powershell.exe -c 1` fails in the distro | WSL interop or the Windows PATH is off in `/etc/wsl.conf` | Enable `[interop]` / `appendWindowsPath`, then `wsl --shutdown` |
| VS Code asks before opening the link | VS Code's protection for URIs from other apps | Allow it once and tick "don't ask again", or set `security.promptForRemoteFileProtocolHandling` to `false` |
| Clicking does nothing | An older script without the `launch` URI, or the hook isn't loaded | Run `install.sh` again and restart Claude Code |

## How it works

- `scripts/notify-stop.sh` is the hook. It reads the hook's JSON payload on stdin, takes the
  `cwd`, builds the `vscode://` URI (each path segment percent-encoded, the distro from
  `$WSL_DISTRO_NAME`) and calls `powershell.exe`. It always exits 0, so a failed toast never
  disturbs Claude Code.
- `scripts/notify-toast.ps1` builds the toast XML with `activationType="protocol"` and
  `launch="<uri>"` and shows it through the WinRT `ToastNotificationManager`, under Windows PowerShell's
  own app id, so no app registration is needed. The WinRT types only load in Windows PowerShell 5.1
  (`powershell.exe`), not in PowerShell 7 (`pwsh`).

## License

[MIT](LICENSE)
