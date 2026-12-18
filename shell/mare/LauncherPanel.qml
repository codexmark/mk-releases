import QtQuick
import "Calc.js" as Calc
import "Search.js" as Search
import "Folhas.js" as Folhas
import "SettingsSchema.js" as Schema
import QtQuick.Layouts
import Quickshell
import Quickshell.Hyprland

// Launcher: comandos do projeto em foco, projetos de ~/Work, aplicativos e
// ajustes, numa busca só. ↑/↓ escolhe, Enter abre, Esc fecha. Cada fonte é um
// provedor (`providers`); a nota e a ordem são do Search.js (sem acento, cada
// palavra precisa casar), testado no node.
Item {
    id: panel

    readonly property int rows: 7
    property string query: ""
    property int sel: 0

    readonly property var apps: DesktopEntries.applications.values
        .filter(e => !e.noDisplay)
        .map(e => ({
            title: e.name,
            detail: e.genericName || e.comment || "",
            icon: Quickshell.iconPath(e.icon, true),
            glyph: "",
            accent: Theme.textSoft,
            run: () => e.execute()
        }))
        .sort((a, b) => a.title.localeCompare(b.title))

    // No projeto em foco quando há um; senão, na pasta pessoal.
    readonly property bool inProject: Projects.current !== null && !Projects.free
    readonly property var projectCommands: [
        { cmd: "lazygit", what: "git" },
        { cmd: "lazydocker", what: "containers" },
        { cmd: "terminal", what: "terminal" }
    ].map(c => ({
        title: c.cmd,
        detail: inProject ? c.what + " · " + Projects.name : c.what + " em ~",
        icon: "",
        glyph: "$",
        accent: Projects.accent,
        run: () => Projects.openHere(c.cmd === "terminal" ? "" : c.cmd)
    }))

    // Painéis do Maré que não têm botão na barra.
    readonly property var shellCommands: [
        { title: "ajustes", detail: "ilha, fundo, janelas, teclado e mouse", glyph: "󰒓", panel: "settings" },
        { title: "capturar a tela", detail: "área, janela, tela inteira ou vídeo", glyph: "󰄀", panel: "capture" },
        { title: "papel de parede", detail: "trocar a imagem e as cores", glyph: "󰸉", panel: "wallpaper" },
        { title: "área de transferência", detail: "histórico do que você copiou", glyph: "󰅌", panel: "clipboard" },
        { title: "emoji", detail: "procurar, copiar e colar na janela", glyph: "󰇲", panel: "emoji" },
        { title: "sistema", detail: "CPU, memória, temperatura, rede", glyph: "󰍛", panel: "system" },
        { title: "tela", detail: "brilho e luz noturna", glyph: "󰃠", panel: "display" },
        { title: "rede", detail: "Wi-Fi e Ethernet", glyph: "󰖩", panel: "network" },
        { title: "bluetooth", detail: "aparelhos e pareamento", glyph: "󰂯", panel: "bluetooth" },
        { title: "sessão", detail: "bloquear, sair, reiniciar, desligar", glyph: "󰐥", panel: "session" },
        { title: "boas-vindas", detail: "o passeio pelo Mk, de novo", glyph: "\u{f02d7}", welcome: true }
    ].map(c => ({
        title: c.title,
        detail: c.detail,
        icon: "",
        glyph: c.glyph,
        accent: Projects.accent,
        run: () => c.welcome ? Welcome.open() : Mare.open(c.panel)
    }))

    readonly property var projects: Projects.dirs.map(d => {
        const ws = Object.keys(Projects.bindings).find(k => Projects.bindings[k].name === d.name);
        return {
            title: d.name,
            detail: ws ? "projeto · workspace " + ws : "projeto · abrir em workspace novo",
            icon: "",
            glyph: "→",
            accent: Theme.accentFor(d.name),
            run: () => panel.goToProject(d, ws),
            alt: { label: "abrir o lazygit no projeto", run: () => Projects.openIn(d.dir, "lazygit") }
        };
    })

    // Os ajustes, as páginas dos Ajustes e os atalhos (a mesma lista que a
    // busca dos Ajustes usa). Escolher um abre os Ajustes nele, piscando.
    readonly property var settingsItems: Schema.entries(Settings.get("keybinds"), Settings.values, Settings.caps)
        .map(e => ({
            title: e.label,
            detail: e.where === "página" ? "ajustes · página" : "ajustes · " + e.where.toLowerCase(),
            keywords: e.text,
            icon: "",
            glyph: "󰒓",
            accent: Theme.textDim,
            run: () => {
                Mare.settingsPage = e.page;
                Mare.settingsFlash = e.key;
                Mare.open("settings");
            }
        }))

    // As extensões ligadas (Extensions.qml): os itens das de busca abrem o
    // alvo pelo xdg-open, sem shell; as de painel abrem o painel delas.
    readonly property var extensionItems: Extensions.searchItems.map(i => ({
            title: i.title,
            detail: i.detail,
            keywords: i.keywords,
            icon: "",
            glyph: "󰐱",
            accent: Theme.textDim,
            run: () => Quickshell.execDetached(["xdg-open", i.target])
        })).concat(Extensions.panels.map(e => ({
            title: e.nome,
            detail: "extensão · " + (e.descricao || "painel"),
            keywords: e.id,
            icon: "",
            glyph: "󰐱",
            accent: Theme.textDim,
            run: () => Mare.open("ext:" + e.id)
        })))

    // As folhas por assunto (Folhas.js): "mídia" ou "folha γ" leva até ela.
    readonly property var folhaItems: Settings.get("workspaces.profiles") ? Folhas.folhas.map(f => ({
            title: "folha " + Theme.wsName(f.id) + " · " + f.name,
            detail: f.desc,
            keywords: "workspace ir para área de trabalho " + f.name,
            icon: "",
            glyph: Theme.wsName(f.id),
            accent: Theme.textDim,
            run: () => Hypr.workspace(f.id),
            // Shift + Enter: leva a janela em foco para lá (se há uma).
            alt: Hyprland.activeToplevel ? { label: "levar a janela atual para lá", run: () => Hypr.moveWindowTo(f.id) } : null
        })) : []

    // Os papéis de parede pelo nome do arquivo ("duna", "madeira"): troca.
    readonly property var wallpaperItems: Wallpaper.files.map(path => {
        const file = path.split("/").pop().replace(/\.[^.]+$/, "");
        return {
            title: file.replace(/^[0-9]+(-[0-9]+)?-/, "").replace(/[-_]+/g, " "),
            detail: "papel de parede" + (path === Wallpaper.current ? " · o atual" : ""),
            keywords: "fundo imagem wallpaper " + file,
            icon: "",
            glyph: "󰸉",
            accent: Theme.textDim,
            run: () => Wallpaper.set(path)
        };
    })

    // Uma conta? O resultado vem primeiro; Enter copia.
    function calcItems(q) {
        const value = Calc.evaluate(q);
        if (value === null)
            return [];
        const shown = Calc.format(value);
        return [{
            title: "= " + shown,
            detail: "enter copia o resultado",
            icon: "",
            glyph: "󰃬",
            accent: Theme.copper,
            run: () => Quickshell.execDetached(["wl-copy", shown.replace("−", "-")])
        }];
    }

    // O histórico (History.qml, opcional): cada item ganha `boost` (o quanto
    // você o abre) e `prov` (de onde veio, para anotar ao abrir). Sem o
    // histórico, as listas passam como estão. Refeito quando o histórico ou a
    // lista mudam, não a cada tecla.
    function boosted(list, id) {
        if (!History.on)
            return list;
        const now = Date.now();
        return list.map(i => Object.assign({}, i, { prov: id, boost: History.boostOf(Search.historyKey(id, i), now) }));
    }
    readonly property var projectCommandsB: boosted(projectCommands, "projeto")
    readonly property var shellCommandsB: boosted(shellCommands, "mare")
    readonly property var projectsB: boosted(projects, "projetos")
    readonly property var appsB: boosted(apps, "apps")
    readonly property var settingsItemsB: boosted(settingsItems, "ajustes")
    // Com a busca vazia, os três que você abriu por último vêm primeiro.
    readonly property var recentItems: History.on && History.size > 0
        ? projectCommandsB.concat(shellCommandsB, projectsB, appsB, settingsItemsB)
            .filter(i => History.lastOf(Search.historyKey(i.prov, i)) > 0)
            .sort((a, b) => History.lastOf(Search.historyKey(b.prov, b)) - History.lastOf(Search.historyKey(a.prov, a)))
            .slice(0, 3)
        : []

    // As fontes da busca (contrato no Search.js): só listas prontas, nunca
    // funções que o Search.js chame de volta. Com a busca vazia, as `idle`
    // na ordem; com texto, tudo pontuado junto. Os ajustes valem um pouco
    // menos que um app de nome igual e entram no máximo três de cada vez.
    readonly property var providers: [
        { id: "conta", first: true, items: query.trim() === "" ? [] : calcItems(query) },
        { id: "recentes", idle: true, items: query.trim() === "" ? recentItems : [] },
        { id: "projeto", idle: true, items: projectCommandsB },
        { id: "mare", idle: true, items: shellCommandsB },
        { id: "projetos", idle: true, items: projectsB },
        { id: "apps", idle: true, items: appsB },
        { id: "ajustes", weight: 0.85, limit: 3, items: settingsItemsB },
        { id: "folhas", weight: 0.95, items: folhaItems },
        { id: "papeis", weight: 0.8, limit: 3, items: wallpaperItems },
        { id: "extensoes", weight: 0.9, limit: 5, items: extensionItems }
    ]

    readonly property var results: Search.gather(providers, query, rows)

    implicitWidth: 620
    // A forma acompanha o número de resultados enquanto você digita.
    implicitHeight: column.implicitHeight + 40

    onQueryChanged: sel = 0
    // A busca fica carregada o tempo todo (Tide.qml), para abrir na hora:
    // cada vez que aparece, começa limpa e com o cursor no campo.
    function shown() {
        // Só mexe no que mudou: trocar o texto refaz a lista de resultados,
        // e refazer as linhas é o que pesa numa máquina lenta.
        if (input.text !== "")
            input.text = "";
        sel = 0;
        Projects.refreshDirs();
        input.forceActiveFocus();
    }

    // --- puro: início ---
    // Daqui até "puro: fim" nada toca no Maré nem no Hyprland: testado fora
    // do shell com node (tests/js/LauncherPanel.test.mjs). A conta da busca
    // está no Search.js.
    // O primeiro workspace sem janela (`used`: os ids em uso) e sem projeto
    // (`bound`: o mapa id -> projeto), a partir de `first` (com as folhas por
    // assunto, a ζ: as cinco primeiras são dos assuntos).
    function freeWorkspace(used, bound, first) {
        let id = first > 1 ? first : 1;
        while (used.indexOf(id) >= 0 || bound[String(id)])
            id++;
        return id;
    }
    // --- puro: fim ---

    // Projeto já ligado a um workspace: vai até ele. Senão, usa o primeiro
    // workspace livre, liga ao projeto e abre um terminal lá.
    function goToProject(d, ws) {
        if (ws) {
            Hypr.workspace(ws);
            return;
        }
        const id = freeWorkspace(Hyprland.workspaces.values.map(w => w.id), Projects.bindings,
            Folhas.firstFree(Settings.get("workspaces.profiles")));
        Projects.bind(id, d.name, d.dir);
        Hypr.workspace(id);
        Projects.openIn(d.dir, "");
    }

    // `secondary`: a ação alternativa do item (Shift + Enter), se ele tem.
    function launch(index, secondary) {
        const item = results[index];
        if (!item)
            return;
        const action = secondary && item.alt ? item.alt.run : item.run;
        // Anota no histórico (se ligado), pelo provedor de onde o item veio.
        if (item.prov)
            History.record(Search.historyKey(item.prov, item));
        Mare.close();
        // Um comando que abre outro painel o faz depois de fechar este.
        Qt.callLater(action);
    }

    ColumnLayout {
        id: column
        x: 22
        y: 22
        width: parent.width - 44
        spacing: 0

        PanelHeader {
            Layout.fillWidth: true
            index: "01"
            title: "buscar"
            meta: Projects.current && !Projects.free ? "folha " + Theme.wsName(Projects.focusedId) + " · " + Projects.name
                : Folhas.nameOf(Projects.focusedId, Settings.get("workspaces.profiles")) !== ""
                ? "folha " + Theme.wsName(Projects.focusedId) + " · " + Folhas.nameOf(Projects.focusedId, Settings.get("workspaces.profiles"))
                : "Mk"
        }

        // A busca, em serifa grande, como na prancha da direção Folha.
        TextInput {
            id: input
            Layout.fillWidth: true
            Layout.topMargin: 10
            color: Theme.text
            selectionColor: Theme.copper
            selectedTextColor: Theme.ground
            font.family: Theme.serif
            font.pixelSize: Theme.fsIcon
            font.weight: Font.Light
            cursorDelegate: Rectangle {
                width: 2
                color: Theme.copper
            }
            clip: true
            onTextChanged: {
                panel.query = text;
                if (Motion.decorative && text !== "")
                    scan.restart();
            }

            Text {
                visible: input.text === ""
                text: "apps, projetos, comandos"
                color: Theme.textFaint
                font.family: Theme.serif
                font.pixelSize: Theme.fsIcon
                font.weight: Font.Light
                font.italic: true
            }

            Keys.onPressed: event => {
                if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab) {
                    panel.sel = Math.min(panel.sel + 1, panel.results.length - 1);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Up || event.key === Qt.Key_Backtab) {
                    panel.sel = Math.max(panel.sel - 1, 0);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
                    panel.launch(panel.sel, (event.modifiers & Qt.ShiftModifier) !== 0);
                    event.accepted = true;
                } else if (event.key === Qt.Key_Escape) {
                    Mare.close();
                    event.accepted = true;
                }
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.topMargin: 12
            Layout.bottomMargin: 4
            implicitHeight: 1
            color: Theme.line

            MkBubble {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * progress
                height: 3
                opacity: 1 - progress
                visible: Motion.decorative && scan.running
                property real progress: 0

                NumberAnimation on progress {
                    id: scan
                    running: false
                    from: 0
                    to: 1
                    duration: Motion.base
                    easing.type: Easing.OutCubic
                }
            }
        }

        // Resultados numerados, com linha guia até o detalhe.
        Repeater {
            model: panel.results

            Item {
                id: row
                required property var modelData
                required property int index
                readonly property bool current: index === panel.sel
                Layout.fillWidth: true
                implicitHeight: 44

                Rectangle {
                    anchors.fill: parent
                    color: row.current ? Theme.wash : "transparent"

                    Behavior on color {
                        ColorAnimation { duration: Motion.fast }
                    }
                }

                MkBubble {
                    anchors.verticalCenter: parent.verticalCenter
                    x: Theme.spaceXs
                    width: 5
                    height: row.current ? parent.height - 10 : 9
                    opacity: row.current ? 1 : 0
                    visible: opacity > 0

                    Behavior on height {
                        enabled: Motion.decorative
                        NumberAnimation { duration: Motion.base; easing.type: Easing.OutBack }
                    }
                    Behavior on opacity {
                        enabled: Motion.decorative
                        NumberAnimation { duration: Motion.fast }
                    }
                }

                Rectangle {
                    visible: row.index > 0
                    width: parent.width
                    height: 1
                    color: Theme.hairline
                    opacity: 0.6
                }

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 14
                    anchors.rightMargin: 10
                    spacing: Theme.spaceXl

                    Text {
                        text: String(row.index + 1).padStart(2, "0")
                        color: row.current ? Theme.copper : Theme.textFaint
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsSmall
                        font.letterSpacing: 1.2
                    }

                    Item {
                        implicitWidth: 20
                        implicitHeight: 20

                        Image {
                            anchors.centerIn: parent
                            visible: row.modelData.icon !== ""
                            source: row.modelData.icon
                            sourceSize.width: 20
                            sourceSize.height: 20
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: row.modelData.icon === ""
                            text: row.modelData.glyph
                            color: row.current ? Theme.copper : Theme.textDim
                            font.family: Theme.icons
                            font.pixelSize: Theme.fsGlyph
                        }
                    }

                    Text {
                        text: row.modelData.title
                        // Texto puro: um título vindo de fora (extensão, .desktop)
                        // não vira negrito, link nem imagem.
                        textFormat: Text.PlainText
                        color: row.current ? Theme.text : Theme.textSoft
                        font.family: Theme.sans
                        font.pixelSize: Theme.fsLead
                        elide: Text.ElideRight
                        Layout.maximumWidth: 240
                    }

                    Rectangle {
                        Layout.fillWidth: true
                        Layout.minimumWidth: 12
                        implicitHeight: 1
                        color: Theme.hairline
                    }

                    // Na linha escolhida, se o item tem ação alternativa, ela
                    // aparece no lugar do detalhe (Shift + Enter faz).
                    Text {
                        readonly property bool hint: !!(row.current && row.modelData.alt)
                        text: hint ? "⇧↵ " + row.modelData.alt.label : row.modelData.detail
                        textFormat: Text.PlainText
                        color: hint ? Theme.copper : Theme.textDim
                        font.family: Theme.mono
                        font.pixelSize: Theme.fsMeta
                        font.capitalization: Font.AllUppercase
                        font.letterSpacing: 1.2
                        elide: Text.ElideRight
                        horizontalAlignment: Text.AlignRight
                        Layout.maximumWidth: 230
                    }
                }

                // Só segue o mouse quando ele se move: o ponteiro parado sobre a
                // lista ao abrir não rouba a seleção do teclado.
                MouseArea {
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onPositionChanged: panel.sel = row.index
                    onClicked: mouse => panel.launch(row.index, (mouse.modifiers & Qt.ShiftModifier) !== 0)
                }
            }
        }

        Text {
            visible: panel.results.length === 0
            Layout.topMargin: 12
            Layout.bottomMargin: 8
            text: "nada encontrado para “" + panel.query + "”"
            color: Theme.textDim
            font.family: Theme.serif
            font.pixelSize: Theme.fsGlyph
            font.italic: true
        }
    }
}
