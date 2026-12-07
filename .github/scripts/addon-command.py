"""Runs a maintainer's /addons command from an issue or a comment: disables an addon, one of its versions or every
addon, or enables it again, in disabled.json. The workflow checks who wrote it, then rebuilds index.json."""

import json
import os
import re
from pathlib import Path

DISABLED = Path("disabled.json")
REPLY = Path("reply.md")
FOLDERS = ("widgets", "themes", "layouts", "configs")
ALL = "all"
# /addons disable amnweb.todo@2 "Loses tasks"
COMMAND = re.compile(r"^/addons[ \t]+(disable|enable)[ \t]+(\S+)(?:[ \t]+(.*))?$", re.MULTILINE | re.IGNORECASE)
TARGET = re.compile(r"([a-z0-9-]+\.[a-z][a-z0-9]*)(?:@v?(\d+))?")
QUOTES = "\"'“”‘’"
EXAMPLE = '`/addons disable amnweb.todo@2 "Loses tasks"`'


class CommandError(Exception):
    pass


def parse(text: str) -> tuple[str, str, str]:
    """The action, the addon and the reason of the first /addons command in text. The addon is "all", an id, or an id
    and a version, such as amnweb.todo@2."""
    match = COMMAND.search(text)
    if match is None:
        raise CommandError(f"Write the command on a line of its own, such as {EXAMPLE}.")
    action, target, reason = match[1].lower(), match[2].lower(), (match[3] or "").strip().strip(QUOTES).strip()
    if target != ALL:
        found = TARGET.fullmatch(target)
        if found is None:
            raise CommandError(f"`{target}` is not `all` or an addon, such as `amnweb.todo` or `amnweb.todo@2`.")
        target = f"{found[1]}@{int(found[2])}" if found[2] else found[1]
    if action == "disable" and not reason:
        raise CommandError(f"Write why after the addon, which YASB shows, such as {EXAMPLE}.")
    return action, target, reason


def find_addon(addon_id: str) -> Path | None:
    login, _, name = addon_id.partition(".")
    return next(
        (
            folder
            for kind in FOLDERS
            for folder in Path(kind).glob("*/*")
            if folder.is_dir() and folder.parent.name.casefold() == login and folder.name.casefold() == name
        ),
        None,
    )


def describe(target: str) -> str:
    if target == ALL:
        return "Every addon"
    addon_id, _, version = target.partition("@")
    return f"Version {version} of `{addon_id}`" if version else f"`{addon_id}`"


def run(action: str, target: str, reason: str) -> str:
    """Changes disabled.json, and says what changed."""
    if target != ALL:
        addon_id, _, version = target.partition("@")
        folder = find_addon(addon_id)
        if folder is None:
            raise CommandError(f"There is no addon `{addon_id}` here.")
        # As its folders are named, which build-index.py gives it
        addon_id = f"{folder.parent.name}.{folder.name}"
        if version and not (folder / version).is_dir():
            raise CommandError(f"`{addon_id}` has no version {version}.")
        target = f"{addon_id}@{version}" if version else addon_id
    disabled = json.loads(DISABLED.read_text(encoding="utf-8")) if DISABLED.is_file() else {}
    if action == "disable":
        disabled[target] = reason
        message = f"{describe(target)} is disabled: {reason}"
    elif target in disabled:
        del disabled[target]
        message = f"{describe(target)} is enabled again."
    else:
        raise CommandError(f"{describe(target)} is not disabled.")
    text = json.dumps(dict(sorted(disabled.items())), indent=2, ensure_ascii=False)
    DISABLED.write_text(text + "\n", encoding="utf-8", newline="\n")
    return message


def main() -> int:
    # A comment holds only the command; a new issue may have it in its title or its text
    text = os.environ.get("COMMENT") or f"{os.environ.get('TITLE', '')}\n{os.environ.get('BODY', '')}"
    try:
        action, target, reason = parse(text)
        message = run(action, target, reason)
    except CommandError as e:
        REPLY.write_text(f"❌ {e}\n", encoding="utf-8")
        return 1
    REPLY.write_text(f"✅ {message}\n\nYASB sees it in a few minutes.\n", encoding="utf-8")
    if output := os.environ.get("GITHUB_OUTPUT"):
        with open(output, "a", encoding="utf-8") as file:
            file.write(f"commit={action.capitalize()} {target}\n")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
