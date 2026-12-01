pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import Quickshell.Services.Pipewire
import "SettingsSchema.js" as Schema
import "Panels.js" as Registry

// Estado da linha: qual painel ela mostra agora.
// rest é a pílula; os outros são painéis que crescem a partir dela.
// toast e osd são passageiros: voltam sozinhos para rest.
Singleton {
    id: root

    // Os painéis e os passageiros vêm do registro (Panels.js).
    readonly property var panels: Registry.ids(Registry.panels)
    readonly property var transients: Registry.ids(Registry.transients)

    // O descanso de tela está na tela (ScreenSaver.qml, um por monitor).
    property bool saver: false
    property string mode: "rest"

    // Quando um painel deu lugar a outro (e não abriu do repouso). O Monitor
    // usa para não confundir essa troca com um clique fora.
    property double switchedAt: 0
    property string lastMode: "rest"
    onModeChanged: {
        if (mode !== "rest" && lastMode !== "rest")
            switchedAt = Date.now();
        // A tela do painel (issue 17): a do clique, se veio de um clique na
        // ilha; senão, a que estava em foco quando abriu. Trocar de painel
        // fica na mesma tela, e o foco ir para outra tela não o leva junto.
        screen = screenAfter(mode, lastMode, screenHint, screen, focusedScreen);
        screenHint = "";
        lastMode = mode;
    }

    // Em que tela está o painel aberto (o nome da saída: "DP-1"). Valem também
    // para os passageiros (aviso, OSD), a folha dos Ajustes e o Alt+Tab.
    property string screen: ""
    // A tela de onde veio o clique que está abrindo um painel (openAt/open).
    property string screenHint: ""
    readonly property string focusedScreen: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""
    // A tela do painel entre as que existem; se a guardada não existe (ainda
    // nada foi aberto), a primeira.
    readonly property string at: screenAmong(screen, Quickshell.screens.map(s => s.name))

    // A tela do painel aberto foi desligada (hotplug): o painel fecha, em vez
    // de reaparecer em outra tela sem ninguém pedir.
    Connections {
        target: Quickshell
        function onScreensChanged() {
            if (root.mode !== "rest" && root.screenAmong(root.screen, Quickshell.screens.map(s => s.name)) !== root.screen)
                root.close();
        }
    }

    // Onde o painel desce: o centro (em x, na tela) do item da ilha que foi
    // clicado. -1 = no meio (painéis abertos por atalho de teclado).
    property real originX: -1

    // Nada de geometria de tela mora aqui além de originX: este singleton é
    // um só para todos os monitores, e cada monitor tem a sua ilha e o seu
    // painel. O encaixe entre os dois é ligado no Monitor.qml.

    // Posição no Alt+Tab; o painel faz o módulo pelo número de janelas.
    property int switchIndex: 0

    // OSD: o que mudou (volume, brilho) e o novo valor, de 0 a 1.
    property string osdKind: ""
    property real osdValue: 0
    property bool osdMuted: false

    readonly property bool isTransient: transients.indexOf(mode) >= 0

    // Painéis que recebem o teclado enquanto abertos.
    // Todo painel aberto recebe o teclado: é o que faz o Esc fechá-lo (antes
    // só a busca, o Alt+Tab e a área de transferência recebiam, e nos outros
    // o Esc ia para a janela de baixo). Os passageiros (aviso, OSD), não.
    readonly property bool wantsKeyboard: mode !== "rest" && mode !== "picker" && !isTransient && !sheetMode

    // Para uma janela ignorar o espaço reservado da ilha (ficar por cima ou
    // por trás dela), o protocolo pede a zona exclusiva -1. Com o tamanho da
    // interface diferente de 100% (QT_SCALE_FACTOR) o valor é multiplicado
    // pela escala, e -1 virava 0 ("fique abaixo da ilha"): os painéis desciam
    // e o fundo parava antes do alto. Este é o valor que, depois da escala,
    // dá -1. Use com exclusionMode: ExclusionMode.Normal.
    readonly property real uiScale: Number(Quickshell.env("QT_SCALE_FACTOR")) || 1
    readonly property int ignoreZone: -Math.ceil(1 / uiScale)

    // Os Ajustes são uma folha no meio da tela (SettingsWindow), não descem da ilha.
    readonly property bool sheetMode: mode === "settings"
    property string settingsPage: "ilha"
    // Um ajuste para piscar quando os Ajustes abrirem (a busca da ilha achou
    // ele); a folha pisca e limpa.
    property string settingsFlash: ""

    // Pelo teclado (os atalhos chamam o IPC toggle): age na tela em foco. O
    // painel aberto nela fecha; aberto em outra tela, vem para esta.
    // Um painel do Mk ou de uma extensão ligada (modo "ext:<id>").
    function known(panel) {
        return panels.indexOf(panel) >= 0 || Extensions.isPanel(panel);
    }

    function toggle(panel) {
        if (!known(panel))
            return;
        const action = shortcutAction(mode, panel, focusedScreen, at);
        if (action === "close") {
            mode = "rest";
            return;
        }
        originX = -1;
        if (action === "move")
            screen = focusedScreen;
        else {
            screenHint = focusedScreen;
            mode = panel;
            screenHint = "";
        }
    }

    // Abre (ou fecha) um painel embaixo do item da ilha em `x`, na tela
    // `screenName` (a da ilha clicada; vazio: a em foco).
    function openAt(panel, x, screenName) {
        if (!known(panel))
            return;
        if (shortcutAction(mode, panel, screenName || "", at) === "close") {
            mode = "rest";
            return;
        }
        originX = x;
        screenHint = screenName || "";
        // O mesmo painel, clicado na ilha de outra tela: passa para lá.
        if (mode === panel)
            screen = screenHint;
        else
            mode = panel;
        screenHint = "";
    }

    function open(panel, screenName) {
        if (!known(panel))
            return;
        screenHint = screenName || "";
        if (mode === panel && screenHint !== "")
            screen = screenHint;
        mode = panel;
        screenHint = "";
    }

    function close() {
        mode = "rest";
    }

    // --- puro: início ---
    // A política das telas (issue 17), sem estado: testada no node
    // (tests/js/Mare.test.mjs).

    // A tela do painel depois de uma troca de modo: a do clique (`hint`), se
    // veio de um clique na ilha ou de um atalho; senão, abrindo do repouso, a
    // em foco; trocando de painel, a mesma. Voltando ao repouso, guarda a
    // última (o Alt+Tab e a busca ficam prontos lá).
    function screenAfter(mode, lastMode, hint, current, focused) {
        if (mode === "rest")
            return current;
        if (hint !== "")
            return hint;
        return lastMode === "rest" || current === "" ? focused : current;
    }

    // A tela guardada, se ela existe; senão, a primeira (ou nenhuma).
    function screenAmong(name, names) {
        return names.indexOf(name) >= 0 ? name : (names[0] || "");
    }

    // O que pedir `panel` na tela `where` faz (atalho: a em foco; clique: a
    // da ilha): "close" se ele está aberto lá (ou não se sabe a tela),
    // "move" se está aberto em outra tela, "open" se não está aberto.
    function shortcutAction(mode, panel, where, at) {
        if (mode !== panel)
            return "open";
        return where === "" || where === at ? "close" : "move";
    }
    // --- puro: fim ---

    // Mostra um estado passageiro por `ms`, sem atropelar um painel aberto.
    function flash(transient, ms) {
        if (mode !== "rest" && !isTransient)
            return;
        // Um passageiro que nasce do repouso desce no meio da ilha, não
        // embaixo do item clicado da última vez (talvez em outra tela).
        if (mode === "rest")
            originX = -1;
        // Um passageiro aparece na tela em foco na hora em que nasce, também
        // quando outro ainda está na tela: o volume mudado logo depois de
        // passar para a outra tela mostrava o OSD na de antes (visto em duas
        // telas físicas). No mesmo modo o onModeChanged não roda, e a tela
        // é posta aqui.
        if (mode === transient) {
            if (focusedScreen !== "")
                screen = focusedScreen;
        } else {
            screenHint = focusedScreen;
            mode = transient;
            screenHint = "";
        }
        flashTimer.interval = ms;
        flashTimer.restart();
    }

    function osd(kind, value, muted) {
        osdKind = kind;
        osdValue = Math.max(0, Math.min(1, value));
        osdMuted = muted === true;
        flash("osd", 1300);
    }

    // Primeiro Alt+Tab abre já na janela anterior; os seguintes avançam.
    function switchStep(step) {
        if (mode !== "switcher") {
            switchIndex = step > 0 ? 1 : -1;
            // É um atalho: age na tela em foco, mesmo com um painel aberto em
            // outra, e desce no meio da ilha.
            originX = -1;
            screenHint = focusedScreen;
            mode = "switcher";
            screenHint = "";
        } else {
            switchIndex += step;
        }
    }

    function changeVolume(delta) {
        const sink = Pipewire.defaultAudioSink;
        if (!sink || !sink.audio)
            return;
        sink.audio.muted = false;
        sink.audio.volume = Math.max(0, Math.min(1, sink.audio.volume + delta));
    }

    function changeBrightness(arg) {
        brightnessProc.command = ["brightnessctl", "-m", "set", arg];
        brightnessProc.running = true;
    }

    Timer {
        id: flashTimer
        onTriggered: {
            if (root.isTransient)
                root.mode = "rest";
        }
    }

    // brightnessctl -m imprime: device,class,atual,percentual,máximo
    Process {
        id: brightnessProc
        stdout: StdioCollector {
            onStreamFinished: {
                const pct = parseInt((text.split(",")[3] || "").replace("%", ""));
                if (!isNaN(pct)) {
                    Display.brightness = pct / 100;
                    root.osd("brightness", pct / 100);
                }
            }
        }
    }

    // qs -c mare ipc call mare toggle calendar
    IpcHandler {
        target: "mare"

        function toggle(panel: string): void {
            root.toggle(panel);
        }

        function close(): void {
            root.close();
        }


        // Captura direta, sem painel: shot copiar | area | janela | tela | ler
        function shot(mode: string): void {
            root.close();
            Capture.shot(mode);
        }

        // Começa ou para a gravação da tela.
        function record(): void {
            Capture.toggleRecording();
        }

        // Bloqueia a tela (Super + L, hypridle, antes de suspender).
        function lock(): void {
            root.close();
            root.saver = false;
            Lock.lock();
        }

        // O descanso de tela: saver on | off | toggle. Quem liga é o
        // hypridle (Ajustes › Energia); qualquer tecla ou o mouse desliga.
        function saver(state: string): string {
            if (state === "on") {
                root.close();
                root.saver = !Lock.locked;
            } else if (state === "off")
                root.saver = false;
            else if (state === "toggle") {
                root.close();
                root.saver = !root.saver && !Lock.locked;
            } else
                return "uso: saver on | off | toggle";
            return root.saver ? "ligado" : "desligado";
        }

        // Abre os Ajustes numa página: settings janelas
        function settings(page: string): void {
            if (page !== "")
                root.settingsPage = page;
            // Como um atalho: na tela em foco.
            root.open("settings", root.focusedScreen);
        }

        // Muda um ajuste, como o painel: set hypr.gapsIn 10 / set island.showWeather false
        // O valor é lido como JSON (10, false, "texto"); se assim não serve,
        // como texto puro (set ui.algo escuro). Valor que o esquema não aceita
        // é recusado sem mudar nada, e a resposta começa com "recusado:".
        function set(key: string, value: string): string {
            let parsed;
            try {
                parsed = JSON.parse(value);
            } catch (e) {
                parsed = value;
            }
            let why = Settings.set(key, parsed);
            if (why !== "" && parsed !== value && Schema.check(key, value) === "")
                why = Settings.set(key, value);
            if (why !== "")
                return "recusado: " + key + ": " + why;
            // O esquema aceitou; o Hyprland ainda vai responder (120 ms
            // depois, e pode recusar e desfazer). A resposta diz isso em vez
            // de parecer que já pegou. Só quando há mesmo algo a caminho: um
            // valor que já era esse não manda nada ao Hyprland.
            return key + " = " + JSON.stringify(Settings.get(key))
                + (Schema.touchesHypr(key) && Settings.hyprBusy ? " (aguardando o hyprland: confira com status)" : "");
        }

        // Como ficou a última mudança de ajuste: "aguardando: ..." enquanto o
        // Hyprland não respondeu ou o arquivo não foi gravado, "erro: ..." se
        // ele recusou (o valor volta ao que era) ou a gravação falhou, "ok".
        function status(): string {
            return Settings.status;
        }

        // As extensões locais (Extensions.qml): extension <id> on | off | estado.
        // "extension todas estado" lista o que foi achado.
        function extension(id: string, action: string): string {
            if (id === "todas")
                return Extensions.found.map(f => f.id + ": " + (!f.ok ? "não carrega" : Extensions.enabled.indexOf(f.id) >= 0 ? "ligada" : "desligada")).join("\n");
            const f = Extensions.found.find(x => x.id === id);
            if (!f)
                return "extensão não encontrada: " + id;
            if (action === "on" || action === "off") {
                if (!f.ok)
                    return "não carrega: " + f.erros.join("; ");
                Extensions.setEnabled(id, action === "on");
            } else if (action !== "estado")
                return "uso: extension <id> on | off | estado";
            const on = Extensions.enabled.indexOf(id) >= 0;
            return id + ": " + (!f.ok ? "não carrega: " + f.erros.join("; ") : on ? (Extensions.safe ? "ligada (sessão segura: não roda)" : "ligada") : "desligada")
                + (Extensions.failed[id] ? " (falhou nesta sessão: " + Extensions.failed[id] + ")" : "");
        }

        // O player em destaque (Media.qml): media estado | toggle | next |
        // previous | seek:<segundos, com sinal>. Devolve o estado em JSON
        // (o mesmo que o painel de mídia mostra), depois da ação.
        function media(action: string): string {
            const p = Media.player;
            if (action !== "estado" && !p)
                return "nenhum player";
            if (action === "toggle")
                p.togglePlaying();
            else if (action === "next")
                p.next();
            else if (action === "previous")
                p.previous();
            else if (action.startsWith("seek:")) {
                const s = Number(action.slice(5));
                if (!isFinite(s) || !p.canSeek)
                    return "seek precisa de um número, e um player que deixe";
                p.seek(s);
            } else if (action !== "estado")
                return "uso: media estado | toggle | next | previous | seek:<s>";
            return JSON.stringify(p ? {
                player: p.identity, title: p.trackTitle, artist: p.trackArtist, album: p.trackAlbum,
                art: p.trackArtUrl, playing: p.isPlaying, position: Math.round(p.position),
                length: Math.round(p.length), active: Media.active,
                players: Media.players.map(x => x.identity)
            } : { player: null, active: false, players: [] });
        }

        // O valor que vale para um ajuste agora: get hypr.gapsIn
        function get(key: string): string {
            if (!Object.prototype.hasOwnProperty.call(Settings.effective, key))
                return "ajuste desconhecido: " + key;
            return JSON.stringify(Settings.get(key));
        }

        // Boas-vindas: welcome abrir | continuar | fechar | fim | seguir | voltar | estado
        function welcome(action: string): string {
            if (action === "abrir") {
                root.close();
                Welcome.open();
            } else if (action === "continuar")
                Welcome.resume();
            else if (action === "fechar")
                Welcome.close();
            else if (action === "fim")
                Welcome.finish();
            else if (action === "seguir")
                Welcome.next();
            else if (action === "voltar")
                Welcome.back();
            else if (action !== "estado")
                return "uso: welcome abrir | continuar | fechar | fim | seguir | voltar | estado";
            return (!Welcome.shown ? "fechada" : (Welcome.paused ? "recolhida" : "aberta") + ", passo " + (Welcome.step + 1) + " de " + Welcome.count)
                + (Welcome.seen ? ", já vista" : ", ainda não vista");
        }

        function state(): string {
            return root.saver ? "saver" : root.mode;
        }

        // As leituras do sistema de agora (Stats.qml), em JSON: stats
        function stats(): string {
            return JSON.stringify({
                cpu: Math.round(Stats.cpu * 1000) / 1000, mem: Math.round(Stats.mem * 1000) / 1000,
                temp: Math.round(Stats.temp * 10) / 10, rx: Math.round(Stats.rxRate), tx: Math.round(Stats.txRate),
                disk: Math.round(Stats.disk * 1000) / 1000,
                gpu: Stats.gpu < 0 ? null : Math.round(Stats.gpu * 1000) / 1000,
                vram: Stats.gpu < 0 ? null : Math.round(Stats.vramUsedGb * 100) / 100,
                samples: Stats.cpuHistory.length
            });
        }

        // Abre um painel embaixo da posição x da tela (como um clique na ilha).
        function toggleAt(panel: string, x: real): void {
            root.openAt(panel, x, root.focusedScreen);
        }

        // Alt+Tab: next / prev
        function switcher(direction: string): void {
            root.switchStep(direction === "prev" ? -1 : 1);
        }

        // Roda um programa no diretório do projeto em foco: here lazygit
        function here(cmd: string): void {
            Projects.openHere(cmd);
        }

        // Teclas de mídia: volume +5 / -5 / mute; brilho +5 / -5 (em %)
        function volume(change: string): void {
            if (change === "mute") {
                const sink = Pipewire.defaultAudioSink;
                if (sink && sink.audio)
                    sink.audio.muted = !sink.audio.muted;
            } else {
                root.changeVolume(parseInt(change) / 100);
            }
        }

        function brightness(change: string): void {
            const n = parseInt(change);
            root.changeBrightness(Math.abs(n) + "%" + (n < 0 ? "-" : "+"));
        }

        function dnd(): bool {
            Notifs.dnd = !Notifs.dnd;
            return Notifs.dnd;
        }

        // Modo apresentação e modo jogo (Modes.qml): alternam e devolvem se
        // ficaram ligados. Ligar um desliga o outro.
        function present(): bool {
            return Modes.toggle("present");
        }

        function game(): bool {
            return Modes.toggle("game");
        }
    }
}
