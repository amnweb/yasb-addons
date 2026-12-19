import json
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
import zipfile
from pathlib import Path

TYPES = {"widgets": "widget", "themes": "theme", "layouts": "layout", "configs": "config"}
DISABLED = Path("disabled.json")
TITLE = "[broken-addon]: "
BOT = "github-actions[bot]"
UPDATE_FORM = "https://github.com/amnweb/yasb-addons/issues/new?template=update-addon.yaml"
DOCS = "https://github.com/amnweb/yasb/blob/main/docs/"
DATA_FOLDER_DOCS = f"{DOCS}types/(Type)-DataFolder.md"
# What YASB itself keeps in %LOCALAPPDATA%\YASB, cache being Qt's compiled QML
YASB_OWN = {"addons", "cache", "cloud", "services", "update_check.json"}
CONFIG_FOLDER = "%USERPROFILE%\\.config\\yasb"
# Layouts add their own properties to the bar, so a widget may use more than BarBase has
BAR_TYPES = {"BarBase", "Bar", "IslandBar"}
MISSING_MEMBER = re.compile(r'Member "(\w+)" not found on type "(\w+)"')
RUN_SECONDS = 10
# A slow machine can take longer than RUN_SECONDS just to show the bar
START_SECONDS = 60
STOP_SECONDS = 15
STOP_PIPE = r"\\.\pipe\yasb_pipe_cli"
LOG_RECORD = re.compile(r"\d{4}-\d\d-\d\d \d\d:\d\d:\d\d,\d{3} \[(\w+)\] \[[^\]]*\] \[[^\]]*\]: (.*)")
STARTUP_ERRORS = ("YASB could not start", "YASB stopped while starting")
BAR_SHOWN = "Created on Screen"
MAX_LINES = 50
REPORTED_VERSION = re.compile(r"version (\d+) of ")
LABELS = {
    "submit-addon": ("0e8a16", "A new addon sent with the Submit form"),
    "update-addon": ("1d76db", "A new version sent with the Update form"),
    "needs-fixes": ("d93f0b", "The addon has problems its author has to fix"),
    "incompatible": ("b60205", "The addon doesn't work with the newest YASB"),
}


def newest_versions(disabled: dict[str, str], only: set[str]) -> list[tuple[str, str, Path]]:
    """The id, type and folder of each addon's newest version its maintainers haven't disabled."""
    found = []
    for folder, kind in TYPES.items():
        for addon in sorted(Path(folder).glob("*/*")):
            addon_id = f"{addon.parent.name}.{addon.name}"
            if not addon.is_dir() or addon_id in disabled or (only and addon_id not in only):
                continue
            versions = sorted((int(p.name) for p in addon.iterdir() if p.is_dir() and p.name.isdigit()), reverse=True)
            version = next((v for v in versions if f"{addon_id}@{v}" not in disabled), None)
            if version is not None:
                found.append((addon_id, kind, addon / str(version)))
    return found


def yasb_types(src: Path) -> set[str]:
    """The names of YASB's QML types: the Python ones in the generated type info and the QML files of its modules."""
    info = (src / "core" / "qmltypes" / "Yasb" / "plugins.qmltypes").read_text(encoding="utf-8")
    return set(re.findall(r'exports: \["Yasb/(\w+) ', info)) | {
        path.stem for path in (src / "core" / "qml").rglob("*.qml")
    }


def lint_problems(report: dict, root: Path, types: set[str]) -> list[str]:
    """The qmllint findings that mean the addon uses something YASB doesn't have, as file:line: message."""
    problems = []
    for file in report["files"]:
        name = Path(file["filename"]).resolve().relative_to(root.resolve()).as_posix()
        for warning in file["warnings"]:
            message = warning["message"]
            member = MISSING_MEMBER.search(message)
            if (member and member[2] in types and member[2] not in BAR_TYPES) or (
                warning["id"] == "import" and "Yasb" in message
            ):
                problems.append(f"{name}:{warning['line']}: {message}")
    return list(dict.fromkeys(problems))


def lint(root: Path, src: Path, types: set[str]) -> list[str]:
    from PyQt6.QtCore import QLibraryInfo

    qt_qml = QLibraryInfo.path(QLibraryInfo.LibraryPath.QmlImportsPath)
    files = [str(path) for path in sorted(root.rglob("*.qml"))]
    if not files:
        return []
    with tempfile.TemporaryDirectory() as folder:
        out = Path(folder, "qmllint.json")
        imports = ["-I", qt_qml, "-I", str(src / "core" / "qml"), "-I", str(src / "core" / "qmltypes")]
        subprocess.run([os.environ.get("QMLLINT", "qmllint"), *imports, "--json", str(out), *files], check=False)
        return lint_problems(json.loads(out.read_text(encoding="utf-8")), root, types)


