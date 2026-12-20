function Invoke-GitChecked {
    & git @args
    if ($LASTEXITCODE -ne 0) { throw "Git failed: $($args -join ' ')" }
}
function Copy-TrackedProject([string]$Source,[string]$Destination) {
    if (Test-Path -LiteralPath $Destination) { throw "Destination already exists: $Destination" }
    if ($Destination.StartsWith($Source.TrimEnd('\')+'\',[StringComparison]::OrdinalIgnoreCase)) { throw "Destination must be outside the source repository." }
    $dirty = @(Invoke-GitChecked -C $Source status --porcelain)
    if ($dirty.Count -ne 0) { throw "Commit changes in $Source first." }
    $tracked=@(Invoke-GitChecked -C $Source ls-tree -r --name-only HEAD)
    $unsafe=@($tracked | Where-Object { $_ -match '(^|/)(\.gradle|\.idea|build|dist|run|run-data|out|logs)(/|$)' -or $_ -match '(^|/)(\.env|local\.properties)$' -or $_ -match '\.(log|hprof|jfr)$' })
    if ($unsafe.Count) { throw "Unexpected tracked local files: $($unsafe -join ', ')" }
    $archive = Join-Path ([IO.Path]::GetTempPath()) ("kaviq-"+[guid]::NewGuid()+".zip")
    try {
        Invoke-GitChecked -C $Source archive --format=zip "-o" $archive HEAD
        Expand-Archive -LiteralPath $archive -DestinationPath $Destination
    } finally {
        if (Test-Path -LiteralPath $archive) { Remove-Item -LiteralPath $archive }
    }
}
function Write-ProjectText([string]$Path,[string]$Content) {
    [IO.File]::WriteAllText($Path,$Content,([Text.UTF8Encoding]::new($false)))
}
function Set-ProjectIdentity([string]$Root,[string]$Id,[string]$Class,[string]$Name) {
    $path = Join-Path $Root 'gradle.properties'
    $content = [IO.File]::ReadAllText($path)
    foreach ($pair in @(@('mod_id',$Id),@('mod_class',$Class),@('mod_name',$Name))) {
        $key=$pair[0]
        $value=$pair[1]
        if ($content -match "(?m)^$key=") {
            $content=[regex]::Replace($content,"(?m)^$key=[^\r\n]*", "$key=$value")
        } else { $content=$content.TrimEnd()+"`r`n$key=$value`r`n" }
    }
    Write-ProjectText $path $content
}
function Rename-ProjectIdentity {
    param([string]$Root,[string]$OldId,[string]$OldClass,[string]$OldName,[string]$NewId,[string]$NewClass,[string]$NewName,[string]$OldRepository,[string]$NewRepository)
    $pairs = @(
        @(($OldRepository + ".git"), $(if ($NewRepository) { $NewRepository + ".git" } else { "" })),
        @($OldRepository,$NewRepository),
        @($OldName.ToUpperInvariant(),$NewName.ToUpperInvariant()),
        @($OldName.Replace(' ','-'),$NewName.Replace(' ','-')),
        @($OldName,$NewName),
        @($OldClass,$NewClass),
        @($OldId.ToUpperInvariant(),$NewId.ToUpperInvariant()),
        @($OldId,$NewId)
    )
    $extensions=@('.java','.gradle','.kts','.properties','.json','.toml','.mcmeta','.ps1','.md','.yml','.yaml','.xml','.txt','.cfg','.accesswidener','.lang')
    foreach ($file in Get-ChildItem -LiteralPath $Root -Recurse -File -Force) {
        if ($file.Name -match '^(LICENSE|COPYING|CREDITS|NOTICE|TEMPLATE_LICENSE)(\.|$)') { continue }
        if ($extensions -notcontains $file.Extension) { continue }
        # Avoid touching binary files and third-party license notices.
        $old=[IO.File]::ReadAllText($file.FullName)
        $new=$old
        foreach ($pair in $pairs) {
            if ($pair[0]) { $new=$new.Replace($pair[0],$pair[1]) }
        }
        if ($new -cne $old) { Write-ProjectText $file.FullName $new }
    }
    $items=@(Get-ChildItem -LiteralPath $Root -Recurse -Force | Sort-Object { $_.FullName.Length } -Descending)
    foreach ($item in $items) {
        $name=$item.Name.Replace($OldClass,$NewClass).Replace($OldId,$NewId).Replace($OldName,$NewName)
        if ($name -cne $item.Name) { Rename-Item -LiteralPath $item.FullName -NewName $name }
    }
    Set-ProjectIdentity $Root $NewId $NewClass $NewName
}