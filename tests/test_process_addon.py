import importlib.util
import io
import json
import zipfile
from pathlib import Path

import pytest

SCRIPT = Path(__file__).parents[1] / ".github" / "scripts" / "process-addon.py"
_spec = importlib.util.spec_from_file_location("process_addon", SCRIPT)
assert _spec is not None and _spec.loader is not None
process_addon = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(process_addon)

SubmissionError = process_addon.SubmissionError
AUTHOR = "someone"
MANIFEST = {
    "id": "someone.clock",
    "type": "widget",
    "title": "Clock",
    "description": "The time on your bar",
    "version": 1,
    "released": "2026-01-01",
}


def _zip(files: dict[str, bytes]) -> bytes:
    buffer = io.BytesIO()
    with zipfile.ZipFile(buffer, "w") as archive:
        for name, content in files.items():
            archive.writestr(name, content)
    return buffer.getvalue()


def _manifest(**changes: object) -> dict[str, bytes]:
    return {"manifest.json": json.dumps({**MANIFEST, **changes}).encode()}


# read_zip


def test_a_zip_made_from_a_folder_gives_the_files_in_that_folder():
    files = process_addon.read_zip(_zip({"clock/Clock.qml": b"Item {}", "clock/manifest.json": b"{}"}))
    assert files == {"Clock.qml": b"Item {}", "manifest.json": b"{}"}


def test_a_zip_with_files_at_its_root_keeps_them_there():
    files = process_addon.read_zip(_zip({"Clock.qml": b"Item {}", "icons/clock.svg": b"<svg/>"}))
    assert sorted(files) == ["Clock.qml", "icons/clock.svg"]


@pytest.mark.parametrize("name", [".gitignore", "icons/.gitignore", ".gitattributes", ".git/HEAD", "icons/.git/HEAD"])
def test_git_files_are_left_out(name: str):
    files = process_addon.read_zip(_zip({name: b"", "Clock.qml": b"Item {}", "icons/clock.svg": b"<svg/>"}))
    assert sorted(files) == ["Clock.qml", "icons/clock.svg"]


@pytest.mark.parametrize(
    ("files", "message"),
    [
        ({"../Clock.qml": b""}, "a path outside its folder"),
        ({"Clock.qml": b"", "clock.qml": b""}, "differ only in case"),
        ({"Clock.qml": b"", "old.zip": b""}, "holds another ZIP file"),
        ({"Clock.qml": b"", "helper.exe": b""}, "can't include .exe or .dll"),
        ({"Clock.qml": b"", "helper.DLL": b""}, "can't include .exe or .dll"),
        ({"Clock.qml": b"", "Changes.txt": b""}, "leave changes.txt out"),
    ],
)
def test_a_zip_with_unsafe_files_is_rejected(files: dict[str, bytes], message: str):
    with pytest.raises(SubmissionError, match=message):
        process_addon.read_zip(_zip(files))


def test_a_file_that_is_not_a_zip_or_an_empty_zip_is_rejected():
    with pytest.raises(SubmissionError, match="not a ZIP file"):
        process_addon.read_zip(b"not a zip")
    with pytest.raises(SubmissionError, match="empty"):
        process_addon.read_zip(_zip({}))


# read_manifest


def test_a_valid_manifest_is_read():
    assert process_addon.read_manifest(_manifest(), AUTHOR) == MANIFEST
    links = {"homepage": "https://example.com", "releaseNotesUrl": "https://example.com/releases/tag/v1"}
    assert process_addon.read_manifest(_manifest(**links), AUTHOR) == {**MANIFEST, **links}


