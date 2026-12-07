# Kiosk

The current app can keep the display awake, use immersive fullscreen, and open Android's Home app picker. To exit the launcher mode without internet, expose the system navigation bar using the screen edge, open Home app settings, and select the system launcher. The app's Display settings can also open the Home app picker when available.

**Do not provision Device Owner.** The current app can detect ownership when attempting reboot, but it does not yet expose a local removal flow. A release signed as a different app signer cannot update the installed owner, and ADB can only forcibly remove a test-only admin. Milestone D must implement a confirmed local removal function and verify the exit before provisioning is allowed. No root or system-wide immersive override should be required.
