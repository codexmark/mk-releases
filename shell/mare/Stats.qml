pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// CPU, memória, temperatura, rede e disco, a cada 2 s, com o último minuto
// guardado para os gráficos. `alert` acende quando algo passa do limite.
//
// A cada 2 s o Maré lê o /proc e o sensor direto (FileView), sem abrir
// processo nenhum (issue 19): o scripts/mare-stats por leitura abria bash,
// quatro awk, cat e df, 240 processos por minuto e ~0,7% de um núcleo só
// nisso. O script fica para o que muda devagar: o disco e qual é o sensor da
// CPU, a cada `slowInterval`.
Singleton {
    id: root

    readonly property int interval: 2000
    readonly property int slowInterval: 60000
    readonly property int keep: 30

    property real cpu: 0
    property real mem: 0
    property real memUsedGb: 0
    property real memTotalGb: 0
    property real temp: 0
    property real rxRate: 0
    property real txRate: 0
    property real disk: 0
    property real diskUsedGb: 0
    property real diskTotalGb: 0

    property var cpuHistory: []
    property var memHistory: []
    property var tempHistory: []
    property var netHistory: []

    readonly property bool alert: cpu > 0.9 || mem > 0.9 || temp > 90 || disk > 0.95
    readonly property string alertText: cpu > 0.9 ? "CPU " + Math.round(cpu * 100) + "%"
        : mem > 0.9 ? "memória " + Math.round(mem * 100) + "%"
        : temp > 90 ? Math.round(temp) + "°C"
        : disk > 0.95 ? "disco cheio" : ""

    property var last: null

    function push(list, value) {
        const next = list.concat([value]);
        return next.length > keep ? next.slice(next.length - keep) : next;
    }

    // Bytes por segundo em texto curto: 512 B/s, 2,7 K/s, 1,2 M/s
    function rate(bps) {
        if (bps < 1024)
            return Math.round(bps) + " B/s";
        if (bps < 1024 * 1024)
            return (bps / 1024).toFixed(1).replace(".", ",") + " K/s";
        return (bps / 1024 / 1024).toFixed(1).replace(".", ",") + " M/s";
    }

    // --- puro: início ---
    // Daqui até "puro: fim" só texto entra e só número sai: as leituras do
    // /proc, no mesmo formato "chave valor" do scripts/mare-stats.

    // "chave valor" por linha (a saída do mare-stats) -> { chave: número }.
    function pairs(text) {
        const v = {};
        String(text || "").split("\n").forEach(line => {
            const parts = line.trim().split(/\s+/);
            if (parts.length === 2 && parts[1] !== "" && isFinite(Number(parts[1])))
                v[parts[0]] = Number(parts[1]);
        });
        return v;
    }

    // /proc/stat -> cpu_total e cpu_idle (idle + iowait), desde o boot.
    function cpuOf(text) {
        // A linha agregada é "cpu " ou "cpu\t"; as dos núcleos são cpu0, cpu1...
        const line = String(text || "").split("\n").find(l => l.slice(0, 4) === "cpu " || l.slice(0, 4) === "cpu\t");
        if (!line)
            return {};
        const f = line.trim().split(/\s+/).slice(1).map(Number);
        if (f.length < 5 || f.some(n => !isFinite(n)))
            return {};
        return { cpu_total: f.reduce((a, b) => a + b, 0), cpu_idle: f[3] + f[4] };
    }

    // /proc/meminfo -> mem_total e mem_avail, em kB.
    function memOf(text) {
        const out = {};
        for (const line of String(text || "").split("\n")) {
            const m = /^(MemTotal|MemAvailable):\s+(\d+)/.exec(line);
            if (m)
                out[m[1] === "MemTotal" ? "mem_total" : "mem_avail"] = Number(m[2]);
        }
        return out;
    }

    // Uma interface que só repassa o que já passou (ou vai passar) por outra:
    // a lo, túneis de VPN, pontes e pares de contêiner e de máquina virtual.
    // Somá-las contava o mesmo tráfego duas vezes (VPN ligada: o dobro).
    function virtualIface(name) {
        return /^(lo|tun|tap|wg|tailscale|zt|ppp|docker|br-|veth|virbr|vnet|vmnet|podman|cni|flannel|dummy|bond|ifb)/.test(name)
            || /^br\d+$/.test(name);
    }

    // /proc/net/dev -> net_rx e net_tx, somando só as interfaces de verdade
    // (cabo, Wi-Fi, modem).
    function netOf(text) {
        let rx = 0, tx = 0;
        const lines = String(text || "").split("\n");
        for (let i = 2; i < lines.length; i++) {
            const colon = lines[i].indexOf(":");
            if (colon < 0 || virtualIface(lines[i].slice(0, colon).trim()))
                continue;
            const f = lines[i].slice(colon + 1).trim().split(/\s+/).map(Number);
            if (f.length >= 9) {
                rx += f[0] || 0;
                tx += f[8] || 0;
            }
        }
        return { net_rx: rx, net_tx: tx };
    }

    // O temp1_input do sensor: milésimos de grau.
    function tempOf(text) {
        const n = parseInt(String(text || "").trim());
        return isFinite(n) && n > 0 ? { temp: n } : {};
    }

    // A GPU (amdgpu): ocupação em % (gpu_busy_percent) e memória de vídeo
    // em bytes. Sem leitura de ocupação, nada (a placa não diz).
    function gpuOf(busy, used, total) {
        const b = parseInt(String(busy || "").trim());
        if (!isFinite(b) || b < 0 || b > 100)
            return {};
        const out = { gpu_busy: b };
        const u = Number(String(used || "").trim()), t = Number(String(total || "").trim());
        if (String(used || "").trim() !== "" && isFinite(u) && u >= 0)
            out.vram_used = u;
        if (String(total || "").trim() !== "" && isFinite(t) && t > 0)
            out.vram_total = t;
        return out;
    }

    // De duas leituras para as taxas, sem inventar número: `cpu` é null se
    // alguma das duas não tem o contador (o /proc/stat não foi lido) ou se o
    // contador andou para trás (não há como saber); as taxas de rede são 0
    // se o contador regrediu (a interface saiu, o contador zerou) e nunca NaN.
    function rates(last, v, dt) {
        const out = { cpu: null, rx: 0, tx: 0 };
        if (!last || !v || !(dt > 0))
            return out;
        const total = v.cpu_total - last.cpu_total, idle = v.cpu_idle - last.cpu_idle;
        if (isFinite(total) && isFinite(idle) && total > 0)
            out.cpu = Math.max(0, Math.min(1, 1 - idle / total));
        const rx = (v.net_rx - last.net_rx) / dt, tx = (v.net_tx - last.net_tx) / dt;
        out.rx = isFinite(rx) && rx > 0 ? rx : 0;
        out.tx = isFinite(tx) && tx > 0 ? tx : 0;
        return out;
    }

    // As leituras de agora num objeto só: o que cada arquivo deu, mais o
    // disco da última leitura lenta. `gpu`: os textos { busy, used, total }.
    function readings(stat, meminfo, netdev, temp, slow, gpu) {
        const g = gpu || {};
        return Object.assign({}, slow || {}, cpuOf(stat), memOf(meminfo), netOf(netdev), tempOf(temp),
            gpuOf(g.busy, g.used, g.total));
    }
    // --- puro: fim ---

    // As leituras do disco e os caminhos do sensor e da placa (scripts/mare-stats lento).
    property var slow: ({})
    property string sensor: ""
    property string gpuDir: ""

    // A GPU, de 0 a 1; -1 = a placa não diz (Intel, NVIDIA, sem placa).
    property real gpu: -1
    property real vramUsedGb: 0
    property real vramTotalGb: 0
    property var gpuHistory: []

    function tick() {
        stat.reload();
        meminfo.reload();
        netdev.reload();
        if (root.sensor !== "")
            tempFile.reload();
        let g = {};
        if (root.gpuDir !== "") {
            gpuBusy.reload();
            vramUsed.reload();
            vramTotal.reload();
            g = { busy: gpuBusy.text(), used: vramUsed.text(), total: vramTotal.text() };
        }
        update(readings(stat.text(), meminfo.text(), netdev.text(), root.sensor !== "" ? tempFile.text() : "", root.slow, g));
    }

    function update(v) {
        const now = Date.now();

        if (last) {
            const dt = Math.max(0.5, (now - last.time) / 1000);
            const r = rates(last, v, dt);
            // Sem leitura da CPU, fica o último valor (e nada entra no gráfico):
            // um zero aqui seria um número inventado.
            if (r.cpu !== null) {
                cpu = r.cpu;
                cpuHistory = push(cpuHistory, cpu);
            }
            rxRate = r.rx;
            txRate = r.tx;
            netHistory = push(netHistory, rxRate + txRate);
        }

        if (v.mem_total > 0) {
            mem = 1 - v.mem_avail / v.mem_total;
            memTotalGb = v.mem_total / 1024 / 1024;
            memUsedGb = (v.mem_total - v.mem_avail) / 1024 / 1024;
            memHistory = push(memHistory, mem);
        }
        if (v.temp > 0) {
            temp = v.temp / 1000;
            tempHistory = push(tempHistory, Math.min(1, temp / 100));
        } else {
            // O sensor sumiu ou não respondeu (renumerado depois de dormir,
            // módulo descarregado): indisponível (0, que o painel mostra como
            // "—"), não o último valor para sempre.
            temp = 0;
        }
        if (v.gpu_busy !== undefined) {
            gpu = v.gpu_busy / 100;
            gpuHistory = push(gpuHistory, gpu);
            if (v.vram_total > 0) {
                vramTotalGb = v.vram_total / 1e9;
                vramUsedGb = (v.vram_used || 0) / 1e9;
            }
        } else {
            gpu = -1;
        }
        if (v.disk_total > 0) {
            disk = v.disk_used / v.disk_total;
            diskTotalGb = v.disk_total / 1e9;
            diskUsedGb = v.disk_used / 1e9;
        }

        v.time = now;
        last = v;
    }

    // /proc é lido na hora (blockLoading): arquivos pequenos, do kernel.
    FileView {
        id: stat
        path: "/proc/stat"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: meminfo
        path: "/proc/meminfo"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: netdev
        path: "/proc/net/dev"
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: tempFile
        path: root.sensor
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: gpuBusy
        path: root.gpuDir !== "" ? root.gpuDir + "/gpu_busy_percent" : ""
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: vramUsed
        path: root.gpuDir !== "" ? root.gpuDir + "/mem_info_vram_used" : ""
        blockLoading: true
        printErrors: false
    }

    FileView {
        id: vramTotal
        path: root.gpuDir !== "" ? root.gpuDir + "/mem_info_vram_total" : ""
        blockLoading: true
        printErrors: false
    }

    Timer {
        interval: root.interval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: root.tick()
    }

    // Disco e sensor: devagar, pelo script.
    Timer {
        interval: root.slowInterval
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: slowReader.running = true
    }

    Process {
        id: slowReader
        command: ["bash", Quickshell.shellPath("scripts/mare-stats"), "lento"]
        stdout: StdioCollector {
            onStreamFinished: {
                const v = root.pairs(text);
                const m = /^sensor (\S+)$/m.exec(text);
                root.sensor = m ? m[1] : "";
                const gm = /^gpu (\S+)$/m.exec(text);
                root.gpuDir = gm ? gm[1] : "";
                root.slow = { disk_total: v.disk_total, disk_used: v.disk_used };
                if (v.disk_total > 0) {
                    root.disk = v.disk_used / v.disk_total;
                    root.diskTotalGb = v.disk_total / 1e9;
                    root.diskUsedGb = v.disk_used / 1e9;
                }
            }
        }
    }
}