def unpack(addon_id: str, kind: str, folder: Path, config: Path) -> Path:
    """Puts the addon's ZIP file where YASB installs it, with a config.yaml that uses it; returns the addon's folder."""
    root = config if kind == "config" else config / f"{kind}s" / addon_id
    with zipfile.ZipFile(folder / f"{folder.parent.name}.zip") as archive:
        archive.extractall(root)
    if kind != "config":
        bar = {"reserve_space": False, "widgets": {"left": [addon_id if kind == "widget" else "Clock"]}}
        if kind == "layout":
            bar = {"reserve_space": False, "layout": addon_id}
        settings = {"update_check": False, "bars": {"test": bar}}
        if kind == "theme":
            settings["theme"] = addon_id
        (config / "config.yaml").write_text(json.dumps(settings, indent=2), encoding="utf-8")
    else:
        import yaml

        # The screens the author named aren't on the machine that runs the check
        path = config / "config.yaml"
        settings = yaml.safe_load(path.read_text(encoding="utf-8"))
        for bar in (settings.get("bars") or {}).values():
            bar["screens"] = ["*"]
        path.write_text(yaml.safe_dump(settings), encoding="utf-8")
    return root


def log_problems(log: str, root: Path) -> list[str]:
    """The warnings and errors in yasb.log that name the addon's files, and why YASB didn't start. Raises RuntimeError
    when YASB neither showed a bar nor said why, as then nothing was checked."""
    records: list[list[str]] = []
    for line in log.splitlines():
        if match := LOG_RECORD.fullmatch(line):
            records.append([match[1], match[2]])
        elif records:
            records[-1][1] += "\n" + line
    folder = root.resolve()
    prefixes = (folder.as_uri(), folder.as_posix(), str(folder))
    names = re.compile("|".join(re.escape(prefix + sep) for prefix in prefixes for sep in "/\\"), re.IGNORECASE)
    problems = [
        names.sub("", message).strip()
        for level, message in records
        if level in ("WARNING", "ERROR", "CRITICAL") and (names.search(message) or message.startswith(STARTUP_ERRORS))
    ]
    if BAR_SHOWN not in log and not any(problem.startswith(STARTUP_ERRORS) for problem in problems):
        raise RuntimeError("YASB showed no bar. The end of its log:\n" + "\n".join(log.splitlines()[-30:]))
    return list(dict.fromkeys(problems))


def stop(process: subprocess.Popen) -> None:
    try:
        with open(STOP_PIPE, "r+b", buffering=0) as pipe:
            pipe.write(b"stop")
            pipe.read(3)
    except OSError:
        pass
    try:
        process.wait(STOP_SECONDS)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait()


def log_parts(log: Path) -> list[Path]:
    """yasb.log and the older parts YASB moved out of it when it grew too big, oldest first."""
    older = [path for path in log.parent.glob(log.name + ".*") if path.suffix[1:].isdigit()]
    return [*sorted(older, key=lambda path: int(path.suffix[1:]), reverse=True), log]


def read_log(log: Path) -> str:
    return "".join(part.read_text(encoding="utf-8", errors="replace") for part in log_parts(log) if part.is_file())


def data_folders(addon_id: str, kind: str, root: Path) -> set[str]:
    """The folders in %LOCALAPPDATA%\\YASB\\data the addon may write in, in lower case: its own, and for a config also
    those of the addons it brings, as DataFolder names them."""
    if kind != "config":
        return {addon_id.casefold()}
    brought = {
        path.name for name in ("widgets", "themes", "layouts") for path in (root / name).glob("*.*") if path.is_dir()
    }
    return {name.casefold() for name in (addon_id, *brought)}


def misplaced_files(app_data: Path, allowed: set[str]) -> list[str]:
    """The files in %LOCALAPPDATA%\\YASB that are neither YASB's own nor in one of the allowed data folders."""
    files = []
    for path in sorted(app_data.rglob("*")):
        parts = path.relative_to(app_data).parts
        if path.is_file() and parts[0] not in YASB_OWN:
            if parts[0] != "data" or len(parts) < 3 or parts[1].casefold() not in allowed:
                files.append("%LOCALAPPDATA%\\YASB\\" + "\\".join(parts))
    return files


