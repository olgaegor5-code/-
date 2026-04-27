param(
    [switch]$Persist = $false
)

$ErrorActionPreference = "Stop"

$studioPath = "C:\Program Files\Android\Android Studio"
$jbrBin = Join-Path $studioPath "jbr\bin"
$sdkRoot = Join-Path $env:LOCALAPPDATA "Android\Sdk"
$platformTools = Join-Path $sdkRoot "platform-tools"

if (-not (Test-Path $studioPath)) {
    Write-Host "Android Studio не найдена: $studioPath" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $jbrBin)) {
    Write-Host "JBR не найден: $jbrBin" -ForegroundColor Red
    exit 1
}

if (-not (Test-Path $sdkRoot)) {
    New-Item -ItemType Directory -Path $sdkRoot -Force | Out-Null
}

$javaHome = Join-Path $studioPath "jbr"
$pathsToAdd = @($jbrBin, $platformTools)

function Add-ToPath([string]$scope, [string[]]$entries) {
    $current = [Environment]::GetEnvironmentVariable("Path", $scope)
    if ([string]::IsNullOrWhiteSpace($current)) {
        $current = ""
    }
    $parts = $current.Split(";", [System.StringSplitOptions]::RemoveEmptyEntries)
    $set = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($p in $parts) { [void]$set.Add($p) }

    foreach ($entry in $entries) {
        if (Test-Path $entry) {
            [void]$set.Add($entry)
        }
    }

    $newPath = ($set.ToArray() -join ";")
    [Environment]::SetEnvironmentVariable("Path", $newPath, $scope)
}

if ($Persist) {
    [Environment]::SetEnvironmentVariable("JAVA_HOME", $javaHome, "User")
    [Environment]::SetEnvironmentVariable("ANDROID_HOME", $sdkRoot, "User")
    [Environment]::SetEnvironmentVariable("ANDROID_SDK_ROOT", $sdkRoot, "User")
    Add-ToPath -scope "User" -entries $pathsToAdd
    Write-Host "Постоянные переменные окружения сохранены в профиле пользователя."
} else {
    Write-Host "Применены только переменные текущей сессии PowerShell."
    Write-Host "Для постоянной записи в профиль запусти: .\\setup-android-env.ps1 -Persist"
}

$env:JAVA_HOME = $javaHome
$env:ANDROID_HOME = $sdkRoot
$env:ANDROID_SDK_ROOT = $sdkRoot
foreach ($p in $pathsToAdd) {
    if ((Test-Path $p) -and ($env:Path -notlike "*$p*")) {
        $env:Path = "$p;$env:Path"
    }
}

Write-Host "Окружение настроено."
Write-Host "JAVA_HOME=$env:JAVA_HOME"
Write-Host "ANDROID_SDK_ROOT=$env:ANDROID_SDK_ROOT"
Write-Host ""
Write-Host "Проверка java:"
& (Join-Path $jbrBin "java.exe") -version
Write-Host ""
Write-Host "Проверка adb:"
if (Test-Path (Join-Path $platformTools "adb.exe")) {
    & (Join-Path $platformTools "adb.exe") --version
} else {
    Write-Host "adb пока не найден в $platformTools" -ForegroundColor Yellow
    Write-Host "Установи Platform Tools в Android Studio: SDK Manager > SDK Tools > Android SDK Platform-Tools"
}
