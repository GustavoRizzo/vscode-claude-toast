# Show a Windows toast notification. Runs on Windows PowerShell 5.1 (powershell.exe):
# the WinRT types below do not load on PowerShell 7 (pwsh).
param(
  [string]$Title = "Claude Code",
  [string]$Message = "Run finished.",
  # URI opened when the toast is clicked (e.g. vscode://vscode-remote/wsl+Ubuntu/home/...). Empty = none.
  [string]$Launch = ""
)
$ErrorActionPreference = "Stop"
# Windows PowerShell's own AppUserModelID, so no app registration is needed.
$AppId = "{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe"

[void][Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
[void][Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom, ContentType = WindowsRuntime]

$esc = { param($s) [System.Security.SecurityElement]::Escape($s) }
$launchAttr = if ($Launch) { " launch=`"$(& $esc $Launch)`"" } else { "" }

$template = @"
<toast activationType="protocol"$launchAttr>
  <visual>
    <binding template="ToastGeneric">
      <text>$(& $esc $Title)</text>
      <text>$(& $esc $Message)</text>
    </binding>
  </visual>
  <audio src="ms-winsoundevent:Notification.Default"/>
</toast>
"@

$xml = New-Object Windows.Data.Xml.Dom.XmlDocument
$xml.LoadXml($template)
$toast = New-Object Windows.UI.Notifications.ToastNotification $xml
[Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($AppId).Show($toast)
