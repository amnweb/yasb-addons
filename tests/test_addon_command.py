import importlib.util
import json
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).parents[1] / ".github" / "scripts"


def _load(name: str):
    spec = importlib.util.spec_from_file_location(name.replace("-", "_"), SCRIPTS / f"{name}.py")
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


addon_command = _load("addon-command")
build_index = _load("build-index")
CommandError = addon_command.CommandError


@pytest.fixture
def repository(tmp_path: Path, monkeypatch: pytest.MonkeyPatch) -> Path:
    """A repository with amnweb.todo in versions 1 and 2."""
    monkeypatch.chdir(tmp_path)
    for version in (1, 2):
        folder = tmp_path / "widgets" / "amnweb" / "todo" / str(version)
        folder.mkdir(parents=True)
        manifest = {"title": "Todo", "description": "Tasks", "released": f"2026-01-0{version}"}
        (folder / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
        (folder / "todo.zip").write_bytes(b"zip")
    return tmp_path


def _command(text: str, monkeypatch: pytest.MonkeyPatch) -> tuple[int, str]:
    monkeypatch.setenv("COMMENT", text)
    status = addon_command.main()
    return status, Path("reply.md").read_text(encoding="utf-8")


@pytest.mark.parametrize(
    ("text", "expected"),
    [
        ('/addons disable amnweb.todo "Breaks the bar"', ("disable", "amnweb.todo", "Breaks the bar")),
        ("/addons disable amnweb.todo@2 “Loses tasks”", ("disable", "amnweb.todo@2", "Loses tasks")),
        ("/addons disable Amnweb.Todo@v2 Loses tasks", ("disable", "amnweb.todo@2", "Loses tasks")),
        ('Please look\n/addons disable all "Back soon"\n', ("disable", "all", "Back soon")),
        ("/Addons Enable amnweb.todo@02", ("enable", "amnweb.todo@2", "")),
    ],
)
def test_a_command_gives_its_action_addon_and_reason(text: str, expected: tuple[str, str, str]):
    assert addon_command.parse(text) == expected


@pytest.mark.parametrize(
    ("text", "message"),
    [
        ("disable amnweb.todo", "on a line of its own"),
        ("/addons remove amnweb.todo", "on a line of its own"),
        ('/addons disable todo "Broken"', "is not `all` or an addon"),
        ('/addons disable amnweb.todo@last "Broken"', "is not `all` or an addon"),
        ("/addons disable amnweb.todo", "Write why"),
        ('/addons disable amnweb.todo ""', "Write why"),
    ],
)
def test_a_command_that_cant_be_read_says_why(text: str, message: str):
    with pytest.raises(CommandError, match=message):
        addon_command.parse(text)


def test_disable_and_enable_change_disabled_json_and_the_index(repository: Path, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setattr(build_index, "read_issues", dict)
    assert _command('/addons disable amnweb.todo@2 "Loses tasks"', monkeypatch) == (
        0,
        "✅ Version 2 of `amnweb.todo` is disabled: Loses tasks\n\nYASB sees it in a few minutes.\n",
    )
    assert _command("/addons disable amnweb.todo 'Breaks the bar'", monkeypatch)[0] == 0
    assert _command('/addons disable all "Back soon"', monkeypatch)[0] == 0
    assert json.loads((repository / "disabled.json").read_text(encoding="utf-8")) == {
        "all": "Back soon",
        "amnweb.todo": "Breaks the bar",
        "amnweb.todo@2": "Loses tasks",
    }
    build_index.main()
    index = json.loads((repository / "index.json").read_text(encoding="utf-8"))
    assert index["disabled"] == "Back soon"
    [todo] = index["addons"]
    assert todo["disabled"] == "Breaks the bar"
    assert [version.get("disabled") for version in todo["versions"]] == [None, "Loses tasks"]

    assert _command("/addons enable all", monkeypatch) == (
        0,
        "✅ Every addon is enabled again.\n\nYASB sees it in a few minutes.\n",
    )
    assert _command("/addons enable amnweb.todo", monkeypatch)[0] == 0
    assert _command("/addons enable amnweb.todo@2", monkeypatch)[0] == 0
    assert json.loads((repository / "disabled.json").read_text(encoding="utf-8")) == {}
    build_index.main()
    index = json.loads((repository / "index.json").read_text(encoding="utf-8"))
    assert "disabled" not in index
    assert "disabled" not in index["addons"][0]
    assert all("disabled" not in version for version in index["addons"][0]["versions"])


@pytest.mark.parametrize(
    ("text", "message"),
    [
        ('/addons disable amnweb.clock "Broken"', "❌ There is no addon `amnweb.clock` here.\n"),
        ('/addons disable amnweb.todo@3 "Broken"', "❌ `amnweb.todo` has no version 3.\n"),
        ("/addons enable amnweb.todo", "❌ `amnweb.todo` is not disabled.\n"),
    ],
)
def test_a_command_for_an_addon_that_isnt_there_changes_nothing(
    repository: Path, monkeypatch: pytest.MonkeyPatch, text: str, message: str
):
    assert _command(text, monkeypatch) == (1, message)
    assert not (repository / "disabled.json").exists()


def test_a_new_issue_may_have_the_command_in_its_title(repository: Path, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.setenv("COMMENT", "")
    monkeypatch.setenv("TITLE", '/addons disable amnweb.todo "Breaks the bar"')
    monkeypatch.setenv("BODY", "")
    output = repository / "output.txt"
    monkeypatch.setenv("GITHUB_OUTPUT", str(output))
    assert addon_command.main() == 0
    assert output.read_text(encoding="utf-8") == "commit=Disable amnweb.todo\n"
