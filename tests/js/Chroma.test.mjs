// shell/mare/Chroma.js: as superfícies pegam um pouco do papel de parede, a
// marca (cobre, texto) não muda, e o contraste do texto continua (issue 21).
import { t, eq, igual, perto, assert } from "./harness.mjs";
import { load } from "./load.mjs";

const C = load("Chroma.js");
const TEXT = { text: "#cdc4ba", textSoft: "#b0a9a0", textDim: "#958f87", textFaint: "#716b69", copper: "#ce5e32" };
// Fontes difíceis: saturadas de vários matizes, quase cinza, quase branca, quase preta.
const FONTES = ["#ff0000", "#00ff66", "#2255ff", "#ffcc00", "#c040ff", "#00c8c8", "#ce5e32", "#7a8f3a"];

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["hexOk", "toRgb", "toHex", "toHsl", "fromHsl", "luminance", "contrast", "tint", "palette", "contract", "readContract", "ghostty", "chroma"];
    const funcoes = Object.keys(C).filter((k) => typeof C[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("hexOk, toRgb, toHex: #rrggbb e nada mais; ida e volta", () => {
    eq(C.hexOk("#ce5e32"), true);
    for (const x of ["ce5e32", "#ce5e3", "#gg0000", "", null, 7, "#ce5e32ff"])
        eq(C.hexOk(x), false, String(x));
    igual(C.toRgb("#ce5e32"), [206, 94, 50]);
    eq(C.toHex([206, 94, 50]), "#ce5e32");
    eq(C.toHex([300, -4, 15.6]), "#ff0010");
});

t("toHsl e fromHsl: ida e volta sem perder cor", () => {
    for (const c of ["#ce5e32", "#141211", "#0b0b0b", "#2255ff", "#ffffff", "#000000", "#7a8f3a"]) {
        const [h, s, l] = C.toHsl(c);
        eq(C.fromHsl(h, s, l), c, c);
    }
    igual(C.toHsl("#ff0000"), [0, 1, 0.5]);
});

t("luminance e contrast: preto e branco dão 21; a mesma cor dá 1", () => {
    perto(C.contrast("#000000", "#ffffff"), 21);
    perto(C.contrast("#ce5e32", "#ce5e32"), 1);
    perto(C.luminance("#ffffff"), 1);
});

t("tint: o matiz da fonte, a mesma luminosidade, a saturação com teto", () => {
    for (const f of FONTES) {
        const out = C.tint("#141211", f);
        const [h, s, l] = C.toHsl(out);
        const [hf] = C.toHsl(f);
        assert.ok(l <= C.toHsl("#141211")[2] + 0.004 && l > C.toHsl("#141211")[2] - 0.03, f + ": luminosidade " + l);
        assert.ok(C.luminance(out) <= C.luminance("#141211") * 1.002, f + ": mais luminosa que a original");
        assert.ok(s <= C.MAX_SAT + 0.03, f + ": saturação " + s);
        assert.ok(Math.min(Math.abs(h - hf), 360 - Math.abs(h - hf)) < 25, f + ": matiz " + h + " longe de " + hf);
    }
});

t("chroma: a distância entre o canal mais forte e o mais fraco, de 0 a 1", () => {
    eq(C.chroma("#808080"), 0);
    eq(C.chroma("#ff0000"), 1);
    perto(C.chroma("#ffb68f"), (255 - 143) / 255);
});

t("tint: cor quase sem cor (cinza, preto, branco) não muda nada", () => {
    for (const f of ["#808080", "#000000", "#ffffff", "#7a7a80", "#d8d6d4"])
        eq(C.tint("#141211", f), "#141211", f);
});

t("tint: quase preto e quase branco com saturação HSL de 100% não tingem (o que conta é o croma)", () => {
    for (const f of ["#020100", "#fffefd", "#050500", "#0a0a00"]) {
        eq(C.toHsl(f)[1] > 0.9, true, f + " tem HSL s alto");
        eq(C.tint("#141211", f), "#141211", f);
    }
});

t("contraste: em toda a grade de cores de entrada (passo 17), texto e cobre perdem no máximo 1%", () => {
    let pior = 1;
    for (let r = 0; r < 256; r += 17)
        for (let g = 0; g < 256; g += 17)
            for (let b = 0; b < 256; b += 17) {
                const f = C.toHex([r, g, b]);
                for (const s of ["surface", "raised", "ground"]) {
                    const t = C.tint(C.base[s], f);
                    for (const cor of Object.values(TEXT))
                        pior = Math.min(pior, C.contrast(cor, t) / C.contrast(cor, C.base[s]));
                }
            }
    assert.ok(pior >= 0.99, "pior razão de contraste: " + pior.toFixed(4));
});

t("tint: fonte ou superfície torta devolve a superfície como está", () => {
    eq(C.tint("#141211", "vermelho"), "#141211");
    eq(C.tint("x", "#ff0000"), "x");
});

t("palette: original é sempre a de fábrica; sutil muda as superfícies, só um pouco", () => {
    igual(C.palette("original", "#ff0000"), C.base);
    igual(C.palette("sutil", ""), C.base);
    igual(C.palette("outra coisa", "#ff0000"), C.base);
    const p = C.palette("sutil", "#2255ff");
    igual(Object.keys(p), Object.keys(C.base));
    for (const k in p) {
        assert.ok(p[k] !== C.base[k] || k === "ground", k + " mudou");
        // Pouco: nenhum canal anda mais que 12 níveis.
        const a = C.toRgb(p[k]), b = C.toRgb(C.base[k]);
        for (let i = 0; i < 3; i++)
            assert.ok(Math.abs(a[i] - b[i]) <= 12, k + " canal " + i + ": " + p[k] + " contra " + C.base[k]);
    }
});

t("contraste: texto e cobre sobre as superfícies sutis ficam a 3% do original, em todas as fontes difíceis", () => {
    for (const f of FONTES) {
        const p = C.palette("sutil", f);
        for (const s of ["surface", "raised", "ground"])
            for (const [nome, cor] of Object.entries(TEXT)) {
                const antes = C.contrast(cor, C.base[s]), depois = C.contrast(cor, p[s]);
                assert.ok(depois >= antes * 0.97, `${f} ${nome} sobre ${s}: ${depois.toFixed(2)} contra ${antes.toFixed(2)}`);
            }
    }
    // E o texto principal continua bem acima de 7:1 (referência WCAG AAA).
    assert.ok(C.contrast(TEXT.text, C.palette("sutil", "#ff0000").surface) > 7);
});

t("contract: versão, modo, fonte e as superfícies; a marca não vai (não muda)", () => {
    const c = C.contract("sutil", "#2255ff", "/home/x/Imagens/Wallpapers/a.jpg");
    eq(c.versao, 1);
    eq(c.modo, "sutil");
    eq(c.fonte, "#2255ff");
    eq(c.origem, "/home/x/Imagens/Wallpapers/a.jpg");
    igual(Object.keys(c.cores), ["ground", "surfaceLow", "surface", "raised"]);
    const o = C.contract("original", "#2255ff");
    eq(o.modo, "original");
    eq(o.fonte, "");
    igual(o.cores, C.base);
});

t("readContract: o que o app lê; outra versão, campo faltando ou cor torta dá null", () => {
    const ok = JSON.stringify(C.contract("sutil", "#2255ff", ""));
    igual(C.readContract(ok), C.palette("sutil", "#2255ff"));
    eq(C.readContract("não é json"), null);
    eq(C.readContract(JSON.stringify({ versao: 2, cores: C.base })), null);
    eq(C.readContract(JSON.stringify({ versao: 1, cores: { ...C.base, surface: "azul" } })), null);
    eq(C.readContract(JSON.stringify({ versao: 1 })), null);
    eq(C.readContract("null"), null);
});

t("ghostty: o fundo do terminal com o mesmo tom; original, ou sem cor, só o comentário", () => {
    const sutil = C.ghostty("sutil", "#2255ff");
    assert.ok(sutil.startsWith("# Gerado pelo Maré"));
    const m = /^background = (#[0-9a-f]{6})$/m.exec(sutil);
    assert.ok(m, sutil);
    eq(m[1], C.tint("#0f0e0d", "#2255ff"));
    assert.ok(m[1] !== "#0f0e0d");
    for (const [modo, fonte] of [["original", "#2255ff"], ["sutil", ""], ["sutil", "#808080"]])
        assert.ok(!C.ghostty(modo, fonte).includes("background"), modo + " " + fonte);
});