def check(addon_id: str, kind: str, folder: Path, src: Path, types: set[str]) -> tuple[list[str], list[str], list[str]]:
    """What qmllint finds in the addon as YASB installs it, what YASB logs while it runs it from a config folder of its
    own for a few seconds after it shows a bar, and the files it wrote by then outside its DataFolder: elsewhere in
    %LOCALAPPDATA%\\YASB, or in its own folder, which an update replaces."""
    # Qt takes LOCALAPPDATA from Windows, not from the variable, so YASB's folder in it is emptied for each addon
    if os.environ.get("GITHUB_ACTIONS") != "true":
        sys.exit("The check empties %LOCALAPPDATA%\\YASB, so it runs only on GitHub")
    app_data = Path(os.environ["LOCALAPPDATA"], "YASB")
    shutil.rmtree(app_data, ignore_errors=True)
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as temp:
        config = Path(temp, "config")
        config.mkdir()
        root = unpack(addon_id, kind, folder, config)
        lint_found = lint(root, src, types)
        env = {**os.environ, "YASB_CONFIG_HOME": str(config)}
        unpacked = set(root.rglob("*"))
        process = subprocess.Popen(
            [sys.executable, "main.py"], cwd=src, env=env, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL
        )
        log = config / "yasb.log"
        deadline = time.monotonic() + START_SECONDS
        while process.poll() is None and time.monotonic() < deadline and BAR_SHOWN not in read_log(log):
            time.sleep(1)
        if process.poll() is None:
            time.sleep(RUN_SECONDS)
        stop(process)
        run_found = log_problems(read_log(log), root)
        files_found = misplaced_files(app_data, data_folders(addon_id, kind, root))
        for path in sorted(set(root.rglob("*")) - unpacked - set(log_parts(log))):
            if path.is_file():
                files_found.append(CONFIG_FOLDER + "\\" + "\\".join(path.relative_to(config).parts))
        return lint_found, run_found, files_found


def docs_pages(src: Path) -> dict[str, str]:
    """The page of YASB's docs that describes each type. A type without its own heading, like the list a service
    has, gets the page of that service."""
    docs = src.parent / "docs"
    pages = {}
    for page in [*docs.glob("services/*.md"), *docs.glob("types/*.md")]:
        for name in re.findall(r"^## (\w+)$", page.read_text(encoding="utf-8"), re.MULTILINE):
            pages.setdefault(name, page.relative_to(docs).as_posix())
    info = (src / "core" / "qmltypes" / "Yasb" / "plugins.qmltypes").read_text(encoding="utf-8")
    components = {re.search(r'name: "(\w+)"', block)[1]: block for block in info.split("\n    Component {")[1:]}
    for name, block in components.items():
        for used in re.findall(r'type: "(\w+)"', block):
            if name in pages and used in components:
                pages.setdefault(used, pages[name])
    return pages


def issue_body(
    addon_id: str,
    folder: Path,
    lint_found: list[str],
    run_found: list[str],
    files_found: list[str],
    pages: dict[str, str],
) -> str:
    login = addon_id.partition(".")[0]
    lines = [f"@{login}, version {folder.name} of {addon_id} has problems with the newest YASB.", ""]
    if lint_found:
        lines += ["### Uses things YASB doesn't have", ""]
        lines += [
            f"- `{problem.partition(': ')[0]}`: {problem.partition(': ')[2]}" for problem in lint_found[:MAX_LINES]
        ]
        types = sorted({member[2] for problem in lint_found if (member := MISSING_MEMBER.search(problem))})
        if links := [f"[{name}]({DOCS}{pages[name]})" for name in types if name in pages]:
            lines += ["", f"YASB's docs: {', '.join(links)}"]
        lines.append("")
    if run_found:
        lines += ["### Errors while running in YASB", "", "```text", *run_found[:MAX_LINES], "```", ""]
    if files_found:
        lines += ["### Writes files outside its DataFolder", "", "```text", *files_found[:MAX_LINES], "```", ""]
        lines += [f"Every file it writes has to be in its [DataFolder]({DATA_FOLDER_DOCS}).", ""]
    lines.append(
        f"Fix them and send a new version with the [Update addon]({UPDATE_FORM}) form. This issue is closed when a "
        "version without these problems is out."
    )
    return "\n".join(lines) + "\n"


def gh(*args: str, body: str | None = None) -> str:
    return subprocess.run(["gh", *args], input=body, capture_output=True, text=True, check=True).stdout


