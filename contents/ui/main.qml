import QtQuick
import QtQuick.Layouts
import QtQuick.Controls as QQC2
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.private.volume as Vol
import "Themes.js" as Themes

PlasmoidItem {
    id: root

    readonly property bool staleZeroConfig: (
        (Plasmoid.configuration.barsFillOpacity === undefined || Plasmoid.configuration.barsFillOpacity === 0) &&
        (Plasmoid.configuration.barsBorderOpacity === undefined || Plasmoid.configuration.barsBorderOpacity === 0) &&
        (Plasmoid.configuration.barsBorderWidth === undefined || Plasmoid.configuration.barsBorderWidth === 0)
    )
    readonly property bool showSoundBars: Plasmoid.configuration.showSoundBars !== undefined ? Plasmoid.configuration.showSoundBars : true
    readonly property string barsPlacement: Plasmoid.configuration.barsPlacement || "bottom"
    readonly property int barsHeight: Math.max(24, Math.min(200, (staleZeroConfig || !Plasmoid.configuration.barsHeight) ? 58 : Plasmoid.configuration.barsHeight))
    readonly property int barsCount: Math.max(8, Math.min(128, (staleZeroConfig || !Plasmoid.configuration.barsCount) ? 40 : Plasmoid.configuration.barsCount))
    readonly property real barsGapRatio: Math.max(0.05, Math.min(0.65, ((staleZeroConfig || Plasmoid.configuration.barsSpacingRatio === undefined) ? 30 : Plasmoid.configuration.barsSpacingRatio) / 100.0))
    readonly property int barsRadius: Math.max(0, Math.min(16, (staleZeroConfig || Plasmoid.configuration.barsRadius === undefined) ? 3 : Plasmoid.configuration.barsRadius))
    readonly property int barsMinHeight: Math.max(2, Math.min(32, (staleZeroConfig || !Plasmoid.configuration.barsMinHeight) ? 6 : Plasmoid.configuration.barsMinHeight))
    readonly property int barsColorMode: Plasmoid.configuration.barsColorMode !== undefined ? Plasmoid.configuration.barsColorMode : 0
    readonly property string barsCustomColor: Plasmoid.configuration.barsCustomColor || "#ffffff"
    readonly property real barsFillAlpha: Math.max(0.0, Math.min(1.0, (staleZeroConfig ? 16 : (Plasmoid.configuration.barsFillOpacity !== undefined ? Plasmoid.configuration.barsFillOpacity : 16)) / 100.0))
    readonly property real barsBorderAlpha: Math.max(0.0, Math.min(1.0, (staleZeroConfig ? 42 : (Plasmoid.configuration.barsBorderOpacity !== undefined ? Plasmoid.configuration.barsBorderOpacity : 42)) / 100.0))
    readonly property int barsBorderWidth: Math.max(0, Math.min(4, staleZeroConfig ? 1 : (Plasmoid.configuration.barsBorderWidth !== undefined ? Plasmoid.configuration.barsBorderWidth : 1)))
    readonly property bool barsUseGradient: staleZeroConfig ? true : (Plasmoid.configuration.barsUseGradient !== undefined ? Plasmoid.configuration.barsUseGradient : true)
    readonly property bool barsShowPeakCaps: staleZeroConfig ? true : (Plasmoid.configuration.barsShowPeakCaps !== undefined ? Plasmoid.configuration.barsShowPeakCaps : true)
    readonly property int barsCapHeight: Math.max(2, Math.min(12, (staleZeroConfig || !Plasmoid.configuration.barsCapHeight) ? 4 : Plasmoid.configuration.barsCapHeight))
    readonly property int barsCapGap: Math.max(1, Math.min(16, (staleZeroConfig || !Plasmoid.configuration.barsCapGap) ? 4 : Plasmoid.configuration.barsCapGap))
    readonly property int barsCapFallSpeed: Math.max(10, Math.min(100, (staleZeroConfig || !Plasmoid.configuration.barsCapFallSpeed) ? 50 : Plasmoid.configuration.barsCapFallSpeed))
    readonly property real barsSensitivity: Math.max(0.2, Math.min(3.0, ((staleZeroConfig || !Plasmoid.configuration.barsSensitivity) ? 100 : Plasmoid.configuration.barsSensitivity) / 100.0))
    readonly property real barsSmoothing: Math.max(0.0, Math.min(0.90, ((staleZeroConfig || Plasmoid.configuration.barsSmoothing === undefined) ? 42 : Plasmoid.configuration.barsSmoothing) / 100.0))
    readonly property bool barsIdleWaveEnabled: staleZeroConfig ? true : (Plasmoid.configuration.barsIdleWaveEnabled !== undefined ? Plasmoid.configuration.barsIdleWaveEnabled : true)
    readonly property real barsIdleWaveScale: Math.max(0.04, Math.min(0.80, ((staleZeroConfig || !Plasmoid.configuration.barsIdleWaveHeight) ? 26 : Plasmoid.configuration.barsIdleWaveHeight) / 100.0))
    readonly property real barsIdleWaveSpeed: Math.max(0.1, Math.min(2.5, ((staleZeroConfig || !Plasmoid.configuration.barsIdleWaveSpeed) ? 45 : Plasmoid.configuration.barsIdleWaveSpeed) / 45.0))
    readonly property int barsWsPort: Plasmoid.configuration.barsWsPort > 0 ? Plasmoid.configuration.barsWsPort : 47891

    readonly property bool hasBottomBars: showSoundBars && barsPlacement === "bottom"
    readonly property bool hasRightBars: showSoundBars && barsPlacement === "right" && !compactKnobOnly
    readonly property bool hasBackgroundBars: showSoundBars && barsPlacement === "background"

    width: compactKnobOnly
        ? (hasBottomBars ? 220 : 190)
        : (showSoundBars ? 420 : 356)
    height: compactKnobOnly
        ? (hasBottomBars ? (190 + barsHeight + 10) : 190)
        : (hasBottomBars ? (214 + barsHeight + 10) : 214)

    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: (Plasmoid.formFactor === PlasmaCore.Types.Horizontal || Plasmoid.formFactor === PlasmaCore.Types.Vertical)
        ? compactRepresentation
        : fullRepresentation
    switchWidth: 130
    switchHeight: 110

    readonly property string themeKey: Plasmoid.configuration.themeKey || "copper"
    readonly property string customColor: Plasmoid.configuration.customColor || "#ff7a59"
    readonly property real cardOpacity: Plasmoid.configuration.cardOpacity !== undefined ? Plasmoid.configuration.cardOpacity : 0.0
    readonly property bool showHaloGlow: Plasmoid.configuration.showHaloGlow === true
    readonly property string dialStyle: Plasmoid.configuration.dialStyle || "watchInside"
    readonly property bool showHeader: Plasmoid.configuration.showHeader !== undefined ? Plasmoid.configuration.showHeader : true
    readonly property bool showHint: Plasmoid.configuration.showHint !== undefined ? Plasmoid.configuration.showHint : true
    readonly property bool compactKnobOnly: Plasmoid.configuration.compactKnobOnly === true
    readonly property int wheelStepPct: Math.max(1, Math.min(15, Plasmoid.configuration.wheelStep || 2))
    readonly property bool syncPhysicalSpeaker: Plasmoid.configuration.syncPhysicalSpeaker !== undefined ? Plasmoid.configuration.syncPhysicalSpeaker : true

    readonly property var activeTheme: Themes.resolveTheme(themeKey, customColor)
    readonly property color resolvedBarsColor: {
        if (barsColorMode === 1) {
            return Qt.color(activeTheme.arc);
        }
        if (barsColorMode === 2) {
            return Qt.color(barsCustomColor);
        }
        return "#ffffff";
    }

    // Audio backend via Plasma's native PulseAudio / PipeWire volume module
    readonly property var defaultSink: Vol.PreferredDevice.sink
    property var physicalSink: null

    readonly property Vol.SinkModel sinkModel: Vol.SinkModel {
        id: sinkModel
    }

    Instantiator {
        id: sinkTracker
        model: sinkModel
        delegate: QtObject {
            readonly property var sinkObj: model ? model.PulseObject : null
        }
        onObjectAdded: root.refreshPhysicalSink()
        onObjectRemoved: root.refreshPhysicalSink()
    }

    onDefaultSinkChanged: refreshPhysicalSink()
    onSyncPhysicalSpeakerChanged: refreshPhysicalSink()
    Component.onCompleted: refreshPhysicalSink()

    function refreshPhysicalSink() {
        var best = null;
        var fallback = null;
        for (var i = 0; i < sinkTracker.count; i++) {
            var item = sinkTracker.objectAt(i);
            if (!item || !item.sinkObj) {
                continue;
            }
            var s = item.sinkObj;
            var nm = String(s.name || "");
            if (!nm || nm === "auto_null" || nm === "nour_sound_sink" || nm === "nour_sound_output") {
                continue;
            }
            if (!fallback) {
                fallback = s;
            }
            // Prefer active Bluetooth soundbar/speaker (matches Nour Multimedia's target speaker)
            if (nm.indexOf("bluez") !== -1) {
                best = s;
                break;
            }
        }
        root.physicalSink = best || fallback;
    }

    readonly property bool defaultIsNourVirtual: defaultSink !== null && defaultSink !== undefined && String(defaultSink.name || "") === "nour_sound_sink"
    readonly property var activeSink: (syncPhysicalSpeaker && defaultIsNourVirtual && physicalSink) ? physicalSink : defaultSink
    readonly property bool sinkAvailable: activeSink !== null && activeSink !== undefined && String(activeSink.name || "") !== "auto_null"

    // Live reactive volume (0.0 .. 1.0) and mute state
    readonly property real liveVolume: {
        if (!sinkAvailable || !Vol.PulseAudio.NormalVolume) {
            return 0.0;
        }
        return Math.max(0.0, Math.min(1.0, activeSink.volume / Vol.PulseAudio.NormalVolume));
    }
    readonly property bool isMuted: sinkAvailable ? Boolean(activeSink.muted) : false
    readonly property int volumePercent: Math.round(displayVolume * 100)
    readonly property string deviceLabel: {
        if (!sinkAvailable) {
            return i18n("No audio output");
        }
        return activeSink.description || activeSink.name || i18n("System output");
    }

    // Smooth immediate feedback while dragging
    property bool userDragging: false
    property real dragVolume: 0.5
    readonly property real displayVolume: userDragging ? dragVolume : liveVolume

    function applyVolume(frac, isDragging) {
        var clamped = Math.max(0.0, Math.min(1.0, frac));
        root.userDragging = isDragging;
        root.dragVolume = clamped;
        if (!sinkAvailable) {
            return;
        }
        if (activeSink.muted && clamped > 0.001) {
            activeSink.muted = false;
        }
        activeSink.volume = Math.round(clamped * Vol.PulseAudio.NormalVolume);
    }

    function stepVolume(deltaPct) {
        var next = Math.max(0.0, Math.min(1.0, displayVolume + deltaPct / 100.0));
        applyVolume(next, false);
    }

    function toggleMute() {
        if (!sinkAvailable) {
            return;
        }
        activeSink.muted = !activeSink.muted;
    }

    toolTipMainText: root.isMuted
        ? i18n("Volume Muted")
        : i18n("Volume: %1%", root.volumePercent)
    toolTipSubText: root.deviceLabel

    // Compact representation (when placed in a panel)
    compactRepresentation: Item {
        id: compactItem
        implicitWidth: 36
        implicitHeight: 36

        VolumeKnob {
            anchors.centerIn: parent
            width: Math.min(parent.width, parent.height)
            height: width
            value: root.displayVolume
            muted: root.isMuted
            glowColor: root.activeTheme.glow
            edgeColor: root.activeTheme.edge
            arcColor: root.activeTheme.arc
            showHaloGlow: root.showHaloGlow
            dialStyle: "none"
            interactive: false
        }

        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.LeftButton | Qt.MiddleButton
            cursorShape: Qt.PointingHandCursor
            onClicked: function(mouse) {
                if (mouse.button === Qt.MiddleButton) {
                    root.toggleMute();
                } else {
                    root.expanded = !root.expanded;
                }
            }
            onWheel: function(wheel) {
                var dir = wheel.angleDelta.y > 0 ? 1 : (wheel.angleDelta.y < 0 ? -1 : 0);
                if (dir !== 0) {
                    root.stepVolume(dir * root.wheelStepPct);
                }
            }
        }
    }

    // Full desktop widget representation
    fullRepresentation: Item {
        id: fullItem

        Layout.minimumWidth: root.compactKnobOnly ? 140 : 280
        Layout.minimumHeight: root.compactKnobOnly
            ? (root.hasBottomBars ? 180 : 140)
            : (root.hasBottomBars ? 210 : 176)
        Layout.preferredWidth: root.compactKnobOnly
            ? (root.hasBottomBars ? 220 : 190)
            : (root.showSoundBars ? 420 : 356)
        Layout.preferredHeight: root.compactKnobOnly
            ? (root.hasBottomBars ? (190 + root.barsHeight + 10) : 190)
            : (root.hasBottomBars ? (214 + root.barsHeight + 10) : 214)

        focus: true
        Keys.onUpPressed: root.stepVolume(root.wheelStepPct)
        Keys.onRightPressed: root.stepVolume(root.wheelStepPct)
        Keys.onDownPressed: root.stepVolume(-root.wheelStepPct)
        Keys.onLeftPressed: root.stepVolume(-root.wheelStepPct)
        Keys.onPressed: function(event) {
            if (event.key === Qt.Key_M) {
                root.toggleMute();
                event.accepted = true;
            }
        }

        // Scroll anywhere on the card to adjust volume, middle-click to mute
        MouseArea {
            anchors.fill: parent
            acceptedButtons: Qt.MiddleButton
            onClicked: root.toggleMute()
            onWheel: function(wheel) {
                var dir = wheel.angleDelta.y > 0 ? 1 : (wheel.angleDelta.y < 0 ? -1 : 0);
                if (dir !== 0) {
                    root.stepVolume(dir * root.wheelStepPct);
                }
            }
        }

        // Nour Multimedia card container (transparent by default when cardOpacity == 0)
        Rectangle {
            id: card
            anchors.fill: parent
            radius: 16
            clip: root.cardOpacity > 0.01
            color: root.cardOpacity > 0.01 ? Themes.withAlphaHex(Themes.PALETTE.card, root.cardOpacity) : "transparent"
            border.width: root.cardOpacity > 0.01 ? 1 : 0
            border.color: root.cardOpacity > 0.01 ? Themes.withAlphaHex(Themes.PALETTE.cardBorder, Math.min(1.0, root.cardOpacity + 0.15)) : "transparent"

            // Placement 3: Background bars softly rising along the bottom behind the knob & readout
            SoundBars {
                id: bgSoundBars
                visible: root.hasBackgroundBars
                active: visible
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.bottom: parent.bottom
                anchors.leftMargin: root.cardOpacity > 0.01 ? 8 : 0
                anchors.rightMargin: root.cardOpacity > 0.01 ? 8 : 0
                anchors.bottomMargin: root.cardOpacity > 0.01 ? 4 : 0
                height: Math.min(parent.height - 8, Math.max(root.barsHeight, Math.round(parent.height * 0.42)))
                muted: root.isMuted
                barCount: root.barsCount
                gapRatio: root.barsGapRatio
                barRadius: root.barsRadius
                minBarHeight: root.barsMinHeight
                baseColor: root.resolvedBarsColor
                fillAlpha: root.barsFillAlpha
                borderAlpha: root.barsBorderAlpha
                borderWidth: root.barsBorderWidth
                useFillGradient: root.barsUseGradient
                showPeakCaps: root.barsShowPeakCaps
                capHeight: root.barsCapHeight
                capGap: root.barsCapGap
                capFallSpeed: root.barsCapFallSpeed
                sensitivity: root.barsSensitivity
                smoothingFactor: root.barsSmoothing
                idleWaveEnabled: root.barsIdleWaveEnabled
                idleWaveScale: root.barsIdleWaveScale
                idleWaveSpeed: root.barsIdleWaveSpeed
                wsPort: root.barsWsPort
            }

            // Compact knob-only layout (optionally with sound bars directly underneath)
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 12
                spacing: 8
                visible: root.compactKnobOnly

                Item {
                    Layout.fillWidth: true
                    Layout.fillHeight: true

                    VolumeKnob {
                        anchors.centerIn: parent
                        width: Math.min(parent.width, parent.height)
                        height: width
                        value: root.displayVolume
                        muted: root.isMuted
                        glowColor: root.activeTheme.glow
                        edgeColor: root.activeTheme.edge
                        arcColor: root.activeTheme.arc
                        showHaloGlow: root.showHaloGlow
                        dialStyle: root.dialStyle
                        wheelStep: root.wheelStepPct / 100.0
                        onVolumeEdited: function(v, dragging) { root.applyVolume(v, dragging); }
                        onMuteToggled: root.toggleMute()
                    }
                }

                SoundBars {
                    id: compactBottomBars
                    visible: root.compactKnobOnly && root.hasBottomBars
                    active: visible
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.barsHeight
                    Layout.minimumHeight: 28
                    muted: root.isMuted
                    barCount: Math.max(12, Math.round(root.barsCount * 0.6))
                    gapRatio: root.barsGapRatio
                    barRadius: root.barsRadius
                    minBarHeight: root.barsMinHeight
                    baseColor: root.resolvedBarsColor
                    fillAlpha: root.barsFillAlpha
                    borderAlpha: root.barsBorderAlpha
                    borderWidth: root.barsBorderWidth
                    useFillGradient: root.barsUseGradient
                    showPeakCaps: root.barsShowPeakCaps
                    capHeight: root.barsCapHeight
                    capGap: root.barsCapGap
                    capFallSpeed: root.barsCapFallSpeed
                    sensitivity: root.barsSensitivity
                    smoothingFactor: root.barsSmoothing
                    idleWaveEnabled: root.barsIdleWaveEnabled
                    idleWaveScale: root.barsIdleWaveScale
                    idleWaveSpeed: root.barsIdleWaveSpeed
                    wsPort: root.barsWsPort
                }
            }

            // Full Nour Multimedia Volume Card layout
            ColumnLayout {
                anchors.fill: parent
                anchors.leftMargin: 20
                anchors.rightMargin: 20
                anchors.topMargin: 14
                anchors.bottomMargin: root.hasBottomBars ? 12 : 16
                spacing: 8
                visible: !root.compactKnobOnly

                // Header row: Eyebrow + Mute pill button
                RowLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: false
                    Layout.alignment: Qt.AlignTop
                    spacing: 8
                    visible: root.showHeader

                    Text {
                        text: i18n("SOUND VOLUME")
                        color: root.cardOpacity < 0.4 ? Themes.PALETTE.text2 : Themes.PALETTE.muted
                        style: root.cardOpacity < 0.4 ? Text.Raised : Text.Normal
                        styleColor: "#99000000"
                        font.family: "Noto Sans"
                        font.pixelSize: 11
                        font.weight: Font.DemiBold
                        font.letterSpacing: 1.7
                        elide: Text.ElideRight
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                    }

                    Rectangle {
                        id: muteBtn
                        implicitWidth: muteLabel.implicitWidth + 28
                        implicitHeight: muteLabel.implicitHeight + 12
                        Layout.alignment: Qt.AlignVCenter
                        radius: 8
                        color: root.isMuted
                            ? Themes.withAlphaHex(muteMouse.containsMouse ? Themes.PALETTE.onHover : Themes.PALETTE.on, root.cardOpacity < 0.4 ? 0.85 : 1.0)
                            : Themes.withAlphaHex(muteMouse.containsMouse ? Themes.PALETTE.buttonHover : Themes.PALETTE.button, root.cardOpacity < 0.4 ? 0.55 : 1.0)
                        border.width: 1
                        border.color: root.isMuted ? Themes.PALETTE.onBorder : Themes.withAlphaHex(Themes.PALETTE.buttonBorder, root.cardOpacity < 0.4 ? 0.8 : 1.0)

                        Text {
                            id: muteLabel
                            anchors.centerIn: parent
                            text: root.isMuted ? i18n("Muted") : i18n("Mute")
                            color: root.isMuted ? "#ffffff" : Themes.PALETTE.text2
                            font.family: "Noto Sans"
                            font.pixelSize: 13
                        }

                        MouseArea {
                            id: muteMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleMute()
                        }
                    }
                }

                // Main content row: Large backlit knob + serif readout & hint (or right-side bars)
                RowLayout {
                    id: bodyRow
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 18

                    readonly property real knobSize: Math.max(96, Math.min(height, width * 0.50))

                    VolumeKnob {
                        id: mainKnob
                        Layout.preferredWidth: bodyRow.knobSize
                        Layout.preferredHeight: bodyRow.knobSize
                        Layout.minimumWidth: 96
                        Layout.minimumHeight: 96
                        Layout.alignment: Qt.AlignVCenter
                        value: root.displayVolume
                        muted: root.isMuted
                        glowColor: root.activeTheme.glow
                        edgeColor: root.activeTheme.edge
                        arcColor: root.activeTheme.arc
                        showHaloGlow: root.showHaloGlow
                        dialStyle: root.dialStyle
                        wheelStep: root.wheelStepPct / 100.0
                        onVolumeEdited: function(v, dragging) { root.applyVolume(v, dragging); }
                        onMuteToggled: root.toggleMute()
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.topMargin: Math.max(2, Math.round((bodyRow.height - bodyRow.knobSize) / 2) + 4)
                        spacing: 6

                        RowLayout {
                            Layout.fillWidth: true
                            Layout.fillHeight: false
                            spacing: 4

                            Text {
                                text: String(root.volumePercent)
                                color: root.isMuted ? Themes.PALETTE.muted : Themes.PALETTE.text
                                style: root.cardOpacity < 0.4 ? Text.Raised : Text.Normal
                                styleColor: "#99000000"
                                font.family: "Noto Serif Display"
                                font.pixelSize: Math.max(36, Math.round(bodyRow.knobSize * 0.36))
                                lineHeight: 0.92
                                Layout.alignment: Qt.AlignVCenter
                            }

                            Text {
                                text: "%"
                                color: root.cardOpacity < 0.4 ? Themes.PALETTE.text2 : Themes.PALETTE.muted
                                style: root.cardOpacity < 0.4 ? Text.Raised : Text.Normal
                                styleColor: "#99000000"
                                font.family: "Noto Sans"
                                font.pixelSize: Math.max(14, Math.round(bodyRow.knobSize * 0.115))
                                Layout.alignment: Qt.AlignVCenter
                                Layout.leftMargin: 4
                            }

                            Item { Layout.fillWidth: true }
                        }

                        Text {
                            visible: root.showHint && !root.hasRightBars
                            Layout.fillWidth: true
                            text: root.isMuted
                                ? i18n("%1 (muted). Click Mute or scroll to unmute.", root.deviceLabel)
                                : i18n("%1. Drag the knob up or down, or scroll.", root.deviceLabel)
                            color: root.cardOpacity < 0.4 ? Themes.PALETTE.text2 : Themes.PALETTE.muted
                            style: root.cardOpacity < 0.4 ? Text.Raised : Text.Normal
                            styleColor: "#99000000"
                            font.family: "Noto Sans"
                            font.pixelSize: Math.max(12, Math.min(15, Math.round(bodyRow.knobSize * 0.08)))
                            wrapMode: Text.WordWrap
                            maximumLineCount: 3
                            elide: Text.ElideRight
                        }

                        // Placement 2: Compact right-column bars directly underneath the volume readout
                        SoundBars {
                            id: rightSoundBars
                            visible: root.hasRightBars
                            active: visible
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.minimumHeight: 36
                            Layout.maximumHeight: Math.max(48, root.barsHeight + 24)
                            muted: root.isMuted
                            barCount: Math.max(12, Math.round(root.barsCount * 0.55))
                            gapRatio: root.barsGapRatio
                            barRadius: root.barsRadius
                            minBarHeight: root.barsMinHeight
                            baseColor: root.resolvedBarsColor
                            fillAlpha: root.barsFillAlpha
                            borderAlpha: root.barsBorderAlpha
                            borderWidth: root.barsBorderWidth
                            useFillGradient: root.barsUseGradient
                            showPeakCaps: root.barsShowPeakCaps
                            capHeight: root.barsCapHeight
                            capGap: root.barsCapGap
                            capFallSpeed: root.barsCapFallSpeed
                            sensitivity: root.barsSensitivity
                            smoothingFactor: root.barsSmoothing
                            idleWaveEnabled: root.barsIdleWaveEnabled
                            idleWaveScale: root.barsIdleWaveScale
                            idleWaveSpeed: root.barsIdleWaveSpeed
                            wsPort: root.barsWsPort
                        }

                        Item {
                            Layout.fillHeight: true
                            visible: !root.hasRightBars
                        }
                    }
                }

                // Placement 1 (Default): Full-width translucent sound bars strip below the knob & readout
                SoundBars {
                    id: bottomSoundBars
                    visible: !root.compactKnobOnly && root.hasBottomBars
                    active: visible
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.barsHeight
                    Layout.minimumHeight: 28
                    muted: root.isMuted
                    barCount: root.barsCount
                    gapRatio: root.barsGapRatio
                    barRadius: root.barsRadius
                    minBarHeight: root.barsMinHeight
                    baseColor: root.resolvedBarsColor
                    fillAlpha: root.barsFillAlpha
                    borderAlpha: root.barsBorderAlpha
                    borderWidth: root.barsBorderWidth
                    useFillGradient: root.barsUseGradient
                    showPeakCaps: root.barsShowPeakCaps
                    capHeight: root.barsCapHeight
                    capGap: root.barsCapGap
                    capFallSpeed: root.barsCapFallSpeed
                    sensitivity: root.barsSensitivity
                    smoothingFactor: root.barsSmoothing
                    idleWaveEnabled: root.barsIdleWaveEnabled
                    idleWaveScale: root.barsIdleWaveScale
                    idleWaveSpeed: root.barsIdleWaveSpeed
                    wsPort: root.barsWsPort
                }
            }
        }
    }
}
