import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

// Velocidad de red en vivo (bajada / subida), leída de /proc/net/dev.
Item {
    id: root
    property real rxRate: 0   // bytes/s
    property real txRate: 0
    property real lastRx: -1
    property real lastTx: -1
    property real lastTime: 0

    implicitWidth: row.implicitWidth + 8
    implicitHeight: Appearance.sizes.barHeight

    function human(bps) {
        if (bps >= 1048576) return (bps / 1048576).toFixed(bps >= 10485760 ? 0 : 1) + " MB/s";
        if (bps >= 1024) return Math.round(bps / 1024) + " KB/s";
        return Math.round(bps) + " B/s";
    }

    FileView { id: netDev; path: "/proc/net/dev" }

    function update() {
            netDev.reload();
            let rx = 0, tx = 0;
            for (const line of netDev.text().split("\n").slice(2)) {
                const m = line.trim().match(/^([^:]+):\s*(.*)$/);
                if (!m) continue;
                const iface = m[1];
                if (/^(lo|docker|veth|br-|virbr|tun|wg)/.test(iface)) continue;
                const f = m[2].split(/\s+/);
                rx += parseFloat(f[0]); tx += parseFloat(f[8]);
            }
            const now = Date.now();
            if (root.lastRx >= 0 && now > root.lastTime) {
                const dt = (now - root.lastTime) / 1000;
                root.rxRate = Math.max(0, (rx - root.lastRx) / dt);
                root.txRate = Math.max(0, (tx - root.lastTx) / dt);
            }
            root.lastRx = rx; root.lastTx = tx; root.lastTime = now;
    }

    Timer {
        interval: 1500
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.update()
    }

    RowLayout {
        id: row
        anchors.centerIn: parent
        spacing: 2

        MaterialSymbol {
            text: "arrow_downward"
            iconSize: Appearance.font.pixelSize.normal
            color: root.rxRate > 102400 ? Appearance.colors.colPrimary : Appearance.colors.colOnLayer1
        }
        StyledText {
            Layout.minimumWidth: 58
            text: root.human(root.rxRate)
            font.pixelSize: Appearance.font.pixelSize.small
            font.features: { "tnum": 1 }
            color: Appearance.colors.colOnLayer1
        }
        MaterialSymbol {
            Layout.leftMargin: 4
            text: "arrow_upward"
            iconSize: Appearance.font.pixelSize.normal
            color: root.txRate > 102400 ? Appearance.colors.colTertiary : Appearance.colors.colOnLayer1
        }
        StyledText {
            Layout.minimumWidth: 58
            text: root.human(root.txRate)
            font.pixelSize: Appearance.font.pixelSize.small
            font.features: { "tnum": 1 }
            color: Appearance.colors.colOnLayer1
        }
    }
}
