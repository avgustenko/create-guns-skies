#!/usr/bin/env python3
"""Сборка и проверка дистрибутивов Create • Guns • Skies.

Источник истины — manifest/pack.json. Скрипт:
  * проверяет манифест;
  * пересобирает modlist.md;
  * собирает dist/CreateGunsSkies-<version>.mrpack,
    dist/CreateGunsSkies-<version>-client.zip и
    dist/CreateGunsSkies-<version>-server.zip.

Использование:
  python tools/build_release.py          # проверить манифест и пересобрать всё
  python tools/build_release.py --check  # только проверить согласованность (ничего не пишет)

Требуется только Python 3.8+ (стандартная библиотека).
"""
from __future__ import annotations

import argparse
import hashlib
import json
import re
import sys
import zipfile
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DIST = ROOT / "dist"
CONFIG = ROOT / "config"
MANIFEST = ROOT / "manifest" / "pack.json"
MODLIST = ROOT / "modlist.md"
IGNORED_NAMES = {"Thumbs.db", "desktop.ini", ".DS_Store"}

CLIENT_FILES = [
    ("install.bat", "install.bat"),
    ("README.md", "README.md"),
    ("modlist.md", "modlist.md"),
    ("LICENSE", "LICENSE"),
    ("scripts/common.ps1", "scripts/common.ps1"),
    ("scripts/install-client.ps1", "scripts/install-client.ps1"),
    ("manifest/pack.json", "manifest/pack.json"),
]
SERVER_FILES = [
    ("setup-server.bat", "setup-server.bat"),
    ("README.md", "README.md"),
    ("modlist.md", "modlist.md"),
    ("LICENSE", "LICENSE"),
    ("scripts/common.ps1", "scripts/common.ps1"),
    ("scripts/install-server.ps1", "scripts/install-server.ps1"),
    ("manifest/pack.json", "manifest/pack.json"),
    ("server/server.properties", "server/server.properties"),
]


class PackError(Exception):
    pass


def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    with path.open("rb") as f:
        for chunk in iter(lambda: f.read(1 << 20), b""):
            h.update(chunk)
    return h.hexdigest().lower()


def load_pack() -> dict:
    try:
        return json.loads(MANIFEST.read_text(encoding="utf-8"))
    except Exception as exc:  # noqa: BLE001
        raise PackError(f"Не читается {MANIFEST}: {exc}") from exc


def validate_pack(pack: dict) -> None:
    for key in ("name", "id", "version", "summary", "minecraft", "forge", "shader", "mods"):
        if key not in pack:
            raise PackError(f"В pack.json нет обязательного поля {key!r}")
    if pack["minecraft"] != "1.20.1" or pack["forge"] != "47.4.20":
        print("WARNING: версия Minecraft/Forge отличается от проверенной (1.20.1 / 47.4.20). "
              "Перепроверьте совместимость модов и обновите README.", file=sys.stderr)
    mods = pack["mods"]
    if not mods:
        raise PackError("Список mods пуст")
    shader = pack["shader"]
    if shader.get("version") != "r5.5.1":
        print("WARNING: шейдер не r5.5.1. Oculus 1.8.0 совместим только с r5.5.x; "
              "r5.10.x падает с Unknown variable.", file=sys.stderr)

    seen_slugs, seen_files = set(), set()
    for m in mods:
        for key in ("slug", "title", "version", "filename", "url", "size", "sha1", "sha512", "license", "env"):
            if key not in m:
                raise PackError(f"У мода {m.get('slug', '?')} нет поля {key!r}")
        if m["slug"] in seen_slugs:
            raise PackError(f"Дублируется slug: {m['slug']}")
        if m["filename"] in seen_files:
            raise PackError(f"Дублируется filename: {m['filename']}")
        seen_slugs.add(m["slug"])
        seen_files.add(m["filename"])
        if not m["filename"].endswith(".jar"):
            raise PackError(f"filename должен заканчиваться на .jar: {m['filename']}")
        if not str(m["url"]).startswith("https://"):
            raise PackError(f"URL должен быть https: {m['url']}")
        if not re.fullmatch(r"[0-9a-f]{40}", m["sha1"]):
            raise PackError(f"Некорректный sha1 у {m['slug']}")
        if not re.fullmatch(r"[0-9a-f]{128}", m["sha512"]):
            raise PackError(f"Некорректный sha512 у {m['slug']}")
        if not isinstance(m["size"], int) or m["size"] <= 0:
            raise PackError(f"Некорректный size у {m['slug']}")
        env = m["env"]
        if env.get("client") != "required" or env.get("server") not in ("required", "unsupported"):
            raise PackError(f"Некорректный env у {m['slug']}: {env}")

    for key in ("filename", "url", "size", "sha1", "sha512"):
        if key not in shader:
            raise PackError(f"У шейдера нет поля {key!r}")
    if not str(shader["url"]).startswith("https://") or not shader["filename"].endswith(".zip"):
        raise PackError("Некорректные url/filename шейдера")
    if not re.fullmatch(r"[0-9a-f]{40}", shader["sha1"]) or not re.fullmatch(r"[0-9a-f]{128}", shader["sha512"]):
        raise PackError("Некорректные хеши шейдера")
    if shader["filename"] in seen_files:
        raise PackError("Имя файла шейдера совпадает с именем мода")

    client_only = [m["slug"] for m in mods if m["env"]["server"] == "unsupported"]
    server_mods = [m["slug"] for m in mods if m["env"]["server"] == "required"]
    print(f"Манифест OK: {len(mods)} модов (клиент {len(mods)} / сервер {len(server_mods)}), "
          f"клиентских {len(client_only)}, шейдер {shader['version']}, версия {pack['version']}.")
    if len(mods) != 38 or len(server_mods) != 29:
        print(f"WARNING: ожидалось 38 модов / 29 серверных, сейчас {len(mods)} / {len(server_mods)}. "
              "Обновите числа и таблицы в README.md, release notes и скриптах (install-client/install-server).",
              file=sys.stderr)


