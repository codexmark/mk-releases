pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland

// Liga workspaces do Hyprland a projetos em ~/Work e coleta o estado do
// projeto em foco (branch, containers, portas, runtime).
Singleton {
    id: root

    readonly property string home: Quickshell.env("HOME")
    readonly property string workDir: home + "/Work"
    readonly property string storePath: Quickshell.statePath("workspaces.json")
    readonly property var emptyInfo: ({ branch: "", dirty: 0, containers: [], ports: [], runtime: "" })

    // { "1": { "name": "loja-api", "dir": "/home/u/Work/loja-api" }, "4": { "name": "livre", "dir": "" } }
    property var bindings: ({})
    // Repositórios git em ~/Work (até 3 níveis): [{ name, dir }]
    property var dirs: []
    property var info: emptyInfo

    readonly property var focusedWs: Hyprland.focusedWorkspace
    readonly property int focusedId: focusedWs ? focusedWs.id : 0
    readonly property var current: bindings[String(focusedId)] || null
    readonly property string name: current ? current.name : ""
    readonly property string dir: current ? current.dir : ""
    readonly property bool free: current !== null && current.dir === ""
    readonly property color accent: current ? Theme.accentFor(current.name) : Theme.neutral
    readonly property int windowCount: focusedWs ? focusedWs.toplevels.values.length : 0
    readonly property bool needsPicker: focusedId > 0 && current === null && windowCount === 0
    readonly property int containersUp: info.containers.filter(c => c.running).length

    function bind(id, projectName, projectDir) {
        const next = Object.assign({}, bindings);
        next[String(id)] = { name: projectName, dir: projectDir };
        bindings = next;
        store.setText(JSON.stringify(next, null, 2) + "\n");
    }

    // Config do ghostty do Mk (ao lado do shell instalado). O "?" deixa a
    // config opcional e config-default-files=false ignora o ~/.config/ghostty
    // de outros desktops. Sai de Settings.dir porque o shellPath não sobe
    // acima da pasta do shell ("../ghostty" voltava como caminho relativo, e
    // o ghostty abria sem a config do Mk).
    readonly property string terminalConfig: Settings.dir + "/ghostty/config"

    // Os terminais que o Mk sabe abrir "neste diretório, rodando isto". Não há
    // padrão do XDG para terminal: a escolha fica no ajustes.json
    // ("apps.terminal", página Apps padrão dos Ajustes). O de fábrica é o
    // ghostty com a config do Mk.
    readonly property var terminals: ["ghostty", "kitty", "foot", "alacritty", "wezterm"]
    readonly property string terminal: knownTerminal(Settings.get("apps.terminal"))

    // O resumo de cada projeto ligado a uma folha, para os sinais na ilha
    // (issue 24): { "<dir>": { dirty, up } }, pelo scripts/mare-projects-brief.
    // Só existe com algum sinal ligado (Ajustes › Ilha) e alguma folha com
    // projeto; um processo por minuto para todos, e mais um pouco depois de
    // trocar de folha ou de ligar um projeto. A folha em foco usa o `info`,
    // que já é lido a cada 5 s.
    property var brief: ({})
    readonly property bool signals: Settings.get("island.leafChanges") === true || Settings.get("island.leafServices") === true
    readonly property var briefDirs: boundDirs(bindings)
    readonly property bool briefOn: signals && briefDirs.length > 0

    // O sinal da folha `id`: { dirty, up } (nulos quando não se sabe), ou
    // null se ela não tem projeto.
    function leafState(id) {
        return leafOf(bindings[String(id)] || null, id === focusedId, info, brief);
    }

    onBriefDirsChanged: briefSoon.restart()
    onBriefOnChanged: {
        if (briefOn)
            briefSoon.restart();
        else
            brief = ({});
    }
    onFocusedIdChanged: {
        if (briefOn)
            briefSoon.restart();
    }

    Timer {
        id: briefSoon
        interval: 1500
        onTriggered: {
            if (root.briefOn && !briefProc.running)
                briefProc.running = true;
        }
    }

    Timer {
        interval: 60000
        repeat: true
        running: root.briefOn
        onTriggered: briefSoon.restart()
    }

    Process {
        id: briefProc
        command: ["bash", Quickshell.shellPath("scripts/mare-projects-brief")].concat(root.briefDirs)
        stdout: StdioCollector {
            onStreamFinished: root.brief = root.briefFrom(text)
        }
    }

    // --- puro: início ---
    // Daqui até "puro: fim" nada toca no Maré, no Hyprland nem nos Ajustes:
    // são funções de texto para texto e de texto para lista, testadas fora do
    // shell com node (tests/js/Projects.test.mjs).
    // O terminal pedido, se o Mk sabe abri-lo; senão, o de fábrica.
    function knownTerminal(t) {
        return terminals.indexOf(t) >= 0 ? t : "ghostty";
    }

    // Texto -> um argumento só para o shell.
    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'";
    }

    // A linha de shell que abre o terminal `name` em `dir`. `cmd` é texto de
    // shell (vazio = só o shell do usuário) e `title`, o título da janela.
    // Cada terminal tem as suas flags; só o ghostty leva a config do Mk
    // (`config`, o caminho dela).
    function lineFor(name, dir, cmd, title, config) {
        const d = shellQuote(dir);
        const t = title ? shellQuote(title) : "";
        switch (name) {
        case "kitty":
            return `kitty --directory=${d}` + (t ? ` --title=${t}` : "") + (cmd ? ` ${cmd}` : "");
        case "foot":
            return `foot --working-directory=${d}` + (t ? ` --title=${t}` : "") + (cmd ? ` ${cmd}` : "");
        case "alacritty":
            return `alacritty --working-directory ${d}` + (t ? ` --title ${t}` : "") + (cmd ? ` -e ${cmd}` : "");
        case "wezterm":
            // Sem --always-new-process a janela nasce num wezterm já aberto e
            // este comando volta na hora (quem espera o fim, como as
            // atualizações, acharia que acabou). Não tem flag de título.
            return `wezterm start --always-new-process --cwd ${d}` + (cmd ? ` -- ${cmd}` : "");
        default:
            return `ghostty --config-default-files=false --config-file=${shellQuote("?" + config)} --working-directory=${d}`
                + (t ? ` --title=${t}` : "") + (cmd ? ` -e ${cmd}` : "");
        }
    }

    // O mesmo, para o terminal escolhido (`chosen`). Se ele foi desinstalado
    // depois da escolha, abre o ghostty: Super + Enter nunca fica sem terminal.
    // Sem `dir`, abre em `fallbackDir` (a pasta pessoal).
    function chosenLine(chosen, dir, cmd, title, config, fallbackDir) {
        const d = dir && dir !== "" ? dir : fallbackDir;
        const fallback = lineFor("ghostty", d, cmd, title, config);
        if (chosen === "ghostty")
            return fallback;
        return `if command -v ${chosen} >/dev/null 2>&1; then ${lineFor(chosen, d, cmd, title, config)}; else ${fallback}; fi`;
    }

    // As pastas dos projetos ligados a alguma folha, sem repetir, em ordem
    // (a mesma lista não dispara outra leitura).
    function boundDirs(bindings) {
        const out = [];
        for (const k of Object.keys(bindings || {})) {
            const b = bindings[k];
            if (b && typeof b.dir === "string" && b.dir.charAt(0) === "/" && out.indexOf(b.dir) < 0)
                out.push(b.dir);
        }
        return out.sort();
    }

    // A saída do mare-projects-brief, conferida: só { dir: { dirty, up } }
    // com dirty true/false/null e up true/false. Torta, vira vazio.
    function briefFrom(text) {
        let d;
        try {
            d = JSON.parse(text);
        } catch (e) {
            return {};
        }
        const out = {};
        if (d === null || typeof d !== "object" || Array.isArray(d))
            return out;
        for (const k of Object.keys(d)) {
            const e = d[k];
            if (e !== null && typeof e === "object")
                out[k] = { dirty: e.dirty === true ? true : e.dirty === false ? false : null, up: e.up === true };
        }
        return out;
    }

    // O sinal de uma folha: a em foco pelo `info` (lido a cada 5 s, com os
    // detalhes), as outras pelo resumo. Sem projeto: null. Sem leitura
    // ainda: tudo nulo (nenhum sinal, em vez de um estado inventado).
    function leafOf(binding, focused, info, brief) {
        if (!binding || !binding.dir)
            return null;
        if (focused && info && info.branch !== undefined && (info.branch !== "" || info.dirty > 0
                || (info.containers || []).length > 0 || (info.ports || []).length > 0))
            return { dirty: info.dirty > 0,
                up: (info.containers || []).some(c => c.running) || (info.ports || []).length > 0 };
        const b = brief ? brief[binding.dir] : null;
        return b ? { dirty: b.dirty, up: b.up } : { dirty: null, up: null };
    }

    // A saída do find (um caminho por linha) -> [{ name, dir }], por nome.
    function dirsFrom(text) {
        return text.split("\n")
            .filter(s => s.length > 0)
            .map(d => ({ name: d.substring(d.lastIndexOf("/") + 1), dir: d }))
            .sort((a, b) => a.name.localeCompare(b.name));
    }
    // --- puro: fim ---

    function terminalLineFor(name, dir, cmd, title) {
        return lineFor(name, dir, cmd, title, terminalConfig);
    }

    function terminalLine(dir, cmd, title) {
        return chosenLine(terminal, dir, cmd, title, terminalConfig, home);
    }

    // Abre o terminal no diretório do projeto; `cmd` roda dentro dele (lazygit, lazydocker).
    function openIn(projectDir, cmd) {
        Hypr.exec(terminalLine(projectDir, cmd, ""));
    }

    function openHere(cmd) {
        openIn(dir, cmd);
    }

    function refreshDirs() {
        listDirs.running = true;
    }

    onDirChanged: {
        info = emptyInfo;
        if (dir !== "")
            infoProc.running = true;
    }

    onNeedsPickerChanged: pickerCheck.restart()

    // Espera um pouco antes de decidir: logo depois de trocar de workspace o
    // Hyprland ainda pode estar reportando as janelas.
    Timer {
        id: pickerCheck
        interval: 250
        onTriggered: {
            // A folha do workspace vazio (Backdrop.qml) já convida a começar;
            // o seletor só abre quando chamado. Aqui só se fecha um seletor que
            // ficou aberto num workspace que ganhou janela.
            if (!root.needsPicker && Mare.mode === "picker")
                Mare.close();
        }
    }

    Timer {
        interval: 5000
        repeat: true
        running: root.dir !== ""
        onTriggered: infoProc.running = true
    }

    Process {
        id: infoProc
        command: ["bash", Quickshell.shellPath("scripts/mare-project"), root.dir]
        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.info = JSON.parse(text);
                } catch (e) {
                    root.info = root.emptyInfo;
                }
            }
        }
    }

    Process {
        id: listDirs
        command: ["find", root.workDir, "-mindepth", "2", "-maxdepth", "4", "-name", ".git", "-prune", "-printf", "%h\\n"]
        stdout: StdioCollector {
            onStreamFinished: {
                // Só troca a lista se mudou: quem depende dela (a busca) refaz tudo.
                const next = root.dirsFrom(text);
                if (JSON.stringify(next) !== JSON.stringify(root.dirs))
                    root.dirs = next;
            }
        }
    }

    Process {
        id: ensureStateDir
        running: true
        command: ["mkdir", "-p", root.storePath.substring(0, root.storePath.lastIndexOf("/"))]
    }

    FileView {
        id: store
        path: root.storePath
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: {
            try {
                root.bindings = JSON.parse(text());
            } catch (e) {
                root.bindings = {};
            }
            pickerCheck.restart();
        }
        onLoadFailed: {
            root.bindings = {};
            pickerCheck.restart();
        }
    }
}
