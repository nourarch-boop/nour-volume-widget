import QtQuick
import QtWebSockets
import org.kde.plasma.plasma5support as Plasma5Support

Item {
    id: barsRoot

    property bool active: true
    property bool muted: false
    property bool previewMode: false

    property int barCount: 40
    property real gapRatio: 0.30
    property int barRadius: 3
    property int minBarHeight: 6

    property color baseColor: "#ffffff"
    property real fillAlpha: 0.16
    property real borderAlpha: 0.42
    property int borderWidth: 1
    property bool useFillGradient: true

    property bool showPeakCaps: true
    property int capHeight: 4
    property int capGap: 4
    property int capFallSpeed: 50

    property real sensitivity: 1.0
    property real smoothingFactor: 0.42

    property bool idleWaveEnabled: true
    property real idleWaveScale: 0.26
    property real idleWaveSpeed: 1.0
    property int wsPort: 47891

    readonly property int safeBarCount: Math.max(8, Math.min(128, barCount))
    readonly property real safeGapRatio: Math.max(0.05, Math.min(0.65, gapRatio))
    readonly property int safeBarRadius: Math.max(0, Math.min(20, barRadius))
    readonly property int safeMinBarHeight: Math.max(2, Math.min(36, minBarHeight))
    readonly property int safeCapHeight: Math.max(2, Math.min(14, capHeight))
    readonly property int safeCapGap: Math.max(1, Math.min(20, capGap))
    readonly property int safeCapFallSpeed: Math.max(10, Math.min(100, capFallSpeed))

    readonly property color barFillColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, fillAlpha)
    readonly property color barFillTopColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, Math.min(1.0, fillAlpha * 1.30))
    readonly property color barFillBottomColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, fillAlpha * 0.48)
    readonly property color barBorderColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, borderAlpha)
    readonly property color capFillColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, fillAlpha * 0.72)
    readonly property color capBorderColor: Qt.rgba(baseColor.r, baseColor.g, baseColor.b, Math.min(1.0, borderAlpha * 1.06))

    readonly property real topReserve: showPeakCaps ? (safeCapHeight + safeCapGap + 2) : 2
    readonly property real usableHeight: Math.max(6, height - topReserve - safeMinBarHeight)
    readonly property real slotWidth: width / Math.max(1, safeBarCount)
    readonly property real barWidth: Math.max(2, Math.floor(slotWidth * (1.0 - safeGapRatio)))
    readonly property real barOffsetX: (slotWidth - barWidth) * 0.5

    property bool audioActive: false
    property real liveBlend: 0.0
    property real silenceElapsed: 10.0
    property real idlePhase: 0.0
    property var rawBands: []
    property var barLevels: []
    property var capLevels: []
    property var capHolds: []
    property var capVels: []

    readonly property string daemonPath: {
        var url = Qt.resolvedUrl("../bin/soundbars-audio").toString();
        if (url.startsWith("file://")) {
            return decodeURIComponent(url.substring(7));
        }
        return url;
    }

    function resetArrays(n) {
        var b = new Array(n);
        var c = new Array(n);
        var h = new Array(n);
        var v = new Array(n);
        for (var i = 0; i < n; i++) {
            b[i] = 0.0;
            c[i] = 0.0;
            h[i] = 0.0;
            v[i] = 0.0;
        }
        barLevels = b;
        capLevels = c;
        capHolds = h;
        capVels = v;
    }

    onSafeBarCountChanged: resetArrays(safeBarCount)

    function ensureDaemonRunning() {
        if (previewMode || !active) {
            return;
        }
        var escaped = daemonPath.replace(/'/g, "'\\''");
        var cmd = "'" + escaped + "' --daemon --port " + wsPort;
        daemonLauncher.connectSource(cmd);
    }

    onActiveChanged: {
        if (previewMode) {
            return;
        }
        if (active) {
            ensureDaemonRunning();
            initialConnectTimer.restart();
        } else {
            reconnectTimer.stop();
            initialConnectTimer.stop();
            ws.active = false;
            audioActive = false;
        }
    }

    onWsPortChanged: {
        if (previewMode || !active) {
            return;
        }
        ws.active = false;
        ensureDaemonRunning();
        initialConnectTimer.restart();
    }

    Plasma5Support.DataSource {
        id: daemonLauncher
        engine: "executable"
        connectedSources: []
        onNewData: function (source, data) {
            disconnectSource(source);
        }
    }

    WebSocket {
        id: ws
        url: "ws://127.0.0.1:" + barsRoot.wsPort
        active: false

        onTextMessageReceived: function (message) {
            var parts = message.split(",");
            if (parts.length < 2) {
                return;
            }
            barsRoot.audioActive = (parts[0] === "1");
            var n = parts.length - 1;
            var arr = barsRoot.rawBands;
            if (!arr || arr.length !== n) {
                arr = new Array(n);
            }
            for (var i = 0; i < n; i++) {
                var val = parseFloat(parts[i + 1]);
                arr[i] = isNaN(val) ? 0.0 : val;
            }
            barsRoot.rawBands = arr;
        }

        onStatusChanged: {
            if (!barsRoot.active || barsRoot.previewMode) {
                return;
            }
            if (status === WebSocket.Error || status === WebSocket.Closed) {
                barsRoot.audioActive = false;
                reconnectTimer.restart();
            } else if (status === WebSocket.Open) {
                reconnectTimer.stop();
            }
        }
    }

    Timer {
        id: initialConnectTimer
        interval: 250
        repeat: false
        onTriggered: {
            if (barsRoot.active && !barsRoot.previewMode) {
                ws.active = true;
            }
        }
    }

    Timer {
        id: reconnectTimer
        interval: 2000
        repeat: false
        onTriggered: {
            if (barsRoot.active && !barsRoot.previewMode) {
                barsRoot.ensureDaemonRunning();
                ws.active = false;
                initialConnectTimer.restart();
            }
        }
    }

    Component.onCompleted: {
        resetArrays(safeBarCount);
        if (active && !previewMode) {
            ensureDaemonRunning();
            initialConnectTimer.start();
        }
    }

    Component.onDestruction: {
        ws.active = false;
    }

    Gradient {
        id: sharedGlassGradient
        GradientStop { position: 0.0; color: barsRoot.barFillTopColor }
        GradientStop { position: 1.0; color: barsRoot.barFillBottomColor }
    }

    Repeater {
        id: barsRepeater
        model: barsRoot.safeBarCount

        delegate: Item {
            id: slotItem
            required property int index

            x: Math.round(index * barsRoot.slotWidth + barsRoot.barOffsetX)
            y: 0
            width: barsRoot.barWidth
            height: barsRoot.height

            property real barLevel: 0.0
            property real capLevel: 0.0

            readonly property real barPx: Math.round(barsRoot.safeMinBarHeight + barLevel * barsRoot.usableHeight)
            readonly property real capBottomPx: Math.max(
                barPx + barsRoot.safeCapGap,
                Math.round(barsRoot.safeMinBarHeight + capLevel * barsRoot.usableHeight) + barsRoot.safeCapGap
            )

            Rectangle {
                id: barRect
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                height: Math.min(parent.height, slotItem.barPx)

                topLeftRadius: Math.min(barsRoot.safeBarRadius, width * 0.45)
                topRightRadius: Math.min(barsRoot.safeBarRadius, width * 0.45)
                bottomLeftRadius: Math.min(1, barsRoot.safeBarRadius)
                bottomRightRadius: Math.min(1, barsRoot.safeBarRadius)

                color: barsRoot.barFillColor
                gradient: barsRoot.useFillGradient ? sharedGlassGradient : null
                border.width: barsRoot.borderWidth
                border.color: barsRoot.barBorderColor
                antialiasing: true
            }

            Rectangle {
                id: capRect
                visible: barsRoot.showPeakCaps
                anchors.left: parent.left
                anchors.right: parent.right
                height: barsRoot.safeCapHeight
                y: Math.max(0, parent.height - slotItem.capBottomPx - height)

                radius: Math.min(height * 0.48, Math.max(1.5, barsRoot.safeBarRadius * 0.75))
                color: barsRoot.capFillColor
                border.width: barsRoot.borderWidth
                border.color: barsRoot.capBorderColor
                antialiasing: true
            }
        }
    }

    FrameAnimation {
        id: animLoop
        running: barsRoot.active && barsRoot.visible && barsRoot.width > 0 && barsRoot.height > 0

        onTriggered: {
            var dt = Math.min(frameTime, 0.05);
            if (dt <= 0) {
                dt = 1.0 / 60.0;
            }

            var count = barsRoot.safeBarCount;
            if (barsRoot.barLevels.length !== count) {
                barsRoot.resetArrays(count);
            }

            var isLiveNow = !barsRoot.previewMode && !barsRoot.muted && barsRoot.audioActive;
            if (isLiveNow) {
                barsRoot.silenceElapsed = 0.0;
                barsRoot.liveBlend = Math.min(1.0, barsRoot.liveBlend + dt * 7.5);
            } else {
                barsRoot.silenceElapsed += dt;
                if (barsRoot.silenceElapsed > 0.85) {
                    barsRoot.liveBlend = Math.max(0.0, barsRoot.liveBlend - dt * 1.15);
                }
            }

            barsRoot.idlePhase += dt * 1.85 * barsRoot.idleWaveSpeed;

            var src = barsRoot.rawBands;
            var srcLen = src ? src.length : 0;
            var liveBlend = barsRoot.liveBlend;
            var idleBlend = (barsRoot.previewMode || barsRoot.idleWaveEnabled) ? (1.0 - liveBlend) : 0.0;
            var sens = barsRoot.sensitivity;
            var idleScale = barsRoot.previewMode ? 0.62 : barsRoot.idleWaveScale;
            var phase = barsRoot.idlePhase;

            var baseSmooth = barsRoot.smoothingFactor;
            var attackAlpha = 1.0 - Math.pow(Math.max(0.02, baseSmooth * 0.45), dt * 60.0);
            var releaseAlpha = 1.0 - Math.pow(Math.max(0.08, 0.55 + baseSmooth * 0.40), dt * 60.0);

            var speedNorm = (barsRoot.safeCapFallSpeed - 10.0) / 90.0;
            var holdDuration = 0.22 - speedNorm * 0.14;
            var gravity = 0.55 + speedNorm * 2.20;

            var bars = barsRoot.barLevels;
            var caps = barsRoot.capLevels;
            var holds = barsRoot.capHolds;
            var vels = barsRoot.capVels;
            var denom = Math.max(1, count - 1);

            for (var i = 0; i < count; i++) {
                var liveVal = 0.0;
                if (srcLen > 1 && liveBlend > 0.001) {
                    var pos = (i * (srcLen - 1)) / denom;
                    var i0 = Math.floor(pos);
                    var i1 = Math.min(srcLen - 1, i0 + 1);
                    var frac = pos - i0;
                    liveVal = (src[i0] * (1.0 - frac) + src[i1] * frac) * sens;
                    if (liveVal > 1.0) {
                        liveVal = 1.0;
                    }
                }

                var idleVal = 0.0;
                if (idleBlend > 0.001) {
                    var u = i / denom;
                    var w1 = 0.5 + 0.5 * Math.sin(u * 10.5 - phase * 1.10);
                    var w2 = 0.5 + 0.5 * Math.sin(u * 17.5 + phase * 0.68 + 1.2);
                    var w3 = 0.5 + 0.5 * Math.sin(u * 5.0 - phase * 0.38 + 2.6);
                    var envelope = 0.72 + 0.28 * Math.sin(u * Math.PI);
                    idleVal = (0.48 * w1 + 0.30 * w2 + 0.22 * w3) * envelope * idleScale;
                }

                var target = liveVal * liveBlend + idleVal * idleBlend;

                var cur = bars[i];
                var alpha = (target > cur) ? attackAlpha : releaseAlpha;
                cur = cur + (target - cur) * alpha;
                if (cur < 0.0005) {
                    cur = 0.0;
                }
                bars[i] = cur;

                var cap = caps[i];
                if (cur >= cap) {
                    cap = cur;
                    holds[i] = holdDuration;
                    vels[i] = 0.0;
                } else if (holds[i] > 0.0) {
                    holds[i] -= dt;
                } else {
                    vels[i] += gravity * dt;
                    cap = Math.max(cur, cap - vels[i] * dt);
                }
                caps[i] = cap;

                var item = barsRepeater.itemAt(i);
                if (item) {
                    item.barLevel = cur;
                    item.capLevel = cap;
                }
            }
        }
    }
}
