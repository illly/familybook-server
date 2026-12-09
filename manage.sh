#!/bin/sh
set -eu
cd "$(dirname "$0")"
compose() {
    if grep -qx 'FAMILYBOOK_INSTALL_MODE=existing' .env 2>/dev/null; then
        docker compose -p familybook-existing -f compose.override.yaml -f compose.existing.yaml "$@"
    elif grep -qx 'FAMILYBOOK_INSTALL_MODE=host' .env 2>/dev/null; then
        docker compose -p familybook-existing -f compose.override.yaml "$@"
    else
        docker compose "$@"
    fi
}
run_compose() {
    if output=$(compose "$@" 2>&1); then
        printf '%s\n' "$output"
        return
    fi
    printf '%s\n' "$output" >&2
    if printf '%s\n' "$output" | grep -Eiq 'TLS handshake timeout|i/o timeout|connection reset by peer|temporary failure|unexpected EOF|network is unreachable'; then
        echo "The image download or network connection was interrupted. Retrying once…" >&2
        if output=$(compose "$@" 2>&1); then
            printf '%s\n' "$output"
            return
        fi
        printf '%s\n' "$output" >&2
    fi
    case "$(printf '%s' "$output" | tr '[:upper:]' '[:lower:]')" in
        *"port is already allocated"*|*"address already in use"*|*"ports are not available"*)
            echo "A port is in use. Stop only a service you recognize, or ask the PC administrator. For existing Immich, reuse it rather than starting another." >&2 ;;
        *"no space left"*|*"not enough space"*)
            echo "Docker or this disk is full. Free space without removing Immich volumes, then run this command again." >&2 ;;
        *"unauthorized"*|*"pull access denied"*|*"forbidden"*|*"manifest unknown"*)
            echo "The published image is unavailable or needs access. Get the latest installation ZIP and check the public release status." >&2 ;;
        *"permission denied"*|*"cannot connect to the docker daemon"*)
            echo "Check Docker is running and your account can use it. Do not change permissions on the Docker socket." >&2 ;;
        *) echo "Check the error above and retry. Your .env and data were kept." >&2 ;;
    esac
    return 1
}
wait_for_familybook() {
    probe='import json, os, sys, time, urllib.request
immich = len(sys.argv) > 1 and sys.argv[1] == "immich"
name = "Immich" if immich else "Familybook"
url = os.environ["IMMICH_URL"].rstrip("/") + "/api/server/ping" if immich else "http://127.0.0.1:2284/api/ping"
deadline = time.monotonic() + (180 if immich else 60)
while time.monotonic() < deadline:
    try:
        with urllib.request.urlopen(url, timeout=2) as response:
            if response.status == 200 and (not immich or json.load(response).get("res") == "pong"):
                raise SystemExit(0)
    except (OSError, ValueError):
        pass
    time.sleep(2)
raise SystemExit(f"{name} did not answer in time.")'
    echo "Waiting for ${1:-Familybook} to answer…"
    compose exec -T familybook python -c "$probe" "$@" || {
        echo "Run sh manage.sh status and sh manage.sh logs. For a new Immich, also check docker compose logs immich-server. Do not share logs containing tokens." >&2
        return 1
    }
}
case "${1:-}" in
    status) compose ps ;;
    logs) compose logs --tail 100 familybook ;;
    setup)
        logs=$(compose logs --no-color familybook 2>&1)
        printf '%s\n' "$logs" | sed -n 's|.*http://<이 서버>:2284/setup?token=\([0-9A-Za-z_-]*\).*|http://localhost:2284/setup?token=\1|p' | tail -1
        ;;
    start)
        if [ ! -f .env ]; then exec sh install.sh; fi
        compose config --quiet
        run_compose up -d --no-build
        if grep -q '^FAMILYBOOK_INSTALL_MODE=' .env; then
            compose exec -T familybook python -c 'import json, os, urllib.request; r = urllib.request.urlopen(os.environ["IMMICH_URL"].rstrip("/") + "/api/server/ping", timeout=5); assert json.load(r).get("res") == "pong"' ||
                { echo "Familybook cannot reach the existing Immich. Check IMMICH_URL and whether it accepts connections from Docker." >&2; exit 1; }
        else
            wait_for_familybook immich
        fi
        wait_for_familybook
        echo "Familybook: http://localhost:2284"
        echo "Setup link: sh manage.sh setup"
        ;;
    stop) compose stop ;;
    restart) compose restart ;;
    update)
        compose config --quiet
        run_compose pull familybook
        run_compose up -d --no-build familybook
        wait_for_familybook
        ;;
    *)
        echo "Usage: sh manage.sh status|logs|setup|start|stop|restart|update" >&2
        exit 2
        ;;
esac
