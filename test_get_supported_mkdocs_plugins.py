from pathlib import Path

from get_supported_mkdocs_plugins import get_supported_plugins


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

    assert get_supported_plugins(config) == [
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

    assert get_supported_plugins(config) == ["git-revision-date-localized"]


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

    assert get_supported_plugins(config) == [
        "git-revision-date-localized",
        "ezlinks",
        "macros",
    ]


def test_missing_config_returns_empty_list(tmp_path: Path, capsys):
    missing = tmp_path / "missing.yml"

    assert get_supported_plugins(missing) == []
    assert capsys.readouterr().err.strip() == (
        f"MkDocs configuration not found: {missing}"
    )


def test_supports_flow_list_comments_and_trailing_spaces(tmp_path: Path):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins: [macros, search, "ezlinks"]  # trailing comment
nav:
  - Home: index.md
""",
        encoding="utf-8",
    )

    assert get_supported_plugins(config) == ["macros", "ezlinks"]


def test_supports_unindented_plugin_list(tmp_path: Path):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins:
- git-revision-date-localized # comment
- macros   
""",
        encoding="utf-8",
    )

    assert get_supported_plugins(config) == [
        "git-revision-date-localized",
        "macros",
    ]


def test_supports_mapping_style_plugins(tmp_path: Path):
    config = tmp_path / "mkdocs.yml"
    config.write_text(
        """plugins:
  git-revision-date-localized:
    enabled: true
  ezlinks: {}
  search:
    lang: en
""",
        encoding="utf-8",
    )

    assert get_supported_plugins(config) == [
        "git-revision-date-localized",
        "ezlinks",
    ]
