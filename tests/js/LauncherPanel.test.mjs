// shell/mare/LauncherPanel.qml, o trecho entre "puro: início" e "puro: fim":
// o primeiro workspace livre para um projeto. A nota e a ordem da busca estão
// no Search.js (tests/js/Search.test.mjs).
import { t, eq, igual, vazio, assert } from "./harness.mjs";
import { puro, fonte } from "./qml-puro.mjs";

// Cada função pedida ao bloco fica anotada: no fim, uma que nenhum caso
// chamou reprova.
const bloco = puro("LauncherPanel.qml");
const chamadas = new Set();
const M = new Proxy(bloco, { get: (alvo, nome) => { chamadas.add(nome); return alvo[nome]; } });

const FUNCOES = ["freeWorkspace"];
const CONSTANTES = [];

// Toda função do bloco tem caso aqui; uma nova sem teste reprova.
t("o bloco puro tem estas funções e constantes, e mais nada", () => {
    igual(Object.keys(bloco).sort(), FUNCOES.concat(CONSTANTES).sort());
    igual(fonte("LauncherPanel.qml").funcoes.slice().sort(), FUNCOES.slice().sort());
});

t("freeWorkspace: o primeiro id sem janela e sem projeto", () => {
    eq(M.freeWorkspace([], {}), 1);
    eq(M.freeWorkspace([1, 2, 3], {}), 4);
    eq(M.freeWorkspace([1, 3], {}), 2);
    eq(M.freeWorkspace([], { "1": { name: "loja-api", dir: "/w/loja-api" } }), 2);
    eq(M.freeWorkspace([2], { "1": { name: "a", dir: "/w/a" }, "3": { name: "livre", dir: "" } }), 4);
    eq(M.freeWorkspace([3, 1, 2], { "4": { name: "a", dir: "/w/a" }, "6": { name: "b", dir: "/w/b" } }), 5);
});

t("freeWorkspace: com as folhas por assunto, começa na ζ (first = 6)", () => {
    eq(M.freeWorkspace([1, 2, 3], {}, 6), 6);
    eq(M.freeWorkspace([6], { "7": { name: "a", dir: "/w/a" } }, 6), 8);
    eq(M.freeWorkspace([], {}, 1), 1);
    eq(M.freeWorkspace([], {}, undefined), 1);
});

t("freeWorkspace: workspace especial (id negativo) não ocupa lugar", () => {
    eq(M.freeWorkspace([-98, -99], {}), 1);
    eq(M.freeWorkspace([-98, 1], {}), 2);
});

// --- por último ---

t("toda função do bloco foi chamada por algum caso deste arquivo", () => {
    vazio(FUNCOES.concat(CONSTANTES).filter((n) => !chamadas.has(n)), "funções sem caso");
});
