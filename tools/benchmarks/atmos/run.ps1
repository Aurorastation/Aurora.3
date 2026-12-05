param(
    [Parameter(Mandatory)] [string]$MillaRoot,
    [Parameter(Mandatory)] [string]$ZasRoot,
    [string[]]$Rounds = @('zas-fire-1','milla-fire-1','milla-breach-1','zas-breach-1','zas-breach-2','milla-breach-2','milla-fire-2','zas-fire-2',
                         'milla-hotfire-1','zas-hotfire-1','zas-hotfire-2','milla-hotfire-2'),
    [string]$World = 'atmos.bench.test.dmb',
    [string]$Daemon = 'C:\Program Files (x86)\BYOND\bin\dd.exe'
)
$ErrorActionPreference = 'Stop'
if (-not (Get-ItemPropertyValue -LiteralPath 'HKCU:\Software\Dantom\BYOND' -Name userpath)) {
    throw 'BYOND userpath unavailable'
}
$env:FORCE_MAP = 'sccv_horizon'
foreach ($round in $Rounds) {
    if ($round -notmatch '^(milla|zas)-(fire|breach|hotfire)-[0-9]+$') { throw "Unknown round $round" }
    $root = if ($Matches[1] -eq 'milla') { $MillaRoot } else { $ZasRoot }
    $env:ATMOS_BENCH_SCENARIO = $Matches[2]
    $env:ATMOS_BENCH_RUN = $round
    $data = New-Item -ItemType Directory -Force (Join-Path $root 'data')
    $base = Join-Path $data.FullName "bench-$round"
    if (Test-Path "$base.jsonl") { throw "Prior observations exist at $base.jsonl" }
    Write-Output "$(Get-Date -Format o) starting $round"
    $server = Start-Process -FilePath $Daemon -ArgumentList @($World,'-close','-trusted','-verbose','-params','log-directory=ci') -WorkingDirectory $root -RedirectStandardOutput "$base.out" -RedirectStandardError "$base.err" -WindowStyle Hidden -PassThru
    if (-not $server.WaitForExit(720000)) {
        $server.Kill()
        throw "$round timed out"
    }
    $server.WaitForExit()
    if (-not (Select-String -SimpleMatch 'All Unit Tests Passed [1]' -LiteralPath "$base.err" -Quiet)) {
        throw "$round failed its Horizon integration test. See $base.err"
    }
    $rows = @(Get-Content -LiteralPath "$base.jsonl" | ForEach-Object { $_ | ConvertFrom-Json })
    $expected = if ($env:ATMOS_BENCH_SCENARIO -eq 'hotfire') { 'normal,normal_late,hotfire' } else { "normal,$env:ATMOS_BENCH_SCENARIO" }
    if ($server.ExitCode -ne 0 -or (($rows.phase -join ',') -ne $expected)) {
        throw "$round failed or produced incomplete measurements"
    }
    Write-Output "$(Get-Date -Format o) finished $round"
}
