pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Papel de parede e a cor que sai dele. O Maré desenha o papel de parede
// (Backdrop.qml) e tinge a interface com o matiz da cor principal da imagem.
Singleton {
    id: root

    // <pasta de imagens do sistema>/Wallpapers: ~/Imagens em português,
    // ~/Pictures em inglês (xdg-user-dir). Vazio até a pasta ser achada.
    property string dir: ""
    // Os que vêm com o Mk (system/mk/art/make-wallpapers.py), ao lado do shell.
    readonly property string bundled: Quickshell.shellPath("wallpapers")
    readonly property string storePath: Quickshell.statePath("wallpaper.json")

    // O papel de parede de fábrica: uma instalação nova nasce com ele. Vale
    // uma vez só, e nunca por cima de uma escolha. Quem já usava o Mk não o
    // recebe: a migração de usuário abaixo grava a marca para essa gente. Como
    // o mk-update reinicia o Maré antes de rodar as migrações, o de fábrica só
    // é aplicado com a migração já constando como feita (uma instalação nova
    // nasce com todas marcadas), do mesmo jeito que as boas-vindas.
    readonly property string factory: bundled + "/00-6-mare.jpg"
    readonly property string factoryMark: Settings.dir + "/.papel-de-fabrica"
    readonly property string migration: "20261128-papel-de-fabrica.sh"
    readonly property string gatePath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state"))
        + "/mk/migrations/" + migration
    property bool storeChecked: false
    property bool markChecked: false
    property bool marked: false
    property bool gateChecked: false
    property bool fresh: false

    function factoryCheck() {
        if (!storeChecked || !markChecked || !gateChecked)
            return;
        if (fresh && !marked) {
            marked = true;
            mark.setText("papel de parede de fábrica aplicado\n");
            if (current === "")
                set(factory);
        }
    }

    property string current: ""
    property string primary: ""
    // A cor que vale na tela (issue 22): a da imagem que já está no fundo.
    // Trocar de imagem não muda a cor antes da hora: ela troca quando as duas
    // coisas são da mesma imagem, a troca terminou no fundo (`landed`, o
    // Backdrop avisa) e o matugen respondeu para ela (`primaryFor`). O Theme
    // e o paleta.json usam esta.
    property string primaryFor: ""
    property string landed: ""
    property string shownPrimary: ""
    property string pending: ""
    function syncShown() {
        if (current === "")
            shownPrimary = "";
        else if ((landed === current || everyScreenOwn) && primaryFor === current)
            shownPrimary = primary;
    }
    onLandedChanged: {
        if (landed !== "")
            lastGood = landed;
        syncShown();
    }
    onPrimaryForChanged: syncShown()
    onCurrentChanged: syncShown()
    property var files: []
    // Matiz de 0 a 1, ou -1 sem papel de parede (cores padrão do Maré).
    readonly property real hue: primary !== "" ? Math.max(0, Qt.color(primary).hslHue) : -1

    // Por tela (issue 22): saída -> imagem, só para aquela tela. A cor das
    // superfícies e do terminal segue o papel de parede de todas (current):
    // o tom não muda conforme a tela em foco. Guardado no wallpaper.json
    // (`telas`); um arquivo antigo, sem o campo, vale como antes.
    property var perScreen: ({})
    // Toda tela com imagem própria: a de todas não aparece em lugar nenhum, e
    // a cor dela vale sem esperar (senão ficaria presa).
    readonly property bool everyScreenOwn: Quickshell.screens.length > 0
        && Quickshell.screens.every(s => perScreen[s.name] !== undefined)
    onPerScreenChanged: syncShown()

    // A imagem que a tela `name` mostra: a dela, se há; senão a de todas.
    function pathFor(name) {
        return perScreen[name] || current;
    }

    function setFor(name, path) {
        if (!name)
            return;
        const next = Object.assign({}, perScreen);
        if (path)
            next[name] = path;
        else
            delete next[name];
        perScreen = next;
        save();
    }

    function set(path) {
        if (path === current)
            return;
        current = path;
        pending = path;
        startPalette();
    }

    // A cor de `pending`. Um pedido de cada vez: se a imagem mudou enquanto o
    // mare-palette rodava, ele roda de novo no fim (antes, a cor da imagem
    // anterior era gravada como se fosse da nova).
    property string paletteFor: ""
    function startPalette() {
        if (palette.running)
            return;
        paletteFor = pending;
        palette.command = ["bash", Quickshell.shellPath("scripts/mare-palette"), paletteFor];
        palette.running = true;
    }

    // Um caminho de arquivo como URL: "#", "%" e "?" no nome não cortam nem
    // mudam o endereço.
    function url(path) {
        return path ? "file://" + String(path).split("/").map(encodeURIComponent).join("/") : "";
    }

    // A última imagem de todas que carregou de verdade, para voltar a ela.
    property string lastGood: ""

    // A imagem não carregou (apagada do disco, arquivo que não é imagem): a
    // tela `name` larga a dela; a de todas volta à última que carregou (ou a
    // nenhuma). O estado nunca fica apontando para o que não existe.
    function reject(path, name) {
        if (!path)
            return;
        console.warn("papel de parede: não carregou: " + path);
        if (name && perScreen[name] === path)
            setFor(name, "");
        if (current === path)
            set(lastGood !== path ? lastGood : "");
    }

    function random() {
        if (files.length > 0)
            set(files[Math.floor(Math.random() * files.length)]);
    }

    function refresh() {
        if (dir !== "")
            list.running = true;
    }

    function save() {
        store.setText(JSON.stringify({ path: current, primary: primary, telas: perScreen }, null, 2) + "\n");
    }

    Component.onCompleted: where.running = true

    Process {
        id: where
        command: ["sh", "-c", "d=$(xdg-user-dir PICTURES 2>/dev/null); "
            + "{ [ -n \"$d\" ] && [ \"$d\" != \"$HOME\" ]; } || d=$HOME/Pictures; "
            + "mkdir -p \"$d/Wallpapers\"; printf %s \"$d/Wallpapers\""]
        stdout: StdioCollector {
            onStreamFinished: {
                root.dir = text.trim();
                root.refresh();
            }
        }
    }

    // Espera o mare-palette anterior sair de vez antes de rodar o seguinte.
    Timer {
        id: paletteAgain
        interval: 30
        onTriggered: {
            if (palette.running)
                restart();
            else
                root.startPalette();
        }
    }

    Process {
        id: palette
        stdout: StdioCollector {
            onStreamFinished: {
                const c = text.trim();
                // A resposta é da imagem pedida (paletteFor), não da de agora.
                if (root.pending !== root.paletteFor) {
                    paletteAgain.restart();
                    return;
                }
                root.primary = /^#[0-9a-fA-F]{6}$/.test(c) ? c : "";
                root.primaryFor = root.paletteFor;
                root.syncShown();
                root.save();
            }
        }
    }

    Process {
        id: list
        // Primeiro os seus, depois os do Mk.
        command: ["find", root.dir, root.bundled, "-maxdepth", "1", "-type", "f",
            "(", "-iname", "*.jpg", "-o", "-iname", "*.jpeg", "-o", "-iname", "*.png", "-o", "-iname", "*.webp", ")"]
        stdout: StdioCollector {
            onStreamFinished: {
                const all = text.split("\n").filter(s => s.length > 0);
                const mine = all.filter(f => !f.startsWith(root.bundled + "/")).sort();
                root.files = mine.concat(all.filter(f => f.startsWith(root.bundled + "/")).sort());
            }
        }
    }

    FileView {
        id: store
        path: root.storePath
        printErrors: false
        onLoaded: {
            try {
                const s = JSON.parse(text());
                root.current = s.path || "";
                root.perScreen = s.telas && typeof s.telas === "object" && !Array.isArray(s.telas) ? s.telas : {};
                root.primary = s.primary || "";
                // A cor guardada é da imagem guardada: vale desde o começo,
                // sem esperar a primeira troca.
                root.primaryFor = root.current;
                root.landed = root.current;
                root.shownPrimary = root.primary;
            } catch (e) {}
            root.storeChecked = true;
            root.factoryCheck();
        }
        onLoadFailed: {
            root.storeChecked = true;
            root.factoryCheck();
        }
    }

    FileView {
        id: mark
        path: root.factoryMark
        printErrors: false
        onLoaded: {
            root.marked = true;
            root.markChecked = true;
            root.factoryCheck();
        }
        onLoadFailed: {
            root.markChecked = true;
            root.factoryCheck();
        }
    }

    FileView {
        path: root.gatePath
        printErrors: false
        onLoaded: {
            root.fresh = true;
            root.gateChecked = true;
            root.factoryCheck();
        }
        onLoadFailed: {
            root.gateChecked = true;
            root.factoryCheck();
        }
    }

    IpcHandler {
        target: "wallpaper"

        // Só numa tela: setScreen DP-1 <imagem>; imagem vazia volta à de todas.
        function setScreen(name: string, path: string): void {
            root.setFor(name, path);
        }

        function set(path: string): void {
            root.set(path);
        }

        function random(): void {
            root.random();
        }

        function get(): string {
            return root.current;
        }
    }
}
