#!/bin/sh
set -eu
cd "$(dirname "$0")"
sh prepare-unix.sh
if [ -f .env ] && [ -t 0 ]; then
    printf '%s\n' 'Existing Familybook installation detected.' \
        '1. Start or repair (keep settings)' '2. Update Familybook only' \
        '3. Add or change AI keys' '4. Set up Tailscale' '5. Register automatic startup' '6. Show status' '0. Exit'
    printf 'Choose an action [0]: '
    read -r choice || exit 0
    case "$choice" in
        1) sh manage.sh start ;;
        2) sh manage.sh update ;;
        3)
            if sh ai-keys.sh --edit; then sh manage.sh start
            else rc=$?; [ "$rc" -eq 3 ] || exit "$rc"; echo "No API keys changed."
            fi
            ;;
        4) sh tailscale-setup.sh ;;
        5) sh autostart.sh ;;
        6) sh manage.sh status ;;
        ''|0) ;;
        *) echo "Invalid choice. Nothing changed." >&2; exit 1 ;;
    esac
    exit 0
fi
if [ ! -f .env ]; then
    case "$(uname -s)" in
        Darwin) docker_host=host.docker.internal ;;
        *) docker_host=familybook-host ;;
    esac
    host_url=${FAMILYBOOK_EXISTING_URL:-}
    if [ -z "$host_url" ] && command -v curl >/dev/null 2>&1; then
        ping=$(curl -fsS --max-time 3 http://127.0.0.1:2283/api/server/ping || true)
        if printf '%s' "$ping" | grep -Eq '"res"[[:space:]]*:[[:space:]]*"pong"'; then
            host_url=http://$docker_host:2283
        fi
    fi
    ids=$(docker ps -a --filter label=com.docker.compose.service=immich-server --format '{{.ID}}')
    if [ -z "$ids" ]; then
        ids=$(docker ps -a --filter 'name=^/immich_server$' --format '{{.ID}}')
    fi
    if [ -z "${FAMILYBOOK_EXISTING_IMMICH:-}$ids$host_url" ] && [ "${FAMILYBOOK_INSTALL_NEW:-}" != 1 ]; then
        [ -t 0 ] || { echo "Set FAMILYBOOK_INSTALL_NEW=1 for a new Immich, or set FAMILYBOOK_EXISTING_URL." >&2; exit 1; }
        printf 'Is Immich already installed on this PC? [y/n] '
        read -r installed
        case "$installed" in
            y|Y|yes|YES)
                printf 'Immich port on this PC [2283]: '
                read -r port
                port=${port:-2283}
                case "$port" in *[!0-9]*) echo "Enter a port from 1 to 65535." >&2; exit 1 ;; esac
                [ "${#port}" -le 5 ] && [ "$port" -ge 1 ] && [ "$port" -le 65535 ] || { echo "Enter a port from 1 to 65535." >&2; exit 1; }
                host_url=http://$docker_host:$port
                ;;
            n|N|no|NO) ;;
            *) echo "Answer y or n. No services were started." >&2; exit 1 ;;
        esac
    fi
    if [ -n "${FAMILYBOOK_EXISTING_IMMICH:-}" ] || { [ -z "${FAMILYBOOK_EXISTING_URL:-}" ] && [ -n "$ids" ]; }; then
        id=${FAMILYBOOK_EXISTING_IMMICH:-$ids}
        case "$id" in *[!a-zA-Z0-9_.-]*|[-.]*) echo "Multiple Immich containers: set FAMILYBOOK_EXISTING_IMMICH to the container name." >&2; exit 1 ;; esac
        networks=$(docker inspect --format '{{range $name, $_ := .NetworkSettings.Networks}}{{println $name}}{{end}}' "$id")
        name=$(docker inspect --format '{{if .State.Running}}{{.Name}}{{end}}' "$id")
        network=${FAMILYBOOK_EXISTING_NETWORK:-$networks}
        case "$network" in ''|bridge|host|none|*[!a-zA-Z0-9_.-]*) echo "Choose an Immich Docker network with FAMILYBOOK_EXISTING_NETWORK." >&2; exit 1 ;; esac
        printf '%s\n' "$networks" | grep -Fxq "$network" || { echo "The selected network is not attached to Immich." >&2; exit 1; }
        [ -n "$name" ] || { echo "Start the existing Immich container first." >&2; exit 1; }
        (umask 077; set -C; printf '%s\n' 'FAMILYBOOK_INSTALL_MODE=existing' \
            "EXISTING_IMMICH_NETWORK=$network" "IMMICH_URL=http://${name#/}:2283" 'FAMILYBOOK_BIND=127.0.0.1' > .env)
        echo "Using existing Immich container: ${name#/}"
    elif [ -n "$host_url" ]; then
        case "$host_url" in http://*|https://*) ;; *) echo "Use http:// or https:// for FAMILYBOOK_EXISTING_URL." >&2; exit 1 ;; esac
        case "$host_url" in *[!a-zA-Z0-9_./:\[\]-]*) echo "Use an Immich origin without credentials or query parameters." >&2; exit 1 ;; esac
        (umask 077; set -C; printf '%s\n' 'FAMILYBOOK_INSTALL_MODE=host' \
            "IMMICH_URL=${host_url%/}" 'FAMILYBOOK_BIND=127.0.0.1' > .env)
        echo "Using existing Immich on the host."
    else
        password=$(od -An -N24 -tx1 /dev/urandom | tr -d ' \n')
        [ "${#password}" -eq 48 ] || { echo "Could not generate a database password." >&2; exit 1; }
        (umask 077; set -C; sed "s/__GENERATE_DB_PASSWORD__/$password/" .env.example > .env)
    fi
fi
sh ai-keys.sh
sh manage.sh start
if [ -t 0 ]; then
    sh register-macos-app.sh || echo "The Applications menu entry was not registered. Familybook is still installed." >&2
    if grep -q '^FAMILYBOOK_INSTALL_MODE=' .env; then
        sh manage.sh setup
    else
        echo "First: open Immich at http://localhost:2283 and create your administrator account."
    fi
    sh tailscale-setup.sh
    sh autostart.sh || echo "Automatic startup was not registered. Familybook is still installed." >&2
fi
