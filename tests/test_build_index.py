import importlib.util
import json
from pathlib import Path

import pytest

SCRIPTS = Path(__file__).parents[1] / ".github" / "scripts"
spec = importlib.util.spec_from_file_location("build_index", SCRIPTS / "build-index.py")
assert spec is not None and spec.loader is not None
build_index = importlib.util.module_from_spec(spec)
spec.loader.exec_module(build_index)


def test_only_the_broken_version_has_its_issue(tmp_path: Path, monkeypatch: pytest.MonkeyPatch):
    monkeypatch.chdir(tmp_path)
    for version in ("1", "2"):
        folder = tmp_path / "widgets" / "amnweb" / "orbit" / version
        folder.mkdir(parents=True)
        (folder / "orbit.zip").write_bytes(b"")
        manifest = {"title": "Orbit", "description": "Planets", "released": "2026-12-01"}
        (folder / "manifest.json").write_text(json.dumps(manifest), encoding="utf-8")
    monkeypatch.setattr(build_index, "read_issues", lambda: {"amnweb.orbit@1": 88})
    build_index.main()
    versions = json.loads((tmp_path / "index.json").read_text(encoding="utf-8"))["addons"][0]["versions"]
    assert [version.get("issue") for version in versions] == [88, None]
