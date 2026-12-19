import importlib.util
import json
import zipfile
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).parents[1] / ".github" / "scripts"
spec = importlib.util.spec_from_file_location("check_addons", SCRIPTS / "check-addons.py")
assert spec is not None and spec.loader is not None
check_addons = importlib.util.module_from_spec(spec)
spec.loader.exec_module(check_addons)


def _version(root: Path, path: str, files: dict[str, str]) -> Path:
    folder = root / path
    folder.mkdir(parents=True)
    with zipfile.ZipFile(folder / f"{folder.parent.name}.zip", "w") as archive:
        for name, text in files.items():
            archive.writestr(name, text)
    return folder


def test_the_newest_version_that_isnt_disabled_is_checked(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.chdir(tmp_path)
    for path in ("widgets/amnweb/todo/1", "widgets/amnweb/todo/2", "themes/amnweb/nord/1", "configs/someone/bar/1"):
        _version(tmp_path, path, {})
    disabled = {"amnweb.todo@2": "Loses tasks", "someone.bar": "Broken", "all": "Back soon"}
    assert check_addons.newest_versions(disabled, set()) == [
        ("amnweb.todo", "widget", Path("widgets/amnweb/todo/1")),
        ("amnweb.nord", "theme", Path("themes/amnweb/nord/1")),
    ]
    assert check_addons.newest_versions({}, {"amnweb.nord"}) == [("amnweb.nord", "theme", Path("themes/amnweb/nord/1"))]


def test_only_what_yasb_doesnt_have_is_a_problem(tmp_path: Path):
    def warning(kind: str, line: int, message: str) -> dict:
        return {"id": kind, "line": line, "message": message}

    report = {
        "files": [
            {
                "filename": str(tmp_path / "Orbit.qml"),
                "warnings": [
                    warning("missing-property", 549, 'Member "avatar" not found on type "PowerSession"'),
                    warning("missing-property", 60, 'Member "popout" not found on type "BarBase"'),
                    warning("missing-property", 70, 'Member "screens" not found on type "QQmlApplication"'),
                    warning("import", 3, "Failed to import Yasb.Gone. Are your import paths set up properly?"),
                    warning("import", 4, "Failed to import Mine. Are your import paths set up properly?"),
                    warning("unqualified", 80, "Unqualified access"),
                ],
            }
        ]
    }
    assert check_addons.lint_problems(report, tmp_path, {"PowerSession", "BarBase"}) == [
        'Orbit.qml:549: Member "avatar" not found on type "PowerSession"',
        "Orbit.qml:3: Failed to import Yasb.Gone. Are your import paths set up properly?",
    ]


def test_the_log_gives_the_addons_warnings_and_why_yasb_didnt_start(tmp_path: Path):
    root = (tmp_path / "widgets" / "amnweb.orbit").resolve()
    log = "\n".join(
        [
            "2026-12-12 10:00:00,001 [INFO] [MainThread] [root/app_bar.py:129]: Bar test Created on Screen: Test",
            f"2026-12-12 10:00:01,002 [WARNING] [MainThread] [qt/log.py:86]: {root.as_uri()}/Orbit.qml:595:13: "
            "Unable to assign [undefined] to QString",
            f"2026-12-12 10:00:01,003 [WARNING] [MainThread] [qt/log.py:86]: {root.as_uri()}/Orbit.qml:595:13: "
            "Unable to assign [undefined] to QString",
            "2026-12-12 10:00:02,004 [ERROR] [MainThread] [root/volume.py:40]: No audio device",
            "2026-12-12 10:00:03,005 [ERROR] [MainThread] [root/application.py:153]: YASB could not start: bad config",
            "bars.test: unknown key",
        ]
    )
    assert check_addons.log_problems(log, root) == [
        "Orbit.qml:595:13: Unable to assign [undefined] to QString",
        "YASB could not start: bad config\nbars.test: unknown key",
    ]


def test_a_run_where_yasb_showed_no_bar_and_said_nothing_stops_the_check(tmp_path: Path):
    log = "2026-12-12 10:00:00,001 [INFO] [MainThread] [root/log.py:110]: YASB v3.0.0"
    with pytest.raises(RuntimeError, match="YASB showed no bar"):
        check_addons.log_problems(log, tmp_path)


def test_the_log_is_read_with_the_parts_yasb_moved_out_of_it_oldest_first(tmp_path: Path):
    for name, text in {"yasb.log": "c\n", "yasb.log.1": "b\n", "yasb.log.2": "a\n", "yasb.log.old": "x\n"}.items():
        (tmp_path / name).write_text(text, encoding="utf-8")
    assert check_addons.read_log(tmp_path / "yasb.log") == "a\nb\nc\n"


def test_a_widget_is_unpacked_where_yasb_installs_it_with_a_bar_that_shows_it(tmp_path: Path):
    folder = _version(tmp_path, "widgets/amnweb/orbit/1", {"Orbit.qml": "Item {}"})
    config = tmp_path / "config"
    assert check_addons.unpack("amnweb.orbit", "widget", folder, config) == config / "widgets" / "amnweb.orbit"
    assert (config / "widgets" / "amnweb.orbit" / "Orbit.qml").is_file()
    assert json.loads((config / "config.yaml").read_text(encoding="utf-8")) == {
        "update_check": False,
        "bars": {"test": {"reserve_space": False, "widgets": {"left": ["amnweb.orbit"]}}},
    }


def test_a_config_may_write_in_its_own_data_folder_and_in_those_of_the_addons_it_brings(tmp_path: Path):
    for folder in ("widgets/yourname.Clock", "widgets/Notes", "themes/yourname.dark"):
        (tmp_path / folder).mkdir(parents=True)
    (tmp_path / "widgets" / "loose.qml").write_text("Item {}", encoding="utf-8")
    assert check_addons.data_folders("byvineet.simplybar", "config", tmp_path) == {
        "byvineet.simplybar",
        "yourname.clock",
        "yourname.dark",
    }
    assert check_addons.data_folders("amnweb.Orbit", "widget", tmp_path) == {"amnweb.orbit"}


def test_files_outside_yasbs_own_and_the_addons_data_folder_are_misplaced(tmp_path: Path):
    for file in (
        "addons/settings.json",
        "cache/qmlcache/1a2b.qmlc",
        "services/weather/locations.json",
        "update_check.json",
        "data/Amnweb.Orbit/notes.json",
        "data/amnweb.todo/todo.json",
        "data/notes.json",
        "user-settings.json",
    ):
        (tmp_path / file).parent.mkdir(parents=True, exist_ok=True)
        (tmp_path / file).write_text("{}", encoding="utf-8")
    assert check_addons.misplaced_files(tmp_path, {"amnweb.orbit"}) == [
        "%LOCALAPPDATA%\\YASB\\data\\amnweb.todo\\todo.json",
        "%LOCALAPPDATA%\\YASB\\data\\notes.json",
        "%LOCALAPPDATA%\\YASB\\user-settings.json",
    ]
    body = check_addons.issue_body(
        "amnweb.orbit", Path("widgets/amnweb/orbit/1"), [], [], ["%LOCALAPPDATA%\\YASB\\user-settings.json"], {}
    )
    assert "### Writes files outside its DataFolder\n\n```text\n%LOCALAPPDATA%\\YASB\\user-settings.json\n```\n" in body


def test_issues_open_for_broken_addons_change_with_their_problems_and_close_when_fixed(
    monkeypatch: pytest.MonkeyPatch,
):
    open_issues = [
        {"number": 1, "title": "[broken-addon]: amnweb.orbit", "body": "Old problems\n"},
        {"number": 2, "title": "[broken-addon]: amnweb.todo", "body": "Problems\n"},
        {"number": 3, "title": "[broken-addon]: amnweb.notes", "body": "Same\r\ntext\r\n"},
        {"number": 4, "title": "[submit-addon]: Clock", "body": ""},
    ]
    calls: list[tuple[tuple[str, ...], str | None]] = []

    def gh(*args: str, body: str | None = None) -> str:
        calls.append((args, body))
        return json.dumps(open_issues) if args[:2] == ("issue", "list") else ""

    monkeypatch.setattr(check_addons, "gh", gh)
    check_addons.update_issues(
        {
            "amnweb.orbit": (Path("widgets/amnweb/orbit/1"), "New problems\n"),
            "amnweb.todo": (Path("widgets/amnweb/todo/3"), None),
            "amnweb.notes": (Path("widgets/amnweb/notes/2"), "Same\ntext\n"),
            "amnweb.clock": (Path("widgets/amnweb/clock/1"), "Problems\n"),
            "amnweb.crypto": (Path("widgets/amnweb/crypto/1"), None),
        }
    )
    assert calls[1:] == [
        (("issue", "edit", "1", "--body-file", "-"), "New problems\n"),
        (("issue", "close", "2", "--comment", "Version 3 works with the newest YASB."), None),
        (
            (
                "issue",
                "create",
                "--title",
                "[broken-addon]: amnweb.clock",
                "--label",
                "incompatible",
                "--label",
                "needs-fixes",
                "--body-file",
                "-",
            ),
            "Problems\n",
        ),
    ]


def test_every_label_is_created_or_updated(monkeypatch: pytest.MonkeyPatch):
    calls: list[tuple[str, ...]] = []
    monkeypatch.setattr(check_addons, "gh", lambda *args, body=None: calls.append(args) or "")
    check_addons.create_labels()
    assert [call[2] for call in calls] == ["submit-addon", "update-addon", "needs-fixes", "incompatible"]
    assert all(call[:2] == ("label", "create") and call[-1] == "--force" for call in calls)


def test_an_issue_closes_once_a_newer_version_is_out_or_the_addon_is_removed(
    tmp_path: Path, monkeypatch: pytest.MonkeyPatch
):
    monkeypatch.chdir(tmp_path)
    for path in ("widgets/amnweb/orbit/1", "widgets/amnweb/orbit/2", "widgets/amnweb/todo/1"):
        (tmp_path / path).mkdir(parents=True)
    open_issues = [
        {"number": 84, "title": "[broken-addon]: amnweb.orbit", "body": "@amnweb, version 1 of amnweb.orbit has"},
        {"number": 85, "title": "[broken-addon]: amnweb.todo", "body": "@amnweb, version 1 of amnweb.todo has"},
        {"number": 86, "title": "[broken-addon]: amnweb.gone", "body": "@amnweb, version 1 of amnweb.gone has"},
    ]
    calls: list[tuple[str, ...]] = []

    def gh(*args: str, body: str | None = None) -> str:
        calls.append(args)
        return json.dumps(open_issues) if args[:2] == ("issue", "list") else ""

    monkeypatch.setattr(check_addons, "gh", gh)
    check_addons.close_released_issues()
    assert calls[0][:6] == ("issue", "list", "--state", "open", "--author", "github-actions[bot]")
    assert calls[1:] == [
        ("issue", "close", "84", "--comment", "Version 2 is out and passed the checks."),
        ("issue", "close", "86", "--comment", "The addon was removed from yasb-addons."),
    ]


def test_a_version_is_broken_while_its_issue_is_open_and_labeled_incompatible(monkeypatch: pytest.MonkeyPatch):
    open_issues = [
        {"number": 88, "title": "[broken-addon]: amnweb.orbit", "body": "@amnweb, version 3 of amnweb.orbit has"},
        {"number": 89, "title": "[broken-addon]: amnweb.todo", "body": "No version"},
    ]
    calls: list[tuple[str, ...]] = []

    def gh(*args: str, body: str | None = None) -> str:
        calls.append(args)
        return json.dumps(open_issues)

    monkeypatch.setattr(check_addons, "gh", gh)
    assert check_addons.broken_versions() == {"amnweb.orbit@3": 88}
    assert calls[0][4:8] == ("--author", "github-actions[bot]", "--label", "incompatible")


def test_a_list_type_links_the_docs_page_of_the_service_that_has_it(tmp_path: Path):
    src = tmp_path / "src"
    (tmp_path / "docs" / "services").mkdir(parents=True)
    (tmp_path / "docs" / "services" / "(Service)-Brightness.md").write_text("## DisplayBrightness\n", encoding="utf-8")
    (src / "core" / "qmltypes" / "Yasb").mkdir(parents=True)
    (src / "core" / "qmltypes" / "Yasb" / "plugins.qmltypes").write_text(
        'Module {\n    Component {\n        name: "DisplayBrightness"\n        Property { name: "displays"; type: "DisplayList" }\n'
        '        Property { name: "brightness"; type: "int" }\n    }\n    Component {\n        name: "DisplayList"\n    }\n}\n',
        encoding="utf-8",
    )
    assert check_addons.docs_pages(src) == {
        "DisplayBrightness": "services/(Service)-Brightness.md",
        "DisplayList": "services/(Service)-Brightness.md",
    }
