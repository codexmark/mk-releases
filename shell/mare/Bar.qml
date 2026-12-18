import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Bluetooth
import Quickshell.Hyprland
import Quickshell.Networking
import Quickshell.Services.Pipewire
import Quickshell.Services.SystemTray
import Quickshell.Services.UPower
import "Island.js" as Island
import "Liquid.js" as Liquid

// A ilha, no molde da do Ryoku (orpheus): uma peça só, pendurada no meio da
// borda de cima, com filetes côncavos onde encosta na tela. Esquerda: marca,
// workspaces e sistema; centro: relógio e clima; direita: bandeja e
// indicadores. Fica mais translúcida em repouso.
// Os painéis descem soldados a ela, embaixo do item clicado (Tide.qml).
PanelWindow {
    id: bar

    anchors {
        top: true
        left: true
        right: true
    }
    // A janela tem uma folga embaixo da ilha para a onda do som; o espaço
    // reservado para as janelas continua sendo só a altura da ilha.
    // O que o Monitor.qml liga ao painel deste monitor: de que largura o
    // painel aberto precisa (a ilha alarga), para onde a ilha vai (o painel se
    // encaixa onde ela vai estar, não onde está a cada quadro: seguindo a
    // ilha em movimento, as molas dele recomeçavam sem sair do lugar).
    property real sheetW: 0
    readonly property real islandX: island.goalX
    readonly property real islandW: island.goalW

    readonly property int waveRoom: 34
    implicitHeight: barH + waveRoom
    exclusiveZone: barH
    color: "transparent"
    WlrLayershell.namespace: "mare-island"
    BackgroundEffect.blurRegion: Theme.blur ? glassRegion : null

    Region {
        id: glassRegion
        x: Math.ceil(island.x + bar.fillet)
        width: Math.max(0, Math.floor(island.width - 2 * bar.fillet))
        height: bar.barH - 1
        bottomLeftRadius: bar.corner
        bottomRightRadius: bar.corner
    }

    // Só a ilha recebe cliques; o resto da faixa deixa passar.
    mask: Region {
        item: island
    }

    readonly property int barH: 34
    readonly property int fillet: 12
    readonly property int corner: 12
    readonly property int pad: 12
    readonly property int gap: 4

    readonly property var sink: Pipewire.defaultAudioSink
    readonly property var battery: UPower.displayDevice
    readonly property bool online: Networking.devices.values.some(d => d.connected)
    readonly property int batteryPct: battery ? Math.round(battery.percentage > 1 ? battery.percentage : battery.percentage * 100) : 0
    // Há um painel aberto nesta tela (a ilha das outras segue em repouso).
    property bool here: true
    readonly property bool panelOpen: Mare.mode !== "rest" && here

    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink]
    }

    SystemClock {
        id: clock
        precision: SystemClock.Minutes
    }

    // OSD de volume: qualquer mudança (teclas, outro app) aparece sob a ilha.
    // Espera o PipeWire assentar para não piscar ao iniciar.
    property bool osdArmed: false

    Timer {
        interval: 2000
        running: true
        onTriggered: bar.osdArmed = true
    }

    Connections {
        target: bar.sink && bar.sink.audio ? bar.sink.audio : null

        function onVolumeChanged() {
            if (bar.osdArmed && Mare.mode !== "volume")
                Mare.osd("volume", bar.sink.audio.volume, bar.sink.audio.muted);
        }

        function onMutedChanged() {
            if (bar.osdArmed && Mare.mode !== "volume")
                Mare.osd("volume", bar.sink.audio.volume, bar.sink.audio.muted);
        }
    }

    Item {
        id: island

        // A ilha abraça o conteúdo, sem sobra de nenhum lado: cresce sozinha
        // quando aparece um item (bandeja, Bluetooth, música...) e encolhe
        // quando ele some. Para o relógio continuar no meio da tela, ela se
        // desloca para o lado em vez de completar o lado mais curto.
        readonly property real natural: bar.fillet * 2 + bar.pad * 4
            + left.implicitWidth + center.implicitWidth + right.implicitWidth
        // Um painel mais largo que a ilha a alarga (dos dois lados) para caber
        // inteiro dentro da borda de baixo (ombros + cantos de cada lado).
        readonly property real extra: Math.max(0,
            (bar.sheetW > 0 ? bar.sheetW + 2 * (bar.fillet + bar.corner) : 0) - natural)
        // Distância da borda esquerda da ilha até o centro do relógio.
        readonly property real clockOffset: bar.fillet + bar.pad + extra / 2
            + left.implicitWidth + bar.pad + clockBox.implicitWidth / 2

        // Para onde a ilha vai (a largura e o x abaixo chegam lá animando).
        readonly property real goalW: Math.min(bar.width, natural + extra)
        readonly property real goalX: Math.max(0, Math.min(bar.width - goalW, bar.width / 2 - clockOffset))

        anchors.top: parent.top
        width: goalW
        x: goalX
        height: bar.barH

        Behavior on width {
            NumberAnimation {
                duration: Motion.spatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.spatialCurve
            }
        }
        Behavior on x {
            NumberAnimation {
                duration: Motion.spatial
                easing.type: Easing.BezierSpline
                easing.bezierCurve: Motion.spatialCurve
            }
        }


        // O repouso reduz a opacidade do acabamento escolhido nos Ajustes.
        property real solidity: bar.panelOpen ? 1 : Settings.get("island.restOpacity")
        readonly property color topFill: Theme.alpha(Theme.panelTop, Theme.panelTop.a * solidity)
        readonly property color bottomFill: Theme.alpha(Theme.panelBottom, Theme.panelBottom.a * solidity)
        readonly property color edgeColor: Theme.glass ? Theme.glassEdge : Theme.hairline

        Behavior on solidity {
            NumberAnimation { duration: Motion.base }
        }
        onTopFillChanged: shape.requestPaint()
        onBottomFillChanged: shape.requestPaint()
        onEdgeColorChanged: shape.requestPaint()

        Canvas {
            id: shape
            anchors.fill: parent
            onWidthChanged: requestPaint()
            // A superfície pode mudar com o papel de parede (Chroma.js).
            readonly property color tone: Theme.surface
            onToneChanged: requestPaint()

            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                // O contorno é o Liquid.island: a mesma primitiva do painel.
                const o = Liquid.island(width, height - 1, bar.fillet, bar.corner);
                ctx.beginPath();
                Liquid.paint(ctx, o);
                ctx.closePath();
                if (Theme.glass) {
                    const light = ctx.createLinearGradient(0, 0, 0, height);
                    light.addColorStop(0, island.topFill);
                    light.addColorStop(1, island.bottomFill);
                    ctx.fillStyle = light;
                } else {
                    ctx.fillStyle = island.topFill;
                }
                ctx.fill();
                // A linha fina: os dois lados. O trecho reto de baixo é da
                // onda (logo abaixo), que o desenha reto quando há silêncio.
                ctx.strokeStyle = island.edgeColor;
                ctx.lineWidth = 1;
                ctx.beginPath();
                Liquid.paint(ctx, Liquid.slice(o, 0, 3));
                ctx.stroke();
                ctx.beginPath();
                Liquid.paint(ctx, Liquid.slice(o, 4, 7));
                ctx.stroke();
            }
        }

        // A ilha responde ao som: a borda de baixo ondula com o espectro do
        // que está tocando (Sound.qml), graves à esquerda e agudos à direita,
        // como se a música mexesse num líquido, e um rastro mais fraco vem atrás.
        // Com um painel aberto, ou em silêncio, é uma linha reta (o trecho reto
        // de baixo da linha fina da ilha). Desenhada na GPU (shaders/wave.frag,
        // a conta do Wave.at): um Shape refeito a cada quadro custava ~6% de
        // CPU com música (docs/baseline-mare.md).
        // A onda só existe com som (tocando, ou descendo depois): em silêncio
        // é a linha reta abaixo, e o shader nem é criado. Cada onda custava
        // ~9 MB por tela só de existir (medido no aninhado, issue 26).
        readonly property bool waving: Sound.enabled && (Sound.audible || Sound.presence > 0.001)

        // O trecho reto de baixo da linha fina, em silêncio (o mesmo traço
        // que a onda desenha parada: 1 px de osso, com meia largura além das
        // pontas, como a ponta quadrada do traço).
        Rectangle {
            // Também quando o shader não carrega (renderizador por software,
            // .qsb que o driver recusa): a ilha nunca fica sem a borda de baixo.
            visible: waveLoader.status !== Loader.Ready || !waveLoader.item
                || waveLoader.item.status === ShaderEffect.Error
            x: bar.fillet + bar.corner - 0.5
            y: island.height - 1.5
            width: island.width - 2 * (bar.fillet + bar.corner) + 1
            height: 1
            color: Theme.hairline
            antialiasing: true
        }

        Loader {
            id: waveLoader
            active: island.waving
            sourceComponent: waveComponent
        }

        Component {
            id: waveComponent

            ShaderEffect {
                id: wave
                // Espaço acima e dos lados da borda para o traço não ser cortado.
                readonly property real pad: 2
                readonly property real side: 2
                x: bar.fillet + bar.corner - side
                y: island.height - 1 - pad
                width: island.width - 2 * (bar.fillet + bar.corner) + 2 * side
                height: bar.waveRoom + pad

                readonly property real shown: Sound.presence * (bar.panelOpen ? 0 : 1)
                readonly property real amp: (bar.waveRoom - 3) * shown
                // Com um painel aberto ou em silêncio as faixas nem são lidas: os
                // valores não mudam e nada é redesenhado a cada quadro.
                readonly property bool live: amp > 0.05
                readonly property vector4d none: Qt.vector4d(0, 0, 0, 0)
                readonly property var lv: live ? Sound.levelVecs : []
                readonly property var tv: live ? Sound.trailVecs : []

                property vector2d size: Qt.vector2d(width, height)
                property vector4d l0: lv[0] || none
                property vector4d l1: lv[1] || none
                property vector4d l2: lv[2] || none
                property vector4d l3: lv[3] || none
                property vector4d l4: lv[4] || none
                property vector4d l5: lv[5] || none
                property vector4d l6: lv[6] || none
                property vector4d t0: tv[0] || none
                property vector4d t1: tv[1] || none
                property vector4d t2: tv[2] || none
                property vector4d t3: tv[3] || none
                property vector4d t4: tv[4] || none
                property vector4d t5: tv[5] || none
                property vector4d t6: tv[6] || none
                property vector4d lc: live ? Sound.levelContrast : Qt.vector4d(0, 1, 0, 0)
                property vector4d tc: live ? Sound.trailContrast : Qt.vector4d(0, 1, 0, 0)

                function rgba(c) {
                    return Qt.vector4d(c.r, c.g, c.b, c.a);
                }
                property vector4d fill: rgba(island.bottomFill)
                // O rastro: só traço, mais fraco, por baixo da linha da onda.
                property vector4d ghostColor: rgba(Qt.rgba(Theme.copper.r, Theme.copper.g, Theme.copper.b, 0.38 * shown))
                // A linha esquenta para o cobre conforme o som enche.
                property vector4d edgeColor: rgba(Qt.tint(Theme.hairline, Qt.rgba(Theme.copper.r, Theme.copper.g, Theme.copper.b,
                    Math.min(0.95, 0.45 + (live ? Sound.energy : 0) * 2.5) * shown)))
                property real edgeWidth: 1 + 0.5 * Sound.presence

                fragmentShader: Qt.resolvedUrl("shaders/wave.frag.qsb")
            }
        }

        // Grão também na ilha, bem leve.
        Image {
            x: bar.fillet
            width: parent.width - 2 * bar.fillet
            height: parent.height
            source: Qt.resolvedUrl("assets/grain.png")
            fillMode: Image.Tile
            opacity: 0.035
        }

        Item {
            anchors.fill: parent
            anchors.leftMargin: bar.fillet + bar.pad
            anchors.rightMargin: bar.fillet + bar.pad
            clip: true

            // Esquerda: marca, workspaces, sistema.
            Row {
                id: left
                x: island.extra / 2
                anchors.verticalCenter: parent.verticalCenter
                spacing: bar.gap

                Behavior on x {
                    NumberAnimation {
                        duration: Motion.spatial
                        easing.type: Easing.BezierSpline
                        easing.bezierCurve: Motion.spatialCurve
                    }
                }

                // Marca "Mk": o M em osso, o k em cobre e os eixos do logo (a
                // forma compacta de system/mk/art/make-logo.py, em vetor).
                // Abre o launcher (ou um toque no Super).
                Item {
                    id: brand
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: mark.implicitWidth + 14
                    implicitHeight: 24

                    Image {
                        id: mark
                        anchors.centerIn: parent
                        source: Qt.resolvedUrl("assets/mark.svg")
                        sourceSize.height: 20
                        smooth: true
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: Mare.openAt("launcher", brand.mapToItem(null, brand.width / 2, 0).x, bar.screen.name)
                    }
                }

                // Workspaces por letra grega (α β γ...). Sempre pelo menos três;
                // passa disso quando um workspace mais alto existe. O atual fica
                // sob um círculo de osso que desliza de uma letra para outra.
                Item {
                    id: spaces

                    readonly property int slot: 24
                    readonly property var existing: Hyprland.workspaces.values.filter(w => w.id > 0)
                    // Com as folhas por assunto (Folhas.js), as cinco ficam sempre.
                    readonly property int count: Math.max(Settings.get("workspaces.profiles") ? 5 : 3, ...existing.map(w => w.id))
                    readonly property int current: Hyprland.focusedWorkspace ? Hyprland.focusedWorkspace.id : 1

                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: count * slot + (count - 1) * bar.gap
                    implicitHeight: slot

                    Rectangle {
                        x: 1
                        y: 1
                        width: spaces.width - 2
                        height: spaces.slot - 2
                        radius: Theme.radiusPill
                        color: Theme.alpha(Theme.surfaceLow, 0.5)
                        border.width: 1
                        border.color: Theme.alpha(Theme.text, 0.16)
                    }

                    MkBubble {
                        id: activeBubble
                        visible: spaces.current >= 1 && spaces.current <= spaces.count
                        x: (spaces.current - 1) * (spaces.slot + bar.gap) + 1
                        y: 1
                        width: spaces.slot - 2
                        height: width
                        tint: Theme.text

                        transform: Scale { id: bubbleShape; origin.x: activeBubble.width / 2; origin.y: activeBubble.height / 2 }

                        Behavior on x {
                            enabled: Motion.decorative
                            NumberAnimation {
                                duration: Motion.spatial
                                easing.type: Easing.BezierSpline
                                easing.bezierCurve: Motion.spatialCurve
                            }
                        }

                        Connections {
                            target: spaces
                            function onCurrentChanged() {
                                if (Motion.decorative && activeBubble.visible)
                                    stretch.restart();
                            }
                        }

                        SequentialAnimation {
                            id: stretch
                            NumberAnimation { target: bubbleShape; property: "xScale"; to: 1.32; duration: Motion.fast }
                            NumberAnimation { target: bubbleShape; property: "xScale"; to: 1; duration: Motion.base; easing.type: Easing.OutCubic }
                        }
                        Connections {
                            target: Motion
                            function onDecorativeChanged() {
                                if (!Motion.decorative && stretch.running)
                                    stretch.complete();
                            }
                        }
                    }

                    Row {
                        spacing: bar.gap

                        Repeater {
                            model: spaces.count

                            Item {
                                id: space
                                required property int index
                                readonly property int wsId: index + 1
                                readonly property bool active: wsId === spaces.current
                                // Tem janela (uma folha fixa existe mesmo vazia).
                                readonly property bool used: spaces.existing.some(w => w.id === wsId && w.toplevels.values.length > 0)
                                // Um app de lá pediu atenção (issue 24): um ponto de cobre
                                // embaixo da letra, até você ir até a folha.
                                readonly property bool urgent: !active && spaces.existing.some(w => w.id === wsId && w.urgent)
                                // Os sinais do projeto da folha (issue 24), cada um com o
                                // ajuste dele: mudança por gravar no git (um ponto em cima,
                                // à direita) e serviço no ar, container ou porta (um traço em
                                // cima). Apagados, não em cobre: o cobre é de quem pede
                                // atenção. Sem projeto ou sem leitura, nada.
                                readonly property var project: Projects.leafState(wsId)
                                readonly property bool changed: project !== null && project.dirty === true && Settings.get("island.leafChanges") === true
                                readonly property bool serving: project !== null && project.up === true && Settings.get("island.leafServices") === true

                                width: spaces.slot
                                height: spaces.slot

                                Rectangle {
                                    anchors.fill: parent
                                    anchors.margins: 1
                                    radius: width / 2
                                    color: Theme.wash
                                    visible: spaceHover.hovered && !space.active
                                }

                                // Centro visual da letra, não da linha: o α
                                // de serifa não tem ascendente e cairia baixo.
                                TextMetrics {
                                    id: glyph
                                    font: label.font
                                    text: label.text
                                }

                                Text {
                                    id: label
                                    anchors.centerIn: parent
                                    anchors.verticalCenterOffset: label.height / 2
                                        - (label.baselineOffset + glyph.tightBoundingRect.y + glyph.tightBoundingRect.height / 2)
                                    anchors.horizontalCenterOffset: label.width / 2
                                        - (glyph.tightBoundingRect.x + glyph.tightBoundingRect.width / 2)
                                    text: Theme.wsName(space.wsId)
                                    color: space.active ? Theme.ground : space.used ? Theme.textSoft : Theme.textFaint
                                    font.family: Theme.serif
                                    font.pixelSize: Theme.fsGlyph

                                    Behavior on color {
                                        ColorAnimation { duration: Motion.fast }
                                    }
                                }

                                Rectangle {
                                    visible: space.serving
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.top: parent.top
                                    anchors.topMargin: 2
                                    width: 6
                                    height: 1
                                    color: space.active ? Theme.ground : Theme.textDim
                                }

                                Rectangle {
                                    visible: space.changed
                                    anchors.right: parent.right
                                    anchors.top: parent.top
                                    anchors.rightMargin: 3
                                    anchors.topMargin: 3
                                    width: 3
                                    height: 3
                                    radius: Theme.radiusSmall
                                    color: space.active ? Theme.ground : Theme.textDim
                                }

                                Rectangle {
                                    visible: space.urgent
                                    anchors.horizontalCenter: parent.horizontalCenter
                                    anchors.bottom: parent.bottom
                                    anchors.bottomMargin: 1
                                    width: 4
                                    height: 4
                                    radius: Theme.radiusSmall
                                    color: Theme.copper
                                }

                                HoverHandler {
                                    id: spaceHover
                                    cursorShape: Qt.PointingHandCursor
                                }

                                TapHandler {
                                    onTapped: Hypr.workspace(space.wsId)
                                }
                            }
                        }
                    }
                }

                Item { visible: Settings.get("island.showSystem"); width: bar.pad - bar.gap; height: 1 }

                // Sistema, com ícone e valor; fica cobre quando passa do limite.
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Stats.temp > 0 && Settings.get("island.showSystem")
                    icon: "󰔏"
                    text: Island.degrees(Stats.temp)
                    reserve: Island.reserve.degrees
                    iconColor: Stats.temp > 90 ? Theme.copper : Theme.textDim
                    panel: "system"
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Settings.get("island.showSystem")
                    icon: "󰇚"
                    text: Island.rate(Stats.rxRate)
                    reserve: Island.reserve.rate
                    panel: "system"
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Settings.get("island.showSystem")
                    icon: "󰍛"
                    text: Island.percent(Stats.cpu)
                    reserve: Island.reserve.percent
                    iconColor: Stats.cpu > 0.9 ? Theme.copper : Theme.textDim
                    panel: "system"
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Settings.get("island.showSystem")
                    icon: "󰘚"
                    text: Island.percent(Stats.mem)
                    reserve: Island.reserve.percent
                    iconColor: Stats.mem > 0.9 ? Theme.copper : Theme.textDim
                    panel: "system"
                }
            }

            // Centro: relógio e data; o clima ao lado.
            Row {
                id: center
                x: left.x + left.implicitWidth + bar.pad
                anchors.verticalCenter: parent.verticalCenter
                spacing: bar.pad

                Item {
                    id: clockBox
                    anchors.verticalCenter: parent.verticalCenter
                    implicitWidth: Math.max(time.implicitWidth, date.implicitWidth) + 10
                    implicitHeight: 30

                    Text {
                        id: time
                        anchors.horizontalCenter: parent.horizontalCenter
                        y: 1
                        text: Qt.formatDateTime(clock.date, "hh:mm")
                        color: Theme.text
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsText
                        font.weight: Font.Medium
                        font.features: ({ "tnum": 1 })
                    }

                    Text {
                        id: date
                        anchors.horizontalCenter: parent.horizontalCenter
                        anchors.top: time.bottom
                        anchors.topMargin: -1
                        text: Qt.locale("pt_BR").toString(clock.date, "ddd d MMM").replace(/\./g, "")
                        color: Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsLabel
                        font.letterSpacing: 0.6
                    }

                    HoverHandler { cursorShape: Qt.PointingHandCursor }
                    TapHandler {
                        onTapped: Mare.openAt("calendar", clockBox.mapToItem(null, clockBox.width / 2, 0).x, bar.screen.name)
                    }
                }

                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Weather.ready && Settings.get("island.showWeather")
                    icon: Weather.ready ? Weather.icon(Weather.data.code, Weather.data.day) : ""
                    text: Weather.ready ? Weather.data.temp + "°" : ""
                    textColor: Theme.text
                    panel: "calendar"
                }
            }

            // Direita: bandeja e indicadores.
            Row {
                id: right
                x: center.x + center.implicitWidth + bar.pad
                anchors.verticalCenter: parent.verticalCenter
                spacing: bar.gap

                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Media.active
                    icon: Media.player && Media.player.isPlaying ? "󰎈" : "󰏤"
                    iconColor: Media.player && Media.player.isPlaying ? Theme.copper : Theme.textDim
                    panel: "media"
                }

                Repeater {
                    model: SystemTray.items.values

                    TrayIcon {
                        required property var modelData
                        anchors.verticalCenter: parent.verticalCenter
                        item: modelData
                        barWindow: bar
                    }
                }

                // Gravando a tela: o tempo, em cobre. Um clique para.
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Capture.recording
                    icon: "󰑊"
                    text: Capture.clock()
                    iconColor: Theme.copper
                    textColor: Theme.copper
                    onClicked: Capture.toggleRecording()
                }

                // Modo apresentação ou jogo ligado (Modes.qml): o ícone do
                // modo, em cobre. Um clique desliga.
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Modes.on
                    icon: String.fromCodePoint(Modes.game ? 0xF0297 : 0xF0428)
                    iconColor: Theme.copper
                    onClicked: Modes.off()
                }

                // Atualizações: só aparece pelo que importa (Updates.badge).
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Updates.badge && Settings.get("updates.island")
                    icon: "󰚰"
                    text: String(Updates.count)
                    iconColor: Updates.mkAvailable ? Theme.copper : Theme.textDim
                    onClicked: {
                        Mare.settingsPage = "atualizacoes";
                        Mare.open("settings", bar.screen.name);
                    }
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: Notifs.dnd ? "󰂛" : "󰂚"
                    dot: Notifs.count > 0 && !Notifs.dnd
                    panel: "notifications"
                }
                // VPN: o escudo só aparece enquanto há um túnel aberto.
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Vpn.up
                    icon: "󰦝"
                    iconColor: Theme.copper
                    onClicked: {
                        Mare.settingsPage = "vpn";
                        Mare.open("settings", bar.screen.name);
                    }
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: !Networking.wifiEnabled ? "󰖪" : bar.online ? "󰖩" : "󰤯"
                    iconColor: bar.online ? Theme.textDim : Theme.copper
                    panel: "network"
                }
                IslandItem {
                    readonly property var adapter: Bluetooth.defaultAdapter
                    readonly property bool connected: adapter !== null && adapter.devices.values.some(d => d.connected)
                    anchors.verticalCenter: parent.verticalCenter
                    visible: adapter !== null
                    icon: adapter && !adapter.enabled ? "󰂲" : connected ? "󰂱" : "󰂯"
                    iconColor: connected ? Theme.text : Theme.textDim
                    panel: "bluetooth"
                }
                IslandItem {
                    readonly property bool ready: bar.sink !== null && bar.sink.audio !== null
                    readonly property bool muted: !ready || bar.sink.audio.muted
                    anchors.verticalCenter: parent.verticalCenter
                    icon: muted ? "󰖁" : "󰕾"
                    panel: "volume"
                    onScrolled: delta => Mare.changeVolume(delta > 0 ? 0.05 : -0.05)
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    visible: Display.hasBacklight
                    icon: Display.nightLight ? "󰖔" : "󰃠"
                    iconColor: Display.nightLight ? Theme.copper : Theme.textDim
                    panel: "display"
                    onScrolled: delta => Display.set(Display.brightness + (delta > 0 ? 0.05 : -0.05))
                }
                IslandItem {
                    readonly property bool charging: bar.battery && bar.battery.state === UPowerDeviceState.Charging
                    anchors.verticalCenter: parent.verticalCenter
                    visible: bar.battery && bar.battery.isLaptopBattery
                    icon: charging ? "󰂄" : bar.batteryPct > 60 ? "󰁹" : bar.batteryPct > 25 ? "󰁾" : "󰁻"
                    iconColor: bar.batteryPct <= 15 ? Theme.copper : Theme.textDim
                    text: Island.percent(bar.batteryPct / 100)
                    reserve: Island.reserve.percent
                    textColor: Theme.text
                    panel: "power"
                }
                IslandItem {
                    anchors.verticalCenter: parent.verticalCenter
                    icon: "󰐥"
                    panel: "session"
                }
            }
        }
    }
}
