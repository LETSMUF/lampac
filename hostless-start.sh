#!/bin/sh
set -eu
umask 077
port="${PORT:-9118}"
case "$port" in ''|*[!0-9]*) echo "Invalid PORT" >&2; exit 1;; esac
if [ "$port" -lt 1 ] || [ "$port" -gt 65535 ]; then
    echo "PORT out of range" >&2; exit 1
fi

# Hostless provides an ephemeral 2 GiB writable mount here.
scratch=/app/.cache
if [ ! -w "$scratch" ]; then
    echo "Hostless scratch directory /app/.cache is not writable by uid $(id -u)" >&2
    exit 1
fi
work="$scratch/lampac"
mkdir -p "$work"
# Keep bundled files and the compiled module sources available under a writable
# working directory. No writes to the read-only image root are required.
if [ ! -f "$work/.hostless-seeded" ]; then
    echo "Preparing writable Lampac runtime"
    cp -R --preserve=mode,timestamps /lampac/. "$work/"
    chmod -R u+rwX "$work"
    touch "$work/.hostless-seeded"
fi
cd "$work"
export HOME="$work/home"
export XDG_CACHE_HOME="$HOME/.cache"
export XDG_CONFIG_HOME="$HOME/.config"
mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_CONFIG_HOME" logs cache database

# Always replace any image-supplied password; never put it in a Git commit or log.
if [ -n "${LAMPAC_ADMIN_PASSWORD:-}" ]; then
    printf '%s' "$LAMPAC_ADMIN_PASSWORD" > passwd
else
    cat /proc/sys/kernel/random/uuid > passwd
fi
chmod 600 passwd
unset LAMPAC_ADMIN_PASSWORD

# Preserve all upstream settings and manifests. Only adapt the network
# listener to the hosting platform; existing configuration is never replaced.
if [ ! -e init.yaml ]; then
    cat > init.yaml <<EOF
listen:
  ip: "0.0.0.0"
  port: $port
  scheme: "https"
EOF
else
    echo "Existing init.yaml preserved; ensure its listener matches PORT=$port"
fi

echo "Starting stock Lampac on port $port (ephemeral storage)"
exec /usr/share/dotnet/dotnet "$work/Core.dll"
