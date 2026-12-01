// shell/mare/Liquid.js: a geometria líquida (issue 18), a mesma primitiva
// para a ilha e para o painel (que também mostra o OSD e os avisos).
import { t, eq, igual, perto, assert } from "./harness.mjs";
import { load } from "./load.mjs";

const L = load("Liquid.js");
const base = { bodyL: 100, bodyR: 500, edgeH: 300, midH: 300, half: 200, fillet: 12, corner: 14 };

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["clamp", "place", "body", "sheet", "island", "slice", "paint"];
    const funcoes = Object.keys(L).filter((k) => typeof L[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("clamp: prende entre os limites", () => {
    eq(L.clamp(5, 0, 3), 3);
    eq(L.clamp(-1, 0, 3), 0);
    eq(L.clamp(2, 0, 3), 2);
});

t("place: centrado no item, mas dentro da borda de baixo da ilha", () => {
    const ilha = { x: 400, w: 1000, inset: 24 };
    eq(L.place(900, 200, ilha, 1920, 8), 800);
    eq(L.place(410, 200, ilha, 1920, 8), 424, "não passa do canto esquerdo");
    eq(L.place(1390, 200, ilha, 1920, 8), 1176, "não passa do canto direito");
});

t("place: aberto por atalho (-1), no meio; sem ilha, dentro da tela com a margem", () => {
    eq(L.place(-1, 200, { x: 0, w: 0, inset: 24 }, 1920, 8), 860);
    eq(L.place(5, 200, { x: 0, w: 0, inset: 24 }, 1920, 8), 8);
    eq(L.place(1919, 200, null, 1920, 8), 1712);
});

t("place: painel mais largo que a ilha fica no canto esquerdo dela (nunca antes)", () => {
    eq(L.place(900, 1200, { x: 400, w: 1000, inset: 24 }, 1920, 8), 424);
});

t("body: aberto e parado, o corpo inteiro com os raios pedidos", () => {
    const g = L.body(base);
    eq(g.bl, 100);
    eq(g.br, 500);
    eq(g.grown, 1);
    eq(g.reach, 1);
    eq(g.h, 300);
    eq(g.fe, 12);
    eq(g.re, 14);
    perto(g.sideY, 12 + (300 - 14 - 12) / 2);
});

t("body: os lados cruzados num balanço viram um ponto no meio, nunca um corpo invertido", () => {
    const g = L.body({ ...base, bodyL: 520, bodyR: 480 });
    assert.ok(g.bl <= g.br);
    eq(g.bl, 500);
    eq(g.br, 500);
    eq(g.re, 0, "sem largura, sem canto");
});

t("body: nada negativo (uma mola que passou do zero)", () => {
    const g = L.body({ ...base, edgeH: -20, midH: -5 });
    eq(g.h, 0);
    eq(g.hm, 0);
    eq(g.fe, 0);
    eq(g.re, 0);
});

t("body: filete e canto cabem na altura e na largura", () => {
    const baixo = L.body({ ...base, edgeH: 10, midH: 10 });
    assert.ok(baixo.fe <= baixo.h / 2 && baixo.re <= (baixo.h - baixo.fe) / 2);
    const estreito = L.body({ ...base, bodyL: 300, bodyR: 310 });
    assert.ok(estreito.re <= 5);
});

t("body: um corpo estreito é uma gota curta (reach), não um fio até lá embaixo", () => {
    const g = L.body({ ...base, bodyL: 290, bodyR: 310 });
    perto(g.grown, 0.05);
    assert.ok(g.h < 0.6 * 300, "altura " + g.h);
    perto(g.reach, 0.35 + 0.65 * Math.sqrt(0.05));
});

t("body: sem metade-alvo (painel sem largura), conta como aberto", () => {
    eq(L.body({ ...base, half: 0 }).grown, 1);
});

t("sheet: começa e termina na linha de cima, nos filetes do pescoço, e é simétrico", () => {
    const g = L.body(base);
    const o = L.sheet(150, 450, g);
    igual(o.start, [150 - 12, 0]);
    const fim = o.segs[o.segs.length - 1].q;
    igual(fim.slice(2), [450 + 12, 0]);
    eq(o.segs.length, 7);
    // O fundo: a gota passa pelo meio em hm.
    eq(o.segs[3].q[0], 300);
    eq(o.segs[3].q[1], 2 * g.hm - g.h);
});

t("island: ombros côncavos no alto, cantos embaixo, fundo reto; tudo dentro do retângulo", () => {
    const o = L.island(800, 33, 12, 12);
    igual(o.start, [0, 0]);
    const pts = [o.start];
    for (const s of o.segs) {
        const v = s.q || s.c || s.l;
        for (let i = 0; i < v.length; i += 2)
            pts.push([v[i], v[i + 1]]);
    }
    for (const [x, y] of pts)
        assert.ok(x >= 0 && x <= 800 && y >= 0 && y <= 33, `(${x}, ${y})`);
    igual(o.segs[o.segs.length - 1].c.slice(4), [800, 0]);
    igual(o.segs[3].l, [800 - 24, 33], "o fundo reto vai até o canto direito");
});

t("island: medidas pequenas não fazem os raios passarem do tamanho", () => {
    const o = L.island(20, 8, 12, 12);
    for (const s of o.segs)
        for (const v of (s.q || s.c || s.l))
            assert.ok(v >= 0 && v <= 20, String(v));
});

t("slice: um pedaço começa onde o anterior terminou", () => {
    const o = L.island(800, 33, 12, 12);
    const esq = L.slice(o, 0, 3), dir = L.slice(o, 4, 7);
    igual(esq.start, [0, 0]);
    eq(esq.segs.length, 3);
    igual(dir.start, [800 - 24, 33]);
    eq(dir.segs.length, 3);
});

t("paint: desenha o contorno no contexto, na ordem", () => {
    const calls = [];
    const ctx = new Proxy({}, { get: (_, nome) => (...a) => calls.push([nome, ...a]) });
    L.paint(ctx, { start: [1, 2], segs: [{ q: [3, 4, 5, 6] }, { c: [1, 1, 2, 2, 3, 3] }, { l: [9, 9] }] });
    igual(calls, [["moveTo", 1, 2], ["quadraticCurveTo", 3, 4, 5, 6], ["bezierCurveTo", 1, 1, 2, 2, 3, 3], ["lineTo", 9, 9]]);
});
