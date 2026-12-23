import qs.services
import qs.modules.common
import QtQuick

// Estilo "Palabras": la hora escrita en español, redondeada a 5 minutos.
Column {
    id: root
    property color colText: Appearance.colors.colOnSecondaryContainer
    readonly property date now: DateTime.clock.date
    readonly property real size: Config.options.background.widgets.clock.digital.font.size * 0.85
    spacing: -6

    readonly property var hourNames: ["doce", "una", "dos", "tres", "cuatro", "cinco", "seis",
        "siete", "ocho", "nueve", "diez", "once"]
    readonly property var minuteNames: ["en punto", "y cinco", "y diez", "y cuarto", "y veinte",
        "y veinticinco", "y media", "menos veinticinco", "menos veinte", "menos cuarto",
        "menos diez", "menos cinco"]

    readonly property int step: Math.round(now.getMinutes() / 5) % 12
    readonly property bool roundsUp: Math.round(now.getMinutes() / 5) === 12
    readonly property int hour12: (now.getHours() + ((step >= 7 || roundsUp) ? 1 : 0)) % 12
    readonly property string prefix: hour12 === 1 ? "es la" : "son las"

    ClockText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.prefix
        color: root.colText
        opacity: 0.75
        font { pixelSize: root.size * 0.38; weight: 400 }
    }
    ClockText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.hourNames[root.hour12]
        color: root.colText
        font { pixelSize: root.size; weight: 800 }
    }
    ClockText {
        anchors.horizontalCenter: parent.horizontalCenter
        text: root.minuteNames[root.step]
        color: Appearance.colors.colPrimary
        font { pixelSize: root.size * 0.5; weight: 500 }
    }
    ClockText {
        anchors.horizontalCenter: parent.horizontalCenter
        topPadding: 14
        text: Qt.locale().toString(root.now, "dddd d 'de' MMMM")
        color: root.colText
        opacity: 0.7
        font { pixelSize: 20; weight: 400 }
    }
}
