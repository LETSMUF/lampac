# Deploy stock Lampac on Hostless

Use branch hostless, Dockerfile.hostless and hostless.yaml. The upstream main branch
is unchanged. The pinned official image is reused without recompiling.

All upstream module manifests and configuration defaults are preserved. No
additional module skip list, browser disable switch or memory tuning is applied.
Modules disabled by the upstream distribution remain in their upstream state.
Only the listener (when no init.yaml is present), writable runtime location and
root password handling are adapted to hosting. Set a strong private
LAMPAC_ADMIN_PASSWORD environment variable if needed; never commit secrets.

Keep one 0.5 vCPU / 1024 MB replica, no disk, and confirm EUR 0.00 before deployment.
Leave start command empty and use PORT=9118 unless the platform requires another
port. Verify the HTTPS address and /version?type=hash after deployment.
Do not expose the service publicly without configuring appropriate access
controls. Only use authorized media.

Hostless has a read-only root filesystem. The launcher copies the application
to /app/.cache/lampac; the scratch limit is 2 GiB and contents are ephemeral.
Actual disk permissions, space, platform restrictions, and stock application
memory requirements have not been tested. A 1 GiB instance may be insufficient.
No persistent storage or paid resources are configured.
