.pragma library

// A geometria líquida do Maré (issue 18): a mesma primitiva para a ilha e
// para o painel que escorre dela (Tide.qml, que também mostra o OSD e os
// avisos). Só contas: o Tide guarda as molas, o Bar desenha a ilha; aqui
// ficam o lugar, o corpo e o contorno, testados no node
// (tests/js/Liquid.test.mjs).
//
// O contrato:
//   place(center, width, island, screenW, edge) -> x
//       onde o painel de largura `width` pousa: centrado em `center` (-1 =
//       no meio da tela), sempre dentro da borda de baixo da ilha
//       (island = { x, w, inset }; w 0 = sem ilha, usa `edge` da tela).
//   body(s) -> { bl, br, grown, reach, h, hm, fe, re, sideY }
//       o corpo desenhável, a partir das molas: s = { bodyL, bodyR, edgeH,
//       midH, half, fillet, corner }. Garante: bl <= br, nada negativo,
//       filete e canto cabem na altura e na largura, e um corpo estreito é
//       uma gota curta (reach), nunca um fio até lá embaixo.
//   sheet(neckL, neckR, g) -> contorno do painel: { start, segs }
//   island(w, h, fillet, corner) -> contorno da ilha: { start, segs }
//       segs: { q: [cx, cy, x, y] } (quadrática) ou { c: [c1x, c1y, c2x,
//       c2y, x, y] } (cúbica). Abertos em cima: quem preenche fecha pela
//       linha de cima, e a linha fina não passa por ela.
//   slice(outline, a, b): um pedaço do contorno (segmentos a até b - 1).
//   paint(ctx, outline): desenha um contorno num contexto 2D (Canvas).

// O quarto de círculo como cúbica (0,5523: a aproximação de sempre).
var K = 0.5523;

function clamp(v, lo, hi) {
    return Math.max(lo, Math.min(hi, v));
}

function place(center, width, island, screenW, edge) {
    var c = center >= 0 ? center : screenW / 2;
    var hasIsland = island && island.w > 0;
    var lo = hasIsland ? island.x + island.inset : edge;
    var hi = hasIsland ? island.x + island.w - island.inset - width : screenW - width - edge;
    return Math.max(lo, Math.min(Math.max(lo, hi), c - width / 2));
}

function body(s) {
    var mid = (s.bodyL + s.bodyR) / 2;
    // Se os lados se cruzarem num balanço, viram um ponto no meio.
    var bl = Math.min(s.bodyL, mid), br = Math.max(s.bodyR, mid);
    var grown = s.half > 0 ? clamp((br - bl) / (2 * s.half), 0, 1) : 1;
    var reach = 0.35 + 0.65 * Math.sqrt(grown);
    var h = Math.max(0, s.edgeH) * reach;
    var hm = Math.max(0, s.midH) * reach;
    var fe = Math.max(0, Math.min(s.fillet, h / 2));
    var re = Math.max(0, Math.min(s.corner, Math.max(0, (h - fe) / 2), (br - bl) / 2));
    return { bl: bl, br: br, grown: grown, reach: reach, h: h, hm: hm, fe: fe, re: re, sideY: fe + (h - re - fe) / 2 };
}

// O painel: sai da ilha pelo pescoço (filete côncavo), desce pelos lados até
// o corpo, faz os cantos, e o fundo é uma gota (o meio em hm).
function sheet(neckL, neckR, g) {
    return {
        start: [neckL - g.fe, 0],
        segs: [
            { q: [neckL, 0, neckL, g.fe] },
            { c: [neckL, g.sideY, g.bl, g.sideY, g.bl, g.h - g.re] },
            { q: [g.bl, g.h, g.bl + g.re, g.h] },
            { q: [(g.bl + g.br) / 2, 2 * g.hm - g.h, g.br - g.re, g.h] },
            { q: [g.br, g.h, g.br, g.h - g.re] },
            { c: [g.br, g.sideY, neckR, g.sideY, neckR, g.fe] },
            { q: [neckR, 0, neckR + g.fe, 0] }
        ]
    };
}

// A ilha em repouso: os ombros côncavos (filete) no alto, os lados, os cantos
// de baixo e o fundo reto. A mesma linguagem do painel: é dela que ele sai.
function island(w, h, fillet, corner) {
    var f = Math.max(0, Math.min(fillet, w / 2, h));
    var r = Math.max(0, Math.min(corner, (w - 2 * f) / 2, h - f));
    return {
        start: [0, 0],
        segs: [
            { c: [K * f, 0, f, f - K * f, f, f] },
            { l: [f, h - r] },
            { c: [f, h - r + K * r, f + r - K * r, h, f + r, h] },
            { l: [w - f - r, h] },
            { c: [w - f - r + K * r, h, w - f, h - r + K * r, w - f, h - r] },
            { l: [w - f, f] },
            { c: [w - f, f - K * f, w - K * f, 0, w, 0] }
        ]
    };
}

// Um pedaço do contorno, do segmento `a` até antes de `b`: começa onde o
// segmento anterior terminou. (A linha fina da ilha são dois pedaços: o
// trecho reto de baixo é da onda.)
function slice(outline, a, b) {
    var start = outline.start;
    if (a > 0) {
        var p = outline.segs[a - 1];
        var v = p.q || p.c || p.l;
        start = [v[v.length - 2], v[v.length - 1]];
    }
    return { start: start, segs: outline.segs.slice(a, b) };
}

function paint(ctx, outline) {
    ctx.moveTo(outline.start[0], outline.start[1]);
    for (var i = 0; i < outline.segs.length; i++) {
        var s = outline.segs[i];
        if (s.q)
            ctx.quadraticCurveTo(s.q[0], s.q[1], s.q[2], s.q[3]);
        else if (s.c)
            ctx.bezierCurveTo(s.c[0], s.c[1], s.c[2], s.c[3], s.c[4], s.c[5]);
        else
            ctx.lineTo(s.l[0], s.l[1]);
    }
}
