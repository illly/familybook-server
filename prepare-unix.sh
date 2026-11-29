#!/bin/sh
set -eu

confirm() {
    [ -t 0 ] || return 1
    printf '%s [y/N] ' "$1"
    read -r choice
    case "$choice" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

if ! docker compose version >/dev/null 2>&1; then
    case "$(uname -s)" in
        Darwin)
            if [ ! -d /Applications/Docker.app ] && command -v brew >/dev/null 2>&1 &&
                confirm "Install Docker Desktop with Homebrew?"; then
                brew install --cask docker
            fi
            if [ -d /Applications/Docker.app ]; then
                open -a Docker
                echo "Finish Docker Desktop setup, then run sh install.sh again." >&2
            else
                echo "Install Docker Desktop: https://docs.docker.com/desktop/setup/install/mac-install/" >&2
            fi
            exit 2
            ;;
        Linux)
            packages=
            if command -v apt-cache >/dev/null 2>&1 && command -v apt-get >/dev/null 2>&1 && [ -z "${DOCKER_HOST:-}" ]; then
                if ! command -v docker >/dev/null 2>&1 &&
                    apt-cache show docker.io >/dev/null 2>&1 && apt-cache show docker-compose-v2 >/dev/null 2>&1; then
                    packages='docker.io docker-compose-v2'
                elif command -v docker >/dev/null 2>&1 && command -v dpkg-query >/dev/null 2>&1; then
                    if dpkg-query -W -f='${Status}' docker-ce-cli 2>/dev/null | grep -qx 'install ok installed' &&
                        apt-cache show docker-compose-plugin >/dev/null 2>&1; then
                        packages=docker-compose-plugin
                    elif dpkg-query -W -f='${Status}' docker.io 2>/dev/null | grep -qx 'install ok installed' &&
                        apt-cache show docker-compose-v2 >/dev/null 2>&1; then
                        packages=docker-compose-v2
                    fi
                fi
            fi
            if [ -n "$packages" ] && confirm "Install missing Docker packages ($packages)?"; then
                # Fixed package names above; word splitting intentionally passes separate APT arguments.
                if [ "$(id -u)" = 0 ]; then
                    apt-get install -y $packages
                else
                    sudo apt-get install -y $packages
                fi
            else
                echo "Install Docker Engine with the Compose plugin: https://docs.docker.com/engine/install/" >&2
                exit 1
            fi
            ;;
        *) echo "Docker Compose is required." >&2; exit 1 ;;
    esac
fi

if ! os=$(docker info --format '{{.OSType}}' 2>/dev/null); then
    if [ "$(uname -s)" = Darwin ] && [ -d /Applications/Docker.app ]; then open -a Docker; fi
    echo "Docker is not accessible. Start Docker and check that your account is permitted to use it, then retry." >&2
    exit 2
fi
[ "$os" = linux ] || { echo "Docker must use Linux containers." >&2; exit 1; }
