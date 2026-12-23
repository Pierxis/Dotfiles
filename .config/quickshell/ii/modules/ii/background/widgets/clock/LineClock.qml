import qs.services
import qs.modules.common
import QtQuick

// Estilo "Línea": hora fina, separador y fecha, todo en una línea.
Row {
    id: root
    property color colText: Appearance.colors.colOnSecondaryContainer
    readonly property date now: DateTime.clock.date
    readonly property string fontFamily: Config.options.background.widgets.clock.digital.font.family
    spacing: 22

    ClockText {
        anchors.verticalCenter: parent.verticalCenter
        text: DateTime.time
        color: root.colText
        font { family: root.fontFamily; pixelSize: 84; weight: 200 }
    }

    Rectangle {
        anchors.verticalCenter: parent.verticalCenter
        width: 2
        height: 64
        radius: 1
        color: Appearance.colors.colPrimary
    }

    Column {
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0
        ClockText {
            text: Qt.locale().toString(root.now, "dddd")
            color: Appearance.colors.colPrimary
            font { pixelSize: 30; weight: 600 }
        }
        ClockText {
            text: Qt.locale().toString(root.now, "d 'de' MMMM, yyyy")
            color: root.colText
            opacity: 0.8
            font { pixelSize: 20; weight: 400 }
        }
    }
}