@pytest.mark.parametrize(
    ("changes", "message"),
    [
        ({"id": "other.clock"}, "must start with your GitHub login: `someone.clock`"),
        ({"id": "Someone.Clock"}, "in lower case"),
        ({"id": "someone.1clock"}, "starts with a letter"),
        ({"website": "https://example.com"}, "unknown keys: website"),
        ({"homepage": "http://example.com"}, "link that starts with https://"),
        ({"releaseNotesUrl": ""}, "must be text"),
        ({"releaseNotesUrl": "https://example.com/" + "x" * 281}, "301 characters, at most 300"),
        ({"title": "Clock\nand more"}, "must be one line"),
        ({"title": " Clock"}, "must be one line"),
        ({"title": ""}, "must be text"),
        ({"description": "x" * 201}, "201 characters, at most 200"),
        ({"version": 0}, "whole number, 1 or more"),
        ({"version": "2"}, "whole number, 1 or more"),
        ({"version": True}, "whole number, 1 or more"),
        ({"released": "1 January 2026"}, "YYYY-MM-DD"),
        ({"released": "2026-02-30"}, "YYYY-MM-DD"),
        ({"released": "2999-01-01"}, "in the future"),
    ],
)
def test_a_manifest_with_a_wrong_value_is_rejected(changes: dict[str, object], message: str):
    with pytest.raises(SubmissionError, match=message):
        process_addon.read_manifest(_manifest(**changes), AUTHOR)


def test_a_manifest_without_a_key_or_one_that_is_not_json_is_rejected():
    without_version = {key: value for key, value in MANIFEST.items() if key != "version"}
    with pytest.raises(SubmissionError, match="missing: version"):
        process_addon.read_manifest({"manifest.json": json.dumps(without_version).encode()}, AUTHOR)
    with pytest.raises(SubmissionError, match="not valid JSON"):
        process_addon.read_manifest({"manifest.json": b"{oops"}, AUTHOR)
    with pytest.raises(SubmissionError, match="no manifest.json"):
        process_addon.read_manifest({"Clock.qml": b""}, AUTHOR)


# config_files

CONFIG = {"config.yaml": b"bars: {}\n", "manifest.json": b'{"id": "someone.config"}'}


def test_a_config_leaves_out_logs_caches_and_the_manifests_of_copied_yasb_widgets():
    files = {
        **CONFIG,
        "yasb.log": b"",
        "yasb.log.1": b"",
        "widgets/__pycache__/x.pyc": b"",
        "widgets/Clock/Clock.qml": b"",
        "widgets/Clock/manifest.json": b'{"id": "Clock"}',
    }
    assert sorted(process_addon.config_files(files)) == ["config.yaml", "manifest.json", "widgets/Clock/Clock.qml"]


def test_a_config_without_config_yaml_or_with_a_env_file_is_rejected():
    with pytest.raises(SubmissionError, match="no config.yaml"):
        process_addon.config_files({"manifest.json": b"{}"})
    with pytest.raises(SubmissionError, match=r"can't include \.env files"):
        process_addon.config_files({**CONFIG, ".env": b"TOKEN=x"})


@pytest.mark.parametrize(
    "path",
    ["widgets/amnweb.notes/manifest.json", "themes/amnweb.notes/manifest.json", "layouts/amnweb.notes/manifest.json"],
)
def test_a_config_keeps_an_addon_it_brings_whose_id_is_its_folder(path: str):
    files = {**CONFIG, path: b'{"id": "amnweb.notes"}'}
    assert path in process_addon.config_files(files)


@pytest.mark.parametrize(
    ("manifest", "message"),
    [
        (b'{"id": "amnweb.notes"}', "has the id `amnweb.notes`, but its folder is `someone.notes`"),
        (b'{"title": "Notes"}', "has no id. Its id must be the name of its folder, `someone.notes`"),
        (b"[]", "has no id"),
        (b"{oops", "is not valid JSON"),
    ],
)
def test_a_config_is_rejected_when_an_addon_it_brings_has_another_id(manifest: bytes, message: str):
    with pytest.raises(SubmissionError, match=message):
        process_addon.config_files({**CONFIG, "widgets/someone.notes/manifest.json": manifest})


def test_the_readme_is_the_about_text_under_the_title_description_and_install_command(tmp_path: Path):
    readme = tmp_path / "README.md"
    process_addon.write_readme(readme, json.loads(_manifest()["manifest.json"]), "Click it to open the calendar.")
    assert readme.read_text(encoding="utf-8") == (
        f"# {MANIFEST['title']}\n\n{MANIFEST['description']}\n\n"
        f"```\nyasbc addons install {MANIFEST['id']}\n```\n\n"
        "<!-- AUTOGENERATED ABOVE, DO NOT EDIT -->\n\nClick it to open the calendar.\n"
    )
