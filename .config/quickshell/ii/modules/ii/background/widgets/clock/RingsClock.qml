import qs.modules.common
import QtQuick
import Quickshell

// Estilo "Anillos": tres arcos (horas, minutos, segundos) con la hora en el centro.
Item {
    id: root
    property color colText: Appearance.colors.colOnSecondaryContainer
    property real diameter: 250
    implicitWidth: diameter
    implicitHeight: diameter

    SystemClock { id: clock; precision: SystemClock.Seconds }
    readonly property date now: clock.date

    readonly property color colH: Appearance.colors.colPrimary
    readonly property color colM: Appearance.colors.colSecondary
    readonly property color colS: Appearance.colors.colTertiary

    onNowChanged: canvas.requestPaint()
    onColHChanged: canvas.requestPaint()

    Canvas {
        id: canvas
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d");
            ctx.reset();
            const c = width / 2;
            const h = root.now.getHours() % 12, m = root.now.getMinutes(), s = root.now.getSeconds();
            const rings = [
                { r: c - 10, w: 14, v: (h + m / 60) / 12, col: root.colH },
                { r: c - 32, w: 11, v: (m + s / 60) / 60, col: root.colM },
                { r: c - 50, w: 7,  v: s / 60,            col: root.colS },
            ];
            const css = (col, a) => `rgba(${Math.round(col.r * 255)}, ${Math.round(col.g * 255)}, ${Math.round(col.b * 255)}, ${a})`;
            const start = -Math.PI / 2;
            for (const ring of rings) {
                ctx.lineCap = "round";
                ctx.lineWidth = ring.w;
                ctx.strokeStyle = css(ring.col, 0.22);
                ctx.beginPath(); ctx.arc(c, c, ring.r, 0, 2 * Math.PI); ctx.stroke();
                ctx.strokeStyle = css(ring.col, 1);
                ctx.beginPath(); ctx.arc(c, c, ring.r, start, start + Math.max(0.02, ring.v) * 2 * Math.PI); ctx.stroke();
            }
        }
    }

    Column {
        anchors.centerIn: parent
        spacing: -4
        ClockText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "hh:mm")
            color: root.colText
            font { pixelSize: 50; weight: 700 }
            animateChange: false
        }
        ClockText {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.locale().toString(root.now, "ddd d MMM")
            color: root.colText
            opacity: 0.75
            font { pixelSize: 17; weight: 500 }
        }
    }
}
