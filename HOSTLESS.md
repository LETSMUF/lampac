# Deploy on Hostless

Use the branch `hostless` of LETSMUF/lampac. The upstream main branch is unmodified.
This profile reuses the published upstream image for commit 5e9e791, pinned by digest.
No .NET compilation or dependency installation runs on Hostless.

In the existing app, select the hostless deploy branch. Use the root hostless.yaml
and Dockerfile.hostless. Leave the start command empty (use image entrypoint).
Use one 0.5 vCPU / 1024 MB replica, no disk, no review apps. Confirm the dashboard
shows EUR 0.00 before deploying. Set PORT=9118 if needed; the entrypoint reads
the actual PORT provided by the platform. Set LAMPAC_ADMIN_PASSWORD as a private
environment variable, not in this repository. If omitted, a random password is
generated on startup and stored only inside the container. Never share secrets.

After deployment, verify the public HTTPS address plus /version?type=hash.
Check /admin and runtime logs; no browser-assisted providers, torrents or
transcoding are enabled by this low-memory profile. Only use authorized media.
This is a test deployment, not a hardened public service; do not share the URL.

Hostless root is read-only. The launcher copies the application into
/app/.cache/lampac (2 GiB ephemeral limit). Settings, cache and databases are
NOT persistent across restarts. The startup script regenerates the config.
Actual scratch permissions, size, module startup and 1 GiB runtime viability
must be verified on Hostless. This profile is not a guarantee of successful deployment.
