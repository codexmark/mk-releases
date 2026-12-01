pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Chroma.js" as Chroma

// Direção Folha: os tokens do perfil codexmark. Preto que nunca é preto,
// texto em tons de osso, linhas finas e um único destaque, o cobre queimado.
// Projetos se distinguem por número e nome, não por cor.
Singleton {
    id: root

    // Superfícies: do fundo ao mais elevado, todas quentes, nenhuma preta pura.
    // São os tokens de contexto: no modo "sutil" (Ajustes › Fundo) pegam um
    // pouco do matiz do papel de parede, com a mesma luminosidade (Chroma.js,
    // issue 21). O resto deste arquivo é marca e não muda.
    readonly property string adapt: Settings.get("theme.adapt")
    readonly property var palette: Chroma.palette(adapt, Wallpaper.shownPrimary)
    readonly property color ground: palette.ground
    readonly property color surfaceLow: palette.surfaceLow
    readonly property color surface: palette.surface
    readonly property color raised: palette.raised

    // Linhas: o osso em transparência (13% e 26% no perfil).
    readonly property color hairline: Qt.rgba(205 / 255, 196 / 255, 186 / 255, 0.13)
    readonly property color line: Qt.rgba(205 / 255, 196 / 255, 186 / 255, 0.26)
    readonly property color wash: Qt.rgba(205 / 255, 196 / 255, 186 / 255, 0.05)

    // Texto: osso e cinzas quentes.
    readonly property color text: "#cdc4ba"
    readonly property color textSoft: "#b0a9a0"
    readonly property color textDim: "#958f87"
    readonly property color textFaint: "#716b69"
    readonly property color neutral: "#807a73"

    // O único destaque.
    readonly property color copper: "#ce5e32"

    // ── tokens semânticos (issue 15; catálogo em docs/design-mare.md) ──
    // Estados: o que pede atenção, o que deu errado, e a luz noturna (âmbar,
    // a cor do próprio filtro). São os únicos tons fora do osso e do cobre.
    readonly property color alert: "#FF8F66"
    readonly property color error: "#ff5f40"
    readonly property color night: "#F2B84B"
    // Mais apagado que textFaint: o que existe mas não está em jogo (um dia de
    // outro mês, um container parado). Quente, como o resto da Folha.
    readonly property color textGhost: "#4a4541"

    // O osso e o cobre com transparência, para desenho (Canvas) e camadas.
    function boneA(a) {
        return Qt.rgba(205 / 255, 196 / 255, 186 / 255, a);
    }
    function copperA(a) {
        return Qt.rgba(206 / 255, 94 / 255, 50 / 255, a);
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
