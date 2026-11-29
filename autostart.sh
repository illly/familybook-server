#!/bin/sh
set -eu
cd "$(dirname "$0")"
[ -t 0 ] || exit 0
printf 'Start Familybook automatically after this PC restarts? [y/N] '
read -r answer || exit 0
case "$answer" in y|Y|yes|YES) ;; *) exit 0 ;; esac

case "$(uname -s)" in
    Darwin)
        dir="$HOME/Library/LaunchAgents"
        file="$dir/ai.familybook.server.plist"
        if [ -e "$file" ]; then
            echo "An existing Familybook login task was left unchanged: $file"
            exit 0
        fi
        mkdir -p "$dir"
        script=$(printf '%s' "$PWD/boot.sh" | sed 's/\&/\&amp;/g; s/</\&lt;/g; s/>/\&gt;/g')
        (umask 077; set -C; cat > "$file" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>ai.familybook.server</string>
<key>ProgramArguments</key><array><string>/bin/sh</string><string>$script</string></array>
<key>RunAtLoad</key><true/>
</dict></plist>
EOF
        )
        echo "Registered for your next macOS login. Keep this installation folder in place."
        ;;
    Linux)
        context=$(docker context show 2>/dev/null || true)
        if [ "$context" != default ] || [ -n "${DOCKER_HOST:-}" ] ||
            ! command -v systemctl >/dev/null 2>&1 ||
            [ "$(systemctl show -p LoadState --value docker.service 2>/dev/null || true)" != loaded ]; then
            echo "For this Docker installation, enable automatic startup in Docker's own settings."
            exit 0
        fi
        if ! systemctl is-enabled --quiet docker.service; then
            if [ "$(id -u)" -eq 0 ]; then systemctl enable docker.service
            else sudo systemctl enable docker.service
            fi
        fi
        echo "Docker is enabled at boot. Familybook containers restart with Docker unless manually stopped."
        ;;
esac
