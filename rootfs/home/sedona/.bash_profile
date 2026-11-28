# Launch Sedona TV automatically when the 'sedona' user logs in on tty1.
if [ -z "$WAYLAND_DISPLAY" ] && [ "$(tty)" = "/dev/tty1" ]; then
    exec /opt/sedona/bin/sedona-session
fi
