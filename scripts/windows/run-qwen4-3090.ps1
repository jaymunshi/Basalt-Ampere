# Serve Qwen4-35B-A3B (NVFP4 pack) on one 24 GB Ampere card with 32 GB of RAM (see docs/windows-rtx3090.md).
param(
    [Parameter(Mandatory)] [string]$Pack,            # path to Qwen4-35B-A3B-NVFP4.basalt
    [Parameter(Mandatory)] [string]$Basalt,          # unzipped release folder (holds bin\basalt.exe)
    [int]$Context = 32768,
    [int]$Port = 8080
)
$os = Get-CimInstance Win32_OperatingSystem
$limit = $os.TotalVirtualMemorySize / 1MB
if ($limit -lt 50) {
    Write-Warning ("Commit limit is {0:N1} GB. The load may fail with 'RAM ran out loading': run set-pagefile.ps1 as administrator and reboot." -f $limit)
}
Set-Location $Basalt
& .\bin\basalt.exe serve $Pack --kv int8 --ple-io direct --max-context $Context --port $Port
