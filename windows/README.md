# Nour Volume — Windows desktop widget

Native x64 Windows 10/11 port of the Nour Volume KDE Plasma 6 widget (GPL-3.0-or-later). The Linux files remain unchanged.

The WPF renderer follows the original QML canvas geometry, 270° dial, metallic gradients, red LED rings, four scale styles plus ruler-free mode, 14 colour themes, transparent optional card, original panel dimensions and animated translucent spectrum with peak caps. Noto Sans and Noto Serif Display are used when available; Windows Segoe UI and Georgia are fallbacks. The desktop window is independent of Explorer and is not injected into the Windows desktop shell.

## Build and install
From PowerShell in this directory:
```powershell
.\build.ps1
.\install.ps1
```
The build uses the built-in .NET Framework compiler and WPF, with no additional packages. The installer copies the compiled application to the current user's LocalAppData Programs directory, creates a Start menu shortcut with its own embedded icon, and starts the widget. Add `-StartWithWindows` to the install command to create a current-user startup shortcut.

## Controls
- Drag the knob vertically or horizontally, or scroll anywhere on the widget.
- Middle-click, M, or the Mute pill toggles mute. Arrow keys step the volume.
- Drag blank space (or Alt-drag the knob) to move the widget.
- Right-click for original colour and dial presets, compact and spectrum layouts, always-on-top mode, and configuration. All settings are saved to LocalAppData/Nour Volume/settings.xml.
- Use the tray icon to show or hide the widget and reopen its menu.
- “Audio capture status” reports the loopback connection status/error.

Windows Core Audio controls the default multimedia endpoint; the spectrum uses WASAPI loopback, 2048-sample Hann-window FFT and 64 logarithmic bands. No audio data is stored or sent over the network. Default-device changes reconnect automatically. KDE-specific virtual Nour Sound EQ sink routing is not replicated on Windows.

## Verification
```powershell
Start-Process -FilePath ".\bin\Nour Volume.exe" -ArgumentList @('--self-test', 'test-results.txt') -Wait
Start-Process -FilePath ".\bin\Nour Volume.exe" -ArgumentList @('--preview', 'preview.png') -Wait
```
The test checks the source design defaults, presets, bounds, FFT, dimensions, endpoint read and WASAPI loopback startup. Preview renders an idle spectrum without changing system volume. Live playback and device-switch behaviour should also be verified on the target desktop.