def create_labels() -> None:
    for name, (color, description) in LABELS.items():
        gh("label", "create", name, "--color", color, "--description", description, "--force")


def open_issues(*filters: str) -> dict[str, dict]:
    """The open issues the bot opened for broken addons, by addon id."""
    fields = ("--limit", "1000", "--json", "number,title,body")
    issues = json.loads(gh("issue", "list", "--state", "open", "--author", BOT, *filters, *fields))
    return {issue["title"].removeprefix(TITLE): issue for issue in issues if issue["title"].startswith(TITLE)}


def broken_versions() -> dict[str, int]:
    """The open issue of each version labeled incompatible, by id@version."""
    return {
        f"{addon_id}@{reported[1]}": issue["number"]
        for addon_id, issue in open_issues("--label", "incompatible").items()
        if (reported := REPORTED_VERSION.search(issue["body"]))
    }


def update_issues(results: dict[str, tuple[Path, str | None]]) -> None:
    """Opens an issue for each broken addon, updates the ones whose problems changed, and closes the fixed ones."""
    issues = open_issues()
    for addon_id, (folder, body) in results.items():
        issue = issues.get(addon_id)
        if body is not None and issue is None:
            labels = ("--label", "incompatible", "--label", "needs-fixes")
            gh("issue", "create", "--title", TITLE + addon_id, *labels, "--body-file", "-", body=body)
        elif body is not None and issue["body"].replace("\r\n", "\n").strip() != body.strip():
            gh("issue", "edit", str(issue["number"]), "--body-file", "-", body=body)
        elif body is None and issue is not None:
            comment = f"Version {folder.name} works with the newest YASB."
            gh("issue", "close", str(issue["number"]), "--comment", comment)


def close_released_issues() -> None:
    """Closes the issue of each broken addon that has a newer version out, as a new version passed the same checks
    when it was submitted."""
    for addon_id, issue in open_issues().items():
        login, _, name = addon_id.partition(".")
        reported = REPORTED_VERSION.search(issue["body"])
        addon = next((Path(folder, login, name) for folder in TYPES if Path(folder, login, name).is_dir()), None)
        if addon is None:
            gh("issue", "close", str(issue["number"]), "--comment", "The addon was removed from yasb-addons.")
            continue
        if reported is None:
            continue
        newest = max((int(path.name) for path in addon.iterdir() if path.is_dir() and path.name.isdigit()), default=0)
        if newest > int(reported[1]):
            gh("issue", "close", str(issue["number"]), "--comment", f"Version {newest} is out and passed the checks.")


def summary(results: dict[str, tuple[Path, str | None]], commit: str) -> str:
    lines = [f"## Addons checked with YASB {commit}", "", "| Addon | Version | Result |", "| --- | --- | --- |"]
    lines += [
        f"| {addon_id} | {folder.name} | {'OK' if body is None else 'Broken'} |"
        for addon_id, (folder, body) in results.items()
    ]
    for addon_id, (_, body) in results.items():
        if body is not None:
            lines += ["", f"### {addon_id}", "", body]
    return "\n".join(lines) + "\n"


def main() -> None:
    if sys.argv[1:] == ["--released"]:
        close_released_issues()
        return
    if sys.argv[1:] == ["--labels"]:
        create_labels()
        return
    src = Path(os.environ.get("YASB_SRC", "yasb-repo/src")).resolve()
    disabled = json.loads(DISABLED.read_text(encoding="utf-8")) if DISABLED.is_file() else {}
    types, pages = yasb_types(src), docs_pages(src)
    results: dict[str, tuple[Path, str | None]] = {}
    for addon_id, kind, folder in newest_versions(disabled, set(os.environ.get("ADDONS", "").split())):
        print(f"Checking {addon_id} {folder.name}", flush=True)
        lint_found, run_found, files_found = check(addon_id, kind, folder, src, types)
        found = lint_found or run_found or files_found
        body = issue_body(addon_id, folder, lint_found, run_found, files_found, pages) if found else None
        results[addon_id] = (folder, body)
    commit = subprocess.run(["git", "-C", str(src), "rev-parse", "--short", "HEAD"], capture_output=True, text=True)
    report = summary(results, commit.stdout.strip())
    print(report)
    if path := os.environ.get("GITHUB_STEP_SUMMARY"):
        with open(path, "a", encoding="utf-8") as file:
            file.write(report)
    if os.environ.get("OPEN_ISSUES") == "true":
        create_labels()
        update_issues(results)


if __name__ == "__main__":
    main()
