# Sound_And_Emoji_IOS — Local Zip Packaging Script
param(
    [string]$OutputFile = "Sound_And_Emoji_IOS-WebUI-Local.zip"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem

$rootPath = Resolve-Path .
$zipPath = Join-Path $rootPath $OutputFile

if (Test-Path $zipPath) {
    Remove-Item $zipPath -Force
}

Write-Host "Criando pacote ZIP local: $OutputFile..." -ForegroundColor Cyan

$zip = [System.IO.Compression.ZipFile]::Open($zipPath, [System.IO.Compression.ZipArchiveMode]::Create)

# Arquivos e diretórios raiz a incluir
$includeRoots = @(
    "action.sh",
    "boot-completed.sh",
    "customize.sh",
    "dump_logs.sh",
    "module.prop",
    "post-fs-data.sh",
    "post-mount.sh",
    "README.md",
    "sepolicy.rule",
    "service.sh",
    "system.prop",
    "uninstall.sh",
    "LICENSE",
    "apply_config.sh",
    "config_manager.sh",
    "device_detect.sh",
    "log_utils.sh",
    "config.json",
    "config.prop",
    "META-INF",
    "common",
    "audio_source",
    "system",
    "webroot"
)

# Excluir cópias idênticas de fontes que o customize.sh gera/linka na instalação
# (economiza ~150 MB descompactados sem afetar WebUI nem runtime)
$excludeEntries = @(
    "system/fonts/NotoColorEmojiFlags.ttf",
    "system/fonts/NotoColorEmojiLegacy.ttf"
)

$fileCount = 0

foreach ($item in $includeRoots) {
    $fullPath = Join-Path $rootPath $item
    if (-not (Test-Path $fullPath)) { continue }

    if ((Get-Item $fullPath) -is [System.IO.DirectoryInfo]) {
        $files = Get-ChildItem -Path $fullPath -Recurse -File
        foreach ($f in $files) {
            $relPath = $f.FullName.Substring($rootPath.Path.Length + 1)
            # Garantir barras normais (/) para compatibilidade com Android/Linux
            $entryName = $relPath.Replace("\", "/")
            if ($excludeEntries -contains $entryName) { continue }
            
            [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $entryName, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
            $fileCount++
        }
    } else {
        $entryName = $item.Replace("\", "/")
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $fullPath, $entryName, [System.IO.Compression.CompressionLevel]::Optimal) | Out-Null
        $fileCount++
    }
}

$zip.Dispose()

$zipSizeMb = [math]::Round((Get-Item $zipPath).Length / 1MB, 2)
Write-Host "Sucesso! $fileCount arquivos empacotados em '$OutputFile' ($zipSizeMb MB)." -ForegroundColor Green
