pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Search.js" as Search

// O histórico da busca (issue 23), opcional: Ajustes › Ilha › Lembrar o que eu
// abro (desligado de fábrica). Guarda, só nesta máquina, quantas vezes e
// quando cada item foi aberto (Quickshell.statePath("busca.json"), fora do
// ajustes.json); a busca soma Search.boost na nota. Desligar apaga tudo, e
// os Ajustes têm um botão para apagar sem desligar.
Singleton {
    id: root

    readonly property bool on: Settings.get("launcher.history") === true
    // chave (Search.historyKey) -> { n: vezes, last: ms }
    property var entries: ({})
    readonly property int size: Object.keys(entries).length
    readonly property int maxEntries: 200

    function boostOf(key, now) {
        const e = entries[key];
        return on && e ? Search.boost(e.n, e.last, now) : 0;
    }

    function lastOf(key) {
        const e = entries[key];
        return on && e ? e.last : 0;
    }

    function record(key) {
        if (!on || !key)
            return;
        const d = Object.assign({}, entries);
        const e = d[key] || { n: 0, last: 0 };
        d[key] = { n: e.n + 1, last: Date.now() };
        // No máximo maxEntries: sai o que faz mais tempo que não abre.
        const keys = Object.keys(d);
        if (keys.length > maxEntries)
            keys.sort((a, b) => d[a].last - d[b].last).slice(0, keys.length - maxEntries).forEach(k => delete d[k]);
        entries = d;
        file.setText(JSON.stringify(d) + "\n");
    }

    function clear() {
        entries = {};
        file.setText("{}\n");
    }

    onOnChanged: {
        if (!on && size > 0)
            clear();
    }

    FileView {
        id: file
        path: Quickshell.statePath("busca.json")
        printErrors: false
        onLoaded: {
            try {
                const d = JSON.parse(text());
                root.entries = d && typeof d === "object" && !Array.isArray(d) ? d : {};
            } catch (e) {
                root.entries = {};
            }
        }
    }
}
