import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import "Themes.js" as Themes

KCM.SimpleKCM {
    id: configPage

    property string cfg_themeKey: "copper"
    property alias cfg_customColor: customColorField.text
    property alias cfg_cardOpacity: opacitySlider.value
    property alias cfg_showHaloGlow: haloGlowCheck.checked
    property string cfg_dialStyle: "watchInside"

    readonly property var dialStyleOptions: [
        { key: "watchInside",  label: i18n("Precision Watch Dial (0–100 inside arc)") },
        { key: "watchOuter",   label: i18n("Watch Ticks + Outer Numbers (0–100)") },
        { key: "amp10",        label: i18n("Classic Hi-Fi Amp Scale (0–10)") },
        { key: "chronoCurved", label: i18n("Chrono Watch Bezel (curved numbers)") },
        { key: "none",         label: i18n("Minimal (no ruler ticks)") }
    ]
    property alias cfg_showHeader: showHeaderCheck.checked
    property alias cfg_showHint: showHintCheck.checked
    property alias cfg_compactKnobOnly: compactCheck.checked
    property alias cfg_wheelStep: wheelStepSpin.value
    property alias cfg_syncPhysicalSpeaker: syncSpeakerCheck.checked

    readonly property var previewTheme: Themes.resolveTheme(cfg_themeKey, cfg_customColor)

    Kirigami.FormLayout {
        anchors.left: parent.left
        anchors.right: parent.right

        // Live preview of the knob
        Item {
            Kirigami.FormData.label: i18n("Preview:")
            implicitWidth: 110
            implicitHeight: 110

            Rectangle {
                anchors.fill: parent
                radius: 14
                color: cfg_cardOpacity > 0.01 ? Themes.withAlphaHex(Themes.PALETTE.card, cfg_cardOpacity) : "transparent"
                border.width: cfg_cardOpacity > 0.01 ? 1 : 0
                border.color: Themes.PALETTE.cardBorder

                VolumeKnob {
                    anchors.centerIn: parent
                    width: 104
                    height: 104
                    value: 0.84
                    muted: false
                    interactive: false
                    glowColor: configPage.previewTheme.glow
                    edgeColor: configPage.previewTheme.edge
                    arcColor: configPage.previewTheme.arc
                    showHaloGlow: configPage.cfg_showHaloGlow
                    dialStyle: configPage.cfg_dialStyle
                }
            }
        }

        QQC2.ComboBox {
            id: themeCombo
            Kirigami.FormData.label: i18n("Knob colour theme:")
            model: Themes.PRESETS
            textRole: "label"
            valueRole: "key"

            Component.onCompleted: {
                for (var i = 0; i < Themes.PRESETS.length; i++) {
                    if (Themes.PRESETS[i].key === configPage.cfg_themeKey) {
                        currentIndex = i;
                        break;
                    }
                }
            }

            onActivated: function(index) {
                if (index >= 0 && index < Themes.PRESETS.length) {
                    configPage.cfg_themeKey = Themes.PRESETS[index].key;
                }
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Custom hex colour:")
            visible: configPage.cfg_themeKey === "custom"
            spacing: 8

            Rectangle {
                width: 24
                height: 24
                radius: 12
                color: configPage.previewTheme.glow
                border.width: 1
                border.color: "#88ffffff"
            }

            QQC2.TextField {
                id: customColorField
                placeholderText: "#ff7a59"
                maximumLength: 9
                implicitWidth: 120
            }
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Card background opacity:")
            spacing: 8

            QQC2.Slider {
                id: opacitySlider
                from: 0.0
                to: 1.0
                stepSize: 0.05
                implicitWidth: 160
            }

            QQC2.Label {
                text: Math.round(opacitySlider.value * 100) + "%"
                Layout.minimumWidth: 40
            }
        }

        QQC2.ComboBox {
            id: dialStyleCombo
            Kirigami.FormData.label: i18n("Volume ruler scale:")
            model: configPage.dialStyleOptions
            textRole: "label"
            valueRole: "key"

            Component.onCompleted: {
                for (var i = 0; i < configPage.dialStyleOptions.length; i++) {
                    if (configPage.dialStyleOptions[i].key === configPage.cfg_dialStyle) {
                        currentIndex = i;
                        break;
                    }
                }
            }

            onActivated: function(index) {
                if (index >= 0 && index < configPage.dialStyleOptions.length) {
                    configPage.cfg_dialStyle = configPage.dialStyleOptions[index].key;
                }
            }
        }

        QQC2.CheckBox {
            id: haloGlowCheck
            text: i18n("Show outer backlight halo glow")
        }

        QQC2.CheckBox {
            id: compactCheck
            Kirigami.FormData.label: i18n("Layout:")
            text: i18n("Compact knob-only mode")
        }

        QQC2.CheckBox {
            id: showHeaderCheck
            enabled: !compactCheck.checked
            text: i18n("Show title and Mute button")
        }

        QQC2.CheckBox {
            id: showHintCheck
            enabled: !compactCheck.checked
            text: i18n("Show output device and usage hint")
        }

        QQC2.SpinBox {
            id: wheelStepSpin
            Kirigami.FormData.label: i18n("Scroll wheel step (%):")
            from: 1
            to: 15
            stepSize: 1
        }

        QQC2.CheckBox {
            id: syncSpeakerCheck
            Kirigami.FormData.label: i18n("Nour Multimedia sync:")
            text: i18n("Link to physical speaker when Nour Sound EQ is active")
        }
    }
}
