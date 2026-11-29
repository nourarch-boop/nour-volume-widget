import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Dialogs
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Themes.js" as Themes

KCM.SimpleKCM {
    id: configPage

    property alias cfg_showSoundBars: enableBarsCheck.checked
    property string cfg_barsPlacement: "bottom"
    property alias cfg_barsHeight: barsHeightSpin.value
    property alias cfg_barsCount: barsCountSpin.value
    property alias cfg_barsSpacingRatio: spacingSlider.value
    property alias cfg_barsRadius: radiusSpin.value
    property alias cfg_barsMinHeight: minHeightSpin.value

    property alias cfg_barsColorMode: colorModeCombo.currentIndex
    property string cfg_barsCustomColor: "#ffffff"
    property alias cfg_barsFillOpacity: fillOpacitySlider.value
    property alias cfg_barsBorderOpacity: borderOpacitySlider.value
    property alias cfg_barsBorderWidth: borderWidthSpin.value
    property alias cfg_barsUseGradient: gradientCheck.checked

    property alias cfg_barsShowPeakCaps: peakCapsCheck.checked
    property alias cfg_barsCapHeight: capHeightSpin.value
    property alias cfg_barsCapGap: capGapSpin.value
    property alias cfg_barsCapFallSpeed: capFallSlider.value

    property alias cfg_barsSensitivity: sensitivitySlider.value
    property alias cfg_barsSmoothing: smoothingSlider.value

    property alias cfg_barsIdleWaveEnabled: idleWaveCheck.checked
    property alias cfg_barsIdleWaveHeight: idleHeightSlider.value
    property alias cfg_barsIdleWaveSpeed: idleSpeedSlider.value
    property alias cfg_barsWsPort: wsPortSpin.value

    function applyDefaults() {
        enableBarsCheck.checked = true;
        cfg_barsPlacement = "bottom";
        placementCombo.currentIndex = 0;
        barsHeightSpin.value = 58;
        barsCountSpin.value = 40;
        spacingSlider.value = 30;
        radiusSpin.value = 3;
        minHeightSpin.value = 6;
        colorModeCombo.currentIndex = 0;
        cfg_barsCustomColor = "#ffffff";
        fillOpacitySlider.value = 16;
        borderOpacitySlider.value = 42;
        borderWidthSpin.value = 1;
        gradientCheck.checked = true;
        peakCapsCheck.checked = true;
        capHeightSpin.value = 4;
        capGapSpin.value = 4;
        capFallSlider.value = 50;
        sensitivitySlider.value = 100;
        smoothingSlider.value = 42;
        idleWaveCheck.checked = true;
        idleHeightSlider.value = 26;
        idleSpeedSlider.value = 45;
        wsPortSpin.value = 47891;
    }

    // Recover automatically if Plasma had the pre-upgrade KConfig schema cached (all 0s)
    Timer {
        interval: 50
        running: true
        repeat: false
        onTriggered: {
            if (fillOpacitySlider.value === 0 && borderOpacitySlider.value === 0 && borderWidthSpin.value === 0) {
                configPage.applyDefaults();
            }
        }
    }

    readonly property var placementOptions: [
        { key: "bottom",     label: i18n("Bottom Strip (Below Knob + Volume)") },
        { key: "right",      label: i18n("Right Column (Under Volume Readout)") },
        { key: "background", label: i18n("Background (Behind Knob + Readout)") }
    ]

    readonly property var knobTheme: Themes.resolveTheme(
        (typeof plasmoid !== "undefined" && plasmoid && plasmoid.configuration && plasmoid.configuration.themeKey) ? plasmoid.configuration.themeKey : "copper",
        (typeof plasmoid !== "undefined" && plasmoid && plasmoid.configuration && plasmoid.configuration.customColor) ? plasmoid.configuration.customColor : "#ff7a59"
    )
    readonly property color previewBarColor: {
        if (cfg_barsColorMode === 1) {
            return Qt.color(knobTheme.arc);
        }
        if (cfg_barsColorMode === 2) {
            return Qt.color(cfg_barsCustomColor || "#ffffff");
        }
        return "#ffffff";
    }

    ColorDialog {
        id: colorDialog
        title: i18n("Choose Sound Bars Color")
        selectedColor: configPage.cfg_barsCustomColor || "#ffffff"
        onAccepted: {
            configPage.cfg_barsCustomColor = selectedColor.toString();
        }
    }

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        // Live animated preview of the translucent sound bars
        Rectangle {
            Kirigami.FormData.label: i18n("Preview:")
            implicitWidth: 320
            implicitHeight: 74
            radius: 10
            color: "#221d28"
            border.width: 1
            border.color: "#3d3346"

            SoundBars {
                anchors.fill: parent
                anchors.leftMargin: 10
                anchors.rightMargin: 10
                anchors.topMargin: 8
                anchors.bottomMargin: 6
                active: configPage.cfg_showSoundBars
                visible: configPage.cfg_showSoundBars
                previewMode: true
                barCount: Math.min(48, Math.max(8, configPage.cfg_barsCount))
                gapRatio: configPage.cfg_barsSpacingRatio / 100.0
                barRadius: configPage.cfg_barsRadius
                minBarHeight: configPage.cfg_barsMinHeight
                baseColor: configPage.previewBarColor
                fillAlpha: configPage.cfg_barsFillOpacity / 100.0
                borderAlpha: configPage.cfg_barsBorderOpacity / 100.0
                borderWidth: configPage.cfg_barsBorderWidth
                useFillGradient: configPage.cfg_barsUseGradient
                showPeakCaps: configPage.cfg_barsShowPeakCaps
                capHeight: configPage.cfg_barsCapHeight
                capGap: configPage.cfg_barsCapGap
                capFallSpeed: configPage.cfg_barsCapFallSpeed
                idleWaveEnabled: true
                idleWaveSpeed: Math.max(0.2, configPage.cfg_barsIdleWaveSpeed / 45.0)
            }

            QQC2.Label {
                anchors.centerIn: parent
                visible: !configPage.cfg_showSoundBars
                text: i18n("Sound bars disabled")
                opacity: 0.6
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Sound bars:")
            spacing: 12

            QQC2.CheckBox {
                id: enableBarsCheck
                checked: true
                text: i18n("Show live audio visualizer bars")
            }

            QQC2.Button {
                text: i18n("Reset Defaults")
                icon.name: "edit-undo"
                onClicked: configPage.applyDefaults()
            }
        }

        QQC2.ComboBox {
            id: placementCombo
            Kirigami.FormData.label: i18n("Placement:")
            enabled: enableBarsCheck.checked
            model: configPage.placementOptions
            textRole: "label"
            valueRole: "key"

            Component.onCompleted: {
                for (var i = 0; i < configPage.placementOptions.length; i++) {
                    if (configPage.placementOptions[i].key === configPage.cfg_barsPlacement) {
                        currentIndex = i;
                        break;
                    }
                }
            }

            onActivated: function(index) {
                if (index >= 0 && index < configPage.placementOptions.length) {
                    configPage.cfg_barsPlacement = configPage.placementOptions[index].key;
                }
            }
        }

        QQC2.SpinBox {
            id: barsHeightSpin
            Kirigami.FormData.label: i18n("Visualizer height (px):")
            enabled: enableBarsCheck.checked
            from: 28
            to: 180
            value: 58
            stepSize: 4
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Bars Geometry")
        }

        QQC2.SpinBox {
            id: barsCountSpin
            Kirigami.FormData.label: i18n("Number of bars:")
            enabled: enableBarsCheck.checked
            from: 12
            to: 96
            value: 40
            stepSize: 2
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Spacing between bars:")
            enabled: enableBarsCheck.checked
            QQC2.Slider {
                id: spacingSlider
                from: 10
                to: 60
                value: 30
                stepSize: 2
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(spacingSlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        QQC2.SpinBox {
            id: radiusSpin
            Kirigami.FormData.label: i18n("Top corner radius (px):")
            enabled: enableBarsCheck.checked
            from: 0
            to: 16
            value: 3
        }

        QQC2.SpinBox {
            id: minHeightSpin
            Kirigami.FormData.label: i18n("Minimum bar height (px):")
            enabled: enableBarsCheck.checked
            from: 2
            to: 28
            value: 6
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Translucent Glass Style")
        }

        QQC2.ComboBox {
            id: colorModeCombo
            Kirigami.FormData.label: i18n("Bar color:")
            enabled: enableBarsCheck.checked
            model: [
                i18n("Glass White (Default)"),
                i18n("Match Knob Theme"),
                i18n("Custom Color")
            ]
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Custom color:")
            visible: colorModeCombo.currentIndex === 2
            enabled: enableBarsCheck.checked
            spacing: 8

            QQC2.Button {
                implicitWidth: 38
                implicitHeight: 26
                background: Rectangle {
                    radius: 4
                    color: configPage.cfg_barsCustomColor || "#ffffff"
                    border.width: 1
                    border.color: Kirigami.Theme.disabledTextColor
                }
                onClicked: colorDialog.open()
            }

            QQC2.TextField {
                text: configPage.cfg_barsCustomColor || "#ffffff"
                implicitWidth: 100
                onEditingFinished: {
                    if (/^#[0-9a-fA-F]{6}$/.test(text.trim())) {
                        configPage.cfg_barsCustomColor = text.trim();
                    }
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Fill opacity:")
            enabled: enableBarsCheck.checked
            QQC2.Slider {
                id: fillOpacitySlider
                from: 0
                to: 100
                value: 16
                stepSize: 2
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(fillOpacitySlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Outline opacity:")
            enabled: enableBarsCheck.checked
            QQC2.Slider {
                id: borderOpacitySlider
                from: 0
                to: 100
                value: 42
                stepSize: 2
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(borderOpacitySlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        QQC2.SpinBox {
            id: borderWidthSpin
            Kirigami.FormData.label: i18n("Outline width (px):")
            enabled: enableBarsCheck.checked
            from: 0
            to: 4
            value: 1
        }

        QQC2.CheckBox {
            id: gradientCheck
            checked: true
            enabled: enableBarsCheck.checked
            text: i18n("Subtle vertical glass gradient fill")
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Floating Peak Caps")
        }

        QQC2.CheckBox {
            id: peakCapsCheck
            checked: true
            enabled: enableBarsCheck.checked
            text: i18n("Show floating pill caps above bars")
        }

        QQC2.SpinBox {
            id: capHeightSpin
            Kirigami.FormData.label: i18n("Cap height (px):")
            enabled: enableBarsCheck.checked && peakCapsCheck.checked
            from: 2
            to: 12
            value: 4
        }

        QQC2.SpinBox {
            id: capGapSpin
            Kirigami.FormData.label: i18n("Cap gap (px):")
            enabled: enableBarsCheck.checked && peakCapsCheck.checked
            from: 1
            to: 16
            value: 4
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Cap fall speed:")
            enabled: enableBarsCheck.checked && peakCapsCheck.checked
            QQC2.Slider {
                id: capFallSlider
                from: 10
                to: 100
                value: 50
                stepSize: 5
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(capFallSlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        Kirigami.Separator {
            Kirigami.FormData.isSection: true
            Kirigami.FormData.label: i18n("Audio & Idle Wave")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Audio sensitivity:")
            enabled: enableBarsCheck.checked
            QQC2.Slider {
                id: sensitivitySlider
                from: 30
                to: 250
                value: 100
                stepSize: 5
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(sensitivitySlider.value) + "%"
                Layout.minimumWidth: 42
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Animation smoothing:")
            enabled: enableBarsCheck.checked
            QQC2.Slider {
                id: smoothingSlider
                from: 0
                to: 85
                value: 42
                stepSize: 5
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(smoothingSlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        QQC2.CheckBox {
            id: idleWaveCheck
            checked: true
            enabled: enableBarsCheck.checked
            text: i18n("Show subtle rolling wave when silent")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Idle wave height:")
            enabled: enableBarsCheck.checked && idleWaveCheck.checked
            QQC2.Slider {
                id: idleHeightSlider
                from: 8
                to: 60
                value: 26
                stepSize: 2
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(idleHeightSlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Idle wave speed:")
            enabled: enableBarsCheck.checked && idleWaveCheck.checked
            QQC2.Slider {
                id: idleSpeedSlider
                from: 10
                to: 100
                value: 45
                stepSize: 5
                implicitWidth: 160
            }
            QQC2.Label {
                text: Math.round(idleSpeedSlider.value) + "%"
                Layout.minimumWidth: 38
            }
        }

        QQC2.SpinBox {
            id: wsPortSpin
            Kirigami.FormData.label: i18n("Local daemon port:")
            enabled: enableBarsCheck.checked
            from: 1024
            to: 65535
            value: 47891
        }
    }
}
