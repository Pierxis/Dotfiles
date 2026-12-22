pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Layouts
import Qt5Compat.GraphicalEffects
import Quickshell
import Quickshell.Io
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

// Buscador con cuadricula de miniaturas. Lo usan "Temas Live" y "Estilos".
ColumnLayout {
    id: root
    required property list<var> sources // [{displayName, icon, value}]
    property string source: sources[0].value
    property string placeholder: ""
    property string busyRef: ""
    property string currentPath: ""
    property var items: []
    property bool more: false
    property int page: 1
    property string error: ""
    readonly property string script: FileUtils.trimFileProtocol(`${Directories.scriptPath}/temas/temas.py`)
    signal activated(var item, string source)

    Layout.fillWidth: true
    spacing: 10

    function search(nextPage) {
        page = nextPage;
        error = "";
        if (page === 1) {
            items = [];
            more = false;
        }
        searchProc.running = false;
        searchProc.command = [script, "search", source, `--query=${searchField.text}`, `--page=${page}`];
        Qt.callLater(() => searchProc.running = true);
    }

    Component.onCompleted: search(1)

    Process {
        id: searchProc
        stdout: StdioCollector {
            onStreamFinished: {
                if (text.trim() === "")
                    return; // busqueda cancelada por otra mas nueva
                let result;
                try {
                    result = JSON.parse(text);
                } catch (e) {
                    root.error = "Respuesta no válida del buscador";
                    return;
                }
                if (result.error) {
                    root.error = result.error;
                    return;
                }
                const seen = new Set(root.items.map(i => i.ref));
                root.items = root.items.concat(result.items.filter(i => !seen.has(i.ref)));
                root.more = result.more;
            }
        }
    }

    ConfigSelectionArray {
        visible: root.sources.length > 1
        options: root.sources
        currentValue: root.source
        onSelected: newValue => {
            root.source = newValue;
            root.search(1);
        }
    }

    RowLayout {
        Layout.fillWidth: true
        MaterialTextField {
            id: searchField
            Layout.fillWidth: true
            placeholderText: root.placeholder
            wrapMode: TextEdit.NoWrap
            onAccepted: root.search(1)
        }
        RippleButtonWithIcon {
            implicitHeight: searchField.implicitHeight
            materialIcon: "search"
            mainText: "Buscar"
            onClicked: root.search(1)
        }
    }

    Grid {
        id: grid
        Layout.fillWidth: true
        columns: Math.max(2, Math.floor(width / 250))
        spacing: 10
        readonly property real cellWidth: Math.floor((width - spacing * (columns - 1)) / columns)

        Repeater {
            model: root.items
            delegate: RippleButton {
                id: card
                required property var modelData
                readonly property bool busy: root.busyRef === modelData.ref
                width: grid.cellWidth
                height: Math.round(width * 9 / 16) + 34
                buttonRadius: Appearance.rounding.normal
                colBackground: Appearance.colors.colLayer2
                toggled: root.currentPath !== "" && root.currentPath === modelData.ref
                enabled: root.busyRef === "" || busy
                padding: 0
                onClicked: if (root.busyRef === "") root.activated(modelData, root.source)

                contentItem: Item {
                    Item {
                        id: thumbArea
                        anchors {
                            top: parent.top
                            left: parent.left
                            right: parent.right
                            margins: 4
                        }
                        height: parent.height - 34
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: thumbArea.width
                                height: thumbArea.height
                                radius: Appearance.rounding.small
                            }
                        }
                        Rectangle {
                            anchors.fill: parent
                            color: Appearance.colors.colLayer1
                        }
                        MaterialSymbol {
                            anchors.centerIn: parent
                            text: "image"
                            iconSize: 30
                            color: Appearance.colors.colSubtext
                        }
                        StyledImage {
                            anchors.fill: parent
                            fillMode: Image.PreserveAspectCrop
                            source: card.modelData.thumb
                        }
                        Rectangle { // Etiqueta
                            anchors {
                                right: parent.right
                                top: parent.top
                                margins: 6
                            }
                            radius: height / 2
                            color: Appearance.colors.colPrimaryContainer
                            implicitWidth: tagText.implicitWidth + 14
                            implicitHeight: tagText.implicitHeight + 4
                            StyledText {
                                id: tagText
                                anchors.centerIn: parent
                                text: card.modelData.tag
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colOnPrimaryContainer
                            }
                        }
                        MaterialLoadingIndicator {
                            anchors.centerIn: parent
                            visible: card.busy
                            loading: visible
                        }
                    }
                    StyledText {
                        anchors {
                            left: parent.left
                            right: parent.right
                            bottom: parent.bottom
                            leftMargin: 10
                            rightMargin: 10
                            bottomMargin: 6
                        }
                        text: card.modelData.name
                        elide: Text.ElideRight
                        font.pixelSize: Appearance.font.pixelSize.small
                        color: card.toggled ? Appearance.colors.colOnPrimary : Appearance.colors.colOnLayer2
                    }
                }
                StyledToolTip {
                    text: card.modelData.desc ? `${card.modelData.name}\n${card.modelData.desc}` : card.modelData.name
                }
            }
        }
    }

    StyledText {
        Layout.alignment: Qt.AlignHCenter
        visible: text !== ""
        color: Appearance.colors.colSubtext
        text: root.error !== "" ? root.error : searchProc.running ? "Buscando…" : root.items.length === 0 ? "Sin resultados" : ""
    }

    RippleButtonWithIcon {
        Layout.alignment: Qt.AlignHCenter
        visible: root.more && !searchProc.running
        materialIcon: "expand_more"
        mainText: "Cargar más"
        onClicked: root.search(root.page + 1)
    }
}
