// shell/mare/Wave.js: a onda da ilha. O nível de cada faixa segue o som (sobe
// depressa, desce devagar), o rastro segue o nível com atraso, e a altura da
// borda (Wave.at, a conta do shaders/wave.frag) liga as faixas suavemente,
// presa em zero nas pontas.
import { t, eq, igual, perto, assert } from "./harness.mjs";
import { load } from "./load.mjs";
import { readFileSync } from "node:fs";

const W = load("Wave.js");

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["clamp01", "smooth", "trail", "contrast", "at"];
    const funcoes = Object.keys(W).filter((k) => typeof W[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("clamp01: prende em 0 a 1; o que não é número vale zero", () => {
    eq(W.clamp01(0.4), 0.4);
    eq(W.clamp01(3), 1);
    eq(W.clamp01(-2), 0);
    eq(W.clamp01(NaN), 0);
    eq(W.clamp01(undefined), 0);
});

t("smooth: sobe 70% do caminho e desce 35% (movimento de líquido)", () => {
    perto(W.smooth([0], [1], 1)[0], 0.7);
    perto(W.smooth([1], [0], 1)[0], 0.65);
    perto(W.smooth([0.5], [0.5], 1)[0], 0.5);
});

t("smooth: sem quadro anterior parte do zero; valor fora de 0 a 1 é aparado; faixa que falta vale zero", () => {
    perto(W.smooth([], [1, 1], 2)[1], 0.7);
    perto(W.smooth([0], [7], 1)[0], 0.7);
    perto(W.smooth([0.4], [-3], 1)[0], 0.26);
    igual(W.smooth([0, 0], [NaN], 2), [0, 0]);
});

t("trail: segue o nível com atraso (sobe 22% do caminho, desce 9%)", () => {
    perto(W.trail([0], [1], 1)[0], 0.22);
    perto(W.trail([1], [0], 1)[0], 0.91);
});

t("trail: fica para trás na subida e demora mais a cair que o nível", () => {
    let nivel = [0], rastro = [0];
    for (let i = 0; i < 3; i++) {
        nivel = W.smooth(nivel, [1], 1);
        rastro = W.trail(rastro, nivel, 1);
    }
    assert.ok(rastro[0] < nivel[0], "na subida o rastro vem atrás");
    for (let i = 0; i < 4; i++) {
        nivel = W.smooth(nivel, [0], 1);
        rastro = W.trail(rastro, nivel, 1);
    }
    assert.ok(rastro[0] > nivel[0], "na queda o rastro ainda está no alto");
});

t("trail: em silêncio acaba em zero (não fica um fio parado)", () => {
    let rastro = [0.8, 0.3];
    for (let i = 0; i < 200; i++)
        rastro = W.trail(rastro, [0, 0], 2);
    igual(rastro, [0, 0]);
});

t("trail: sem rastro anterior parte do zero, e tem sempre o número de faixas pedido", () => {
    eq(W.trail([], [1, 1, 1], 3).length, 3);
    eq(W.trail([0.5], [], 2).length, 2);
});

t("contrast: piso um pouco abaixo da faixa mais fraca, faixa até a mais forte, ganho pelo pico", () => {
    const [piso, faixa, ganho] = W.contrast([0.2, 0.9, 0.4, 0.1], 4);
    perto(piso, 0.085);
    perto(faixa, 0.815);
    perto(ganho, 1);
    perto(W.contrast([0.1, 0.1], 2)[2], 0.55 + 0.45 * 0.16);
});

t("contrast: faixas quase iguais não viram um degrau (a faixa tem mínimo)", () => {
    eq(W.contrast([0.5, 0.5, 0.5], 3)[1], 0.08);
});

t("contrast: faixas incompletas ou de menos dão ganho zero (a reta)", () => {
    igual(W.contrast([0.5], 2), [0, 1, 0]);
    igual(W.contrast([], 28), [0, 1, 0]);
    igual(W.contrast([1], 1), [0, 1, 0]);
    igual(W.contrast(undefined, 3), [0, 1, 0]);
});

// A altura em `passos` pontos, de uma ponta à outra.
function borda(niveis, passos = 200) {
    const c = W.contrast(niveis, niveis.length);
    return Array.from({ length: passos + 1 }, (_, i) => W.at(niveis, niveis.length, c, i / passos));
}

t("at: presa em zero nas pontas e fora delas", () => {
    const n = [1, 1, 0.2, 1];
    const c = W.contrast(n, 4);
    for (const t of [0, 1, -0.5, 2, NaN])
        eq(W.at(n, 4, c, t), 0, "t=" + t);
    assert.ok(W.at(n, 4, c, 0.02) < W.at(n, 4, c, 0.2), "sobe saindo da ponta");
});

t("at: nunca passa de 1 nem fica negativa, mesmo com saltos bruscos", () => {
    for (const n of [[1, 0, 1, 0, 1, 1, 0.5, 0.2], [0, 1, 0, 0, 1, 0, 1, 0], Array.from({ length: 28 }, (_, i) => (i * 7919 % 13) / 12), [7, -3, NaN, 0.5]])
        for (const v of borda(n))
            assert.ok(v >= 0 && v <= 1, "v=" + v);
});

t("at: o contraste é do quadro: a faixa mais forte sobe mais que as vizinhas", () => {
    const n = [0.5, 0.5, 0.9, 0.5, 0.5];
    const c = W.contrast(n, 5);
    assert.ok(W.at(n, 5, c, 0.5) > W.at(n, 5, c, 0.25));
    assert.ok(W.at(n, 5, c, 0.5) > W.at(n, 5, c, 0.75));
});

t("at: contínua (sem degrau entre uma faixa e a seguinte)", () => {
    const v = borda(Array.from({ length: 28 }, (_, i) => (i % 5) / 4), 2000);
    for (let i = 1; i < v.length; i++)
        assert.ok(Math.abs(v[i] - v[i - 1]) < 0.05, "salto em " + i);
});

t("at: sem ganho, sem forma ou com as faixas incompletas é a reta", () => {
    eq(W.at([0.5, 0.9, 0.5], 3, [0, 1, 0], 0.5), 0);
    eq(W.at([0.5], 2, [0, 1, 1], 0.5), 0);
    eq(W.at([], 28, [0, 1, 1], 0.5), 0);
});

t("at: é a mesma conta do shader (as constantes batem)", () => {
    const frag = readFileSync(new URL("../../shell/mare/shaders/wave.frag", import.meta.url), "utf8");
    for (const trecho of ["(1.0 - cos((p - float(a)) * PI)) / 2.0", "pow(max(0.0, (raw - c.x) / c.y), 0.6) * c.z",
        "pow(max(0.0, sin(t * PI)), 0.6)", "const int N = 28;"])
        assert.ok(frag.includes(trecho), "o shader não tem: " + trecho);
});
