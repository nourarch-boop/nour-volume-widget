# Nour Volume — KDE Plasma 6 Desktop Widget

A transparent KDE Plasma 6 desktop widget combining a **backlit rotary volume knob** with a **translucent outlined sound bars audio visualizer** and floating peak caps.

## Features
- **Backlit Rotary Volume Knob**: Drag vertically/horizontally or scroll to adjust volume, middle-click or press `M` to mute, multiple watch-dial ruler styles and colour themes, plus optional Nour Sound EQ physical speaker sync.
- **Translucent Sound Bars Visualizer**:
  - Real-time PipeWire / PulseAudio desktop audio FFT spectrum (`@DEFAULT_MONITOR@`) via a lightweight built-in C daemon (`soundbars-audio`) that auto-starts on demand and exits cleanly when unused.
  - Translucent glass-filled outlined bars with floating pill peak caps (hold + gravity physics).
  - Smoothly transitions to a subtle rolling idle wave when silent or muted.
  - Three layout placements: **Bottom Strip**, **Right Column (under volume readout)**, or **Background (behind knob & readout)**.
  - Colour modes: **Glass White**, **Match Knob Theme**, or **Custom Color**.
- **100% Transparent Desktop Widget** (`NoBackground`) with optional translucent card backdrop.

---

## Install on Nobara OS / Fedora (KDE Plasma 6)

1. Install build & Qt6 WebSockets dependencies:
   ```bash
   sudo dnf install gcc make pulseaudio-libs-devel fftw-devel qt6-qtwebsockets
   ```
2. Clone and run the installer:
   ```bash
   git clone https://github.com/nourarch-boop/nour-volume-widget.git
   cd nour-volume-widget
   ./install.sh
   ```

## Install on CachyOS / Arch Linux (KDE Plasma 6)

1. Install dependencies:
   ```bash
   sudo pacman -S base-devel pipewire-pulse fftw qt6-websockets
   ```
2. Clone and run the installer:
   ```bash
   git clone https://github.com/nourarch-boop/nour-volume-widget.git
   cd nour-volume-widget
   ./install.sh
   ```

## Add to Desktop
1. **Right-click your desktop → Add or Manage Widgets…**
2. Search for **Nour Volume** and drag it onto your desktop.
3. **Right-click the widget → Configure Nour Volume…** to customize both the **General** (knob & theme) and **Sound Bars** tabs.

If upgrading an existing installation, reload Plasma once so it picks up the new QML and config schema:
```bash
systemctl --user restart plasma-plasmashell.service
```
