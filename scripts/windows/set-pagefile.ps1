# Set a fixed page file so Basalt's GPU allocations fit under the Windows commit limit (see docs/windows-rtx3090.md).
# Run as administrator, then reboot. Default: 32 GB on C:.
param([int]$SizeMB = 32768, [string]$Drive = 'C:')

if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Write-Error 'Run this from an administrator PowerShell.'; exit 1
}
$name = "$Drive\pagefile.sys"
$cs = Get-CimInstance Win32_ComputerSystem
Set-CimInstance -InputObject $cs -Property @{ AutomaticManagedPagefile = $false }
$pf = Get-CimInstance Win32_PageFileSetting | Where-Object Name -eq $name
if ($pf) {
    Set-CimInstance -InputObject $pf -Property @{ InitialSize = [uint32]$SizeMB; MaximumSize = [uint32]$SizeMB }
} else {
    New-CimInstance -ClassName Win32_PageFileSetting -Property @{ Name = $name; InitialSize = [uint32]$SizeMB; MaximumSize = [uint32]$SizeMB } | Out-Null
}
$os = Get-CimInstance Win32_OperatingSystem
"Page file $name set to $SizeMB MB. Commit limit now {0:N1} GB; reboot for the new size to take effect." -f ($os.TotalVirtualMemorySize / 1MB)
