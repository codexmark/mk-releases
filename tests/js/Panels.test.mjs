// shell/mare/Panels.js: o registro dos painéis do Maré (issue 25).
import { t, eq, igual, assert } from "./harness.mjs";
import { load } from "./load.mjs";

const P = load("Panels.js");

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["ids", "fileOf"];
    const funcoes = Object.keys(P).filter((k) => typeof P[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("ids: a lista que o Mare usa, na ordem do registro, sem repetir", () => {
    const ids = P.ids(P.panels);
    eq(ids[0], "project");
    eq(new Set(ids).size, ids.length);
    for (const id of ["launcher", "settings", "calendar", "controls"])
        assert.ok(ids.includes(id), id);
    igual(P.ids(P.transients), ["toast", "osd"]);
});

t("fileOf: o arquivo do modo; a busca (kept), os Ajustes (sheet), o repouso e o desconhecido não têm", () => {
    eq(P.fileOf("calendar"), "CalendarPanel");
    eq(P.fileOf("osd"), "OsdView");
    eq(P.fileOf("launcher"), "");
    eq(P.fileOf("settings"), "");
    eq(P.fileOf("rest"), "");
    eq(P.fileOf("ext:ana.relogio"), "");
    eq(P.fileOf(undefined), "");
});

t("todo painel tem id em minúsculas e arquivo no formato NomePanel (ou é a folha dos Ajustes)", () => {
    for (const p of P.panels) {
        assert.ok(/^[a-z]+$/.test(p.id), p.id);
        assert.ok(p.sheet ? p.file === "" : /^[A-Z][A-Za-z]+Panel$/.test(p.file), p.id + ": " + p.file);
    }
});
