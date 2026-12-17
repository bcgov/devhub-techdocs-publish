#!/usr/bin/env python3

import sys
from pathlib import Path

import yaml

ALLOWED_PLUGINS = {
    "git-revision-date-localized",
    "ezlinks",
    "macros",
}


def get_supported_plugins(config_path: Path) -> list[str]:
    if not config_path.is_file():
        print(
            f"MkDocs configuration not found: {config_path}",
            file=sys.stderr,
        )
        return []

    try:
        with config_path.open("r", encoding="utf-8") as config_file:
            class PluginNameLoader(yaml.SafeLoader):
                pass

            PluginNameLoader.add_constructor(None, lambda loader, node: None)
            config = yaml.load(config_file, Loader=PluginNameLoader)
    except yaml.YAMLError as error:
        print(
            f"Invalid YAML in MkDocs configuration: {error}",
            file=sys.stderr,
        )
        raise SystemExit(1)

    if not isinstance(config, dict):
        return []

    plugins = config.get("plugins")
    if plugins is None:
        return []

    if isinstance(plugins, str):
        entries = [plugins]
    elif isinstance(plugins, list):
        entries = plugins
    elif isinstance(plugins, dict):
        entries = list(plugins)
    else:
        return []

    supported_plugins = []
    for entry in entries:
        if isinstance(entry, dict):
            names = entry.keys()
        elif isinstance(entry, str):
            names = [entry]
        else:
            continue

        for name in names:
            if not isinstance(name, str):
                continue
            name = name.strip()
            if name in ALLOWED_PLUGINS and name not in supported_plugins:
                supported_plugins.append(name)

    return supported_plugins


def main() -> int:
    config_path = Path(sys.argv[1] if len(sys.argv) > 1 else "mkdocs.yml")
    for plugin in get_supported_plugins(config_path):
        print(plugin)
    if not config_path.is_file():
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
