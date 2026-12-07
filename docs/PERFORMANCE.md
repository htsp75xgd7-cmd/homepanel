# Performance

Target the MB1001 with 2 GB RAM and ARM32. Hardware targets are touch feedback below 100 ms, typical room changes below 250 ms, at least 30 FPS in normal interactions, and less than 200 MiB PSS. These are targets awaiting measurement.

The existing app bundles fonts and room graphics and manages entity updates in Dart. A configurable low-RAM mode, rendering limits, and soak testing are planned. On hardware, measure foreground and screensaver PSS separately and compare camera use, UI latency, and reconnect behavior over time.
