#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ "$(uname -s)" != Darwin ]; then echo "Run sh install.sh on this OS."; exit 1; fi
exec osascript wizard.applescript "$PWD"
