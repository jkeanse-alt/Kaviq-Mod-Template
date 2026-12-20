param(
    [ValidateSet('all','fabric','forge','neoforge')][string]$Loader='all',
    [ValidateSet('all','1.20.1','1.21.1','26.1','26.2','26.3','26.4','26.4.1')][string]$Minecraft='all'
)
. "$PSScriptRoot\Kaviq-Build.ps1"
$oldHome=$env:JAVA_HOME
$oldPath=$env:Path
$timer=[Diagnostics.Stopwatch]::StartNew()
$targets=@(Get-Targets $Loader $Minecraft)
New-Item -ItemType Directory -Force -Path (Join-Path $Root 'dist') | Out-Null
try {
    foreach ($target in $targets) {
        $mc=$target.Mc
        $platform=$target.Loader
        $isModern=$Modern -contains $mc
        $javaMajor=if ($isModern) { 25 } else { 21 }
        $env:JAVA_HOME=Get-JavaHome $javaMajor
        $env:Path=(Join-Path $env:JAVA_HOME 'bin')+';'+$oldPath
        if ($isModern -and $platform -eq 'fabric') {
            $project=$Root
            $tasks=@(":${mc}-fabric:clean",":${mc}-fabric:build")
        } elseif ($isModern) {
            $project=Join-Path $Root $platform
            $tasks=@('clean','build',"-PmcVersion=$mc")
        } else {
            $project=Join-Path $Root "legacy-$platform-$mc"
            $tasks=@('clean','build')
            if ($platform -eq 'forge' -and $mc -eq '1.20.1') { $tasks+='renameJar' }
        }
        $artifact=Get-Artifact $target
        $dist=Get-DistArtifact $target
        if (Test-Path -LiteralPath $dist) { Remove-Item -LiteralPath $dist -Force }
        if (Test-Path -LiteralPath $artifact) { Remove-Item -LiteralPath $artifact -Force }
        Write-Host "`n=== $platform $mc | JDK $javaMajor ===" -ForegroundColor Cyan
        Push-Location -LiteralPath $project
        try {
            & .\gradlew.bat @tasks --no-configuration-cache --no-build-cache
            if ($LASTEXITCODE -ne 0) { throw "Gradle failed: $platform $mc" }
        } finally { Pop-Location }
        Test-Artifact $artifact $target
        Copy-Item -LiteralPath $artifact -Destination $dist
    }
    Write-Host "`nALL $($targets.Count) REQUESTED BUILDS PASSED | $($timer.Elapsed)" -ForegroundColor Green
} finally {
    $env:JAVA_HOME=$oldHome
    $env:Path=$oldPath
}