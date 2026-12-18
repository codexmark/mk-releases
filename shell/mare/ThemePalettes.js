.pragma library

// Fundo, superfície, elevação, tom médio, destaque e texto.
var palettes = [
    { v: "folha", label: "Folha", colors: ["#0b0b0b", "#141211", "#1b1917", "#807a73", "#ce5e32", "#cdc4ba"] },
    { v: "ametista", label: "Ametista", colors: ["#0d0b14", "#1e1829", "#352e46", "#6b5f84", "#b8afcc", "#f4f2fa"] },
    { v: "indigo", label: "Índigo", colors: ["#111522", "#1e263b", "#303d59", "#536684", "#98a9c4", "#dce3ef"] },
    { v: "vinho", label: "Vinho", colors: ["#1d1015", "#421b29", "#702b40", "#a64c61", "#d28b96", "#f1dde0"] },
    { v: "argila", label: "Argila", colors: ["#211b1a", "#382a28", "#60433d", "#916b60", "#c1a094", "#e8d8ce"] },
    { v: "mata", label: "Mata", colors: ["#17251f", "#344b3a", "#65745a", "#a6a078", "#d6c99a", "#f1ebdd"] },
    { v: "aurora", label: "Aurora", colors: ["#0c1626", "#172c40", "#304964", "#8078b3", "#86dfdd", "#e4f7f4"] }
];

function palette(id) {
    return palettes.find(p => p.v === id) || palettes[0];
}
