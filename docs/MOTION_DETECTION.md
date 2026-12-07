# Motion Detection

Local camera-based wake-up is planned for Milestone C. Existing Home Assistant motion entity cards do not use the tablet camera. Camera analysis will run in Kotlin during screensaver use only, with bounded luminance sampling and lightweight events to Flutter. Frames remain on-device and are discarded.

The camera permission and compatibility of the front-facing camera on the MB1001 must be tested before this feature can be marked verified. Touch remains the fallback.
