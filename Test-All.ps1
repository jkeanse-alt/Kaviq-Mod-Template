param(
    [ValidateSet('all','fabric','forge','neoforge')][string]$Loader='all',
    [ValidateSet('all','1.20.1','1.21.1','26.1','26.2','26.3','26.4','26.4.1')][string]$Minecraft='all'
)
. "$PSScriptRoot\Kaviq-Build.ps1"
$targets=@(Get-Targets $Loader $Minecraft)
foreach ($target in $targets) { Test-Artifact (Get-DistArtifact $target) $target }
Write-Host "ALL $($targets.Count) ARTIFACT CHECKS PASSED" -ForegroundColor Green