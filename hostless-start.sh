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

# Minimal runtime profile: avoid browser processes, torrent services and
# transcoding on a single 1 GiB instance. Keep upstream source unchanged.
rm -f init.yaml
cat > init.conf <<EOF
{
  "listen": {"ip": "0.0.0.0", "port": $port, "scheme": "https", "version": true},
  "lowMemoryMode": true,
  "serilog": false,
  "chromium": {"enable": false},
  "firefox": {"enable": false},
  "openstat": {"enable": false},
  "WAF": {"enable": true},
  "BaseModule": {
    "SkipModules": [
      "Catalog", "DLNA", "JacRed", "Sync", "TimeCode", "TorrServer",
      "Tracks", "Transcoding", "GStreamer", "WebLog", "CacheMedia",
      "ForkPlayerXML", "MsxNative", "Potok", "TelegramAuth",
      "TelegramAuthBot", "QRAuth", "SeriesNotify"
    ]
  },
  "LampaWeb": {
    "initPlugins": {
      "pirate_store": false, "jacred": false, "torrserver": false,
      "timecode": false
    }
  }
}
EOF

# AdminPanel is disabled in the upstream manifest. Enable it in the ephemeral
# copy only; the password is controlled by the runtime secret above.
if [ -f module/AdminPanel/manifest.json ]; then
    sed -i 's/"enable"[[:space:]]*:[[:space:]]*false/"enable": true/' module/AdminPanel/manifest.json
fi

echo "Starting Lampac on port $port (ephemeral storage, low-memory profile)"
exec /usr/share/dotnet/dotnet "$work/Core.dll"
