#!/bin/bash

set -euo pipefail

MKDOCS_CONFIG="${1:-mkdocs.yml}"

if [ ! -f "$MKDOCS_CONFIG" ]; then
	echo "MkDocs configuration not found: $MKDOCS_CONFIG" >&2
	exit 1
fi

IN_PLUGINS=false

while IFS= read -r line || [ -n "$line" ]; do
	if [[ "$line" =~ ^plugins:[[:space:]]*$ ]]; then
		IN_PLUGINS=true
		continue
	fi

	if [ "$IN_PLUGINS" = true ] && [[ "$line" =~ ^[^[:space:]#] ]]; then
		IN_PLUGINS=false
		continue
	fi

	if [ "$IN_PLUGINS" = true ] && [[ "$line" =~ ^[[:space:]]*-[[:space:]]* ]]; then
		plugin="${line#*-}"
		plugin="${plugin#"${plugin%%[![:space:]]*}"}"
		plugin="${plugin%%:*}"
		plugin="${plugin%\"}"
		plugin="${plugin#\"}"
		plugin="${plugin%\'}"
		plugin="${plugin#\'}"

		case "$plugin" in
			git-revision-date-localized|ezlinks|macros)
				echo "$plugin"
				;;
		esac
	fi
done < "$MKDOCS_CONFIG"