def render_modlist(pack: dict) -> str:
    shader = pack["shader"]
    lines = [
        "# Список модов",
        "",
        f"Всего: **{len(pack['mods'])} модов** + шейдерпак **{shader['title']} {shader['version']}**.",
        "",
        "| # | Мод | Версия | Для сервера | Лицензия | Ссылка |",
        "|---:|---|---|---|---|---|",
    ]
    for i, m in enumerate(pack["mods"], 1):
        srv = "нет (клиент)" if m["env"]["server"] == "unsupported" else "да"
        lines.append(
            f"| {i} | {m['title']} | `{m['version']}` | {srv} | `{m['license']}` | [Modrinth]({m['page']}) |"
        )
    lines += [
        "",
        f"Шейдерпак: [{shader['title']} {shader['version']}]({shader['page']}) — `{shader['filename']}` (только клиент).",
        "",
    ]
    return "\n".join(lines)


def config_files() -> list[tuple[Path, str]]:
    """Все файлы config/ в стабильном порядке: (абсолютный путь, путь для архива)."""
    if not CONFIG.is_dir():
        raise PackError("Нет папки config/")
    result = []
    for p in sorted(CONFIG.rglob("*")):
        if not p.is_file() or p.name in IGNORED_NAMES:
            continue
        rel = p.relative_to(CONFIG).as_posix()
        result.append((p, f"config/{rel}"))
    if not result:
        raise PackError("Папка config/ пуста")
    return result


def build_mrpack_index(pack: dict) -> dict:
    shader = pack["shader"]
    files = []
    for m in pack["mods"]:
        files.append({
            "path": f"mods/{m['filename']}",
            "hashes": {"sha1": m["sha1"], "sha512": m["sha512"]},
            "env": {"client": m["env"]["client"], "server": m["env"]["server"]},
            "downloads": [m["url"]],
            "fileSize": m["size"],
        })
    files.append({
        "path": f"shaderpacks/{shader['filename']}",
        "hashes": {"sha1": shader["sha1"], "sha512": shader["sha512"]},
        "env": {"client": "required", "server": "unsupported"},
        "downloads": [shader["url"]],
        "fileSize": shader["size"],
    })
    return {
        "formatVersion": 1,
        "game": "minecraft",
        "versionId": pack["version"],
        "name": pack["name"],
        "summary": pack["summary"],
        "files": files,
        "dependencies": {"minecraft": pack["minecraft"], "forge": pack["forge"]},
    }


def asset_paths(pack: dict) -> dict[str, Path]:
    ver = pack["version"]
    return {
        "mrpack": DIST / f"CreateGunsSkies-{ver}.mrpack",
        "client": DIST / f"CreateGunsSkies-{ver}-client.zip",
        "server": DIST / f"CreateGunsSkies-{ver}-server.zip",
    }


