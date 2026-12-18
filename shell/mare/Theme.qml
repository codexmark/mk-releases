pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Chroma.js" as Chroma
import "ThemePalettes.js" as Palettes

Singleton {
    id: root

    readonly property string adapt: Settings.get("theme.adapt")
    readonly property var palette: Chroma.palette(adapt, Wallpaper.shownPrimary)

    readonly property var swatches: Palettes.palette(Settings.get("theme.palette"))
    readonly property bool folha: swatches.v === "folha"

    readonly property color ground: folha ? palette.ground : swatches.colors[0]
    readonly property color surface: folha ? palette.surface : swatches.colors[1]
    readonly property color elevation: swatches.colors[2]
    readonly property color tone: swatches.colors[3]
    readonly property color copper: swatches.colors[4]
    readonly property color text: swatches.colors[5]
    readonly property color surfaceLow: folha ? palette.surfaceLow : mix(ground, surface, 0.55)
    readonly property color raised: folha ? palette.raised : mix(surface, elevation, 0.44)

    readonly property color hairline: alpha(text, 0.13)
    readonly property color line: alpha(text, 0.26)
    readonly property color wash: alpha(text, 0.05)
    readonly property color textSoft: folha ? "#b0a9a0" : mix(surface, text, 0.89)
    readonly property color textDim: folha ? "#958f87" : mix(surface, text, 0.76)
    readonly property color textFaint: folha ? "#716b69" : mix(surface, text, 0.61)
    readonly property color neutral: folha ? tone : mix(tone, text, 0.52)

    readonly property string material: {
        const value = Settings.get("theme.material");
        return value === "smoked" || value === "translucent" ? value : "solid";
    }
    readonly property bool glass: material !== "solid"
    readonly property bool blur: glass && !Settings.suspendThemeBlur
    readonly property real glassOpacity: !blur ? 1 : material === "translucent" ? 0.74 : 0.88
    readonly property color panelTop: glass ? alpha(mix(surface, elevation, 0.27), glassOpacity) : surface
    readonly property color panelBottom: glass ? alpha(mix(surface, ground, 0.6), Math.min(1, glassOpacity + 0.07)) : surface
    readonly property color glassEdge: alpha(mix(copper, text, 0.4), 0.38)

    function alpha(color, opacity) {
        return Qt.rgba(color.r, color.g, color.b, opacity);
    }

    function mix(a, b, amount) {
        return Qt.rgba(a.r + (b.r - a.r) * amount, a.g + (b.g - a.g) * amount,
            a.b + (b.b - a.b) * amount, 1);
    }

    // ── tokens semânticos (issue 15; catálogo em docs/design-mare.md) ──
    // Estados: o que pede atenção, o que deu errado, e a luz noturna (âmbar,
    // a cor do próprio filtro). São os únicos tons fora do osso e do cobre.
    readonly property color alert: "#FF8F66"
    readonly property color error: "#ff5f40"
    readonly property color night: "#F2B84B"
    // Mais apagado que textFaint: o que existe mas não está em jogo (um dia de
    // outro mês, um container parado). Quente, como o resto da Folha.
    readonly property color textGhost: folha ? "#4a4541" : mix(surface, text, 0.37)

    // O osso e o cobre com transparência, para desenho (Canvas) e camadas.
    function boneA(a) {
        return alpha(text, a);
    }
    function copperA(a) {
        return alpha(copper, a);
    }
    function groundA(a) {
        return Qt.rgba(ground.r, ground.g, ground.b, a);
    }

    // Tipo: a escala de tamanhos (px), do rótulo mono ao número grande.
    readonly property int fsTiny: 8       // marcas mínimas (um selo num item)
    readonly property int fsLabel: 9      // rótulos mono em maiúsculas
    readonly property int fsMeta: 10      // metadados, legendas
    readonly property int fsSmall: 11     // texto secundário, itens da ilha
    readonly property int fsBody: 12      // texto corrido dos painéis
    readonly property int fsText: 13      // linhas de lista, nomes
    readonly property int fsLead: 14      // destaque de uma linha
    readonly property int fsGlyph: 15     // as letras gregas da ilha
    readonly property int fsTitle: 16     // títulos de bloco
    readonly property int fsSubtitle: 17
    readonly property int fsHeading: 18
    readonly property int fsPanel: 19     // o título de cada painel (PanelHeader)
    readonly property int fsDisplay: 20   // frases e títulos grandes em serifa
    readonly property int fsAction: 22    // ícones das ações (sessão)
    readonly property int fsHero: 24
    readonly property int fsEmoji: 26
    readonly property int fsIcon: 30      // ícone grande (a nota da mídia)
    readonly property int fsBig: 40       // um número grande (a bateria)
    readonly property int fsJumbo: 44     // o maior número (o dia, a escala)

    // Raios: a Folha é quase reta; 2 é o canto padrão de placa e botão.
    readonly property int radiusSmall: 2
    readonly property int radius: 3
    readonly property int radiusMid: 4
    readonly property int radiusLarge: 6
    readonly property int radiusRound: 8
    // Espaço: a escala dos layouts (spacing, rowSpacing, columnSpacing).
    readonly property int spaceHair: 2
    readonly property int spaceXs: 4
    readonly property int spaceSm: 6
    readonly property int spaceMd: 8
    readonly property int space: 10
    readonly property int spaceLg: 12
    readonly property int spaceXl: 14
    readonly property int space2xl: 16

    // Pílula: o Qt limita o raio à metade da altura, então qualquer coisa com
    // até 20 px de altura vira pílula.
    readonly property int radiusPill: 10

    // Mantido para os painéis que pedem uma cor por projeto: agora é sempre o cobre.
    function accentFor(name) {
        return copper;
    }

    readonly property var families: Qt.fontFamilies()
    readonly property string serif: families.indexOf("Fraunces") >= 0 ? "Fraunces" : "Noto Serif"
    readonly property string sans: families.indexOf("Space Grotesk") >= 0 ? "Space Grotesk" : "Inter"
    readonly property string mono: families.indexOf("Space Mono") >= 0 ? "Space Mono"
        : families.indexOf("SpaceMono Nerd Font") >= 0 ? "SpaceMono Nerd Font"
        : families.indexOf("GeistMono Nerd Font") >= 0 ? "GeistMono Nerd Font" : "JetBrainsMono Nerd Font"
    // Ícones (Nerd Font) quando o mono escolhido não os tem.
    readonly property string icons: families.indexOf("GeistMono Nerd Font") >= 0 ? "GeistMono Nerd Font" : "JetBrainsMono Nerd Font"

    // Workspaces por letra grega, como na ilha do Ryoku: 1 = α, 2 = β...
    readonly property var greek: ["α", "β", "γ", "δ", "ε", "ζ", "η", "θ", "ι", "κ"]
    function wsName(id) {
        return id >= 1 && id <= greek.length ? greek[id - 1] : String(id);
    }

    // Rótulos: mono em maiúsculas espaçadas, como "FUNÇÃO ——— engenheiro".
    readonly property real labelSpacing: 1.6

    // O contrato das cores para os apps do Mk ($XDG_STATE_HOME/mk/paleta.json,
    // versão 1, veja Chroma.contract): gravado quando muda, um pouco depois
    // (trocar de papel de parede não grava duas vezes).
    readonly property string paletteText: JSON.stringify(Chroma.contract(adapt, Wallpaper.shownPrimary, Wallpaper.landed), null, 2) + "\n"
    readonly property string paletteDir: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/mk"
    onPaletteTextChanged: paletteSave.restart()
    Component.onCompleted: paletteSave.restart()

    Timer {
        id: paletteSave
        interval: 400
        onTriggered: paletteDirProc.running = true
    }
    Process {
        id: paletteDirProc
        command: ["mkdir", "-p", paletteDir]
        onExited: paletteFile.setText(paletteText)
    }
    FileView {
        id: paletteFile
        path: paletteDir + "/paleta.json"
        printErrors: false
    }

    // O terminal do Mk com o mesmo tom (Chroma.ghostty): o Maré grava o
    // arquivo que o config do Ghostty inclui e, se ele mudou, pede aos
    // terminais abertos que releiam a configuração (SIGUSR2), sem reiniciar.
    readonly property string ghosttyText: Chroma.ghostty(adapt, Wallpaper.shownPrimary)
    onGhosttyTextChanged: ghosttySave.restart()
    Timer {
        id: ghosttySave
        interval: 500
        onTriggered: {
            ghosttyFile.reload();
            if (ghosttyFile.text() === root.ghosttyText)
                return;
            ghosttyFile.setText(root.ghosttyText);
            ghosttyReload.running = true;
        }
    }
    FileView {
        id: ghosttyFile
        path: Settings.dir + "/ghostty-paleta"
        blockLoading: true
        printErrors: false
    }
    Process {
        id: ghosttyReload
        // Só os terminais do Mk (lançados com a config dele): os Ghostty que a
        // pessoa abre com a config dela não recebem recarga que não pediram.
        command: ["pkill", "-USR2", "-f", "--", "ghostty .*--config-file=\\??" + Settings.regexQuote(Settings.dir + "/ghostty/config")]
    }
}
