param(
    [string]$ServerDir = (Join-Path (Split-Path -Parent $PSScriptRoot) 'server'),
    [switch]$AcceptEula
)

. "$PSScriptRoot\common.ps1"

Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host "   Create • Guns • Skies — установка выделенного сервера" -ForegroundColor Cyan
Write-Host "   Minecraft 1.20.1 / Forge 47.4.20 / 29 серверных модов" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor DarkCyan

$manifest = Get-PackManifest
$cacheDir = Get-CacheDir
if (-not (Test-Path -LiteralPath $ServerDir)) { New-Item -ItemType Directory -Force -Path $ServerDir | Out-Null }
$ServerDir = (Resolve-Path -LiteralPath $ServerDir).Path
Write-Host "Папка сервера: $ServerDir"

function Get-JavaMajor([string]$Path) {
    try {
        $out = (& cmd.exe /c "`"$Path`" -version 2>&1" | Out-String)
        if ($out -match 'version "(\d+)(?:\.(\d+))?') {
            $maj = [int]$Matches[1]
            if ($maj -eq 1 -and $Matches[2]) { $maj = [int]$Matches[2] }
            return $maj
        }
    } catch {}
    return 0
}

function Find-Java17 {
    $candidates = New-Object System.Collections.Generic.List[string]
    if ($env:JAVA_HOME) { $candidates.Add((Join-Path $env:JAVA_HOME 'bin\java.exe')) }
    $cmd = Get-Command java.exe -ErrorAction SilentlyContinue
    if ($cmd) { $candidates.Add($cmd.Source) }
    $candidates.Add((Join-Path $env:APPDATA '.minecraft\runtime\java-runtime-gamma\windows\java-runtime-gamma\bin\java.exe'))
    $candidates.Add((Join-Path $env:APPDATA '.minecraft\runtime\java-runtime-delta\windows\java-runtime-delta\bin\java.exe'))
    $starter = Join-Path $env:APPDATA '.tlauncher\starter\jre_default'
    if (Test-Path -LiteralPath $starter) {
        Get-ChildItem -LiteralPath $starter -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $candidates.Add((Join-Path $_.FullName 'bin\java.exe'))
        }
    }
    foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)})) {
        if (-not $root) { continue }
        foreach ($vendor in @('Eclipse Adoptium', 'Java', 'Microsoft', 'Amazon Corretto', 'BellSoft', 'Zulu')) {
            $p = Join-Path $root $vendor
            if (Test-Path -LiteralPath $p) {
                Get-ChildItem -LiteralPath $p -Directory -ErrorAction SilentlyContinue | ForEach-Object {
                    $candidates.Add((Join-Path $_.FullName 'bin\java.exe'))
                }
            }
        }
    }
    foreach ($c in ($candidates | Select-Object -Unique)) {
        if ($c -and (Test-Path -LiteralPath $c)) {
            $maj = Get-JavaMajor $c
            if ($maj -ge 17) { return [pscustomobject]@{ Path = $c; Major = $maj } }
        }
    }
    return $null
}

# --- Java ---
Write-Step "Поиск Java 17+"
$java = Find-Java17
if (-not $java) {
    Write-Host "Java 17 или новее не найдена." -ForegroundColor Red
    Write-Host "Вариант 1: установите Eclipse Temurin 17 с https://adoptium.net/temurin/releases/?version=17" -ForegroundColor Yellow
    Write-Host "Вариант 2: запустите TLauncher с Forge 1.20.1 хотя бы один раз — TLauncher скачает свой Java 17." -ForegroundColor Yellow
    exit 1
}
Write-Host "  Используется Java $($java.Major): $($java.Path)" -ForegroundColor Green

# --- EULA ---
$eulaPath = Join-Path $ServerDir 'eula.txt'
$accepted = $false
if (Test-Path -LiteralPath $eulaPath) {
    $accepted = ((Get-Content -LiteralPath $eulaPath -Raw) -match '(?im)^\s*eula\s*=\s*true\s*$')
}
if (-not $accepted) {
    if (-not $AcceptEula) {
        Write-Host ""
        Write-Host "Для запуска сервера нужно принять Minecraft EULA: https://aka.ms/MinecraftEULA" -ForegroundColor Yellow
        $ans = Read-Host "Принимаете EULA? Введите y и нажмите Enter"
        if ($ans -notmatch '^(y|yes|д|да)$') {
            Write-Host "EULA не принята — установка остановлена." -ForegroundColor Yellow
            exit 1
        }
    }
    [IO.File]::WriteAllText($eulaPath, "eula=true`r`n", (New-Object System.Text.UTF8Encoding($false)))
}

# --- Forge ---
Write-Step "Установка Forge 47.4.20 (если ещё не установлен)"
$forgeVer = "$($manifest.minecraft)-$($manifest.forge)"
$winArgs = Join-Path $ServerDir "libraries\net\minecraftforge\forge\$forgeVer\win_args.txt"
if (-not (Test-Path -LiteralPath $winArgs)) {
    $installer = Join-Path $ServerDir "forge-$forgeVer-installer.jar"
    if (-not (Test-Path -LiteralPath $installer)) {
        Write-Host "  Скачивание forge-$forgeVer-installer.jar ..."
        [CgsDownloader]::Download("https://maven.minecraftforge.net/net/minecraftforge/forge/$forgeVer/forge-$forgeVer-installer.jar", $installer, 8835110, "237c5a17d941bfe793ff5780a4f330914d2c9f57")
    }
    Write-Host "  Запуск установщика Forge (это может занять 1–3 минуты) ..."
    $log = Join-Path $ServerDir 'forge-install.log'
    Push-Location -LiteralPath $ServerDir
    try {
        & $java.Path -jar $installer --installServer *> $log
        $code = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($code -ne 0 -or -not (Test-Path -LiteralPath $winArgs)) {
        Write-Host "Установщик Forge завершился с ошибкой (код $code). Последние строки лога:" -ForegroundColor Red
        Get-Content -LiteralPath $log -Tail 30 -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "  $_" }
        exit 1
    }
    Write-Host "  Forge установлен." -ForegroundColor Green
} else {
    Write-Host "  Forge уже установлен — пропускаем." -ForegroundColor Green
}

# --- Серверные моды ---
$serverMods = @($manifest.mods | Where-Object { $_.env.server -ne 'unsupported' })
$modsDir = Join-Path $ServerDir 'mods'
if (-not (Test-Path -LiteralPath $modsDir)) { New-Item -ItemType Directory -Force -Path $modsDir | Out-Null }
Write-Step "Скачивание серверных модов ($($serverMods.Count) шт.)"
$i = 0
foreach ($m in $serverMods) {
    $i++
    Write-Host ("[{0,2}/{1}] {2} {3} ... " -f $i, $serverMods.Count, $m.title, $m.version) -NoNewline
    $cached = Get-CachedFile -Item $m -CacheDir $cacheDir
    Copy-Item -LiteralPath $cached -Destination (Join-Path $modsDir $m.filename) -Force
    Write-Host "OK" -ForegroundColor Green
}

# --- Конфиги и server.properties ---
Write-Step "Конфиги и server.properties"
Copy-PackConfigs -GameDir $ServerDir
$propsDst = Join-Path $ServerDir 'server.properties'
$propsSrc = Join-Path $script:RepoRoot 'server\server.properties'
if (-not (Test-Path -LiteralPath $propsDst)) {
    Copy-Item -LiteralPath $propsSrc -Destination $propsDst -Force
    Write-Host "  Создан server.properties (online-mode=false, порт 25565, view-distance 8)." -ForegroundColor Green
} else {
    Write-Host "  server.properties уже существует — оставляем ваши настройки." -ForegroundColor Yellow
}

# --- Память JVM ---
$jvmArgs = Join-Path $ServerDir 'user_jvm_args.txt'
if (-not (Test-Path -LiteralPath $jvmArgs)) {
    Set-Content -LiteralPath $jvmArgs -Value '# Память сервера. Для 16 ГБ RAM на хосте можно 6G; для 8 ГБ — 3G-4G.' -Encoding UTF8
    Add-Content -LiteralPath $jvmArgs -Value '-Xmx6G' -Encoding UTF8
} else {
    $jvmText = Get-Content -LiteralPath $jvmArgs -Raw
    if ($jvmText -notmatch '(?m)^\s*-Xmx') {
        Add-Content -LiteralPath $jvmArgs -Value "`r`n-Xmx6G" -Encoding UTF8
    }
}

# --- start-server.bat ---
$startBat = Join-Path $ServerDir 'start-server.bat'
$bat = @"
@echo off
chcp 65001 >nul
cd /d "%~dp0"
title Create Guns Skies - server
"$($java.Path)" @user_jvm_args.txt @libraries/net/minecraftforge/forge/$forgeVer/win_args.txt nogui
echo.
echo Server stopped.
pause
"@
[IO.File]::WriteAllText($startBat, $bat, (New-Object System.Text.UTF8Encoding($false)))

# --- Итог ---
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host " СЕРВЕР ГОТОВ!" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host " Запуск: $startBat (или двойной клик по start-server.bat)"
Write-Host " Первый запуск занимает 1–2 минуты — дождитесь строки «Done»."
Write-Host ""
Write-Host " Как подключиться друзьям:" -ForegroundColor Cyan
Write-Host "  • Локальная сеть / Radmin VPN / ZeroTier: адрес <IP хоста>:25565"
Write-Host "  • Интернет: пробросьте TCP-порт 25565 на роутере на IP этого ПК"
Write-Host "    (или используйте playit.gg / Radmin VPN — без настройки роутера)."
Write-Host "  • Друзьям нужен тот же модпак (install.bat)."
Write-Host ""
Write-Host " Важно: online-mode=false — сервер принимает лицензионные и TLauncher-аккаунты." -ForegroundColor Yellow
Write-Host " Не публикуйте IP/порт широко без white-list. Включить white-list:" -ForegroundColor Yellow
Write-Host "   в server.properties: white-list=true; затем в консоли сервера: whitelist add <ник>" -ForegroundColor Yellow
