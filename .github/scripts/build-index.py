import hashlib
import importlib.util
import json
from pathlib import Path

TYPES = {"widgets": "widget", "themes": "theme", "layouts": "layout", "configs": "config"}
MANIFEST = "manifest.json"
INDEX = Path("index.json")
COVER = "cover.png"
PREVIEW = "preview-"
# Why the maintainers disabled an addon, by its id; one version, by id@version; or every addon, by all
DISABLED = Path("disabled.json")
ALL = "all"


def read_previews(assets: Path) -> list[str]:
    previews = sorted(
        (path for path in assets.glob(f"{PREVIEW}*") if path.stem.removeprefix(PREVIEW).isdigit()),
        key=lambda path: int(path.stem.removeprefix(PREVIEW)),
    )
    return [path.name for path in previews]


def read_issues() -> dict[str, int]:
    spec = importlib.util.spec_from_file_location("check_addons", Path(__file__).with_name("check-addons.py"))
    assert spec is not None and spec.loader is not None
    check_addons = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(check_addons)
    return check_addons.broken_versions()


def read_addon(addon: Path, kind: str, disabled: dict[str, str], issues: dict[str, int]) -> dict | None:
    folders = sorted(
        (path for path in addon.iterdir() if path.is_dir() and path.name.isdigit()), key=lambda p: int(p.name)
    )
    if not folders:
        return None
    manifests = [json.loads((folder / MANIFEST).read_text(encoding="utf-8-sig")) for folder in folders]
    login, name = addon.parent.name, addon.name
    addon_id = f"{login}.{name}"
    versions = []
    for folder, manifest in zip(folders, manifests, strict=True):
        version = {
            "version": int(folder.name),
            "released": manifest["released"],
            "sha256": hashlib.sha256((folder / f"{name}.zip").read_bytes()).hexdigest(),
        }
        if url := manifest.get("releaseNotesUrl"):
            version["releaseNotesUrl"] = url
        if reason := disabled.get(f"{addon_id}@{folder.name}"):
            version["disabled"] = reason
        if issue := issues.get(f"{addon_id}@{folder.name}"):
            version["issue"] = issue
        versions.append(version)
    entry = {
        "id": addon_id,
        "type": kind,
        "author": login,
        "title": manifests[-1]["title"],
        "description": manifests[-1]["description"],
        "cover": COVER if (addon / "assets" / COVER).is_file() else "",
        "previews": read_previews(addon / "assets"),
        "versions": versions,
    }
    if homepage := manifests[-1].get("homepage"):
        entry["homepage"] = homepage
    if reason := disabled.get(addon_id):
        entry["disabled"] = reason
    return entry


def main() -> None:
    disabled = json.loads(DISABLED.read_text(encoding="utf-8")) if DISABLED.is_file() else {}
    issues = read_issues()
    addons = [
        entry
        for folder, kind in TYPES.items()
        for addon in sorted(Path(folder).glob("*/*"))
        if addon.is_dir() and (entry := read_addon(addon, kind, disabled, issues)) is not None
    ]
    addons.sort(key=lambda entry: entry["id"])
    index = {"disabled": disabled[ALL], "addons": addons} if disabled.get(ALL) else {"addons": addons}
    INDEX.write_text(json.dumps(index, indent=2, ensure_ascii=False) + "\n", encoding="utf-8", newline="\n")
    print(f"index.json lists {len(addons)} addon(s).")


if __name__ == "__main__":
    main()
