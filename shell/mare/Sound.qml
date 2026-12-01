pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import "Wave.js" as Wave

// O som que está tocando, em faixas dos graves aos agudos (scripts/mare-cava).
// A ilha usa para ondular a borda de baixo com a música, com um rastro atrás
// (as contas estão no Wave.js). Em silêncio o cava
// repete a mesma linha, que é ignorada: nada é redesenhado.
//
// O cava só roda enquanto algum programa toca som (issue 20): ouvir o
// PipeWire a 30 quadros por segundo custava, em repouso, mais CPU que o
// Maré inteiro (docs/baseline-mare.md). "Tocando" é um link ativo saindo de
// um stream de reprodução; um player pausado deixa o link em Paused e não
// conta. O cava capta a saída (o monitor do alto-falante), nunca o
// microfone, e o link dele vai do alto-falante para ele, não de um stream.
// Quando o som para, ele fica mais `linger` ms: a onda desce devagar e a
// troca de faixa não reinicia o cava.
Singleton {
    id: root

    // 28: o shader da onda (shaders/wave.frag) recebe exatamente isso, em
    // sete vec4.
    readonly property int bands: 28
    // A onda é enfeite: fora com movimento reduzido e no modo jogo
    // (Motion.decorative), e aí o cava nem roda.
    readonly property bool enabled: Settings.get("island.sound") && Motion.decorative

    // 0 a 1 por faixa, e a média.
    property var levels: []
    // O mesmo, com atraso: a segunda linha da ilha.
    property var trail: []
    // O mesmo, pronto para o shader da ilha, uma conta por quadro para todas
    // as telas: as faixas em sete vec4 e o contraste do quadro (Wave.contrast).
    property var levelVecs: vecs([])
    property var trailVecs: vecs([])
    property vector4d levelContrast: Qt.vector4d(0, 1, 0, 0)
    property vector4d trailContrast: Qt.vector4d(0, 1, 0, 0)
    property real energy: 0
    // Sobe quando há som e desce devagar quando para (a onda não some de estalo).
    property real presence: energy > 0.015 ? 1 : 0

    Behavior on presence {
        NumberAnimation { duration: 600; easing.type: Easing.OutCubic }
    }

    property string last: ""

    // Os links que saem de um stream de reprodução (rastreados: sem isso o
    // estado deles não chega).
    readonly property var streams: Pipewire.linkGroups.values.filter(g => g.source && g.source.isStream)
    PwObjectTracker {
        objects: root.streams
    }
    readonly property bool playing: streams.some(g => g.state === PwLinkState.Active)
    readonly property int linger: 4000
    // Há som agora, ou parou há menos de `linger` ms.
    readonly property bool audible: playing || lingering.running

    onPlayingChanged: {
        if (!playing)
            lingering.restart();
    }

    Timer {
        id: lingering
        interval: root.linger
    }

    function vecs(a) {
        const out = [];
        for (let i = 0; i < bands; i += 4)
            out.push(Qt.vector4d(a[i] || 0, a[i + 1] || 0, a[i + 2] || 0, a[i + 3] || 0));
        return out;
    }

    function vec(c) {
        return Qt.vector4d(c[0], c[1], c[2], 0);
    }

    function clear() {
        levels = [];
        trail = [];
        levelVecs = vecs([]);
        trailVecs = vecs([]);
        levelContrast = vec(Wave.contrast([], bands));
        trailContrast = vec(Wave.contrast([], bands));
        energy = 0;
    }

    function feed(line) {
        if (line === last)
            return;
        last = line;
        const parts = line.split(";");
        const raw = [];
        for (let i = 0; i < bands; i++)
            raw.push((parseInt(parts[i]) || 0) / 100);
        levels = Wave.smooth(levels, raw, bands);
        trail = Wave.trail(trail, levels, bands);
        levelVecs = vecs(levels);
        trailVecs = vecs(trail);
        levelContrast = vec(Wave.contrast(levels, bands));
        trailContrast = vec(Wave.contrast(trail, bands));
        let sum = 0;
        for (let i = 0; i < bands; i++)
            sum += levels[i];
        energy = sum / bands;
    }

    onEnabledChanged: {
        if (!enabled) {
            clear();
            last = "";
        }
    }

    Process {
        id: cava
        running: root.enabled && root.audible && !retry.running
        command: ["bash", Quickshell.shellPath("scripts/mare-cava"), String(root.bands)]
        stdout: SplitParser {
            onRead: line => root.feed(line)
        }
        // Sem o cava instalado (127), tenta de novo de vez em quando; se ele
        // caiu por outro motivo, logo.
        onExited: (code, status) => {
            root.clear();
            retry.interval = code === 127 ? 60000 : 4000;
            // Parado de propósito (o som acabou) não é queda: sem nova tentativa.
            if (root.enabled && root.audible)
                retry.restart();
        }
    }

    Timer {
        id: retry
    }
}
