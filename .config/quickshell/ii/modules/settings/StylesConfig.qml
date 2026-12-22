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

    function applyStyle(id) {
        styleProc.command = [community.script, "style", id];
        styleProc.running = true;
    }

    Process {
        id: styleProc
    }

    component StyleCard: RippleButton {
        id: styleCard
        required property var modelData
        Layout.fillWidth: true
        Layout.preferredWidth: 1
        implicitHeight: 84
        enabled: !styleProc.running
        buttonRadius: Appearance.rounding.normal
        colBackground: Appearance.colors.colLayer2
        onClicked: page.applyStyle(modelData.id)
        contentItem: RowLayout {
            spacing: 12
            MaterialSymbol {
                Layout.leftMargin: 10
                text: styleCard.modelData.icon
                iconSize: 32
                color: Appearance.colors.colPrimary
            }
            ColumnLayout {
                Layout.fillWidth: true
                spacing: 0
                StyledText {
                    text: styleCard.modelData.name
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: Appearance.colors.colOnLayer2
                }
                StyledText {
                    Layout.fillWidth: true
                    text: styleCard.modelData.desc
                    wrapMode: Text.WordWrap
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }
        }
    }

    ContentSection {
        icon: "dashboard_customize"
        title: "Interfaz"

        GridLayout {
            Layout.fillWidth: true
            columns: 3
            rowSpacing: 8
            columnSpacing: 8
            Repeater {
                model: [
                    { id: "cristal", icon: "blur_on", name: "Cristal", desc: "Barra flotante y transparencias" },
                    { id: "minimal", icon: "horizontal_rule", name: "Minimal", desc: "Barra sin fondo, solo lo básico" },
                    { id: "lateral", icon: "dock_to_right", name: "Lateral", desc: "Barra vertical flotante" },
                    { id: "dock", icon: "dock_to_bottom", name: "Dock", desc: "Barra arriba y dock fijo abajo" },
                    { id: "inferior", icon: "bottom_app_bar", name: "Inferior", desc: "Barra pegada abajo" },
                    { id: "windows", icon: "grid_view", name: "Windows 11", desc: "Otra interfaz: inicio, barra y paneles" }
                ]
                delegate: StyleCard {}
            }
        }
        RippleButtonWithIcon {
            enabled: !styleProc.running
            materialIcon: "undo"
            mainText: "Volver a mi interfaz de antes"
            onClicked: page.applyStyle("restore")
        }
    }

    ContentSection {
        icon: "palette"
        title: "Colores"

        Flow {
            Layout.fillWidth: true
            spacing: 6
            Repeater {
                model: [
                    { id: "wallpaper", name: "Del fondo", color: "" },
                    { id: "catppuccin", name: "Catppuccin", color: "#cba6f7" },
                    { id: "nord", name: "Nord", color: "#88c0d0" },
                    { id: "gruvbox", name: "Gruvbox", color: "#fabd2f" },
                    { id: "dracula", name: "Dracula", color: "#bd93f9" },
                    { id: "tokyonight", name: "Tokyo Night", color: "#7aa2f7" },
                    { id: "rosepine", name: "Rosé Pine", color: "#ebbcba" },
                    { id: "everforest", name: "Everforest", color: "#a7c080" },
                    { id: "neon", name: "Neón", color: "#ff2e97" }
                ]
                delegate: RippleButton {
                    id: paletteButton
                    required property var modelData
                    enabled: !styleProc.running
                    implicitHeight: 36
                    implicitWidth: paletteRow.implicitWidth + 24
                    buttonRadius: height / 2
                    colBackground: Appearance.colors.colLayer2
                    toggled: Config.options.appearance.palette.accentColor.toLowerCase() === modelData.color
                    onClicked: page.applyStyle(modelData.id)
                    contentItem: Item {
                        RowLayout {
                            id: paletteRow
                            anchors.centerIn: parent
                            spacing: 8
                            Rectangle {
                                implicitWidth: 16
                                implicitHeight: 16
                                radius: 8
                                color: paletteButton.modelData.color || Appearance.colors.colPrimaryContainer
                                border.width: 1
                                border.color: Appearance.colors.colOnLayer2
                            }
                            StyledText {
                                text: paletteButton.modelData.name
                                color: paletteButton.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                            }
                        }
                    }
                }
            }
        }
    }

    ContentSection {
        icon: "groups"
        title: "Comunidad"

        NoticeBox {
            Layout.fillWidth: true
            text: "Interfaces para Hyprland publicadas en GitHub. Al hacer clic se abre su página con capturas e instrucciones; no se instala nada."
        }

        ThemeGallery {
            id: community
            placeholder: "Buscar: caelestia, minimal, retro, persona…"
            sources: [{ displayName: "GitHub", icon: "code", value: "community" }]
            onActivated: item => Qt.openUrlExternally(item.ref)
        }
    }
}
