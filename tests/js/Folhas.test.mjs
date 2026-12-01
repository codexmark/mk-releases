// shell/mare/Folhas.js: as folhas por assunto do lado do Maré (issue 24). Os
// nomes, a primeira folha de projeto e o Lua que os Ajustes mandam.
import { t, eq, igual, assert } from "./harness.mjs";
import { load } from "./load.mjs";

const F = load("Folhas.js");

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["nameOf", "firstFree", "validClass", "cleanClasses", "luaCall"];
    const funcoes = Object.keys(F).filter((k) => typeof F[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("as cinco folhas, na ordem, cada uma com o seu assunto", () => {
    igual(F.folhas.map((f) => [f.id, f.name]), [[1, "desenvolvimento"], [2, "infraestrutura"], [3, "mídia"], [4, "livre"], [5, "personalizado"]]);
    for (const f of F.folhas)
        assert.ok(f.desc.length > 0, f.name);
});

t("nameOf: o assunto da folha; da ζ em diante, ou com as folhas desligadas, nenhum", () => {
    eq(F.nameOf(1), "desenvolvimento");
    eq(F.nameOf(3, true), "mídia");
    eq(F.nameOf(6), "");
    eq(F.nameOf(-98), "");
    eq(F.nameOf(1, false), "");
});

t("firstFree: projetos começam na ζ (6); com as folhas desligadas, na α", () => {
    eq(F.firstFree(true), 6);
    eq(F.firstFree(undefined), 6);
    eq(F.firstFree(false), 1);
});

t("validClass: letras, números e . _ - +, espaço simples no meio; nada que mude o Lua", () => {
    for (const c of ["firefox", "org.gnome.Nautilus", "jetbrains-idea", "a_b+c", "GitHub Desktop", "VirtualBox Manager", "a b c"])
        eq(F.validClass(c), true, c);
    for (const c of ["", " a", "a ", "a  b", "a\tb", 'a"', "a\\b", "a\nb", "(x)", 7, null, "x".repeat(129)])
        eq(F.validClass(c), false, String(c));
});

t("cleanClasses: só as válidas, sem repetir, na ordem; o que não é lista vira lista vazia", () => {
    igual(F.cleanClasses(["b", "a", "b", 'x"y', "a", "GitHub Desktop"]), ["b", "a", "GitHub Desktop"]);
    igual(F.cleanClasses("firefox"), []);
    igual(F.cleanClasses(null), []);
});

t("luaCall: chama o folhas.lua com as escolhas, protegido por pcall", () => {
    eq(F.luaCall(true, true, []),
        "do local ok, folhas = pcall(require, \"mare.folhas\"); if ok then folhas.aplicar({ ligado = true, junto = true, proprias = {  } }) end end\n");
    assert.ok(F.luaCall(false, false, ["firefox"]).includes('ligado = false, junto = false, proprias = { "firefox" }'));
    assert.ok(F.luaCall(undefined, undefined, ['x"y']).includes("ligado = true, junto = true, proprias = {  }"));
});
