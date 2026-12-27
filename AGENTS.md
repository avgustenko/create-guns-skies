# AGENTS.md — правила для ИИ-агентов

**Читай этот файл целиком до любых изменений.** Он объясняет, что это за проект, что можно менять, а что запрещено, и как проверить результат.

- Если ты Claude Code — рядом есть `CLAUDE.md`, он ссылается сюда.
- Если ты GitHub Copilot — см. `.github/copilot-instructions.md`.
- Язык общения с владельцем и вся документация — **русский**.

---

## 1. Что это за проект

- **Публичный репозиторий:** https://github.com/avgustenko/create-guns-skies
- **Релиз:** https://github.com/avgustenko/create-guns-skies/releases/tag/v1.0.0
- **Сборка:** **Create • Guns • Skies 1.0.0**
  - Minecraft **1.20.1**, Forge **47.4.20**, TLauncher **2.9391**
  - **38 модов**: 29 серверных (`env.server = required`) + 9 клиентских (`env.server = unsupported`)
  - шейдерпак **Complementary Reimagined r5.5.1**
- **Аудитория:** владелец и его друзья на Windows + TLauncher. Друзья должны скачать релизный ZIP, запустить `install.bat` и играть.
- **Jar-моды в репозитории не хранятся** (лицензии авторов). `install-client.ps1` / `install-server.ps1` качают их с официального CDN Modrinth по URL из `manifest/pack.json` и сверяют SHA1. TLauncher.exe тоже не хранится.
- **Что внутри:** Create 6.0.8 + 10 аддонов; TaCZ 1.2.0-hotfix2; Immersive Aircraft + Civilian Aviation; Valkyrien Skies 2 + Clockwork + Eureka; QoL/оптимизация; Oculus + шейдеры; e4mc (проверен — выдаёт адрес).

---

## 2. Карта файлов

| Путь | Назначение | Можно ли править вручную |
|---|---|---|
| `manifest/pack.json` | **Источник истины**: версии, URL, SHA1/SHA512, размеры, лицензии, env, шейдер | Да, аккуратно |
| `tools/build_release.py` | Валидация манифеста, генерация `modlist.md`, сборка `dist/*` | Да |
| `modlist.md` | Таблица модов для людей | **Нет** — генерируется скриптом |
| `dist/CreateGunsSkies-1.0.0.mrpack` | Modrinth-пак для Prism/Modrinth App/ATLauncher | **Нет** — генерируется |
| `dist/CreateGunsSkies-1.0.0-client.zip` | Установщик для друзей (TLauncher) | **Нет** — генерируется |
| `dist/CreateGunsSkies-1.0.0-server.zip` | Установщик выделенного сервера | **Нет** — генерируется |
| `scripts/common.ps1` | Параллельный загрузчик на C#/PowerShell, проверка SHA1, копирование конфигов | Да, осторожно |
| `scripts/install-client.ps1` | Установка клиента в `%APPDATA%\.minecraft`, выбор Forge 1.20.1 в TLauncher | Да |
| `scripts/install-server.ps1` | Установка Forge-сервера, 29 модов, EULA, `start-server.bat` | Да |
| `install.bat`, `setup-server.bat` | Обёртки для двойного клика (ASCII, `chcp 65001`) | Да |
| `config/` | Проверенный снапшот конфигов (57 файлов) | Да, но только нужное |
| `server/server.properties` | Шаблон настроек сервера (ASCII) | Да |
| `README.md` | Главная инструкция для людей | Да; следи за актуальностью чисел |
| `LICENSE` | MIT только для скриптов и документации | Нет |
| `AGENTS.md`, `CLAUDE.md`, `.github/copilot-instructions.md` | Правила для ИИ | Да |

---

## 3. Золотые правила (не нарушать)

1. **Версия зафиксирована: Minecraft 1.20.1 + Forge 47.4.20.**
   - Не обновляй до 1.21.1 / 26.x / NeoForge: TLauncher предлагает Forge 1.21.1 (а Create 6 и TaCZ 1.21.1 — NeoForge), и весь набор проверенных аддонов/Clockwork/шейдеров собран под 1.20.1 Forge.
   - Не меняй версию Forge без проверки всех `mods.toml`.
2. **Источник истины — `manifest/pack.json`.**
   - После любых изменений модов запускай `python tools/build_release.py`.
   - `modlist.md` и `dist/*` руками не редактируй.
   - `manifest/pack.json` и `dist/*` должны соответствовать друг другу — проверяй `python tools/build_release.py --check`.
