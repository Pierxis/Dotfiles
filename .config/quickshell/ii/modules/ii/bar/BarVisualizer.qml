import qs.modules.common
import qs.modules.common.functions
import QtQuick
import Quickshell
import Quickshell.Io

// Mini visualizador de audio para la barra (usa cava).
// Solo corre mientras `active` es true, para no gastar CPU.
Item {
    id: root
    property bool active: false
    property int bars: Config.options.bar.media.visualizerBars
    property color color: Appearance.colors.colPrimary
    property real barWidth: 3
    property real spacing: 2
    property var points: []

    implicitWidth: bars * barWidth + (bars - 1) * spacing
    implicitHeight: 16

    Process {
        id: cavaProc
        running: root.active
        command: ["cava", "-p", `${FileUtils.trimFileProtocol(Directories.scriptPath)}/cava/bar_config.txt`]
        onRunningChanged: if (!running) root.points = []
        stdout: SplitParser {
            onRead: data => {
                root.points = data.split(";").map(p => parseFloat(p.trim())).filter(p => !isNaN(p));
            }
        }
    }

    Row {
        anchors.centerIn: parent
        spacing: root.spacing
        Repeater {
            model: root.bars
            Rectangle {
                required property int index
                readonly property real level: Math.min(1, (root.points[index] ?? 0) / 100)
                anchors.verticalCenter: parent.verticalCenter
                width: root.barWidth
                height: Math.max(3, level * root.implicitHeight)
                radius: width / 2
                color: ColorUtils.mix(root.color, Appearance.colors.colTertiary, index / Math.max(1, root.bars - 1))
                Behavior on height {
                    NumberAnimation { duration: 60; easing.type: Easing.OutQuad }
                }
            }
        }
    }
}
