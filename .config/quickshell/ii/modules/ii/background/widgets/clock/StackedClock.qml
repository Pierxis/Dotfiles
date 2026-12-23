import qs.services
import qs.modules.common
import QtQuick

// Estilo "Apilado": hora sobre minutos, grande y en dos tonos, con el día al costado.
Row {
    id: root
    property color colText: Appearance.colors.colOnSecondaryContainer
    readonly property date now: DateTime.clock.date
    readonly property string fontFamily: Config.options.background.widgets.clock.digital.font.family
    readonly property real size: Config.options.background.widgets.clock.digital.font.size * 1.15
    spacing: 18

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: -root.size * 0.32
        ClockText {
            text: Qt.formatTime(root.now, "hh")
            color: root.colText
            font { family: root.fontFamily; pixelSize: root.size; weight: 800 }
        }
        ClockText {
            text: Qt.formatTime(root.now, "mm")
            color: Appearance.colors.colPrimary
            opacity: 0.92
            font { family: root.fontFamily; pixelSize: root.size; weight: 300 }
        }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 3
        height: root.size * 1.1
        radius: 2
        color: Appearance.colors.colPrimary
        opacity: 0.8
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 2
        ClockText {
            text: Qt.locale().toString(root.now, "dddd").toUpperCase()
            color: Appearance.colors.colPrimary
            font { pixelSize: 26; weight: 700; letterSpacing: 3 }
        }
        ClockText {
            text: Qt.locale().toString(root.now, "d 'de' MMMM")
            color: root.colText
            font { pixelSize: 22; weight: 400 }
        }
        ClockText {
            text: Qt.locale().toString(root.now, "yyyy")
            color: root.colText
            opacity: 0.6
            font { pixelSize: 18; weight: 400 }
        }
    }
}
