// shell/mare/Stats.qml, o trecho entre "puro: início" e "puro: fim": a leitura
// do /proc sem processo (issue 19). O que se promete: as mesmas chaves e os
// mesmos números que o scripts/mare-stats tirava dos mesmos arquivos.
import { spawnSync } from "node:child_process";
import { mkdtempSync, mkdirSync, writeFileSync, readFileSync, rmSync } from "node:fs";
import { tmpdir } from "node:os";
import { join } from "node:path";
import { t, eq, igual, assert } from "./harness.mjs";
import { puro, fonte } from "./qml-puro.mjs";
import { REPO } from "./load.mjs";

const bloco = puro("Stats.qml");
const chamadas = new Set();
const M = new Proxy(bloco, { get: (alvo, nome) => { chamadas.add(nome); return alvo[nome]; } });

const FUNCOES = ["cpuOf", "gpuOf", "memOf", "netOf", "pairs", "rates", "readings", "tempOf", "virtualIface"];

t("o bloco puro tem estas funções, e mais nada", () => {
    igual(Object.keys(bloco).sort(), FUNCOES);
    igual(fonte("Stats.qml").funcoes.slice().sort(), FUNCOES);
});

const STAT = "cpu  100 20 30 4000 500 6 7 8 9 10\ncpu0 50 10 15 2000 250 3 3 4 4 5\nintr 123456 0 0\n";
const MEM = "MemTotal:       16303428 kB\nMemFree:         1234567 kB\nMemAvailable:    8151714 kB\n";
const NET = "Inter-|   Receive                                                |  Transmit\n"
    + " face |bytes    packets errs drop fifo frame compressed multicast|bytes    packets errs drop fifo colls carrier compressed\n"
    + "    lo: 9999999   10000    0    0    0     0          0         0  9999999   10000    0    0    0     0       0          0\n"
    + "  eth0: 1000000    2000    0    0    0     0          0         0   300000    1500    0    0    0     0       0          0\n"
    + "enp3s0: 2500000    4000    0    0    0     0          0         0   700000    2500    0    0    0     0       0          0\n"
    + "wlp0s20f3:123    1    0    0    0     0          0         0   456    1    0    0    0     0       0          0\n";

t("cpuOf: total de todas as colunas e ocioso = idle + iowait", () => {
    igual(M.cpuOf(STAT), { cpu_total: 4690, cpu_idle: 4500 });
    igual(M.cpuOf("cpu0 1 2 3 4 5\n"), {}, "só a linha agregada conta");
    igual(M.cpuOf(""), {});
    igual(M.cpuOf("cpu  1 2 x 4 5"), {});
    igual(M.cpuOf(null), {});
});

t("memOf: total e disponível em kB", () => {
    igual(M.memOf(MEM), { mem_total: 16303428, mem_avail: 8151714 });
    igual(M.memOf("MemFree: 3 kB"), {});
});

t("netOf: soma as interfaces menos a lo, nome curto ou comprido colado no número", () => {
    igual(M.netOf(NET), { net_rx: 3500123, net_tx: 1000456 });
    igual(M.netOf(""), { net_rx: 0, net_tx: 0 });
});

t("netOf: VPN, pontes e pares de contêiner não contam (o tráfego delas já passou pela placa)", () => {
    const cab = NET.split("\n").slice(0, 2).join("\n") + "\n";
    const lin = (n, rx, tx) => n + ": " + rx + " 1 0 0 0 0 0 0 " + tx + " 1 0 0 0 0 0 0\n";
    igual(M.netOf(cab + lin("enp3s0", 1000, 200) + lin("tun0", 900, 150) + lin("wg0", 5, 5) + lin("docker0", 7, 7)
        + lin("br-1a2b3c", 7, 7) + lin("veth9f", 7, 7) + lin("virbr0", 1, 1) + lin("tailscale0", 3, 3) + lin("wwan0", 10, 1)),
        { net_rx: 1010, net_tx: 201 });
    for (const n of ["lo", "tun0", "tap1", "wg0", "docker0", "br-abc", "br0", "veth1", "virbr0", "vnet3", "podman0"])
        eq(M.virtualIface(n), true, n);
    for (const n of ["eth0", "enp3s0", "wlan0", "wlp0s20f3", "wwan0", "usb0", "enx0011", "brcm0"])
        eq(M.virtualIface(n), false, n);
});

t("tempOf: milésimos de grau; vazio ou zero não é leitura", () => {
    igual(M.tempOf("54250\n"), { temp: 54250 });
    igual(M.tempOf(""), {});
    igual(M.tempOf("0"), {});
    igual(M.tempOf("lixo"), {});
});

t("pairs: chave valor por linha, só número", () => {
    igual(M.pairs("disk_total 100\ndisk_used 40\nsensor /sys/x\nruim\n"), { disk_total: 100, disk_used: 40 });
    igual(M.pairs(""), {});
});

t("gpuOf: ocupação em %, memória de vídeo em bytes; a placa que não diz não dá leitura", () => {
    igual(M.gpuOf("37\n", "811474944\n", "8573157376\n"), { gpu_busy: 37, vram_used: 811474944, vram_total: 8573157376 });
    igual(M.gpuOf("0", "", ""), { gpu_busy: 0 });
    igual(M.gpuOf("", "1", "2"), {});
    igual(M.gpuOf("abc", "1", "2"), {});
    igual(M.gpuOf("101", "1", "2"), {});
    igual(M.gpuOf(undefined, undefined, undefined), {});
});

