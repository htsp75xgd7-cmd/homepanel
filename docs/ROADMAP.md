# Phase 2 Checklist

- [x] A — Capture the existing working tree and build the ARM32 baseline. Local branch `feature/homepanel-phase-2` starts from `cfb94d4`. Recoverable Git stash snapshot `25d590232a0db4a8c7ca0d7c8c39f0911fde56` includes the pending Android toolchain changes. It excludes local secrets and build outputs.
- [x] A — Verify fork branding, update-feed defaults, and ARM32 APK. Targeted update and splash tests pass. The APK label is Homepanel; the package and signing configuration are unchanged.
- [x] B — Implement native Clockboard, local HA calendar/weather, night schedule, pixel shifting and settings. The targeted tests and signed ARM32 build pass.
- [ ] B — Validate the new APK on the MB1001 with a live local HA session, including daylight/night brightness restoration, calendar/weather and touch dismissal. Installing the APK requires explicit approval.
- Baseline test debt: full Flutter suite has 155 passes and one pre-existing FanCard/ListTile assertion failure. Analysis reports informational findings only.
- [ ] C — Native camera motion engine, lifecycle coordination and reference-device testing.
- [ ] D — Native kiosk management, boot and local Device Owner removal with reviewed recovery.
- [ ] E — Device sensors, authenticated controls and integration compatibility.
- [ ] F — Low-RAM optimizations and testing with WAN and Google Play Services unavailable.
- [ ] G — Full verification, ARM32 release and updated operating documentation.

Keep gates in order. A successful build establishes compilation and ABI compatibility; it cannot establish physical-device behavior by itself.

## Homepanel Studio

- [x] Add local versioned configuration snapshots, migration and a validated import boundary. See [Configuration](CONFIGURATION.md).
- [ ] Homepanel Studio web interface inside Home Assistant.
- [ ] Central configuration management for multiple independently managed tablets.
- [ ] WYSIWYG dashboard editor with drag and drop.
- [ ] Dashboard preview, revision history and rollback.
- [ ] Authenticated on-demand camera streaming and snapshots.
- [ ] Mandatory visible privacy indicators whenever Homepanel uses the camera.
- [ ] Shared native camera acquisition service for motion, streaming and snapshots.

Camera streaming and the Studio web interface are future work. Remote camera use must remain subject to local consent and supported system permissions.
