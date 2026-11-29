#!/bin/sh
set -eu
cd "$(dirname "$0")"
# launchd does not inherit the user's shell PATH.
PATH="/opt/homebrew/bin:/usr/local/bin:$HOME/.docker/bin:/Applications/Docker.app/Contents/Resources/bin:$PATH"
export PATH
if ! docker info >/dev/null 2>&1; then
    open -a Docker
    i=0
    until docker info >/dev/null 2>&1; do
        i=$((i+1))
        [ "$i" -lt 60 ] || exit 1
        sleep 5
    done
fi
sh manage.sh start
