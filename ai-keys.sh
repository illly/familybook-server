#!/bin/sh
set +x
set -eu
cd "$(dirname "$0")"
[ -t 0 ] || exit 0
[ ! -e familybook-ai.env ] || [ "${1:-}" = --edit ] || exit 0
no_change() { if [ "${1:-}" = --edit ]; then exit 3; fi; exit 0; }
printf 'Configure optional Gemini, OpenAI or Typecast API keys now? [y/N] '
read -r answer || no_change "$@"
case "$answer" in y|Y|yes|YES) ;; *) no_change "$@" ;; esac

ask_key() {
    label=$1 name=$2 url=$3
    printf '%s key: %s\n' "$label" "$url" >&2
    original=$(stty -g)
    trap 'stty "$original"' EXIT
    trap 'exit 130' INT
    trap 'exit 143' TERM
    stty -echo
    printf 'Paste the key (hidden), or press Enter to keep or skip: ' >&2
    IFS= read -r key || key=
    stty "$original"
    trap - EXIT INT TERM
    printf '\n' >&2
    case "$key" in
        '') return ;;
        *[!a-zA-Z0-9_./+=-]*) echo "Invalid format for $label; skipped. Add it later if needed." >&2; return ;;
    esac
    printf "%s='%s'\n" "$name" "$key"
}

values=$(ask_key Gemini GEMINI_API_KEY https://aistudio.google.com/apikey
         ask_key OpenAI OPENAI_API_KEY https://platform.openai.com/api-keys
         ask_key Typecast TYPECAST_API_KEY https://studio.typecast.ai/developers/api)
if [ -n "$values" ]; then
    if [ -e familybook-ai.env ]; then
        [ ! -L familybook-ai.env ] || { echo "Edit the linked key file manually." >&2; exit 1; }
        tmp=$(mktemp './.familybook-ai.XXXXXX')
        trap 'rm -f "$tmp"' EXIT
        names=$(printf '%s\n' "$values" | cut -d= -f1 | paste -sd '|' -)
        # Only the setting names, never the key values, are passed as command arguments.
        sed -E "/^[[:space:]]*($names)[[:space:]]*=/d" familybook-ai.env > "$tmp"
        printf '\n%s\n' "$values" >> "$tmp"
        mv -f "$tmp" familybook-ai.env
    else
        (umask 077; set -C; printf '%s\n' "$values" > familybook-ai.env)
    fi
    echo "Optional keys saved locally for Familybook only."
else
    no_change "$@"
fi
