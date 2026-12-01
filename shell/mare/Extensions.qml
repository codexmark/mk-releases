pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import "Extensions.js" as Ext

// As extensões locais (issue 25): acha as pastas em ~/.config/mk/extensoes,
// valida cada manifesto (Extensions.js) e diz o que está ligado. Nada roda
// sem a pessoa ligar nos Ajustes (Sobre o Mk › Extensões). Com
// MK_SEM_EXTENSOES=1, nenhuma roda (sessão segura). Um painel que não carrega
// é desligado nesta sessão, com o motivo, e o painel fecha.
Singleton {
    id: root

    readonly property bool safe: Quickshell.env("MK_SEM_EXTENSOES") === "1"
    readonly property string home: Quickshell.env("HOME")
    // Ao lado dos ajustes: ~/.config/mk/extensoes instalado (fora das pastas
    // que o mk-update troca); no bin/dev-shot, a pasta temporária dele.
    readonly property string dir: Settings.dir + "/extensoes"

    // Tudo o que foi achado: { ok, erros, ext, dir, id, nome } (id e nome do
    // manifesto, mesmo inválido, para os Ajustes mostrarem).
    property var found: []
    // id -> motivo, para os painéis que falharam nesta sessão.
    property var failed: ({})

    readonly property var enabled: Settings.get("extensions.enabled") || []
    readonly property var active: Ext.active(found, enabled, safe).filter(e => !failed[e.id])
    readonly property var panels: active.filter(e => e.tipo === "painel")
    readonly property var searchItems: Ext.searchItems(active)

    function panelFile(mode) {
        const id = Ext.panelId(mode);
        const p = panels.find(e => e.id === id);
        return p ? p.arquivo : "";
    }

    function isPanel(mode) {
        return panelFile(mode) !== "";
    }

    function fail(mode, why) {
        const id = Ext.panelId(mode);
        if (id === "")
            return;
        const f = Object.assign({}, failed);
        f[id] = why;
        failed = f;
        console.warn("extensão " + id + ": " + why);
    }

    // Ligar de novo limpa a falha desta sessão (tentar outra vez).
    function setEnabled(id, on) {
        const now = enabled.filter(x => x !== id);
        if (on) {
            now.push(id);
            const f = Object.assign({}, failed);
            delete f[id];
            failed = f;
        }
        Settings.set("extensions.enabled", now);
    }

    function rescan() {
        if (!scan.running)
            scan.running = true;
    }

    property var pending: []
    function collect(line) {
        let d;
        try {
            d = JSON.parse(line);
        } catch (e) {
            return;
        }
        const m = d.manifesto || {};
        const r = d.erro ? { ok: false, erros: [d.erro], ext: null } : Ext.validate(m, d.dir, home);
        pending.push({ ok: r.ok, erros: r.erros, ext: r.ext, dir: d.dir,
            id: typeof m.id === "string" ? m.id : String(d.dir).split("/").pop(),
            nome: typeof m.nome === "string" ? m.nome.slice(0, 60) : "" });
    }

    Component.onCompleted: rescan()

    Process {
        id: scan
        command: ["bash", Quickshell.shellPath("scripts/mare-extensions"), root.dir]
        onStarted: root.pending = []
        stdout: SplitParser {
            onRead: line => root.collect(line)
        }
        onExited: root.found = root.pending
    }
}
