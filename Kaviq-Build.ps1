$ErrorActionPreference = 'Stop'
$Root = $PSScriptRoot
$Modern = @('26.1','26.2','26.3','26.4','26.4.1')
$Versions = @('1.20.1','1.21.1') + $Modern
$Loaders = @('fabric','forge','neoforge')
$Props = ConvertFrom-StringData ([IO.File]::ReadAllText((Join-Path $Root 'gradle.properties')).Replace('\','\\'))
$ModId = $Props.mod_id
$ModClass = $Props.mod_class
$Version = $Props.version
if (-not $ModId -or -not $ModClass -or -not $Version) { throw 'Missing mod_id, mod_class or version in gradle.properties' }

function Get-Targets($Loader, $Minecraft) {
    foreach ($mc in $Versions) {
        if ($Minecraft -ne 'all' -and $Minecraft -ne $mc) { continue }
        foreach ($platform in $Loaders) {
            if ($Loader -ne 'all' -and $Loader -ne $platform) { continue }
            [pscustomobject]@{ Mc=$mc; Loader=$platform }
        }
    }
}
function Get-JavaHome([int]$Major) {
    $candidates = @(
        [Environment]::GetEnvironmentVariable("JAVA_HOME_${Major}_X64"),
        [Environment]::GetEnvironmentVariable("JAVA_HOME_${Major}"),
        $env:JAVA_HOME
    )
    foreach ($base in @("$env:ProgramFiles\Eclipse Adoptium", "$env:ProgramFiles\Java")) {
        if (Test-Path -LiteralPath $base) {
            $candidates += @(Get-ChildItem -LiteralPath $base -Directory -Filter "jdk-$Major*" | Sort-Object Name -Descending | ForEach-Object FullName)
        }
    }
    foreach ($jdkHome in $candidates) {
        if (-not $jdkHome) { continue }
        $java = Join-Path $jdkHome 'bin\java.exe'
        if (-not (Test-Path -LiteralPath $java)) { continue }
        $release = Join-Path $jdkHome 'release'
        if ((Test-Path -LiteralPath $release) -and ([IO.File]::ReadAllText($release) -match ('(?m)^JAVA_VERSION="' + $Major + '(?:[."+-])'))) {
            return $jdkHome
        }
    }
    throw "JDK $Major not found. Set JAVA_HOME_${Major}_X64."
}
function Get-Artifact($target) {
    $mc = $target.Mc
    $loader = $target.Loader
    if ($Modern -contains $mc) {
        if ($loader -eq 'fabric') {
            return Join-Path $Root "versions\$mc-fabric\build\libs\$mc-fabric-$Version.jar"
        }
        return Join-Path $Root "$loader\build\$mc\libs\$ModId-$mc-$loader-$Version.jar"
    }
    return Join-Path $Root "legacy-$loader-$mc\build\libs\$ModId-$mc-$loader-$Version.jar"
}
function Get-DistArtifact($target) {
    Join-Path $Root "dist\$ModId-$Version-$($target.Mc)-$($target.Loader).jar"
}
function Test-Artifact([string]$Path, $target) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "Missing JAR: $Path" }
    $zip = [IO.Compression.ZipFile]::OpenRead($Path)
    try {
        $mc = $target.Mc
        $loader = $target.Loader
        $pkg = "studio/kaviq/$ModId"
        $entry = switch ($loader) {
            'fabric' { "$pkg/$ModClass.class" }
            'forge' { "$pkg/forge/${ModClass}Forge.class" }
            'neoforge' { "$pkg/neoforge/${ModClass}NeoForge.class" }
        }
        $meta = if ($loader -eq 'fabric') { 'fabric.mod.json' } elseif ($loader -eq 'neoforge' -and $mc -ne '1.20.1') { 'META-INF/neoforge.mods.toml' } else { 'META-INF/mods.toml' }
        foreach ($required in @($entry, "$pkg/${ModClass}Common.class", "assets/$ModId/icon.png", $meta)) {
            if ($null -eq $zip.GetEntry($required)) { throw "Missing $required in $Path" }
        }
        if ($zip.Entries.FullName -match '(?i)(^|/)examplemod(/|\.|$)') { throw "Example mod files found in $Path" }
        $reader = [IO.StreamReader]::new($zip.GetEntry($meta).Open())
        try { $metadata = $reader.ReadToEnd() } finally { $reader.Dispose() }
        # Forge permits the special jarVersion token resolved from its manifest.
        if ($metadata.Replace('${file.jarVersion}','') -match '\$\{') { throw "Unresolved metadata in $Path" }
        if ($loader -eq 'fabric') {
            $json = $metadata | ConvertFrom-Json
            if ($json.id -ne $ModId -or $json.version -ne $Version -or $json.depends.minecraft -ne $mc) { throw "Wrong Fabric metadata in $Path" }
        } else {
            if ($metadata -notmatch ('(?m)^\s*modId\s*=\s*["'']' + [regex]::Escape($ModId) + '["'']')) { throw "Wrong mod ID in $Path" }
            if ($metadata -notmatch ('\[' + [regex]::Escape($mc) + '\]')) { throw "Minecraft range is not exact in $Path" }
            if ($metadata -notmatch ('(?m)^\s*version\s*=\s*["'']' + [regex]::Escape($Version) + '["'']')) {
                $manifest = $zip.GetEntry('META-INF/MANIFEST.MF')
                if (-not $manifest -or -not $metadata.Contains('${file.jarVersion}')) { throw "Wrong mod version in $Path" }
                $reader = [IO.StreamReader]::new($manifest.Open())
                try { $manifestText = $reader.ReadToEnd() } finally { $reader.Dispose() }
                if ($manifestText -notmatch ('(?m)^Implementation-Version: ' + [regex]::Escape($Version) + '\s*$')) { throw "Wrong manifest version in $Path" }
            }
        }
        $max = if ($mc -eq '1.20.1') { 61 } elseif ($mc -eq '1.21.1') { 65 } else { 69 }
        foreach ($class in $zip.Entries | Where-Object { $_.FullName.StartsWith("$pkg/") -and $_.Name.EndsWith('.class') }) {
            $stream = $class.Open()
            try {
                $bytes = New-Object byte[] 8
                $offset = 0
                while ($offset -lt 8) {
                    $n = $stream.Read($bytes,$offset,8-$offset)
                    if ($n -eq 0) { throw "Invalid class: $($class.FullName)" }
                    $offset += $n
                }
                $major = 256 * [int]$bytes[6] + [int]$bytes[7]
                if ($major -gt $max) { throw "Java class version $major exceeds $max in $($class.FullName)" }
            } finally { $stream.Dispose() }
        }
    } finally { $zip.Dispose() }
    Write-Host "[PASS] $($target.Loader) $($target.Mc)" -ForegroundColor Green
}