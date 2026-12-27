param(
    [string]$GameDir = (Join-Path $env:APPDATA '.minecraft'),
    [switch]$NoLaunch
)

. "$PSScriptRoot\common.ps1"

Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host "   Create • Guns • Skies — установка клиента для TLauncher" -ForegroundColor Cyan
Write-Host "   Minecraft 1.20.1 / Forge 47.4.20 / 38 модов + шейдеры" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor DarkCyan

$manifest = Get-PackManifest
$cacheDir = Get-CacheDir

if (-not (Test-Path -LiteralPath $GameDir)) {
    New-Item -ItemType Directory -Force -Path $GameDir | Out-Null
}
$modsDir = Join-Path $GameDir 'mods'
$shaderDir = Join-Path $GameDir 'shaderpacks'
foreach ($d in @($modsDir, $shaderDir)) {
    if (-not (Test-Path -LiteralPath $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
}

$totalMB = [math]::Round((($manifest.mods | Measure-Object -Property size -Sum).Sum + $manifest.shader.size) / 1MB, 1)
Write-Host "Папка игры: $GameDir"
Write-Host "Нужно скачать/проверить: $($manifest.mods.Count) модов + шейдерпак (~$totalMB МБ)."
Write-Host "Файлы кэшируются в $cacheDir, проверка по SHA1."

# --- Моды ---
Write-Step "Скачивание модов"
$i = 0
foreach ($m in $manifest.mods) {
    $i++
    Write-Host ("[{0,2}/{1}] {2} {3} ... " -f $i, $manifest.mods.Count, $m.title, $m.version) -NoNewline
    $cached = Get-CachedFile -Item $m -CacheDir $cacheDir
    Copy-Item -LiteralPath $cached -Destination (Join-Path $modsDir $m.filename) -Force
    Write-Host "OK" -ForegroundColor Green
}

# --- Шейдерпак ---
Write-Step "Шейдерпак $($manifest.shader.title) $($manifest.shader.version)"
$shaderSrc = Get-CachedFile -Item $manifest.shader -CacheDir $cacheDir
Copy-Item -LiteralPath $shaderSrc -Destination (Join-Path $shaderDir $manifest.shader.filename) -Force
Write-Host "  $($manifest.shader.filename) — OK" -ForegroundColor Green

# --- Конфиги ---
Write-Step "Копирование конфигов (Create, TaCZ, Oculus, Embeddium, e4mc и др.)"
Copy-PackConfigs -GameDir $GameDir
Write-Host "  Конфиги скопированы в $GameDir\config" -ForegroundColor Green
Write-Host "  В config\oculus.properties уже включён шейдерпак; переключить — клавиша K в игре." -ForegroundColor DarkGray

# --- Проверка лишних модов ---
$allowed = @($manifest.mods | ForEach-Object { $_.filename })
$allowed += 'tl_skin_cape_forge_1.20-1.38.jar'   # служебный мод TLauncher (скины/плащи), его трогать не нужно
$extra = @(Get-ChildItem -LiteralPath $modsDir -Filter '*.jar' -File | Where-Object { $allowed -notcontains $_.Name })
if ($extra.Count -gt 0) {
    Write-Host ""
    Write-Host "Внимание: в mods есть посторонние jar-файлы. Они могут сломать сборку:" -ForegroundColor Yellow
    $extra | ForEach-Object { Write-Host "  - $($_.Name)" -ForegroundColor Yellow }
    Write-Host "  Скрипт их не удаляет. Лучше уберите лишние моды (особенно OptiFine) вручную." -ForegroundColor Yellow
}

# --- TLauncher: заранее выбрать Forge 1.20.1 ---
$tlProps = Join-Path $env:APPDATA '.tlauncher\tlauncher-2.0.properties'
if (Test-Path -LiteralPath $tlProps) {
    try {
        $text = [IO.File]::ReadAllText($tlProps)
        $newLine = 'login.version.game=Forge 1.20.1'
        if ($text -match '(?m)^login\.version\.game=.*$') {
            $text = [regex]::Replace($text, '(?m)^login\.version\.game=.*$', $newLine)
        } else {
            $text = $text.TrimEnd() + "`r`n" + $newLine + "`r`n"
        }
        [IO.File]::WriteAllText($tlProps, $text, (New-Object System.Text.UTF8Encoding($false)))
        Write-Host "  В настройках TLauncher выбрана версия «Forge 1.20.1»." -ForegroundColor Green
    } catch {
        Write-Host "  Не удалось автоматически выбрать Forge 1.20.1 в TLauncher — выберите вручную в списке версий." -ForegroundColor Yellow
    }
}

# --- Что делать дальше ---
Write-Host ""
Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host " ГОТОВО! Осталось три шага в TLauncher:" -ForegroundColor Green
Write-Host "============================================================" -ForegroundColor DarkCyan
Write-Host " 1. Откройте TLauncher (если он ещё не открыт)."
Write-Host " 2. В списке версий должна стоять «Forge 1.20.1»."
Write-Host "    Нажмите «Установить» ОДИН раз и дождитесь загрузки Forge (~700 МБ)."
Write-Host "    Затем нажмите «Войти в игру»."
Write-Host " 3. Если TLauncher покажет окно про скин — просто нажмите «OK»."
Write-Host ""
Write-Host " Память: шестерёнка в TLauncher -> Настройки -> выделите 6–8 ГБ RAM." -ForegroundColor Yellow
Write-Host " Если Windows спросит про доступ к сети для Java — нажмите «Разрешить»." -ForegroundColor Yellow
Write-Host " Подробности, управление и мультиплеер — в README.md." -ForegroundColor DarkGray

if (-not $NoLaunch) {
    $launcherExe = Join-Path $GameDir 'TLauncher.exe'
    if (Test-Path -LiteralPath $launcherExe) {
        Start-Process -FilePath $launcherExe -WorkingDirectory $GameDir
        Write-Host ""
        Write-Host "TLauncher запущен." -ForegroundColor Cyan
    } else {
        Write-Host ""
        Write-Host "TLauncher не найден в $GameDir." -ForegroundColor Yellow
        Write-Host "Установите его с официального сайта: https://tlauncher.org/ — затем запустите install.bat ещё раз." -ForegroundColor Yellow
        try { Start-Process 'https://tlauncher.org/' } catch {}
    }
}
