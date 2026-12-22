pragma ComponentBehavior: Bound

// Cajón de aplicaciones: se muestra bajo el buscador cuando no hay texto escrito.
// Personalización local (no forma parte de illogical-impulse original).

import qs
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Widgets

Item {
    id: root

    readonly property int columns: 7
    readonly property int cellW: 104
    readonly property int cellH: 100
    readonly property int maxRows: 3

    readonly property var apps: Array.from(DesktopEntries.applications.values)
        .filter(a => !a.noDisplay)
        .sort((a, b) => a.name.localeCompare(b.name))

    implicitWidth: content.implicitWidth + Appearance.sizes.elevationMargin * 2
    implicitHeight: content.implicitHeight + Appearance.sizes.elevationMargin * 2

    function close() {
        GlobalStates.overviewOpen = false;
    }

    function launch(entry) {
        root.close();
        if (!entry.runInTerminal)
            entry.execute();
        else
            Quickshell.execDetached(["bash", "-c", `${Config.options.apps.terminal} -e '${StringUtils.shellSingleQuoteEscape(entry.command.join(' '))}'`]);
    }

    function run(cmd) {
        root.close();
        Quickshell.execDetached(["bash", "-c", cmd]);
    }

    StyledRectangularShadow {
        target: content
    }

    Rectangle {
        id: content
        anchors.centerIn: parent
        implicitWidth: layout.implicitWidth + 32
        implicitHeight: layout.implicitHeight + 28
        radius: Appearance.rounding.large
        color: Appearance.colors.colBackgroundSurfaceContainer

        ColumnLayout {
            id: layout
            anchors.centerIn: parent
            spacing: 10

            // ---- Accesos rápidos de configuración ----
            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: [
                        { icon: "tune", label: "Ajustes del escritorio", cmd: "qs -p ~/.config/quickshell/ii/settings.qml" },
                        { icon: "wallpaper", label: "Fondo y tema", cmd: "qs -c ii ipc call wallpaperSelector toggle" },
                        { icon: "settings", label: "Preferencias del sistema", cmd: "systemsettings" },
                        { icon: "terminal", label: "Terminal", cmd: Config.options.apps.terminal }
                    ]
                    delegate: RippleButton {
                        id: quickBtn
                        required property var modelData
                        Layout.fillWidth: true
                        implicitHeight: 44
                        buttonRadius: Appearance.rounding.full
                        colBackground: Appearance.colors.colLayer2
                        releaseAction: () => root.run(quickBtn.modelData.cmd)
                        contentItem: RowLayout {
                            spacing: 8
                            Item { Layout.fillWidth: true }
                            MaterialSymbol {
                                text: quickBtn.modelData.icon
                                iconSize: 20
                                color: Appearance.colors.colOnLayer1
                            }
                            StyledText {
                                text: quickBtn.modelData.label
                                font.pixelSize: Appearance.font.pixelSize.small
                                color: Appearance.colors.colOnLayer1
                            }
                            Item { Layout.fillWidth: true }
                        }
                    }
                }
            }

            StyledText {
                text: `Aplicaciones (${root.apps.length})`
                font.pixelSize: Appearance.font.pixelSize.small
                color: Appearance.colors.colSubtext
                Layout.leftMargin: 4
            }

            // ---- Cuadrícula de todas las apps instaladas ----
            GridView {
                id: grid
                Layout.preferredWidth: root.columns * root.cellW
                Layout.preferredHeight: Math.min(root.maxRows, Math.ceil(root.apps.length / root.columns)) * root.cellH
                cellWidth: root.cellW
                cellHeight: root.cellH
                clip: true
                boundsBehavior: Flickable.StopAtBounds
                model: root.apps
                ScrollBar.vertical: StyledScrollBar {}

                delegate: RippleButton {
                    id: appBtn
                    required property var modelData
                    width: root.cellW - 6
                    height: root.cellH - 6
                    buttonRadius: Appearance.rounding.normal
                    releaseAction: () => root.launch(appBtn.modelData)

                    contentItem: ColumnLayout {
                        spacing: 4
                        IconImage {
                            Layout.alignment: Qt.AlignHCenter
                            Layout.topMargin: 8
                            implicitSize: 40
                            source: Quickshell.iconPath(AppSearch.guessIcon(appBtn.modelData.icon), "image-missing")
                        }
                        StyledText {
                            Layout.fillWidth: true
                            Layout.fillHeight: true
                            Layout.leftMargin: 4
                            Layout.rightMargin: 4
                            text: appBtn.modelData.name
                            font.pixelSize: Appearance.font.pixelSize.smaller
                            color: Appearance.colors.colOnLayer1
                            horizontalAlignment: Text.AlignHCenter
                            verticalAlignment: Text.AlignTop
                            wrapMode: Text.Wrap
                            elide: Text.ElideRight
                            maximumLineCount: 2
                        }
                    }

                    StyledToolTip {
                        text: appBtn.modelData.comment || appBtn.modelData.name
                    }
                }
            }
        }
    }
}
