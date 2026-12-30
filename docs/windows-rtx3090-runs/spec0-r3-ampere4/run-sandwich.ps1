$ErrorActionPreference = 'Continue'
$root = 'C:\llm\specdec\basalt-runs\v011a4-spec0'
$model = 'C:\llm\models\basalt\Qwen4-35B-A3B-NVFP4.basalt'
$games = 'RobloxPlayerBeta','RobloxStudioBeta','steam','EpicGamesLauncher'
$status = "$root\status.txt"

"waiting for idle GPU $(Get-Date -Format s)" | Out-File $status -Encoding utf8
while ((Get-Process basalt -ErrorAction SilentlyContinue) -or (Get-Process $games -ErrorAction SilentlyContinue)) { Start-Sleep 10 }
Start-Sleep 20

$env_ = "$root\env.txt"
"start: $(Get-Date -Format s)" | Out-File $env_ -Encoding utf8
"boot: $((Get-CimInstance Win32_OperatingSystem).LastBootUpTime)" | Out-File $env_ -Append -Encoding utf8
"pagefile: " + ((Get-CimInstance Win32_PageFileSetting | ForEach-Object { "$($_.Name) $($_.InitialSize)-$($_.MaximumSize) MB" }) -join '; ') | Out-File $env_ -Append -Encoding utf8
"auto-managed: $((Get-CimInstance Win32_ComputerSystem).AutomaticManagedPagefile)" | Out-File $env_ -Append -Encoding utf8
nvidia-smi --query-gpu=power.limit,driver_version,memory.used,temperature.gpu --format=csv | Out-File $env_ -Append -Encoding utf8

$runs = @(
  @{n='v010-a'; b='C:\llm\basalt\basalt-v0.10.0-ampere.2-windows-x64'},
  @{n='a1';     b='C:\llm\basalt\basalt-v0.11.0-ampere.1-windows-x64'},
  @{n='a3';     b='C:\llm\basalt\basalt-v0.11.0-ampere.3-windows-x64'},
  @{n='a4';     b='C:\llm\basalt\basalt-v0.11.0-ampere.4-windows-x64'},
  @{n='v010-b'; b='C:\llm\basalt\basalt-v0.10.0-ampere.2-windows-x64'}
)
foreach ($r in $runs) {
  "running $($r.n) $(Get-Date -Format s)" | Out-File $status -Encoding utf8
  $d = "$root\$($r.n)"; New-Item -ItemType Directory -Force $d | Out-Null
  Push-Location $r.b
  & .\bin\basalt-bench.exe --model $model --logs "$d\logs" -t conv,struct,prose -p 16384 -r 3 --seed 1 -- --kv int8 --ple-io direct --max-context 32768 --spec 0 *>&1 | ForEach-Object { "$_" } | Out-File "$d\bench.txt" -Encoding utf8
  Pop-Location
  nvidia-smi --query-gpu=power.limit,temperature.gpu --format=csv,noheader | Out-File "$d\after.txt" -Encoding utf8
}
"done $(Get-Date -Format s)" | Out-File $status -Encoding utf8
