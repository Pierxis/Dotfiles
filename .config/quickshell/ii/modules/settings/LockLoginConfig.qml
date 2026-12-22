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

    readonly property string loginScript: `${FileUtils.trimFileProtocol(Directories.config)}/hypr/custom/scripts/login_wallpaper.sh`
    readonly property string loginImage: "/usr/share/backgrounds/login-screen.jpg"
    property string status: ""
    property int previewStamp: 0

    function setLoginWallpaper(path) {
        page.status = "Preparando…";
        loginProc.command = path ? [loginScript, path] : [loginScript];
        loginProc.running = true;
    }

    Process {
        id: loginProc
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (line === "OK")
                    page.status = "Listo: lo verás la próxima vez que cierres sesión o reinicies";
                else if (line.startsWith("ERROR"))
                    page.status = `No se pudo: ${line.slice(6)}`;
                else
                    page.status = line;
            }
        }
        onExited: page.previewStamp++
    }

    Process {
        id: pickProc
        command: ["zenity", "--file-selection", "--title=Fondo para el inicio de sesión",
            "--file-filter=Imágenes y videos | *.jpg *.jpeg *.png *.webp *.gif *.mp4 *.webm *.mkv"]
        stdout: SplitParser {
            onRead: data => {
                const path = data.trim();
                if (path !== "")
                    page.setLoginWallpaper(path);
            }
        }
    }

    // ---- Lock-only background ----
    property string lockStatus: ""
    property int lockStamp: 0

    readonly property string konachanLockScript: `${FileUtils.trimFileProtocol(Directories.config)}/quickshell/ii/scripts/colors/random/random_konachan_lock.sh`

    function setLockBackground(path) {
        Config.options.lock.background = path;
        page.lockStamp++;
    }

    Process {
        id: konachanLockProc
        command: ["bash", page.konachanLockScript]
        stdout: SplitParser {
            onRead: data => {
                const line = data.trim();
                if (line.startsWith("IMAGE:")) {
                    page.setLockBackground(line.slice(6));
                    page.lockStatus = "Fondo de Konachan aplicado al bloqueo";
                } else if (line.startsWith("ERROR:")) {
                    page.lockStatus = `No se pudo: ${line.slice(6)}`;
                }
            }
        }
        onExited: if (page.lockStatus === "") page.lockStatus = "Terminado";
    }

    Process {
        id: lockPickProc
        command: ["zenity", "--file-selection", "--title=Fondo para la pantalla de bloqueo",
            "--file-filter=Imágenes | *.jpg *.jpeg *.png *.webp"]
        stdout: SplitParser {
            onRead: data => {
                const path = data.trim();
                if (path !== "") {
                    page.setLockBackground(path);
                    page.lockStatus = "Imagen aplicada al bloqueo";
                }
            }
        }
    }

    // ---- Design presets ----
    readonly property var presets: [
        { name: "Minimalista", icon: "blur_on", centerClock: true, clock: "digital", lockedText: false, shapes: false, blur: true, radius: 70 },
        { name: "Clásico", icon: "schedule", centerClock: true, clock: "cookie", lockedText: true, shapes: true, blur: true, radius: 120 },
        { name: "Nítido", icon: "hd", centerClock: true, clock: "digital", lockedText: true, shapes: true, blur: false, radius: 0 },
        { name: "Lateral", icon: "align_horizontal_left", centerClock: false, clock: "cookie", lockedText: true, shapes: true, blur: true, radius: 100 }
    ]
    function applyPreset(p) {
        Config.options.lock.centerClock = p.centerClock;
        Config.options.background.widgets.clock.styleLocked = p.clock;
        Config.options.lock.showLockedText = p.lockedText;
        Config.options.lock.materialShapeChars = p.shapes;
        Config.options.lock.blur.enable = p.blur;
        if (p.blur)
            Config.options.lock.blur.radius = p.radius;
        page.lockStatus = `Diseño aplicado: ${p.name}`;
    }

    // ---------- Pantalla de bloqueo ----------
    ContentSection {
        icon: "lock"
        title: "Pantalla de bloqueo"

        NoticeBox {
            Layout.fillWidth: true
            materialIcon: konachanLockProc.running ? "hourglass_top" : "info"
            text: page.lockStatus !== "" ? page.lockStatus
                : "Es la que sale al bloquear con Super + L."
        }

        RippleButtonWithIcon {
            materialIcon: "lock"
            mainText: "Probar bloqueo ahora"
            onClicked: Quickshell.execDetached(["loginctl", "lock-session"])
        }

        ContentSubsection {
            title: "Diseños"

            StyledText {
                Layout.fillWidth: true
                text: "Aplica un estilo completo de un toque, o deja que elija al azar."
                color: Appearance.colors.colSubtext
                wrapMode: Text.WordWrap
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                Repeater {
                    model: page.presets
                    delegate: RippleButtonWithIcon {
                        required property var modelData
                        materialIcon: modelData.icon
                        mainText: modelData.name
                        onClicked: page.applyPreset(modelData)
                    }
                }

                RippleButtonWithIcon {
                    materialIcon: "shuffle"
                    mainText: "Aleatorio"
                    onClicked: page.applyPreset(page.presets[Math.floor(Math.random() * page.presets.length)])
                }
            }
        }

        ContentSubsection {
            title: "Fondo"

            Rectangle {
                Layout.fillWidth: true
                Layout.preferredHeight: width * 9 / 16
                Layout.maximumHeight: 240
                radius: Appearance.rounding.normal
                color: Appearance.colors.colLayer2
                clip: true

                Image {
                    id: lockPreview
                    anchors.fill: parent
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    cache: false
                    sourceSize.width: 800
                    visible: Config.options.lock.background.length > 0
                    source: Config.options.lock.background.length > 0
                        ? `file://${Config.options.lock.background}?v=${page.lockStamp}` : ""
                }
                StyledText {
                    anchors.centerIn: parent
                    width: parent.width - 40
                    horizontalAlignment: Text.AlignHCenter
                    wrapMode: Text.WordWrap
                    visible: Config.options.lock.background.length === 0
                    text: "El bloqueo usa tu fondo de escritorio. Pon uno propio con los botones de abajo."
                    color: Appearance.colors.colSubtext
                }
            }

            Flow {
                Layout.fillWidth: true
                spacing: 8

                RippleButtonWithIcon {
                    enabled: !konachanLockProc.running
                    materialIcon: "casino"
                    mainText: "Konachan aleatorio"
                    onClicked: {
                        page.lockStatus = "Descargando de Konachan…";
                        konachanLockProc.running = true;
                    }
                }
                RippleButtonWithIcon {
                    enabled: !lockPickProc.running
                    materialIcon: "folder_open"
                    mainText: "Elegir imagen…"
                    onClicked: lockPickProc.running = true
                }
                RippleButtonWithIcon {
                    visible: Config.options.lock.background.length > 0
                    materialIcon: "wallpaper"
                    mainText: "Usar fondo del escritorio"
                    onClicked: {
                        page.setLockBackground("");
                        page.lockStatus = "El bloqueo vuelve a usar tu fondo de escritorio";
                    }
                }
            }

            ConfigSwitch {
                buttonIcon: "blur_on"
                text: "Difuminar el fondo"
                checked: Config.options.lock.blur.enable
                onCheckedChanged: Config.options.lock.blur.enable = checked
            }

            ConfigSpinBox {
                visible: Config.options.lock.blur.enable
                icon: "blur_medium"
                text: "Intensidad del difuminado"
                value: Config.options.lock.blur.radius
                from: 0
                to: 200
                stepSize: 10
                onValueChanged: Config.options.lock.blur.radius = value
            }

            ConfigSpinBox {
                icon: "loupe"
                text: "Zoom del fondo (%)"
                value: Math.round(Config.options.lock.blur.extraZoom * 100)
                from: 100
                to: 150
                stepSize: 5
                onValueChanged: Config.options.lock.blur.extraZoom = value / 100
            }
        }

        ContentSubsection {
            title: "Reloj y texto"

            ConfigSwitch {
                buttonIcon: "center_focus_strong"
                text: "Reloj en el centro"
                checked: Config.options.lock.centerClock
                onCheckedChanged: Config.options.lock.centerClock = checked
            }

            ConfigSelectionArray {
                currentValue: Config.options.background.widgets.clock.styleLocked
                onSelected: newValue => Config.options.background.widgets.clock.styleLocked = newValue
                options: [
                    { displayName: "Digital", icon: "timer_10", value: "digital" },
                    { displayName: "Cookie", icon: "cookie", value: "cookie" }
                ]
            }

            ConfigSwitch {
                buttonIcon: "lock_clock"
                text: "Mostrar el texto \"Bloqueado\""
                checked: Config.options.lock.showLockedText
                onCheckedChanged: Config.options.lock.showLockedText = checked
            }

            ConfigSwitch {
                buttonIcon: "category"
                text: "Contraseña con figuras en vez de puntos"
                checked: Config.options.lock.materialShapeChars
                onCheckedChanged: Config.options.lock.materialShapeChars = checked
            }
        }

        ContentSubsection {
            title: "Notificaciones"

            ConfigSwitch {
                buttonIcon: "notifications"
                text: "Mostrar notificaciones en el bloqueo"
                checked: Config.options.lock.showNotifications
                onCheckedChanged: Config.options.lock.showNotifications = checked
            }

            StyledText {
                Layout.fillWidth: true
                text: "Aparecen arriba a la derecha. Se pueden descartar ahí mismo, igual que en el centro de notificaciones."
                color: Appearance.colors.colSubtext
                wrapMode: Text.WordWrap
            }
        }
    }

    // ---------- Inicio de sesión ----------
    ContentSection {
        icon: "login"
        title: "Pantalla de inicio de sesión"

        NoticeBox {
            Layout.fillWidth: true
            materialIcon: loginProc.running ? "hourglass_top" : "info"
            text: page.status !== "" ? page.status
                : "Es la que sale al encender el equipo. Si eliges un fondo animado, se usa una imagen fija sacada del video. Te pedirá tu contraseña para copiar la imagen."
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: width * 9 / 16
            Layout.maximumHeight: 260
            radius: Appearance.rounding.normal
            color: Appearance.colors.colLayer2
            clip: true

            Image {
                id: loginPreview
                anchors.fill: parent
                fillMode: Image.PreserveAspectCrop
                asynchronous: true
                cache: false
                sourceSize.width: 800
                source: `file://${page.loginImage}?v=${page.previewStamp}`
            }
            StyledText {
                anchors.centerIn: parent
                visible: loginPreview.status !== Image.Ready
                text: "Todavía no has elegido un fondo para el inicio de sesión"
                color: Appearance.colors.colSubtext
            }
        }

        RowLayout {
            RippleButtonWithIcon {
                enabled: !loginProc.running
                materialIcon: "wallpaper"
                mainText: "Usar mi fondo actual"
                onClicked: page.setLoginWallpaper("")
            }
            RippleButtonWithIcon {
                enabled: !loginProc.running && !pickProc.running
                materialIcon: "folder_open"
                mainText: "Elegir imagen…"
                onClicked: pickProc.running = true
            }
        }
    }
}
