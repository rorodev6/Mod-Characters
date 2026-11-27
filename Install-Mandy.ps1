param(
    [string]$Game = '',
    [ValidateSet('normal', 'bikini', 'restore', '')][string]$Mode = '',
    [switch]$CheckOnly
)
$ErrorActionPreference = 'Stop'
$manifest = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'manifest.json') -Raw | ConvertFrom-Json

function Get-Hash([string]$Path) {
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}
function Resolve-Child([string]$Root, [string]$Relative) {
    $base = [IO.Path]::GetFullPath($Root).TrimEnd('\') + '\'
    $path = [IO.Path]::GetFullPath((Join-Path $base $Relative))
    if (-not $path.StartsWith($base, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'A file path escapes its expected folder.'
    }
    return $path
}
function Copy-Range($InputStream, $OutputStream, [long]$Length, [byte[]]$Buffer) {
    while ($Length -gt 0) {
        $count = $InputStream.Read($Buffer, 0, [int][Math]::Min([long]$Buffer.Length, $Length))
        if ($count -le 0) { throw 'Unexpected end of file while applying a patch.' }
        $OutputStream.Write($Buffer, 0, $count)
        $Length -= $count
    }
}
function Build-PatchedFile([string]$Source, [string]$Destination, [string]$Payload, $Recipe) {
    $inputFile = [IO.File]::OpenRead($Source)
    $patchFile = $null
    $outputFile = $null
    try {
        $patchFile = [IO.File]::OpenRead($Payload)
        $outputFile = [IO.File]::Open($Destination, [IO.FileMode]::CreateNew, [IO.FileAccess]::Write)
        $buffer = New-Object byte[] (8MB)
        foreach ($hunk in $Recipe.hunks) {
            $offset = [long]$hunk.offset
            $remove = [long]$hunk.remove
            $length = [long]$hunk.length
            $dataOffset = [long]$hunk.dataOffset
            if ($offset -lt $inputFile.Position -or $remove -lt 0 -or $length -lt 0 -or
                $offset + $remove -gt $inputFile.Length -or $dataOffset -lt 0 -or
                $dataOffset + $length -gt $patchFile.Length) { throw 'Invalid patch boundaries.' }
            Copy-Range $inputFile $outputFile ($offset - $inputFile.Position) $buffer
            $patchFile.Position = $dataOffset
            Copy-Range $patchFile $outputFile $length $buffer
            $inputFile.Position = $offset + $remove
        }
        Copy-Range $inputFile $outputFile ($inputFile.Length - $inputFile.Position) $buffer
        $outputFile.Flush($true)
    } finally {
        if ($outputFile) { $outputFile.Dispose() }
        if ($patchFile) { $patchFile.Dispose() }
        $inputFile.Dispose()
    }
}
try {
    Write-Host ''
    Write-Host 'MANDY MOD INSTALLER'
    Write-Host 'Close the game before installing.'
    if (-not $Game) {
        $Game = (Read-Host 'Game dump folder (the folder containing packs.rpf)').Trim().Trim('"')
    }
    if (-not (Test-Path -LiteralPath $Game -PathType Container)) { throw 'The game folder does not exist.' }
    $gameRoot = (Resolve-Path -LiteralPath $Game).Path
    if (-not $Mode) {
        Write-Host '1 - Mandy Normal (top, denim shorts and sandals)'
        Write-Host '2 - Mandy Bikini'
        Write-Host '3 - Restore original game files'
        Write-Host '0 - Exit'
        switch (Read-Host 'Your choice') {
            '1' { $Mode = 'normal' }
            '2' { $Mode = 'bikini' }
            '3' { $Mode = 'restore' }
            '0' { exit 0 }
            default { throw 'Invalid menu choice.' }
        }
    }
    $backupRoot = Resolve-Child $gameRoot '.MandyBackup'
    $plans = @()
    foreach ($file in $manifest.files) {
        if ($file.path -notin @('packs.rpf', 'data/ttdb/peds/ttdb_peds_2_3.ttpf')) {
            throw 'Unexpected archive in the patch manifest.'
        }
        $current = Resolve-Child $gameRoot $file.path
        $backup = Resolve-Child $backupRoot $file.path
        if (-not (Test-Path -LiteralPath $current -PathType Leaf)) { throw "Missing game file: $($file.path)" }
        Write-Host "Checking $($file.path)..."
        $currentHash = Get-Hash $current
        $allowedHashes = @($file.sha256, $file.variants.normal.sha256, $file.variants.bikini.sha256)
        if ($currentHash -notin $allowedHashes) {
            throw "Unsupported or modified archive: $($file.path). This package supports one exact dump version."
        }
        if (Test-Path -LiteralPath $backup) {
            if ((Get-Hash $backup) -ne $file.sha256) { throw "Backup integrity check failed: $($file.path)" }
        } elseif ($Mode -eq 'restore' -or $currentHash -ne $file.sha256) {
            throw "A verified original backup is required for $($file.path)."
        }
        $recipe = $null
        $payload = $null
        if ($Mode -ne 'restore') {
            $recipe = $file.variants.$Mode
            $payload = Resolve-Child $PSScriptRoot $recipe.payload
            if ((Get-Hash $payload) -ne $recipe.payloadSha256) { throw 'A patch payload is missing or damaged.' }
        }
        $plans += [pscustomobject]@{
            File = $file; Current = $current; Backup = $backup
            Recipe = $recipe; Payload = $payload
        }
    }
    if ($CheckOnly) { Write-Host 'Compatibility and payload checks passed.'; exit 0 }
    foreach ($plan in $plans) {
        if (-not (Test-Path -LiteralPath $plan.Backup)) {
            Write-Host "Backing up $($plan.File.path)..."
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $plan.Backup) | Out-Null
            Copy-Item -LiteralPath $plan.Current -Destination $plan.Backup
            if ((Get-Hash $plan.Backup) -ne $plan.File.sha256) { throw 'New backup integrity check failed.' }
        }
    }
    $stageRoot = Resolve-Child $gameRoot ('.MandyStage-' + [Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Path $stageRoot | Out-Null
    $committing = $false
    try {
        foreach ($plan in $plans) {
            $staged = Resolve-Child $stageRoot $plan.File.path
            New-Item -ItemType Directory -Force -Path (Split-Path -Parent $staged) | Out-Null
            if ($Mode -eq 'restore') {
                Copy-Item -LiteralPath $plan.Backup -Destination $staged
                $expected = $plan.File.sha256
            } else {
                Write-Host "Building $($plan.File.path) for Mandy $Mode..."
                Build-PatchedFile $plan.Backup $staged $plan.Payload $plan.Recipe
                $expected = $plan.Recipe.sha256
            }
            if ((Get-Hash $staged) -ne $expected) { throw "Generated archive integrity check failed: $($plan.File.path)" }
        }
        $committing = $true
        foreach ($plan in $plans) {
            Move-Item -LiteralPath (Resolve-Child $stageRoot $plan.File.path) -Destination $plan.Current -Force
        }
        if ($Mode -eq 'restore') { Write-Host 'Original game files restored successfully.' }
        else { Write-Host "Mandy $Mode installed successfully." }
        Write-Host "Original backups: $backupRoot"
    } catch {
        $failure = $_
        if ($committing) {
            Write-Host 'Installation failed. Restoring original files...'
            foreach ($plan in $plans) {
                $recovery = Resolve-Child $stageRoot ($plan.File.path + '.recovery')
                New-Item -ItemType Directory -Force -Path (Split-Path -Parent $recovery) | Out-Null
                Copy-Item -LiteralPath $plan.Backup -Destination $recovery
                if ((Get-Hash $recovery) -ne $plan.File.sha256) { throw 'Recovery verification failed. Keep the backup folder.' }
                Move-Item -LiteralPath $recovery -Destination $plan.Current -Force
            }
        }
        throw $failure
    }
    # Remove only empty staging directories after a successful installation.
    foreach ($relative in @('data/ttdb/peds', 'data/ttdb', 'data')) {
        $directory = Resolve-Child $stageRoot $relative
        if ((Test-Path -LiteralPath $directory) -and -not (Get-ChildItem -LiteralPath $directory -Force)) {
            Remove-Item -LiteralPath $directory
        }
    }
    if (-not (Get-ChildItem -LiteralPath $stageRoot -Force)) { Remove-Item -LiteralPath $stageRoot }
    exit 0
} catch {
    Write-Host ('ERROR: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host 'Installation did not finish. Keep .MandyBackup and any .MandyStage folder for recovery.'
    exit 1
}
