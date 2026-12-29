# Tibia Workshop hunt feed, for Windows. https://tibiaworkshop.com/tools/hunts/
# Source and history: https://github.com/AcidAlchamy/tibiaworkshop-hunt-feed (MIT)
#
# What it does: watches the folder where the Tibia client saves hunting sessions (Hunt Analyser > save), and sends each
# new or changed session file to your Tibia Workshop account. That is all. It reads nothing else, changes nothing, installs
# nothing and touches neither the game nor its memory. Close the window and it is gone.
#
#   -Key        your Tibia Workshop API key (made on https://tibiaworkshop.com/account/; the account must be on Pro)
#   -Character  the character these hunts belong to (one you proved on your account)
#   -Folder     where the client saves sessions; found by itself when left out
#   -Once       send the newest session and stop
#   -Always     keep watching while Tibia is closed too
param(
  [Parameter(Mandatory = $true)][string]$Key,
  [Parameter(Mandatory = $true)][string]$Character,
  [string]$Folder = (Join-Path $env:LOCALAPPDATA 'Tibia\packages\Tibia\log'),
  [string]$Site = 'https://tibiaworkshop.com',
  [int]$Every = 30,
  [switch]$Once,
  [switch]$Always
)
$ErrorActionPreference = 'Stop'
[Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
if ($Key -notmatch '^tw_[0-9a-f]{40}$') { Write-Host 'That is not a Tibia Workshop API key (tw_ and 40 characters). Make one on /account/.' -ForegroundColor Yellow; exit 1 }
if (-not (Test-Path -LiteralPath $Folder)) { Write-Host "No such folder: $Folder. Give yours with -Folder." -ForegroundColor Yellow; exit 1 }
$seen = @{}
function Send-Session($file) {
  try {
    $text = [IO.File]::ReadAllText($file.FullName, [Text.Encoding]::UTF8)
    $session = $text | ConvertFrom-Json
  } catch { return "skipped $($file.Name): not readable yet" }
  $body = @{ character = $Character; file = $file.Name; session = $session } | ConvertTo-Json -Depth 6 -Compress
  try {
    $r = Invoke-RestMethod -Method Post -Uri "$Site/api/hunts/ingest" -Headers @{ Authorization = "Bearer $Key" } -ContentType 'application/json; charset=utf-8' -Body ([Text.Encoding]::UTF8.GetBytes($body)) -TimeoutSec 30
    return "sent $($file.Name): $($r.stored)"
  } catch {
    $msg = $_.Exception.Message
    try { $msg = ($_.ErrorDetails.Message | ConvertFrom-Json).message } catch { }
    $script:stop = ($_.Exception.Response -and [int]$_.Exception.Response.StatusCode -in 401, 402, 403)
    return "NOT sent $($file.Name): $msg"
  }
}
function Get-Sessions { Get-ChildItem -LiteralPath $Folder -Filter 'Hunting_Session_*.json' -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime }
$stop = $false
Write-Host "Tibia Workshop hunt feed for $Character. Watching $Folder" -ForegroundColor Cyan
Write-Host 'Save a session from the Hunt Analyser and it is sent. Close this window to stop.'
$all = @(Get-Sessions)
foreach ($f in $all) { $seen[$f.Name] = "$($f.LastWriteTimeUtc.Ticks)/$($f.Length)" }           # what is already there is not sent again...
if ($all.Count -and ($Once -or ((Get-Date) - $all[-1].LastWriteTime).TotalHours -lt 12)) {          # ...but for the newest, if it is from today's play
  Write-Host ("{0:HH:mm:ss} {1}" -f (Get-Date), (Send-Session $all[-1]))
}
if ($Once -or $stop) { exit 0 }
while (-not $stop) {
  Start-Sleep -Seconds $Every
  if (-not $Always -and -not (Get-Process -Name client -ErrorAction SilentlyContinue)) { continue }   # Tibia is closed: nothing new can come
  foreach ($f in @(Get-Sessions)) {
    $mark = "$($f.LastWriteTimeUtc.Ticks)/$($f.Length)"
    if ($seen[$f.Name] -eq $mark) { continue }
    if (((Get-Date).ToUniversalTime() - $f.LastWriteTimeUtc).TotalSeconds -lt 2) { continue }        # still being written
    $seen[$f.Name] = $mark
    Write-Host ("{0:HH:mm:ss} {1}" -f (Get-Date), (Send-Session $f))
    if ($stop) { break }
  }
}
Write-Host 'Stopped: the key or the character was refused. Fix it on https://tibiaworkshop.com/account/ and start again.' -ForegroundColor Yellow
