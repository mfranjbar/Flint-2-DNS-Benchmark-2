# Changelog

Notable user-facing changes are recorded here. The benchmark version remains independent from the original v1 project.

## Unreleased

- Added Gcore Public DNS (`95.85.95.85`, `2.56.220.2`) to public UDP/TCP tests and both CIRA Canadian Shield Private IPv4 resolvers (`149.112.121.10`, `149.112.122.10`) to public UDP/TCP, DoT, and DoH tests. Updated installer validation, CI assertions, and endpoint-count documentation.

- Removed the two ISP-specific 403 DoH endpoints (`10.202.10.202` and `10.202.10.102`) from the default benchmark because they are unreachable on many networks and can waste up to the per-provider timeout. The default DoH set now contains 29 endpoints (28 public and Shecan Iran); installer validation, CI tests, and documentation are synchronized.

- Made UDP, TCP, DoT, DoH, and Iranian DNS result handling independent: any category may fail without aborting the remaining tests or combined report.
- Combined report now includes up to two successful resolvers per category, sorted by average latency; one success is sufficient, and an all-failed run writes a valid zero-row report.
- DoH module now exports failed-provider rows and completes normally when every DoH endpoint is unavailable, allowing other protocol results to be reported.
- Added mocked coverage for partial-category failures, a single successful resolver, and a fully failed run.
- Added automatic, one-time `apk update` when a required runtime utility is missing on APK-based routers; no package upgrades are performed, and failures stop before v1 migration or file replacement.
- Added markerless AX3600 v1 migration recognition using the known v1 script/report path and matching command symlink, while preserving unrelated paths.
- Documented ImmortalWrt 25.12.x APK behavior and architecture-aware package resolution through the router's configured feeds.

- Reworked the GitHub README with project badges, a table of contents, feature overview, requirements, copy-ready install and uninstall commands, v1-to-v2 migration details, benchmark methodology, safety notes, and project file guide.
- Hardened the v2 installer with preflight validation, conflict detection, staged file replacement, timestamped backups, and rollback when installation or the post-install check fails.
- Prevented the installer from replacing unrelated command files, command symlinks, dashboard files, or symlinked script targets.
- Hardened the uninstaller so it removes only files carrying the expected v2 identity markers and preserves unrelated paths.
- Expanded lifecycle tests to cover rollback and backup behavior.
- Documented measurement limitations, endpoint drift, and package-preservation behavior.

## 2.0.0

- Added separate v2 benchmark command and installation paths.
- Added public UDP/TCP, Iranian UDP/TCP, DNS-over-TLS, and DNS-over-HTTPS testing.
- Added a fixed ten-row combined report and SSH login dashboard.
- Added pre-check, version, help, installer, uninstaller, and mocked CI tests.
