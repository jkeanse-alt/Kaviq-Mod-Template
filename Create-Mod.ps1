param(
    [Parameter(Mandatory=$true)][ValidatePattern('^[A-Za-z][A-Za-z0-9 -]{1,60}$')][string]$Name,
    [Parameter(Mandatory=$true)][ValidatePattern('^[a-z][a-z0-9_]{1,63}$')][string]$ModId,
    [string]$Destination,
    [ValidatePattern('^https://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+(?:\.git)?$')][string]$Repository
)
$ErrorActionPreference='Stop'
. "$PSScriptRoot\Kaviq-Project.ps1"
if (-not $Destination) { $Destination=Join-Path (Split-Path $PSScriptRoot -Parent) $Name }
$Destination=[IO.Path]::GetFullPath($Destination)
$Name=$Name.Trim()
$class=($Name -split '[ -]+' | Where-Object { $_ } | ForEach-Object { $_.Substring(0,1).ToUpperInvariant()+$_.Substring(1) }) -join ''
if ($ModId -in @('minecraft','fabric','forge','neoforge','class','package','int','public','private','static','void','null','true','false','enum','record','interface','import','return','new','default','switch','case','for','if','try','while','this','super','final','var','abstract','assert','boolean','break','byte','catch','char','const','continue','do','double','else','extends','finally','float','goto','implements','instanceof','long','native','protected','short','strictfp','synchronized','throw','throws','transient','volatile')) { throw 'Reserved mod ID.' }
$props=ConvertFrom-StringData ([IO.File]::ReadAllText((Join-Path $PSScriptRoot 'gradle.properties')).Replace('\','\\'))
if ($props.mod_id -ne 'kaviqtemplate') { throw 'Run Create-Mod.ps1 from the original template only.' }
Copy-TrackedProject $PSScriptRoot $Destination
# Remove the generator before transforming the new project.
Remove-Item -LiteralPath (Join-Path $Destination 'Create-Mod.ps1')
$repo=if ($Repository) { $Repository -replace '\.git$','' } else { '' }
Rename-ProjectIdentity -Root $Destination -OldId 'kaviqtemplate' -OldClass 'KaviqTemplate' -OldName 'Kaviq Mod Template' -NewId $ModId -NewClass $class -NewName $Name -OldRepository 'https://github.com/jkeanse-alt/Kaviq-Mod-Template' -NewRepository $repo
$readmePath=Join-Path $Destination 'README.md'
$readme=[IO.File]::ReadAllText($readmePath)
$readme=[regex]::Replace($readme,'(?ms)^## New project\r?\n.*?(?=^Shared code)','')
Write-ProjectText $readmePath $readme
Remove-Item -LiteralPath (Join-Path $Destination 'Kaviq-Project.ps1')
Invoke-GitChecked -C $Destination init -b main
if ($Repository) { Invoke-GitChecked -C $Destination remote add origin $Repository }
Write-Host "Created: $Destination" -ForegroundColor Green
Write-Host "Next: run Build-All.ps1 and Test-All.ps1, then commit."