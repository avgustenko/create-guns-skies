# CLAUDE.md

**Первым делом прочитай `AGENTS.md` в корне репозитория и следуй ему.** Там полные правила проекта Create • Guns • Skies.

Коротко, если совсем нет времени:

- Это публичный модпак для Minecraft **1.20.1 + Forge 47.4.20** (TLauncher 2.9391): 38 модов + шейдер Complementary Reimagined **r5.5.1**. Jar-моды в репозитории не хранятся — их качает установщик с Modrinth.
- Источник истины — `manifest/pack.json`. После изменений: `python tools/build_release.py`, затем `python tools/build_release.py --check`. `modlist.md` и `dist/*` руками не редактировать.
- Не добавлять: OptiFine, Radium, ModernFix, Create Confectionery, CBC Advanced Technologies; не менять шейдер на r5.10.x; не обновлять Minecraft/Forge без пересборки всего.
- `scripts/*.ps1` — только UTF-8 **с BOM** (Windows PowerShell 5.1). `.bat` и `server/server.properties` — ASCII.
- Репозиторий **публичный** (`avgustenko/create-guns-skies`), ветка `main`, без force-push. Новые версии — новый релиз `vX.Y.Z` с тремя ассетами.
- Не выдумывать результаты тестов; чек-лист проверки — в `AGENTS.md`, раздел 9. Известные особенности (e4mc и Open to LAN проверены 27.12.2026: порт 7777, домен `*.e4mc.link`; UV-отладка части 3D-текстур TaCZ на тестовом AMD iGPU) описаны в `AGENTS.md`, раздел 8. Не закрывай игру, если в ней играет владелец.
