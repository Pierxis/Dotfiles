import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

ContentPage {
    id: page
    forceWidth: true
    baseWidth: Math.max(560, Math.min(width - 40, 1200))

    property string status: ""

    Process {
        id: applyProc
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (line.startsWith("OK"))
                    page.status = "Fondo aplicado";
                else if (line.startsWith("ERROR"))
                    page.status = `No se pudo aplicar: ${line.slice(6)}`;
                else
                    page.status = line;
            }
        }
        onExited: gallery.busyRef = ""
    }

    ContentSection {
        icon: "animated_images"
        title: "Temas Live"

        NoticeBox {
            Layout.fillWidth: true
            materialIcon: applyProc.running ? "downloading" : "info"
            text: page.status !== "" ? page.status : "Haz clic en un fondo para ponerlo. Los animados se descargan en la mejor calidad disponible y se ajustan a tu pantalla a 30 fps."
        }

        RowLayout {
            RippleButtonWithIcon {
                materialIcon: "pause"
                mainText: "Pausar animado"
                onClicked: Quickshell.execDetached(["pkill", "-x", "mpvpaper"])
                StyledToolTip {
                    text: "Cierra el video para liberar la GPU, por ejemplo al jugar"
                }
            }
            RippleButtonWithIcon {
                materialIcon: "play_arrow"
                mainText: "Reanudar"
                onClicked: Quickshell.execDetached(["bash", "-c", "exec ~/.config/hypr/custom/scripts/__restore_video_wallpaper.sh >/dev/null 2>&1"])
            }
        }

        ThemeGallery {
            id: gallery
            placeholder: "Buscar en inglés: rain, night city, frieren, pixel…"
            currentPath: Config.options.background.wallpaperPath
            sources: [
                { displayName: "Live 4K", icon: "animated_images", value: "motionbgs" },
                { displayName: "Konachan Live", icon: "gif_box", value: "konachan_live" },
                { displayName: "Konachan", icon: "image", value: "konachan" },
                { displayName: "Mis fondos", icon: "folder", value: "local" }
            ]
            onActivated: (item, source) => {
                busyRef = item.ref;
                page.status = "Preparando…";
                applyProc.command = [script, "apply", source, item.ref, item.name];
                applyProc.running = true;
            }
        }
    }
}
