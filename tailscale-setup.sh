#!/bin/sh
set -eu
[ -t 0 ] || exit 0
printf 'Set up optional private access with Tailscale? [y/N] '
read -r answer || exit 0
case "$answer" in y|Y|yes|YES) ;; *) exit 0 ;; esac
find_cli() {
    command -v tailscale || {
        app=/Applications/Tailscale.app/Contents/MacOS/Tailscale
        [ "$(uname -s)" = Darwin ] && [ -x "$app" ] && printf '%s\n' "$app"
    }
}
confirm_install() {
    printf '%s [y/N] ' "$1"
    read -r install || return 1
    case "$install" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}
if ! cli=$(find_cli); then
    case "$(uname -s)" in
        Darwin)
            if command -v brew >/dev/null 2>&1 && confirm_install "Install Tailscale with Homebrew?"; then
                brew install --cask tailscale || echo "Homebrew install failed; use the official download below."
            fi
            ;;
        Linux)
            if command -v apt-cache >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1 &&
                apt-cache show tailscale >/dev/null 2>&1 && confirm_install "Install Tailscale from your configured APT repository?"; then
                if [ "$(id -u)" = 0 ]; then apt-get install -y tailscale || true
                else sudo apt-get install -y tailscale || true
                fi
            fi
            ;;
    esac
    cli=$(find_cli || true)
fi
echo "Official installation: https://tailscale.com/download"
echo "Sign in on the server PC and the phone using Tailscale. Do not paste any Tailscale key here."
echo "Instructions: https://tailscale.com/kb/1312/serve"
if [ -z "$cli" ]; then
    echo "After installing and signing in, run sh tailscale-setup.sh again."
    exit 0
fi
echo "Serve shares Familybook with devices allowed by your Tailscale network rules, not with the public internet."
printf 'Enable private HTTPS access for Familybook now? [y/N] '
read -r enable || exit 0
case "$enable" in y|Y|yes|YES) ;; *) exit 0 ;; esac
if ! current=$("$cli" serve status --json); then
    echo "Open Tailscale, sign in, then run sh tailscale-setup.sh again."
    exit 0
fi
if [ "$(printf '%s' "$current" | tr -d '[:space:]')" != '{}' ]; then
    echo "Existing or unrecognized Serve/Funnel settings. No Tailscale settings were changed."
    exit 0
fi
if ! "$cli" serve --bg 2284; then
    echo "Serve could not start. Follow Tailscale's login, HTTPS approval, or permission instructions above."
fi
