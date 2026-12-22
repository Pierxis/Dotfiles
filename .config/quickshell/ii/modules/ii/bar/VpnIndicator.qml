import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets

// Indicador de VPN: aparece (escudo verde) cuando hay una interfaz tipo VPN activa
// (tun/tap/wg/nordlynx/proton/ppp/ipsec). Pensado para CTF/HTB/THM.
Revealer {
    id: root
    property color baseColor: Appearance.colors.colOnLayer0
    property bool connected: false

    reveal: connected
    Layout.fillHeight: true

    Process {
        id: vpnProc
        command: ["bash", "-c",
            "ip -o link show 2>/dev/null | awk -F': ' '{print $2}' | sed 's/@.*//' | grep -qE '^(tun|tap|wg|nordlynx|proton|ppp|ipsec)[0-9]*$' && echo up || echo down"]
        stdout: SplitParser {
            onRead: data => root.connected = (data.trim() === "up")
        }
    }
    Timer {
        interval: 4000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: vpnProc.running = true
    }

    MaterialSymbol {
        text: "vpn_lock"
        iconSize: Appearance.font.pixelSize.larger
        color: "#4CAF50"
    }
}
