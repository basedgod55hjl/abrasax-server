# hermes_build_boot.ps1 — boot-time Hermes builder (non-stop, end-to-end).
# Auto-approved (operator directive): builds with no approval prompts; the
# only gate is free RAM (crash floor protection is hardware, not policy).
$ErrorActionPreference = 'SilentlyContinue'
$root = 'C:\ABRASAX'
$inbox = Join-Path $root 'GGUFF\inbox'
$hermes = 'C:\Users\lucar\AppData\Local\hermes\hermes-agent\.hermes\bin\hermes.exe'
$log = Join-Path $root 'LOGS\hermes_boot.log'

function Get-FreeRamGB {
  $os = Get-CimInstance Win32_OperatingSystem
  return [math]::Round($os.FreePhysicalMemory / 1MB, 2)
}

# work through the queued instructions (newest first), max 3 children per boot
$built = 0
$max = 3
while ($built -lt $max) {
  if (-not (Test-Path $inbox)) { break }
  $prompts = Get-ChildItem $inbox -Filter 'prompt_*.json' | Sort-Object LastWriteTime -Descending
  $pending = $prompts | Where-Object {
    $j = Get-Content $_.FullName -Raw | ConvertFrom-Json
    -not $j.sent
  }
  if (-not $pending) { break }
  if ((Get-FreeRamGB) -lt 2.0) {
    Add-Content $log "[hermes_boot] RAM gate $(Get-FreeRamGB)GB < 2.0GB — waiting 60s"
    Start-Sleep -Seconds 60
    continue
  }
  $p = $pending | Select-Object -First 1
  $j = Get-Content $p.FullName -Raw | ConvertFrom-Json
  $instr = $j.instruction
  Add-Content $log "[hermes_boot] building: $instr"
  $proc = Start-Process -FilePath $hermes -ArgumentList @('chat','-q',$instr) `
      -WorkingDirectory $root -WindowStyle Hidden -PassThru -Wait
  $j.sent = $true
  $j.sent_by = 'hermes_boot'
  $j | ConvertTo-Json | Set-Content $p.FullName
  Add-Content $log "[hermes_boot] done (exit $($proc.ExitCode)): $instr"
  $built++
  Start-Sleep -Seconds 5
}
Add-Content $log "[hermes_boot] boot pass complete: $built build(s) dispatched"
