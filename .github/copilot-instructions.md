# GitHub Copilot instructions

Перед предложениями и правками прочитай `AGENTS.md` в корне репозитория — там полные правила проекта Create • Guns • Skies.

Главное:

- Minecraft **1.20.1** + Forge **47.4.20**, TLauncher 2.9391, **38 модов** (29 серверных + 9 клиентских) + Complementary Reimagined **r5.5.1**.
- `manifest/pack.json` — источник истины; `modlist.md` и `dist/*` генерируются `python tools/build_release.py`. Проверка: `python tools/build_release.py --check`.
- Jar-моды, TLauncher.exe, токены, логи и миры в репозиторий не коммитить: моды качаются установщиком с Modrinth с проверкой SHA1.
- Запрещено добавлять OptiFine, Radium, ModernFix, Create Confectionery, Create Big Cannons Advanced Technologies; нельзя менять шейдер на r5.10.x и обновлять Minecraft/Forge без полной пересборки и тестов.
- `scripts/*.ps1` должны сохранять **UTF-8 BOM** (PowerShell 5.1); `.bat` и `server/server.properties` — ASCII.
- Репозиторий публичный (`avgustenko/create-guns-skies`), ветка `main`, без force-push. Новые версии — новый релиз `vX.Y.Z` с ассетами `CreateGunsSkies-<ver>-client.zip`, `...-server.zip`, `CreateGunsSkies-<ver>.mrpack`.
- LAN и e4mc проверены 27.12.2026: Open to LAN открыл порт 7777, e4mc выдал домен `unturned-dipped.eu.e4mc.link`; сеть Windows Private, входящие правила firewall для Java 17 (TCP/UDP) есть. Подключение второго ПК физически не проверялось. 3D-текстуры TaCZ на тестовом AMD iGPU имеют UV-отладку — см. раздел «Известные особенности» в `AGENTS.md`.
