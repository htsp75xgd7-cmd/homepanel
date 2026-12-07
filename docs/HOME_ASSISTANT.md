# Home Assistant

Onboarding discovers Home Assistant on the LAN or accepts an address, then authenticates directly with the server. REST and the authenticated WebSocket use the same local credentials. The app stores the access token in Android secure storage via Flutter Secure Storage.

For the existing optional integration, copy `custom_components/koti` into the HA configuration directory and restart Home Assistant. The panel advertises itself on the LAN. Keep its discovery protocol and integration domain compatible where practical.

**Known limitation:** the inherited Koti device HTTP API on port 8127 has no transport-level authentication. Keep the existing service on a trusted LAN and do not forward its port or expose it across untrusted networks. Authentication for remote management must be implemented and approved before adding new remote controls. Sensor and command changes are tracked under Milestone E.
