# Configuration

Homepanel owns one versioned configuration snapshot per installation. The existing stable device ID identifies the installation to Home Assistant and binds imported proposals to one tablet. Application settings reset keeps the identifier. Android uninstall or removal of all app data removes that installation's identity.

## Schema and ownership

The JSON envelope contains `schemaVersion`, `deviceId`, `revision`, and three typed sections:

| Section | Current settings | Future schema work |
| --- | --- | --- |
| `device` | Screensaver mode and timeout, Clockboard layout, calendars and colors, weather, night mode, pixel shift, display brightness, fullscreen and keep-awake | Motion settings, boot and kiosk policy, sensors and low-RAM policy |
| `dashboard` | Smart row sorting | Layout, cards and visibility rules |
| `theme` | Color mode, transparency, animation speed, entrance animations and parallax | Shared design tokens |

The native camera-motion preference defaults to off. Milestone C must connect it to a local control and the native permission gate. Current room and card editors retain their existing formats. Extend the typed dashboard section when introducing Studio-managed layouts. Connection credentials, OS permissions, and Device Owner provisioning or revocation live outside the import schema.

## Validation, migration, and recovery

Startup imports the existing Clockboard and display preferences into schema 1 if no valid snapshot exists. The original preference keys remain available to older builds until an app settings reset. Serialized documents carry an explicit schema version. Add forward migrations for new schema versions and test migration before expanding the schema.

`ConfigurationStore` serializes writes. It validates a complete candidate, writes the last-known-good and current snapshots using same-directory atomic file replacement, then publishes one change to runtime listeners. Invalid proposals or failed writes leave the active snapshot unchanged. Startup recovers a valid previous snapshot if the current file fails validation. An older app can display the previous configuration after a downgrade and refuses to overwrite a newer schema. Snapshots are private application files and available offline.

## Future remote delivery

A future authenticated Studio transport can submit a proposal with `schemaVersion`, `deviceId` and `baseRevision`. It can include complete `theme`, `dashboard` and `clockboard` sections. Unknown fields, invalid values, stale revisions and proposals for another device are rejected. The proposal cannot change the device section, credentials, permissions, camera activation, Device Owner or kiosk recovery. A validated proposal is merged with the current local snapshot and persisted through the same transaction path.

No network configuration endpoint or Studio web interface exists yet. The local configuration store exposes the validated import boundary only. Any future transport must authenticate the sender and authorize it for the target device before calling that boundary.
