// shell/mare/Extensions.js: o manifesto das extensões (issue 25), a
// validação, os alvos que podem ser abertos e o que roda.
import { t, eq, igual, assert } from "./harness.mjs";
import { load, REPO } from "./load.mjs";
import { readFileSync } from "node:fs";

const E = load("Extensions.js");
const HOME = "/home/ana";
const DIR = HOME + "/.config/mk/extensoes/";
const busca = (extra) => ({ api: 1, id: "ana.links", nome: "Links", versao: "1.0.0", tipo: "busca",
    busca: { itens: [{ titulo: "Mk no GitHub", abrir: "https://github.com/codexmark/mk" }] }, ...extra });

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["idOk", "text", "target", "validate", "panelMode", "panelId", "active", "searchItems"];
    const funcoes = Object.keys(E).filter((k) => typeof E[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("idOk: autor.nome, minúsculas, números e hífen, com ponto", () => {
    for (const id of ["ana.links", "mk.exemplo-relogio", "a1.b2.c3"])
        eq(E.idOk(id), true, id);
    for (const id of ["links", "Ana.links", "ana..links", ".links", "ana.links.", "ana/links", "ana.lin ks", "", null, "a." + "x".repeat(70)])
        eq(E.idOk(id), false, String(id));
});

t("text: texto com conteúdo e tamanho limitado", () => {
    eq(E.text("oi"), true);
    eq(E.text("  "), false);
    eq(E.text(3), false);
    eq(E.text("x".repeat(61), 60), false);
});

t("target: http(s) ou caminho da pasta pessoal; mais nada", () => {
    eq(E.target("https://exemplo.org/a?b=1", HOME), "https://exemplo.org/a?b=1");
    eq(E.target("http://x", HOME), "http://x");
    eq(E.target("~/Documentos/plano.md", HOME), HOME + "/Documentos/plano.md");
    eq(E.target(HOME + "/Work", HOME), HOME + "/Work");
    eq(E.target(HOME, HOME), HOME);
    for (const t2 of ["file:///etc/passwd", "javascript:alert(1)", "/etc/passwd", "~/../outro/x", HOME + "/../root",
        "https://a b", "rm -rf ~", "ftp://x", "", null, HOME + "x/y", "https://",
        "https://banco.com@outro.site/x", "https://u:p@x.org", "https://x\u0001y", "~/a\u007fb", "https:///x", "https://?x"])
        eq(E.target(t2, HOME), "", String(t2));
});

t("target: sem saber a pasta pessoal, nenhum caminho vale (mas o endereço sim)", () => {
    for (const h of ["", "/", undefined, null, "relativo"]) {
        eq(E.target("/etc/passwd", h), "", String(h));
        eq(E.target("~/x", h), "", String(h));
        eq(E.target("https://exemplo.org", h), "https://exemplo.org");
    }
    eq(E.target("~/x", HOME + "/"), HOME + "/x");
    eq(E.target("https://exemplo.org/a@b", HOME), "https://exemplo.org/a@b");
});

t("validate: um manifesto de busca bom vira a extensão, com os alvos resolvidos", () => {
    const r = E.validate(busca({ busca: { itens: [{ titulo: "Plano", detalhe: "o doc", palavras: "roadmap", abrir: "~/plano.md" }] } }), DIR + "ana.links", HOME);
    eq(r.ok, true);
    igual(r.erros, []);
    eq(r.ext.id, "ana.links");
    igual(r.ext.itens, [{ titulo: "Plano", detalhe: "o doc", palavras: "roadmap", abrir: HOME + "/plano.md" }]);
});

t("validate: outra versão da API é incompatível e diz qual", () => {
    const r = E.validate(busca({ api: 2 }), DIR + "ana.links", HOME);
    eq(r.ok, false);
    assert.ok(r.erros[0].includes("incompatível") && r.erros[0].includes("API 2"));
    assert.ok(E.validate(busca({ api: undefined }), DIR + "ana.links", HOME).erros[0].includes("falta \"api\""));
});

t("validate: o id precisa ser o nome da pasta (nada de se passar por outra)", () => {
    const r = E.validate(busca(), DIR + "outra.coisa", HOME);
    eq(r.ok, false);
    assert.ok(r.erros.some((e) => e.includes("não é o nome da pasta")));
});

t("validate: item sem título ou com alvo proibido reprova a extensão inteira, dizendo qual", () => {
    const r = E.validate(busca({ busca: { itens: [{ titulo: "ok", abrir: "https://x.org" }, { titulo: "mau", abrir: "/etc/shadow" }, { abrir: "https://y" }] } }), DIR + "ana.links", HOME);
    eq(r.ok, false);
    igual(r.erros, ["item 2: \"abrir\" precisa ser http(s) ou um caminho da pasta pessoal", "item 3: falta \"titulo\""]);
    eq(r.ext, null);
});

t("validate: busca sem itens, ou com itens demais, reprova", () => {
    assert.ok(!E.validate(busca({ busca: { itens: [] } }), DIR + "ana.links", HOME).ok);
    assert.ok(!E.validate(busca({ busca: {} }), DIR + "ana.links", HOME).ok);
    const muitos = Array.from({ length: 201 }, (_, i) => ({ titulo: "x" + i, abrir: "https://x.org" }));
    assert.ok(E.validate(busca({ busca: { itens: muitos } }), DIR + "ana.links", HOME).erros[0].includes("no máximo 200"));
});

t("validate: painel precisa de um .qml da própria pasta (sem caminho)", () => {
    const ok = E.validate({ api: 1, id: "ana.relogio", nome: "Relógio", versao: "1", tipo: "painel", painel: { arquivo: "Painel.qml" } }, DIR + "ana.relogio/", HOME);
    eq(ok.ok, true);
    eq(ok.ext.arquivo, DIR + "ana.relogio/Painel.qml");
    for (const arq of ["../x.qml", "/tmp/x.qml", "sub/x.qml", "x.js", ""]) {
        const r = E.validate({ api: 1, id: "ana.relogio", nome: "R", versao: "1", tipo: "painel", painel: { arquivo: arq } }, DIR + "ana.relogio", HOME);
        eq(r.ok, false, arq);
    }
});

t("validate: tipo desconhecido, ou nem objeto, reprova com o motivo", () => {
    assert.ok(E.validate(busca({ tipo: "servico" }), DIR + "ana.links", HOME).erros.some((e) => e.includes("\"tipo\"")));
    igual(E.validate([], DIR + "x.y", HOME).erros, ["o manifesto não é um objeto JSON"]);
    igual(E.validate(null, DIR + "x.y", HOME).erros, ["o manifesto não é um objeto JSON"]);
});

t("panelMode e panelId: o namespace ext: não colide com os painéis do Mk", () => {
    eq(E.panelMode("ana.relogio"), "ext:ana.relogio");
    eq(E.panelId("ext:ana.relogio"), "ana.relogio");
    eq(E.panelId("calendar"), "");
    eq(E.panelId("ext:../x"), "");
    eq(E.panelId(undefined), "");
});

t("active: só as válidas e ligadas; a sessão segura não roda nenhuma", () => {
    const a = E.validate(busca(), DIR + "ana.links", HOME);
    const b = E.validate(busca({ id: "ana.outra" }), DIR + "ana.outra", HOME);
    const ruim = E.validate(busca({ api: 9 }), DIR + "ana.links", HOME);
    igual(E.active([a, b, ruim], ["ana.links"], false).map((x) => x.id), ["ana.links"]);
    igual(E.active([a, b], [], false), [], "nada ligado, nada roda");
    igual(E.active([a, b], ["ana.links", "ana.outra"], true), [], "sessão segura");
    igual(E.active(null, ["x"], false), []);
});

t("searchItems: os itens das extensões de busca ligadas, no formato da busca", () => {
    const a = E.validate(busca({ busca: { itens: [{ titulo: "Mk", detalhe: "repo", palavras: "git", abrir: "https://github.com/codexmark/mk" }] } }), DIR + "ana.links", HOME).ext;
    igual(E.searchItems([a]), [{ title: "Mk", detail: "repo · extensão Links", keywords: "git", target: "https://github.com/codexmark/mk", ext: "ana.links" }]);
    igual(E.searchItems([{ tipo: "painel", itens: [] }]), []);
});

t("os exemplos do repositório (examples/extensoes) passam na validação", () => {
    for (const id of ["mk.exemplo-links", "mk.exemplo-relogio"]) {
        const dir = REPO + "/examples/extensoes/" + id;
        const r = E.validate(JSON.parse(readFileSync(dir + "/manifesto.json", "utf8")), dir, HOME);
        igual(r.erros, [], id);
        eq(r.ok, true, id);
    }
});