3. **Не добавляй в сборку:**
   - **OptiFine** — конфликтует с Embeddium/Oculus.
   - **Radium** — краш с Valkyrien Skies 2.4.11 (конфликт миксинов `PoiManager`).
   - **ModernFix** — конфликтует с TaCZ (вкладки/синхронизация) и требует установки на обе стороны; выгода не стоит риска.
   - **Create Confectionery** — 4 битых рецепта (`chocolate_bricks_wall` и др.).
   - **Create: Big Cannons Advanced Technologies** — ошибки данных с CBC 5.11.4.
   - **Complementary Reimagined r5.10.x** — несовместима с Oculus 1.8.0 (`Unknown variable: BIOME_ICE_CAVES`, `endFlashIntensity`). Стоит **только r5.5.1**.
4. **Клиентские моды (9 slug'ов)** — `jade`, `e4mc`, `embeddium`, `entityculling`, `jei`, `mezzconfig`, `oculus`, `iris-flw-compat`, `sound-physics-remastered` — имеют `env.server = "unsupported"`.
   - Нельзя класть их в серверный пак и нельзя убирать с клиента (без них клиент не совпадёт со сборкой).
   - Серверный пак = ровно 29 модов с `env.server = "required"`.
   - Служебный `tl_skin_cape_forge_1.20-1.38.jar` TLauncher добавляет сам; в манифест и серверный пак его включать **нельзя**.
5. **PowerShell-скрипты (`scripts/*.ps1`) должны быть в UTF-8 с BOM.**
   - Windows PowerShell 5.1 без BOM читает кириллицу как ANSI и ломает парсинг. После правок проверь BOM (например, Python: `open(p,'rb').read().startswith(b'\xef\xbb\xbf')`).
   - В C#-вставке `common.ps1` компилятор PS 5.1 — старый C# 5: **нельзя `await` внутри `catch`**, нужен `-ReferencedAssemblies 'System.Net.Http'`. Не ломай параллельный загрузчик.
   - `.bat` — только ASCII + `chcp 65001`. `server/server.properties` — ASCII.
6. **Не коммить:** jar-моды, `TLauncher.exe`, токены/пароли, миры, логи, кэш, `__pycache__`, содержимое `server/libraries/`, `server/mods/` и т.п. (см. `.gitignore`). В репозитории должны быть только скрипты, манифест, конфиги, документация и `dist/*`.
7. **Git:**
   - Ветка `main`, remote `origin` = `https://github.com/avgustenko/create-guns-skies.git`.
   - Репозиторий **публичный**; не делай его приватным.
   - Не делай `force-push` в `main` и не переписывай историю.
   - Новые изменения — отдельный коммит + `git push`.
   - Новые версии — новый тег/релиз `vX.Y.Z`; не перезаписывай ассеты уже выпущенного релиза без крайней необходимости.
8. **Не выдумывай результаты тестов.** Если что-то не запускал — так и напиши. Перед словом «готово» выполни проверки из раздела 7.

---

## 4. Как обновить или добавить мод

1. Найди на Modrinth версию **строго для Forge 1.20.1**:
   `GET https://api.modrinth.com/v2/project/<slug>/version?loaders=["forge"]&game_versions=["1.20.1"]`
   Возьми `id`, `version_number`, `date_published`, primary-файл: `filename`, `url`, `size`, `hashes.sha1`, `hashes.sha512`.
2. Проверь обязательные зависимости: скачай jar во временную папку, посмотри `META-INF/mods.toml` (`[[dependencies.*]]`, `mandatory = true`) и `META-INF/jarjar` / `META-INF/jars` (встроенные библиотеки). Новые обязательные зависимости добавь в манифест.
3. Отредактируй `manifest/pack.json`:
   - `slug`, `title`, `version`, `date`, `filename`, `url`, `size`, `sha1`, `sha512`, `license`, `page`, `source`, `env`.
   - `env`: `{"client":"required","server":"required"}` для обычных модов; `{"client":"required","server":"unsupported"}` для чисто клиентских.
   - Для обновления существующего мода заменяй запись по `slug`, не плоди дубли.
4. Запусти `python tools/build_release.py` — пересоберутся `modlist.md` и `dist/*`.
5. Обнови вручную всё, что содержит числа/состав:
   - `README.md`: «38 модов», «29 серверных», «9 клиентских», таблицы, раздел «Что проверено», при необходимости — «Известные особенности».
   - `scripts/install-client.ps1`: строки «38 модов + шейдеры» и «38 модов + шейдерпак».
   - `scripts/install-server.ps1`: строки «29 серверных модов» и заголовок.
   - Release notes (см. раздел 5).
   - Если изменилось число модов, `tools/build_release.py` выведет `WARNING` — это сигнал, что README/скрипты надо поправить.
6. Проверь сборку (раздел 7), закоммить, запушь, создай новый релиз.

> Новые моды без необходимости не добавляй: 38 модов подобраны так, чтобы не конфликтовать (см. раздел 3). Лучше обновить версию существующего мода, чем добавлять новый.

---

## 5. Как пересобрать и выпустить релиз

```bash
python tools/build_release.py          # проверить манифест, перегенерировать modlist.md и dist/*
python tools/build_release.py --check  # проверить согласованность без записи
```

Скрипт печатает SHA256 трёх ассетов. Дальше:

```bash
git add -A
git commit -m "Release vX.Y.Z: ..."
git push
gh release create vX.Y.Z \
  dist/CreateGunsSkies-X.Y.Z-client.zip \
  dist/CreateGunsSkies-X.Y.Z-server.zip \
  dist/CreateGunsSkies-X.Y.Z.mrpack \
  --title "Create • Guns • Skies X.Y.Z" \
  --notes-file release_notes.md
```

- Имена ассетов: `CreateGunsSkies-<version>-client.zip`, `...-server.zip`, `CreateGunsSkies-<version>.mrpack`.
- В release notes скопируй SHA256 из вывода `build_release.py`.
- Для версии **1.0.0** релиз уже создан: https://github.com/avgustenko/create-guns-skies/releases/tag/v1.0.0. Актуальные SHA256 и размеры ассетов — в release notes и в выводе `tools/build_release.py`.
- Если менялись только документация/README внутри client/server ZIP, допустимо перезалить ассеты того же тега (`gh release upload v1.0.0 dist/... --clobber`) и обновить release notes с новыми SHA256. Состав модов в рамках уже выпущенного тега не меняй — для этого новый тег `vX.Y.Z`.

---

## 6. Конфиги: что можно в `config/`

`config/` — проверенный снапшот. В репозиторий **не входят** генерируемые/машинозависимые файлы:

- `fml.toml`, `forge-client.toml`
- `modernfix-*` (мода нет)
- `embeddium-fingerprint.json`, `embeddium-mixins.properties`
- `ferritecore-mixin.toml`

Требования:

- `config/oculus.properties` должен содержать `shaderPack=ComplementaryReimagined_r5.5.1.zip` и `enableShaders=true`.
- `config/tacz-client.toml` — без BOM, `EnableLazyClientAssetLoad = true` (не менять: тесты с `false` не помогли).
- Не добавляй в `config/` логи, миры, персональные пути, токены.
- Серверные конфиги лежат в том же `config/` и копируются на сервер; клиентские конфиги на сервере просто игнорируются.

---

## 7. Как тестировать (Windows, PowerShell)

Все команды — из корня репозитория. Тестовые папки — во временной директории, не в репозитории.

### 7.1. Манифест и дистрибутивы

```powershell
python tools/build_release.py --check
```

Ожидаемо: `Манифест OK: 38 модов (клиент 38 / сервер 29), клиентских 9, шейдер r5.5.1, версия 1.0.0.` и `Всё согласовано ... OK`.

### 7.2. Установщик клиента (чистая папка, без запуска TLauncher)

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File scripts\install-client.ps1 -GameDir "$env:TEMP\cgs-client-test" -NoLaunch
```

Ожидаемо: exit code 0, `mods` = 38 jar, `config` = 57 файлов, `shaderpacks\ComplementaryReimagined_r5.5.1.zip` = 456328 байт. Все скачанные файлы проверяются по SHA1.

> Скрипт меняет `login.version.game=Forge 1.20.1` в `%APPDATA%\.tlauncher\tlauncher-2.0.properties` — это нормально.

### 7.3. Установщик сервера (чистая папка)

```powershell
powershell.exe -NoLogo -NoProfile -ExecutionPolicy Bypass -File scripts\install-server.ps1 -ServerDir "$env:TEMP\cgs-server-test" -AcceptEula
```

Ожидаемо: exit code 0, `mods` = 29 jar, `server.properties` создан, `start-server.bat` создан, Forge 47.4.20 установлен.

Запуск сервера для проверки (Java 17 из TLauncher):

```powershell
$s = "$env:TEMP\cgs-server-test"
$java = "$env:APPDATA\.minecraft\runtime\java-runtime-gamma\windows\java-runtime-gamma\bin\java.exe"
$p = Start-Process -FilePath $java -ArgumentList '@user_jvm_args.txt','@libraries/net/minecraftforge/forge/1.20.1-47.4.20/win_args.txt','nogui' -WorkingDirectory $s -RedirectStandardOutput "$s\server.out.log" -RedirectStandardError "$s\server.err.log" -PassThru -WindowStyle Hidden
# ждать в логе "Done (" (обычно 30–90 с; первый запуск дольше)
Select-String -Path "$s\server.out.log" -Pattern 'Done \('
# после проверки остановить:
Stop-Process -Id $p.Id -Force
```

Допустимые сообщения в логе сервера (не считать регрессией):

- `valkyrienskies-common.mixins.json:feature.sculk.MixinVibrationSystemTicker: Interface mixin contains a non-public method`
- `Attempted to load class com/mojang/blaze3d/vertex/PoseStack$Pose for invalid dist DEDICATED_SERVER`
- предупреждения о моделях `vs_clockwork:models/...`

Ошибок `RecipeManager`, `TagLoader`, `loot_tables` быть не должно (раньше их давали Confectionery и CBC Advanced Technologies — они исключены).

### 7.4. Полный клиент через TLauncher (если есть доступ к машине)

1. Убедиться, что `%APPDATA%\.minecraft\mods` содержит 38 jar из манифеста + `tl_skin_cape_forge_1.20-1.38.jar` (39-й — служебный TLauncher).
2. Запустить `%APPDATA%\.minecraft\TLauncher.exe`, версия должна быть **Forge 1.20.1**, нажать «Войти в игру».
3. Ждать 45–70 с. В главном меню — **«52 модов загружено»** (38 + встроенные библиотеки + `tl_skin_cape` + Forge/Minecraft), в логе — `Using shaderpack: ComplementaryReimagined_r5.5.1.zip` и `Sound engine started`.
4. Проверить мир/сервер: в логе сервера `joined the game`, в игре работает чат и выдача предметов.
5. **LAN / e4mc (если проверяешь сеть):** в мире нажать `Esc → Открыть для сети → Открыть мир для сети`. В `latest.log` должны появиться `Started serving on <port>` и (через 3–10 с) `control channel open`, `Domain assigned: <...>.e4mc.link`, в чате — `Local game hosted on domain [...]`. Порт слушается на `0.0.0.0:<port>`; сеть Windows — `Private`; входящие правила для `java.exe`/`javaw.exe` (TCP/UDP, любой порт, Private) включены. Для проверки с этой же машины подключайся к `127.0.0.1:<port>` (поле адреса предварительно очистить). После проверки выйти из мира / `/e4mc stop`.
6. Закрыть Minecraft и тестовый сервер после проверки; тестовые миры удалить из `%APPDATA%\.minecraft\saves` (у пользователя не должно остаться чужих тестовых миров). **Никогда не закрывай мир/игру пользователя, если он сам в это время играет — проверяй по процессам и логам, не трогай его сессию.**

> Не запускай два TLauncher одновременно (две Java-окна с одной геометрией) — это приводит к путанице и гонкам за `fml.toml`. Перед запуском убей лишние процессы TLauncher.

---

## 8. Известные особенности и ожидаемые предупреждения (НЕ «чинить» вслепую)

- **TaCZ 3D-текстуры на тестовом ПК.** На машине владельца (AMD Radeon iGPU, Windows 11) часть 3D-модели оружия (приклад/рукоятка) рисуется цветной UV-отладкой. Воспроизводится даже на «чистом» Forge только с TaCZ (1.2.0-hotfix2 и 1.1.8-hotfix2), не зависит от Embeddium/Oculus/ModernFix/шейдеров/mipmap/ленивой загрузки. HUD, иконка, патроны, выдача и логика при этом работают. Вероятно, локальный драйвер/OpenGL. **Не удаляй TaCZ** из-за этого и не откатывай на 1.1.8 «для исправления» — не помогает. В README это описано честно.
- **e4mc (проверен 27.12.2026).** При реальном открытии мира для сети e4mc за ~3 секунды получил домен: `Started serving on 7777` → `control channel open` → `Domain assigned: unturned-dipped.eu.e4mc.link` → сообщение в чате `Local game hosted on domain [...]`. Ранее был единичный случай, когда e4mc завис на `using relay eu/de` без домена; если так повторится, подождать 20–30 с, выполнить `/e4mc restart` или использовать выделенный сервер. **Не утверждай, что проверено подключение второго игрока с другого ПК через e4mc** — наблюдались только выдача адреса, открытый порт и поднятый туннель. Адрес и порт одноразовые: меняются при каждом новом открытии мира.
- **Локальная сеть (Open to LAN).** На машине владельца сеть Windows — `Private`, IP `192.168.0.4/24`; в брандмауэре есть входящие allow-правила для `javaw.exe` и `java.exe` из `runtime\java-runtime-gamma` (TCP и UDP, LocalPort Any, профиль Private). При тесте мир открывался на порту `7777`. Если сеть станет `Public` или правила удалят — LAN может перестать работать; проверяй `Get-NetConnectionProfile` и `Get-NetFirewallRule`.
- **Шейдеры:** Oculus 1.8.0 + Complementary r5.5.1 работают (`Using shaderpack`). r5.10.x даёт `Unknown variable: BIOME_ICE_CAVES` / `endFlashIntensity` — не обновляй шейдер.
- **TLauncher:** при первом запуске показывает окно «Установи свой скин!» → OK; после установки Forge (~700 МБ) кнопка «Установить» становится «Войти в игру». Иногда первый запуск Forge падает с `FmlConfig ... NullPointerException` из-за `fml.toml` — помогает повторный запуск или удаление `config/fml.toml`.
- **Сеть/порт:** сервер слушает `25565`; при тесте с этой машины заходить на `127.0.0.1` (поле адреса в игре нужно предварительно очистить: Ctrl+A → Backspace, иначе текст дописывается к старому). Для друзей — IP хоста в Radmin VPN / внешний IP.
- **Сервер:** `online-mode=false` (TLauncher-аккаунты), `allow-flight=true` (самолёты/дирижабли), `view-distance=8`, `simulation-distance=6`, `max-tick-time=-1`. Не включай `online-mode=true` без предупреждения: друзья с TLauncher не смогут зайти.

---

## 9. Definition of Done (чек-лист перед ответом «готово»)

- [ ] `python tools/build_release.py --check` — без ошибок.
- [ ] Если менял моды/конфиги/скрипты — `python tools/build_release.py` выполнен, `dist/*` пересобраны.
- [ ] Числа в `README.md`, `install-client.ps1`, `install-server.ps1` и release notes совпадают с манифестом.
- [ ] `scripts/*.ps1` — UTF-8 с BOM; `.bat` и `server.properties` — ASCII.
- [ ] Установщик клиента проверен в чистой папке (38 jar / 57 config / шейдер).
- [ ] Установщик сервера проверен в чистой папке; сервер стартует до `Done` (если менялись серверные моды/Forge).
- [ ] Если менялись сетевые инструкции/моды: проверено, что Open to LAN открывает порт (`Started serving on`), e4mc выдаёт домен (`Domain assigned`), сеть Windows `Private`, правила брандмауэра для Java (TCP/UDP, Private) на месте. Не закрывай и не перезапускай игру, если в ней играет владелец.
- [ ] В `git status` нет jar-файлов, токенов, логов, `__pycache__`, тестовых папок.
- [ ] Коммит и `git push` сделаны; репозиторий остаётся **публичным**.
- [ ] Если менялись ассеты — создан новый релиз `vX.Y.Z` с тремя ассетами и SHA256 в notes (или обновлён текущий, если владелец явно просит).

---

## 10. Полезные ссылки

- Modrinth API: `https://api.modrinth.com/v2/project/<slug>/version?loaders=["forge"]&game_versions=["1.20.1"]`
- Документация формата `.mrpack`: https://support.modrinth.com/en/articles/8802351-modrinth-modpack-format-mrpack
- Oculus 1.8.0 (Forge 1.20.1), Embeddium 0.3.31 — не обновлять поодиночке без проверки.
- TLauncher: https://tlauncher.org/ (не является официальным лаунчером Mojang; в репозиторий не входит).
