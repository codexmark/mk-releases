.pragma library

// A onda da ilha: a borda de baixo ondula com o espectro do som, e um rastro
// mais fraco vem atrás dela. Aqui ficam só as contas; o Sound.qml guarda os
// níveis e o Bar.qml desenha. Testado no node (tests/js/Wave.test.mjs).

function clamp01(v) {
    v = Number(v);
    return v > 0 ? Math.min(1, v) : 0;
}

// O nível de cada faixa, a meio caminho entre o quadro anterior e este: sobe
// depressa e desce devagar, como um líquido. `raw` vai de 0 a 1.
function smooth(prev, raw, bands) {
    var out = [];
    for (var i = 0; i < bands; i++) {
        var v = clamp01(raw[i]), p = clamp01(prev[i]);
        out.push(v > p ? p + (v - p) * 0.7 : p + (v - p) * 0.35);
    }
    return out;
}

// O rastro: segue o nível com atraso. Vem atrás na subida e demora a cair, e
// por isso cruza a onda. Perto de zero vira zero (em silêncio não sobra fio).
function trail(prev, levels, bands) {
    var out = [];
    for (var i = 0; i < bands; i++) {
        var v = clamp01(levels[i]), p = clamp01(prev[i]);
        var s = v > p ? p + (v - p) * 0.22 : p + (v - p) * 0.09;
        out.push(s < 0.002 ? 0 : s);
    }
    return out;
}

// O contraste do quadro: a faixa mais fraca do momento fica perto de zero e
// a mais forte usa a altura toda. Sem isso, com todas as faixas soando, a
// borda só descia por igual. Devolve [piso, faixa, ganho], que o Sound.qml
// passa ao shader (uma conta por quadro para todas as telas). Faixas
// incompletas: ganho zero (reta).
function contrast(levels, bands) {
    var n = bands;
    if (!(n > 1) || !levels || levels.length !== n)
        return [0, 1, 0];
    var lo = 1, hi = 0;
    for (var i = 0; i < n; i++) {
        lo = Math.min(lo, clamp01(levels[i]));
        hi = Math.max(hi, clamp01(levels[i]));
    }
    var floor = lo * 0.85;
    return [floor, Math.max(0.08, hi - floor), 0.55 + 0.45 * Math.min(1, hi * 1.6)];
}

// A altura da borda em `t` (0 a 1, da esquerda para a direita), de 0 a 1:
// as faixas ligadas por cosseno, o contraste `c` e a borda presa em zero nas
// pontas. É a conta do shaders/wave.frag, que desenha a onda na GPU; aqui ela
// fica testada (tests/js/Wave.test.mjs). Mudou uma, muda a outra.
function at(levels, bands, c, t) {
    var n = bands;
    if (!(n > 1) || !levels || levels.length !== n || !(t > 0 && t < 1))
        return 0;
    var p = t * (n - 1), a = Math.floor(p), b = Math.min(n - 1, a + 1);
    var k = (1 - Math.cos((p - a) * Math.PI)) / 2;
    var raw = clamp01(levels[a]) * (1 - k) + clamp01(levels[b]) * k;
    var v = Math.min(1, Math.pow(Math.max(0, (raw - c[0]) / c[1]), 0.6) * c[2]);
    return v * Math.pow(Math.max(0, Math.sin(t * Math.PI)), 0.6);
}