def write_zip(path: Path, entries: list[tuple[Path, str]]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with zipfile.ZipFile(path, "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        for src, arc in entries:
            if not src.is_file():
                raise PackError(f"Нет файла для архива: {src}")
            zf.write(src, arc)


def build(pack: dict) -> None:
    validate_pack(pack)
    DIST.mkdir(exist_ok=True)
    MODLIST.write_text(render_modlist(pack), encoding="utf-8", newline="\n")
    print(f"Записан {MODLIST.relative_to(ROOT)}")

    cfg = config_files()
    paths = asset_paths(pack)

    # --- .mrpack ---
    index = build_mrpack_index(pack)
    with zipfile.ZipFile(paths["mrpack"], "w", zipfile.ZIP_DEFLATED, compresslevel=9) as zf:
        zf.writestr("modrinth.index.json", json.dumps(index, indent=2, ensure_ascii=False))
        for src, arc in cfg:
            zf.write(src, f"overrides/{arc}")
    print(f"Собран {paths['mrpack'].name}: {len(index['files'])} файлов, {len(cfg)} конфигов")

    # --- client zip ---
    entries = [(ROOT / src, arc) for src, arc in CLIENT_FILES] + cfg
    write_zip(paths["client"], entries)
    print(f"Собран {paths['client'].name}: {len(entries)} файлов")

    # --- server zip ---
    entries = [(ROOT / src, arc) for src, arc in SERVER_FILES] + cfg
    write_zip(paths["server"], entries)
    print(f"Собран {paths['server'].name}: {len(entries)} файлов")

    print("\nSHA256 (скопируйте в release notes и при необходимости в README):")
    for key in ("client", "server", "mrpack"):
        p = paths[key]
        print(f"  {sha256_file(p)}  {p.name}  ({p.stat().st_size} bytes)")


def check(pack: dict) -> None:
    validate_pack(pack)
    errors: list[str] = []

    expected_modlist = render_modlist(pack)
    if not MODLIST.is_file() or MODLIST.read_text(encoding="utf-8").replace("\r\n", "\n") != expected_modlist:
        errors.append("modlist.md не совпадает с manifest/pack.json — запустите: python tools/build_release.py")
    if not CONFIG.is_dir():
        errors.append("нет папки config/")
    cfg = config_files() if CONFIG.is_dir() else []
    paths = asset_paths(pack)

    # mrpack
    mr = paths["mrpack"]
    if not mr.is_file():
        errors.append(f"нет {mr.name} — запустите сборку")
    else:
        with zipfile.ZipFile(mr) as zf:
            if zf.testzip() is not None:
                errors.append(f"{mr.name}: повреждён zip")
            names = set(zf.namelist())
            idx = json.loads(zf.read("modrinth.index.json"))
            want_idx = build_mrpack_index(pack)
            if idx != want_idx:
                errors.append(f"{mr.name}: modrinth.index.json не совпадает с manifest/pack.json")
            for _, arc in cfg:
                if f"overrides/{arc}" not in names:
                    errors.append(f"{mr.name}: нет overrides/{arc}")
            print(f"{mr.name}: файлов {len(names)}, записей index {len(idx['files'])}, конфигов {len(cfg)}")

    # client/server zips
    for key, required_files in (("client", CLIENT_FILES), ("server", SERVER_FILES)):
        zp = paths[key]
        if not zp.is_file():
            errors.append(f"нет {zp.name} — запустите сборку")
            continue
        with zipfile.ZipFile(zp) as zf:
            if zf.testzip() is not None:
                errors.append(f"{zp.name}: повреждён zip")
            names = set(zf.namelist())
            for _, arc in required_files:
                if arc not in names:
                    errors.append(f"{zp.name}: нет {arc}")
            for _, arc in cfg:
                if arc not in names:
                    errors.append(f"{zp.name}: нет {arc}")
            print(f"{zp.name}: файлов {len(names)}")

    if errors:
        print("\nПРОВЕРКА НЕ ПРОЙДЕНА:", file=sys.stderr)
        for e in errors:
            print("  - " + e, file=sys.stderr)
        raise SystemExit(1)
    print("\nВсё согласовано: manifest, modlist.md и dist/*. OK")


def main() -> None:
    parser = argparse.ArgumentParser(description="Сборка/проверка Create • Guns • Skies")
    parser.add_argument("--check", action="store_true", help="только проверить согласованность, ничего не записывать")
    args = parser.parse_args()
    try:
        pack = load_pack()
        if args.check:
            check(pack)
        else:
            build(pack)
    except PackError as exc:
        print(f"ОШИБКА: {exc}", file=sys.stderr)
        raise SystemExit(1)


if __name__ == "__main__":
    main()
