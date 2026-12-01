.pragma library

// As cores do Maré a partir do papel de parede (issue 21), sem descaracterizar
// a direção Folha. Duas famílias de tokens:
//   marca (nunca mudam): o cobre #ce5e32, o texto em osso, as linhas finas e
//     os estados críticos;
//   contexto (podem pegar um pouco do papel de parede): as quatro
//     superfícies, do fundo à mais elevada.
// No modo "sutil", cada superfície pega o matiz da cor principal da imagem
// (a do matugen, Wallpaper.primary), com a mesma luminosidade de antes e uma
// saturação baixa, com teto. Luminosidade igual = o contraste do texto quase
// não muda (tests/js/Chroma.test.mjs confere). Imagem quase sem cor: nada
// muda. "original": as cores de fábrica, sempre.
// Testado no node; o Theme.qml usa, e o Maré exporta o resultado para os
// apps do Mk (contract()).

var VERSION = 1;

// As superfícies de fábrica (Theme.qml).
var base = { ground: "#0b0b0b", surfaceLow: "#100f0e", surface: "#141211", raised: "#1b1917" };

// Abaixo disto a imagem é "sem cor" (cinza, preto e branco): fica o original.
var MIN_SOURCE_SAT = 0.12;
// O máximo de saturação que uma superfície ganha.
var MAX_SAT = 0.22;

function hexOk(s) {
    return typeof s === "string" && /^#[0-9a-fA-F]{6}$/.test(s);
}

function toRgb(hex) {
    var n = parseInt(hex.slice(1), 16);
    return [(n >> 16) & 255, (n >> 8) & 255, n & 255];
}

function toHex(rgb) {
    var s = "#";
    for (var i = 0; i < 3; i++) {
        var v = Math.max(0, Math.min(255, Math.round(rgb[i])));
        s += (v < 16 ? "0" : "") + v.toString(16);
    }
    return s;
}

// [h 0-360, s 0-1, l 0-1]
function toHsl(hex) {
    var c = toRgb(hex), r = c[0] / 255, g = c[1] / 255, b = c[2] / 255;
    var max = Math.max(r, g, b), min = Math.min(r, g, b), l = (max + min) / 2, h = 0, s = 0;
    if (max !== min) {
        var d = max - min;
        s = l > 0.5 ? d / (2 - max - min) : d / (max + min);
        if (max === r)
            h = ((g - b) / d + (g < b ? 6 : 0)) * 60;
        else if (max === g)
            h = ((b - r) / d + 2) * 60;
        else
            h = ((r - g) / d + 4) * 60;
    }
    return [h, s, l];
}

function fromHsl(h, s, l) {
    var q = l < 0.5 ? l * (1 + s) : l + s - l * s, p = 2 * l - q;
    var ch = function (t) {
        t = ((t % 1) + 1) % 1;
        if (t < 1 / 6) return p + (q - p) * 6 * t;
        if (t < 1 / 2) return q;
        if (t < 2 / 3) return p + (q - p) * (2 / 3 - t) * 6;
        return p;
    };
    var k = h / 360;
    return toHex([ch(k + 1 / 3) * 255, ch(k) * 255, ch(k - 1 / 3) * 255]);
}

// Luminância relativa e contraste (WCAG como referência, não certificação).
function luminance(hex) {
    var c = toRgb(hex).map(function (v) {
        v /= 255;
        return v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4);
    });
    return 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
}

function contrast(a, b) {
    var la = luminance(a), lb = luminance(b);
    return (Math.max(la, lb) + 0.05) / (Math.min(la, lb) + 0.05);
}

// Uma superfície com o matiz de `source`: mesma luminosidade, saturação até
// MAX_SAT (proporcional à da fonte).
function tint(surface, source) {
    if (!hexOk(surface) || !hexOk(source))
        return surface;
    var src = toHsl(source);
    if (src[1] < MIN_SOURCE_SAT)
        return surface;
    var own = toHsl(surface);
    var sat = Math.min(MAX_SAT, Math.max(own[1], src[1] * 0.3));
    return fromHsl(src[0], sat, own[2]);
}

// As superfícies do modo pedido. Modo desconhecido ou fonte inválida: original.
function palette(mode, source) {
    var out = {};
    for (var k in base)
        out[k] = mode === "sutil" && hexOk(source) ? tint(base[k], source) : base[k];
    return out;
}

// O contrato que os apps do Mk leem ($XDG_STATE_HOME/mk/paleta.json): versão,
// modo, a cor de onde veio e as superfícies. Só superfícies: a marca não sai
// daqui porque não muda.
function contract(mode, source, origin) {
    var p = palette(mode, source);
    return {
        versao: VERSION,
        modo: mode === "sutil" ? "sutil" : "original",
        fonte: hexOk(source) && mode === "sutil" ? source : "",
        origem: typeof origin === "string" ? origin : "",
        cores: p
    };
}

// O fundo do terminal do Mk (config/ghostty/config: #0f0e0d) com o mesmo tom
// das superfícies, e o arquivo que o Ghostty inclui (~/.config/mk/ghostty-
// paleta; o config do Mk tem "config-file = ?../ghostty-paleta"). No modo
// original, ou sem cor, o arquivo só tem o comentário: vale o fundo de sempre.
var GHOSTTY_BASE = "#0f0e0d";

function ghostty(mode, source) {
    var head = "# Gerado pelo Maré (Ajustes › Fundo › Cor do papel de parede). Não edite: ele reescreve.\n";
    if (mode !== "sutil" || !hexOk(source))
        return head;
    var bg = tint(GHOSTTY_BASE, source);
    return bg === GHOSTTY_BASE ? head : head + "background = " + bg + "\n";
}

// O lado de quem lê: as superfícies de um paleta.json, ou null se não serve
// (outra versão, campo faltando, cor torta).
function readContract(text) {
    var d;
    try {
        d = JSON.parse(text);
    } catch (e) {
        return null;
    }
    if (!d || d.versao !== VERSION || !d.cores)
        return null;
    for (var k in base)
        if (!hexOk(d.cores[k]))
            return null;
    return d.cores;
}
