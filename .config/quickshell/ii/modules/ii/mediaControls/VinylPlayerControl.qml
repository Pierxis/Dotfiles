pragma ComponentBehavior: Bound
import qs.modules.common
import qs.modules.common.models
import qs.modules.common.widgets
import qs.services
import qs.modules.common.functions
import Qt5Compat.GraphicalEffects
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris

// Estilo "Vinilo" del panel de música (Super+M): disco que gira con la portada,
// fondo difuminado con barras de audio, y controles completos.
Item {
    id: root
    required property MprisPlayer player
    property var artUrl: player?.trackArtUrl
    property string artDownloadLocation: Directories.coverArt
    property string artFileName: Qt.md5(artUrl)
    property string artFilePath: `${artDownloadLocation}/${artFileName}`
    property color artDominantColor: ColorUtils.mix((colorQuantizer?.colors[0] ?? Appearance.colors.colPrimary), Appearance.colors.colPrimaryContainer, 0.8) || Appearance.m3colors.m3secondaryContainer
    property bool downloaded: false
    property list<real> visualizerPoints: []
    property real maxVisualizerValue: 1000
    property real radius
    readonly property bool playing: root.player?.isPlaying ?? false
    property string displayedArtFilePath: root.downloaded ? Qt.resolvedUrl(artFilePath) : ""

    // --- Portada: descarga y color dominante (igual que el estilo clásico) ---
    Timer {
        running: root.playing
        interval: Config.options.resources.updateInterval
        repeat: true
        onTriggered: root.player.positionChanged()
    }
    onArtFilePathChanged: {
        if (!root.artUrl || root.artUrl.length == 0) {
            root.artDominantColor = Appearance.m3colors.m3secondaryContainer;
            return;
        }
        coverArtDownloader.targetFile = root.artUrl;
        coverArtDownloader.artFilePath = root.artFilePath;
        root.downloaded = false;
        coverArtDownloader.running = true;
    }
    Process {
        id: coverArtDownloader
        property string targetFile: root.artUrl
        property string artFilePath: root.artFilePath
        command: ["bash", "-c", `[ -f ${artFilePath} ] || curl -4 -sSL '${targetFile}' -o '${artFilePath}'`]
        onExited: root.downloaded = true
    }
    ColorQuantizer {
        id: colorQuantizer
        source: root.displayedArtFilePath
        depth: 0
        rescaleSize: 1
    }
    property QtObject blendedColors: AdaptedMaterialScheme {
        color: root.artDominantColor
    }

    component ControlButton: RippleButton {
        id: ctl
        property string iconName
        property bool toggled: false
        property real size: 36
        implicitWidth: size
        implicitHeight: size
        buttonRadius: size / 2
        colBackground: toggled ? root.blendedColors.colSecondaryContainer : ColorUtils.transparentize(root.blendedColors.colSecondaryContainer, 1)
        colBackgroundHover: root.blendedColors.colSecondaryContainerHover
        colRipple: root.blendedColors.colSecondaryContainerActive
        contentItem: MaterialSymbol {
            iconSize: ctl.size * 0.62
            fill: 1
            horizontalAlignment: Text.AlignHCenter
            color: ctl.toggled ? root.blendedColors.colPrimary : root.blendedColors.colOnLayer0
            text: ctl.iconName
        }
    }

    StyledRectangularShadow {
        target: background
    }
    Rectangle {
        id: background
        anchors.fill: parent
        anchors.margins: Appearance.sizes.elevationMargin
        color: root.blendedColors.colLayer0
        radius: root.radius
        layer.enabled: true
        layer.effect: OpacityMask {
            maskSource: Rectangle {
                width: background.width
                height: background.height
                radius: background.radius
            }
        }

        // Fondo: portada difuminada + tinte
        StyledImage {
            id: blurredArt
            anchors.fill: parent
            source: root.displayedArtFilePath
            fillMode: Image.PreserveAspectCrop
            cache: false
            asynchronous: true
            layer.enabled: true
            layer.effect: StyledBlurEffect {
                source: blurredArt
            }
        }
        Rectangle {
            anchors.fill: parent
            gradient: Gradient {
                orientation: Gradient.Horizontal
                GradientStop { position: 0.0; color: ColorUtils.transparentize(root.blendedColors.colLayer0, 0.45) }
                GradientStop { position: 1.0; color: ColorUtils.transparentize(root.blendedColors.colLayer0, 0.12) }
            }
        }

        // Barras de audio que suben desde abajo
        Row {
            id: bars
            anchors.bottom: parent.bottom
            anchors.horizontalCenter: parent.horizontalCenter
            spacing: 3
            readonly property int count: 48
            readonly property real barW: (background.width - (count - 1) * spacing) / count
            Repeater {
                model: bars.count
                Rectangle {
                    required property int index
                    readonly property int src: Math.floor(index * (root.visualizerPoints.length || 1) / bars.count)
                    readonly property real level: root.playing ? Math.min(1, (root.visualizerPoints[src] ?? 0) / root.maxVisualizerValue) : 0
                    anchors.bottom: parent.bottom
                    width: bars.barW
                    height: Math.max(2, level * background.height * 0.55)
                    radius: 2
                    color: root.blendedColors.colPrimary
                    opacity: 0.22
                    Behavior on height {
                        NumberAnimation { duration: 80; easing.type: Easing.OutQuad }
                    }
                }
            }
        }

        RowLayout {
            anchors.fill: parent
            anchors.margins: 16
            spacing: 18

            // --- Disco de vinilo ---
            Item {
                id: vinyl
                Layout.fillHeight: true
                implicitWidth: height

                Item {
                    id: disc
                    anchors.fill: parent

                    FrameAnimation {
                        running: root.playing
                        onTriggered: disc.rotation = (disc.rotation + frameTime * 60) % 360 // 6 s por vuelta
                    }

                    Rectangle {
                        anchors.fill: parent
                        radius: width / 2
                        color: "#111113"
                        border.width: 1
                        border.color: ColorUtils.transparentize(root.blendedColors.colPrimary, 0.6)
                    }
                    // Surcos
                    Canvas {
                        anchors.fill: parent
                        onPaint: {
                            const ctx = getContext("2d");
                            ctx.reset();
                            const c = width / 2;
                            ctx.lineWidth = 1;
                            for (let r = c * 0.42; r < c - 3; r += 3.2) {
                                ctx.strokeStyle = `rgba(255,255,255,${0.035 + 0.03 * Math.sin(r)})`;
                                ctx.beginPath(); ctx.arc(c, c, r, 0, 2 * Math.PI); ctx.stroke();
                            }
                            // Brillo diagonal
                            ctx.lineWidth = c * 0.5;
                            ctx.strokeStyle = "rgba(255,255,255,0.05)";
                            ctx.beginPath(); ctx.arc(c, c, c * 0.68, -2.4, -1.7); ctx.stroke();
                            ctx.beginPath(); ctx.arc(c, c, c * 0.68, 0.74, 1.44); ctx.stroke();
                        }
                    }
                    // Etiqueta: la portada en el centro
                    Rectangle {
                        id: label
                        anchors.centerIn: parent
                        width: parent.width * 0.44
                        height: width
                        radius: width / 2
                        color: root.blendedColors.colPrimaryContainer
                        layer.enabled: true
                        layer.effect: OpacityMask {
                            maskSource: Rectangle {
                                width: label.width
                                height: label.height
                                radius: label.width / 2
                            }
                        }
                        StyledImage {
                            anchors.fill: parent
                            source: root.displayedArtFilePath
                            fillMode: Image.PreserveAspectCrop
                            cache: false
                        }
                    }
                    // Agujero central
                    Rectangle {
                        anchors.centerIn: parent
                        width: 9
                        height: 9
                        radius: 4.5
                        color: "#111113"
                        border.width: 1
                        border.color: ColorUtils.transparentize("white", 0.7)
                    }
                }
            }

            // --- Información y controles ---
            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Rectangle {
                        implicitHeight: 20
                        implicitWidth: sourceRow.implicitWidth + 14
                        radius: 10
                        color: ColorUtils.transparentize(root.blendedColors.colPrimary, 0.82)
                        RowLayout {
                            id: sourceRow
                            anchors.centerIn: parent
                            spacing: 4
                            MaterialSymbol {
                                text: root.playing ? "graphic_eq" : "pause_circle"
                                iconSize: 13
                                fill: 1
                                color: root.blendedColors.colPrimary
                            }
                            StyledText {
                                text: (root.player?.identity ?? "Música").toUpperCase()
                                font.pixelSize: 10
                                font.weight: Font.DemiBold
                                font.letterSpacing: 1.2
                                color: root.blendedColors.colPrimary
                            }
                        }
                    }
                    Item { Layout.fillWidth: true }
                }

                StyledText {
                    Layout.fillWidth: true
                    Layout.topMargin: 6
                    font.pixelSize: Appearance.font.pixelSize.huge
                    font.weight: Font.Bold
                    color: root.blendedColors.colOnLayer0
                    elide: Text.ElideRight
                    text: StringUtils.cleanMusicTitle(root.player?.trackTitle) || "Sin título"
                    animateChange: true
                    animationDistanceX: 6
                    animationDistanceY: 0
                }
                StyledText {
                    Layout.fillWidth: true
                    font.pixelSize: Appearance.font.pixelSize.normal
                    color: root.blendedColors.colSubtext
                    elide: Text.ElideRight
                    text: root.player?.trackArtist || "Artista desconocido"
                    animateChange: true
                    animationDistanceX: 6
                    animationDistanceY: 0
                }

                Item { Layout.fillHeight: true }

                // Progreso
                Item {
                    Layout.fillWidth: true
                    implicitHeight: 22
                    Loader {
                        anchors.fill: parent
                        active: root.player?.canSeek ?? false
                        sourceComponent: StyledSlider {
                            configuration: StyledSlider.Configuration.Wavy
                            highlightColor: root.blendedColors.colPrimary
                            trackColor: root.blendedColors.colSecondaryContainer
                            handleColor: root.blendedColors.colPrimary
                            value: root.player?.position / root.player?.length
                            onMoved: root.player.position = value * root.player.length
                        }
                    }
                    Loader {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.right: parent.right
                        active: !(root.player?.canSeek ?? false)
                        sourceComponent: StyledProgressBar {
                            wavy: root.playing
                            highlightColor: root.blendedColors.colPrimary
                            trackColor: root.blendedColors.colSecondaryContainer
                            value: root.player?.position / root.player?.length
                        }
                    }
                }
                RowLayout {
                    Layout.fillWidth: true
                    StyledText {
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.features: { "tnum": 1 }
                        color: root.blendedColors.colSubtext
                        text: StringUtils.friendlyTimeForSeconds(root.player?.position)
                    }
                    Item { Layout.fillWidth: true }
                    StyledText {
                        font.pixelSize: Appearance.font.pixelSize.smaller
                        font.features: { "tnum": 1 }
                        color: root.blendedColors.colSubtext
                        text: StringUtils.friendlyTimeForSeconds(root.player?.length)
                    }
                }

                // Controles
                RowLayout {
                    Layout.alignment: Qt.AlignHCenter
                    Layout.topMargin: 2
                    spacing: 10

                    ControlButton {
                        iconName: "shuffle"
                        size: 32
                        enabled: root.player?.shuffleSupported ?? false
                        opacity: enabled ? 1 : 0.35
                        toggled: root.player?.shuffle ?? false
                        downAction: () => root.player.shuffle = !root.player.shuffle
                    }
                    ControlButton {
                        iconName: "skip_previous"
                        enabled: root.player?.canGoPrevious ?? true
                        downAction: () => root.player?.previous()
                    }
                    RippleButton {
                        id: playButton
                        property real size: 50
                        implicitWidth: size
                        implicitHeight: size
                        buttonRadius: root.playing ? Appearance.rounding.normal : size / 2
                        colBackground: root.blendedColors.colPrimary
                        colBackgroundHover: root.blendedColors.colPrimaryHover
                        colRipple: root.blendedColors.colPrimaryActive
                        downAction: () => root.player.togglePlaying()
                        contentItem: MaterialSymbol {
                            iconSize: 30
                            fill: 1
                            horizontalAlignment: Text.AlignHCenter
                            color: root.blendedColors.colOnPrimary
                            text: root.playing ? "pause" : "play_arrow"
                        }
                    }
                    ControlButton {
                        iconName: "skip_next"
                        enabled: root.player?.canGoNext ?? true
                        downAction: () => root.player?.next()
                    }
                    ControlButton {
                        iconName: root.player?.loopState === MprisLoopState.Track ? "repeat_one" : "repeat"
                        size: 32
                        enabled: root.player?.loopSupported ?? false
                        opacity: enabled ? 1 : 0.35
                        toggled: (root.player?.loopState ?? MprisLoopState.None) !== MprisLoopState.None
                        downAction: () => {
                            const s = root.player.loopState;
                            root.player.loopState = s === MprisLoopState.None ? MprisLoopState.Playlist
                                : s === MprisLoopState.Playlist ? MprisLoopState.Track : MprisLoopState.None;
                        }
                    }
                }
            }
        }
    }
}
