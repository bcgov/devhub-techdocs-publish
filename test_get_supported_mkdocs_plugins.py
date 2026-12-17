import subprocess
from pathlib import Path


SCRIPT = Path(__file__).with_name("get_supported_mkdocs_plugins.sh")


def run_helper(config: Path) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [str(SCRIPT), str(config)],
        check=False,
        capture_output=True,
        text=True,
    )


def test_outputs_explicit_supported_plugins(tmp_path: Path):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins:
  - git-revision-date-localized
  - ezlinks
  - macros
""",
        encoding="utf-8",
    )

    result = run_helper(config)

    assert result.returncode == 0
    assert result.stdout.splitlines() == [
        "git-revision-date-localized",
        "ezlinks",
        "macros",
    ]


def test_excludes_plugins_outside_supported_allowlist(tmp_path: Path):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins:
  - git-revision-date-localized
  - search
  - unknown-plugin
""",
        encoding="utf-8",
    )

    result = run_helper(config)

    assert result.returncode == 0
    assert result.stdout.splitlines() == ["git-revision-date-localized"]


def test_supports_mapping_plugin_entries_and_stops_at_next_section(
    tmp_path: Path,
):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins:
  - "git-revision-date-localized":
      enabled: true
  - ezlinks:
      strict: true
  - macros
nav:
  - macOS:
      - platform.md
""",
        encoding="utf-8",
    )

    result = run_helper(config)

    assert result.returncode == 0
    assert result.stdout.splitlines() == [
        "git-revision-date-localized",
        "ezlinks",
        "macros",
    ]


def test_missing_config_returns_error(tmp_path: Path):
    result = run_helper(tmp_path / "missing.yml")

    assert result.returncode == 1
    assert result.stderr.strip() == (
        f"MkDocs configuration not found: {tmp_path / 'missing.yml'}"
    )