t("readings: a GPU entra quando os textos vêm", () => {
    const r = M.readings("", "", "", "", null, { busy: "12", used: "100", total: "200" });
    eq(r.gpu_busy, 12);
    eq(r.vram_total, 200);
    eq(M.readings("", "", "", "", null).gpu_busy, undefined);
});

t("rates: a CPU pela diferença dos contadores; a rede em bytes por segundo", () => {
    const a = { cpu_total: 1000, cpu_idle: 800, net_rx: 1000, net_tx: 500 };
    const b = { cpu_total: 1200, cpu_idle: 950, net_rx: 5000, net_tx: 1500 };
    igual(M.rates(a, b, 2), { cpu: 0.25, rx: 2000, tx: 500 });
});

t("rates: sem leitura da CPU (o /proc/stat falhou) a CPU é null, nunca um zero inventado; a rede nunca é NaN", () => {
    const a = { cpu_total: 1000, cpu_idle: 800, net_rx: 1000, net_tx: 500 };
    igual(M.rates(a, { net_rx: 1000, net_tx: 500 }, 2), { cpu: null, rx: 0, tx: 0 });
    igual(M.rates({ net_rx: 0, net_tx: 0 }, a, 2).cpu, null);
    igual(M.rates(a, {}, 2), { cpu: null, rx: 0, tx: 0 });
    igual(M.rates(null, a, 2), { cpu: null, rx: 0, tx: 0 });
    igual(M.rates(a, a, 0), { cpu: null, rx: 0, tx: 0 });
});

t("rates: contador que andou para trás (interface saiu, contador zerou) dá 0, e a CPU sem diferença dá null", () => {
    const a = { cpu_total: 1000, cpu_idle: 800, net_rx: 9000, net_tx: 9000 };
    const b = { cpu_total: 1000, cpu_idle: 800, net_rx: 100, net_tx: 200 };
    igual(M.rates(a, b, 2), { cpu: null, rx: 0, tx: 0 });
    eq(M.rates(a, { cpu_total: 900, cpu_idle: 700, net_rx: 9000, net_tx: 9000 }, 2).cpu, null);
});

t("readings: junta tudo, e o disco vem da leitura lenta", () => {
    igual(M.readings(STAT, MEM, NET, "54250", { disk_total: 100, disk_used: 40 }), {
        disk_total: 100, disk_used: 40, cpu_total: 4690, cpu_idle: 4500,
        mem_total: 16303428, mem_avail: 8151714, net_rx: 3500123, net_tx: 1000456, temp: 54250
    });
    igual(M.readings("", "", "", "", null), { net_rx: 0, net_tx: 0 });
});

// O script de antes e o QML de agora, sobre os mesmos arquivos.
function script(proc, sys) {
    const r = spawnSync("bash", [join(REPO, "shell/mare/scripts/mare-stats")], { encoding: "utf8", env: Object.assign({}, process.env, { PROC: proc, SYS: sys }) });
    const v = M.pairs(r.stdout);
    delete v.disk_total;
    delete v.disk_used;
    return v;
}

t("readings dá o mesmo que o mare-stats dava, nos arquivos de teste", () => {
    const d = mkdtempSync(join(tmpdir(), "mk-stats-"));
    try {
        mkdirSync(join(d, "proc/net"), { recursive: true });
        mkdirSync(join(d, "sys/class/hwmon/hwmon0"), { recursive: true });
        writeFileSync(join(d, "proc/stat"), STAT);
        writeFileSync(join(d, "proc/meminfo"), MEM);
        writeFileSync(join(d, "proc/net/dev"), NET);
        writeFileSync(join(d, "sys/class/hwmon/hwmon0/name"), "k10temp\n");
        writeFileSync(join(d, "sys/class/hwmon/hwmon0/temp1_input"), "54250\n");
        mkdirSync(join(d, "sys/class/drm/card1/device"), { recursive: true });
        writeFileSync(join(d, "sys/class/drm/card1/device/gpu_busy_percent"), "37\n");
        writeFileSync(join(d, "sys/class/drm/card1/device/mem_info_vram_used"), "811474944\n");
        writeFileSync(join(d, "sys/class/drm/card1/device/mem_info_vram_total"), "8573157376\n");
        igual(M.readings(STAT, MEM, NET, "54250\n", {}, { busy: "37\n", used: "811474944\n", total: "8573157376\n" }),
            script(join(d, "proc"), join(d, "sys")));
    } finally {
        rmSync(d, { recursive: true, force: true });
    }
});

t("readings dá o mesmo que o mare-stats dava, no /proc desta máquina (memória e rede)", () => {
    const ler = (f) => { try { return readFileSync(f, "utf8"); } catch (e) { return ""; } };
    const meu = M.readings("", ler("/proc/meminfo"), ler("/proc/net/dev"), "", {});
    const dele = script("/proc", "/nada");
    eq(meu.mem_total, dele.mem_total);
    // Contadores que andam entre uma leitura e outra: só o formato.
    for (const k of ["net_rx", "net_tx"])
        assert.ok(Number.isFinite(meu[k]) && Math.abs(meu[k] - dele[k]) < 1e9, k);
    const cpu = M.cpuOf(ler("/proc/stat"));
    assert.ok(cpu.cpu_total > cpu.cpu_idle && cpu.cpu_idle > 0);
});

t("toda função do bloco foi chamada por algum caso", () => {
    igual(FUNCOES.filter((f) => !chamadas.has(f)), []);
});
