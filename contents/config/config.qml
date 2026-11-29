import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: i18n("General")
        icon: "audio-volume-high"
        source: "configGeneral.qml"
    }
    ConfigCategory {
        name: i18n("Sound Bars")
        icon: "view-media-equalizer"
        source: "configSoundBars.qml"
    }
}
