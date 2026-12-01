// shell/mare/Mare.qml, o trecho puro: a política das telas (issue 17). O
// painel fica numa tela só; o clique age na tela da ilha clicada, o atalho na
// tela em foco, e o foco ir para outra tela não leva o painel junto.
import { t, eq, igual } from "./harness.mjs";
import { puro, fonte } from "./qml-puro.mjs";

const M = puro("Mare.qml");
const FUNCOES = ["screenAfter", "screenAmong", "shortcutAction"];

t("o bloco puro tem estas funções, e mais nada", () => {
    igual(Object.keys(M).sort(), FUNCOES);
    igual(fonte("Mare.qml").funcoes.slice().sort(), FUNCOES);
});

t("screenAfter: abrindo do repouso sem clique, vai para a tela em foco", () => {
    eq(M.screenAfter("calendar", "rest", "", "DP-1", "HDMI-A-1"), "HDMI-A-1");
    eq(M.screenAfter("osd", "rest", "", "DP-1", "HDMI-A-1"), "HDMI-A-1");
});

t("screenAfter: trocar de painel fica na mesma tela, mesmo com o foco em outra", () => {
    eq(M.screenAfter("volume", "calendar", "", "DP-1", "HDMI-A-1"), "DP-1");
    eq(M.screenAfter("osd", "toast", "", "DP-1", "HDMI-A-1"), "DP-1");
});

t("screenAfter: o clique (ou o atalho) diz a tela, de onde quer que venha", () => {
    eq(M.screenAfter("calendar", "rest", "DP-1", "", "HDMI-A-1"), "DP-1");
    eq(M.screenAfter("volume", "calendar", "HDMI-A-1", "DP-1", "DP-1"), "HDMI-A-1");
});

t("screenAfter: sem tela guardada, a em foco; voltando ao repouso, guarda a última", () => {
    eq(M.screenAfter("volume", "calendar", "", "", "DP-1"), "DP-1");
    eq(M.screenAfter("rest", "calendar", "", "DP-1", "HDMI-A-1"), "DP-1");
    eq(M.screenAfter("rest", "calendar", "HDMI-A-1", "DP-1", "HDMI-A-1"), "DP-1");
});

t("screenAmong: a tela guardada se existe; senão a primeira; sem telas, nenhuma", () => {
    eq(M.screenAmong("HDMI-A-1", ["DP-1", "HDMI-A-1"]), "HDMI-A-1");
    eq(M.screenAmong("DP-2", ["DP-1", "HDMI-A-1"]), "DP-1");
    eq(M.screenAmong("", ["DP-1"]), "DP-1");
    eq(M.screenAmong("DP-1", []), "");
});

t("shortcutAction: abre o que não está aberto, em qualquer tela", () => {
    eq(M.shortcutAction("rest", "calendar", "DP-1", "DP-1"), "open");
    eq(M.shortcutAction("volume", "calendar", "DP-1", "HDMI-A-1"), "open");
});

t("shortcutAction: o mesmo painel na mesma tela fecha; em outra tela, vem para cá", () => {
    eq(M.shortcutAction("calendar", "calendar", "DP-1", "DP-1"), "close");
    eq(M.shortcutAction("calendar", "calendar", "HDMI-A-1", "DP-1"), "move");
});

t("shortcutAction: sem saber a tela (foco desconhecido, clique sem tela), fecha como antes", () => {
    eq(M.shortcutAction("calendar", "calendar", "", "DP-1"), "close");
});
