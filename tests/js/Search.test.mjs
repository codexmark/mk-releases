// shell/mare/Search.js: o motor da busca da ilha (issue 23). Sem acento e sem
// caixa, cada palavra precisa casar, ranking previsível e estável, e a busca
// como uma lista de provedores (um que falha não derruba os outros).
import { t, eq, igual, perto, assert } from "./harness.mjs";
import { load } from "./load.mjs";
import { readFileSync } from "node:fs";

const S = load("Search.js");
const it = (title, detail, keywords) => ({ title, detail, keywords });

t("toda função do arquivo tem caso aqui", () => {
    const cobertas = ["fold", "words", "foldedOf", "score", "match", "ranked", "itemsOf", "gather", "boost", "historyKey", "cleanHistory"];
    const funcoes = Object.keys(S).filter((k) => typeof S[k] === "function");
    igual(funcoes.filter((f) => !cobertas.includes(f)), [], "função sem teste");
    igual(cobertas.filter((f) => !funcoes.includes(f)), [], "função que sumiu");
});

t("fold: minúsculas e sem acento; nulo e ausente viram texto vazio", () => {
    eq(S.fold("Área de Transferência"), "area de transferencia");
    eq(S.fold("ÇÃO ü ñ"), "cao u n");
    eq(S.fold(null), "");
    eq(S.fold(undefined), "");
    eq(S.fold(7), "7");
});

t("words: as palavras dobradas, sem espaços sobrando", () => {
    igual(S.words("  Papel   de  PAREDE "), ["papel", "de", "parede"]);
    igual(S.words("   "), []);
});

t("foldedOf: o texto dobrado do item, calculado uma vez e guardado nele (_fold)", () => {
    const x = it("Área", null, "Ç");
    const a = S.foldedOf(x);
    igual(a, { title: "area", detail: "", keys: "c" });
    assert.ok(x._fold === a, "guardado no item");
    assert.ok(S.foldedOf(x) === a, "a segunda vez é a mesma");
    assert.ok(S.foldedOf(it("Área")) !== a, "outro item, outra conta");
});

t("o Search.js não guarda estado próprio (nada de WeakMap) nem chama funções de quem pede", () => {
    const src = readFileSync(new URL("../../shell/mare/Search.js", import.meta.url), "utf8")
        .split("\n").filter((l) => !l.trim().startsWith("//")).join("\n");
    assert.ok(!src.includes("WeakMap"), "WeakMap");
    assert.ok(!/\.items\(/.test(src), "chama p.items()");
});

t("score: igual > prefixo > início de palavra > trecho > letras na ordem", () => {
    eq(S.score("ajustes", "ajustes"), 120);
    eq(S.score("aju", "ajustes"), 100);
    eq(S.score("parede", "papel de parede"), 80);
    eq(S.score("rede", "papel de parede"), 60);
    eq(S.score("ppl", "papel"), 30);
    eq(S.score("xyz", "papel"), 0);
});

t("score: início de palavra conta mesmo se a primeira ocorrência é no meio", () => {
    eq(S.score("som", "assombro som"), 80);
    for (const sep of ["-", "_", ".", "/", "›", "·", "("])
        eq(S.score("x", "a" + sep + "x"), 80, "separador " + sep);
});

t("score: vazio vale 0; o texto digitado é texto, não expressão regular", () => {
    eq(S.score("", "abc"), 0);
    eq(S.score("a", ""), 0);
    eq(S.score(".*", "abc"), 0);
    eq(S.score("c++", "c++ e rust"), 100);
});

t("match: sem acento: 'area' acha 'Área de transferência', 'configuracoes' acha 'Configurações'", () => {
    assert.ok(S.match(S.words("area"), it("Área de transferência")) > 0);
    eq(S.match(S.words("configuracoes"), it("Configurações")), 120);
});

t("match: cada palavra precisa casar em algum lugar; 'papel parede' acha 'papel de parede'", () => {
    assert.ok(S.match(S.words("papel parede"), it("papel de parede")) > 0);
    eq(S.match(S.words("papel xyz"), it("papel de parede")), 0);
    assert.ok(S.match(S.words("ilha onda"), it("Responder ao som", "Ilha › forma", "a borda ondula")) > 0);
});

t("match: o detalhe e as palavras-chave valem metade do título", () => {
    perto(S.match(S.words("git"), it("lazygit")), 60);
    perto(S.match(S.words("git"), it("x", "git")), 60);
    perto(S.match(S.words("git"), it("x", "", "git")), 60);
});

t("score: com loose falso, letras salteadas não contam (o resto, sim)", () => {
    eq(S.score("ppl", "papel", false), 0);
    eq(S.score("pap", "papel", false), 100);
    eq(S.score("ppl", "papel"), 30);
});

t("match: letras salteadas só no título; uma palavra das palavras-chave ganha delas", () => {
    eq(S.match(S.words("onda"), it("x", "o passeio pelo mk, de novo")), 0);
    eq(S.match(S.words("onda"), it("x", "", "o passeio pelo mk de novo")), 0);
    const som = S.match(S.words("onda"), it("Responder ao som", "ilha", "música cava onda"));
    const solta = S.match(S.words("onda"), it("boas-vindas", "o passeio pelo mk, de novo"));
    eq(solta, 30);
    assert.ok(som * 0.85 > solta, "o ajuste, mesmo com o peso dos ajustes, vem antes");
});

t("match: a nota é a média das palavras; o texto inteiro igual ao título vale 120", () => {
    perto(S.match(S.words("papel parede"), it("papel de parede")), (100 + 80) / 2);
    eq(S.match(S.words("papel de parede"), it("Papel de Parede")), 120);
    eq(S.match([], it("x")), 0);
});

t("ranked: sem texto, os primeiros da lista na ordem", () => {
    const l = [it("a"), it("b"), it("c")];
    igual(S.ranked("", l, 2), [l[0], l[1]]);
    igual(S.ranked("   ", l, 5), l);
});

t("ranked: do melhor para o pior; empate fica na ordem da lista; corta no máximo", () => {
    const l = [it("parede"), it("papel de parede"), it("rede"), it("redes"), it("x")];
    igual(S.ranked("rede", l, 9).map((x) => x.title), ["rede", "redes", "parede", "papel de parede"]);
    igual(S.ranked("rede", l, 2).map((x) => x.title), ["rede", "redes"]);
    const iguais = [it("ab 1"), it("ab 2"), it("ab 3")];
    igual(S.ranked("ab", iguais, 9), iguais);
});

t("ranked: devolve os próprios itens e não mexe na lista recebida", () => {
    const l = [it("b"), it("ab")];
    const copia = l.slice();
    eq(S.ranked("b", l, 9)[0], l[0]);
    igual(l, copia);
});

t("itemsOf: a lista do provedor; sem lista (faltando, nula, uma função) dá lista vazia", () => {
    igual(S.itemsOf({ items: [it("oi")] }), [it("oi")]);
    igual(S.itemsOf({ items: null }), []);
    igual(S.itemsOf({}), []);
    igual(S.itemsOf(null), []);
    igual(S.itemsOf({ items: () => [it("x")] }), [], "função não é chamada: provedor é só dado");
});

const prov = (id, titles, extra) => Object.assign({ id, items: titles.map((x) => it(x)) }, extra || {});

t("gather: sem texto, só os provedores idle, na ordem, até o máximo", () => {
    const r = S.gather([prov("a", ["a1", "a2"], { idle: true }), prov("b", ["b1"]), prov("c", ["c1"], { idle: true })], "", 9);
    igual(r.map((x) => x.title), ["a1", "a2", "c1"]);
    eq(S.gather([prov("a", ["a1", "a2"], { idle: true })], " ", 1).length, 1);
});

t("gather: com texto, todos pontuados juntos; o peso conta; empate fica na ordem dos provedores", () => {
    const r = S.gather([prov("apps", ["rede social", "redes"]), prov("ajustes", ["rede"], { weight: 0.5 })], "rede", 9);
    igual(r.map((x) => x.title), ["rede social", "redes", "rede"]);
    const empate = S.gather([prov("a", ["xa"]), prov("b", ["xb"])], "x", 9);
    igual(empate.map((x) => x.title), ["xa", "xb"]);
});

t("gather: o limite vale por provedor e fica com os melhores dele", () => {
    const r = S.gather([prov("ajustes", ["som b", "som", "som c"], { limit: 1 }), prov("apps", ["somador"])], "som", 9);
    igual(r.map((x) => x.title), ["som", "somador"]);
});

t("gather: os provedores first (a conta) vão antes, sem nota, e entram no máximo", () => {
    const conta = { id: "calc", first: true, items: [it("= 4")] };
    const r = S.gather([prov("apps", ["2+2 app"]), conta], "2+2", 9);
    igual(r.map((x) => x.title), ["= 4", "2+2 app"]);
    igual(S.gather([conta, prov("apps", ["2+2 app"])], "2+2", 1).map((x) => x.title), ["= 4"]);
    igual(S.gather([conta], "", 9), []);
});

t("gather: um provedor torto (sem lista, ou com uma função) não leva a busca junto", () => {
    const ruim = { id: "ruim", idle: true, items: () => { throw new Error("x"); } };
    const sem = { id: "sem", idle: true };
    igual(S.gather([ruim, sem, prov("apps", ["firefox"], { idle: true })], "fire", 9).map((x) => x.title), ["firefox"]);
    igual(S.gather([ruim, sem, prov("apps", ["firefox"], { idle: true })], "", 9).map((x) => x.title), ["firefox"]);
});

// --- a lista do painel ---
// Os casos de antes da issue 23 (quando a conta morava no LauncherPanel.qml),
// com a lista que o painel monta: o comportamento que já existia continua.
const sc = (w, text) => S.score(S.fold(w), S.fold(text));
const item = (title, detail) => ({ title: title, detail: detail || "", icon: "", glyph: "", run: () => title });
const titulos = (lista) => lista.map((i) => i.title);

// Uma lista como a do painel: comandos do projeto, do Maré, projetos e apps.
const TUDO = [
    item("lazygit", "git · loja-api"), item("lazydocker", "containers · loja-api"), item("terminal", "terminal · loja-api"),
    item("ajustes", "ilha, fundo, janelas, teclado e mouse"), item("capturar a tela", "área, janela, tela inteira ou vídeo"),
    item("área de transferência", "histórico do que você copiou"), item("rede", "Wi-Fi e Ethernet"),
    item("loja-api", "projeto · workspace 2"), item("meu-os", "projeto · abrir em workspace novo"),
    item("Arquivos", "Gerenciador de arquivos"), item("Firefox", "Navegador Web"), item("GNU Image Manipulation Program", "Editor de imagens"),
    item("LibreOffice Writer", "Editor de texto"), item("Visual Studio Code", "Editor de código"), item("Zen Browser", "")
];

t("score (lista do painel): prefixo vale 100", () => {
    eq(sc("fire", "Firefox"), 100);
    eq(sc("firefox", "Firefox"), 120, "o nome inteiro vale mais que o prefixo");
    eq(sc("á", "Área de transferência"), 100);
});

t("score (lista do painel): início de palavra (depois de espaço, hífen, sublinhado ou ponto) vale 80", () => {
    eq(sc("code", "Visual Studio Code"), 80);
    eq(sc("api", "loja-api"), 80);
    eq(sc("os", "meu_os"), 80);
    eq(sc("desktop", "org.gnome.desktop"), 80);
});

t("score (lista do painel): trecho no meio de uma palavra vale 60", () => {
    eq(sc("fox", "Firefox"), 60);
    eq(sc("zy", "lazygit"), 60);
});

t("score (lista do painel): letras na ordem, salteadas, valem 30", () => {
    eq(sc("vsc", "Visual Studio Code"), 30);
    eq(sc("lzg", "lazygit"), 30);
    eq(sc("ffx", "Firefox"), 30);
});

t("score (lista do painel): fora de ordem, faltando letra ou maior que o texto vale 0", () => {
    eq(sc("xof", "Firefox"), 0);
    eq(sc("firefoxx", "Firefox"), 0);
    eq(sc("z", "Firefox"), 0);
    eq(sc("ff", "f"), 0);
});

t("score (lista do painel): texto vazio, nulo ou ausente vale 0", () => {
    eq(sc("a", ""), 0);
    eq(sc("a", null), 0);
    eq(sc("a", undefined), 0);
});

t("score (lista do painel): a ordem das notas é a prometida", () => {
    const notas = [sc("co", "code"), sc("co", "vs code"), sc("co", "disco"), sc("co", "cubo")];
    igual(notas, [100, 80, 60, 30]);
});

t("score (lista do painel): o texto digitado é texto, não expressão regular", () => {
    eq(sc(".*", "Firefox"), 0);
    eq(sc("c++", "C++ (gcc)"), 100);
    eq(sc("(", "GIMP (beta)"), 80);
    eq(sc("\\", "a\\b"), 60);
    eq(sc("\"", "diz \"oi\""), 80);
    eq(sc(":", "a:b"), 60);
});

t("ranked (lista do painel): sem texto (ou só espaços), os primeiros da lista na ordem", () => {
    igual(titulos(S.ranked("", TUDO, 7)), titulos(TUDO.slice(0, 7)));
    igual(titulos(S.ranked("   ", TUDO, 3)), ["lazygit", "lazydocker", "terminal"]);
    igual(S.ranked("", [], 7), []);
});

t("ranked (lista do painel): devolve os próprios itens (com o run), não cópias", () => {
    const achados = S.ranked("firefox", TUDO, 7);
    assert.ok(achados[0] === TUDO[10]);
    eq(achados[0].run(), "Firefox");
});

t("ranked (lista do painel): maiúsculas e espaços nas pontas do que se digita não importam", () => {
    eq(titulos(S.ranked("  FIRE ", TUDO, 7))[0], "Firefox");
    igual(titulos(S.ranked("  FIREF ", TUDO, 7)), ["Firefox"]);
    igual(titulos(S.ranked("Área", TUDO, 1)), ["área de transferência"]);
});

t("ranked (lista do painel): o prefixo no título ganha do início de palavra, que ganha do trecho", () => {
    const lista = [item("disco"), item("vs code"), item("cubo"), item("code")];
    igual(titulos(S.ranked("co", lista, 7)), ["code", "vs code", "disco", "cubo"]);
});

t("ranked (lista do painel): o detalhe vale metade do título", () => {
    // "editor" é prefixo do detalhe de três apps (50) e não aparece em título nenhum.
    igual(titulos(S.ranked("editor", TUDO, 7)).sort(), ["GNU Image Manipulation Program", "LibreOffice Writer", "Visual Studio Code"]);
    // Prefixo só no detalhe (50) perde para trecho no título (60) e ganha de letras salteadas no título (30).
    const lista = [item("abc", "git do projeto"), item("legit"), item("g-i-t")];
    igual(titulos(S.ranked("git", lista, 7)), ["legit", "abc", "g-i-t"]);
});

t("ranked (lista do painel): quem não combina fica de fora, e nada combinando dá lista vazia", () => {
    igual(titulos(S.ranked("lazy", TUDO, 7)), ["lazygit", "lazydocker"]);
    igual(S.ranked("qqqq", TUDO, 7), []);
});

t("ranked (lista do painel): corta no máximo de linhas, ficando com os melhores", () => {
    const lista = [item("xa"), item("a1"), item("a2"), item("a3"), item("a4")];
    igual(titulos(S.ranked("a", lista, 4)), ["a1", "a2", "a3", "a4"]);
    eq(S.ranked("e", TUDO, 7).length, 7);
});

t("ranked (lista do painel): item sem detalhe (nulo ou ausente) não quebra a busca", () => {
    const lista = [{ title: "Zen Browser" }, { title: "outro", detail: null }, { title: null, detail: "zen de detalhe" }];
    igual(S.ranked("zen", lista, 7).map((i) => i.title), ["Zen Browser", null]);
});

t("ranked (lista do painel) não mexe na lista que recebeu", () => {
    const antes = titulos(TUDO).join("|");
    S.ranked("e", TUDO, 3);
    eq(titulos(TUDO).join("|"), antes);
});


// --- histórico (opcional) ---

t("boost: cresce devagar com as vezes, cai pela metade a cada 14 dias, no máximo 18", () => {
    const now = Date.UTC(2026, 10, 30);
    eq(S.boost(0, now, now), 0);
    eq(S.boost(1, now, now), 8);
    eq(S.boost(3, now, now), 16);
    eq(S.boost(1000, now, now), 18);
    eq(S.boost(1, now - 14 * 86400000, now), 4);
    eq(S.boost(1, now - 28 * 86400000, now), 2);
    eq(S.boost(5, undefined, now), 0);
    eq(S.boost(5, now + 1000, now), 0, "do futuro não conta");
    eq(S.boost("x", now, now), 0);
});

t("historyKey: o provedor e o título", () => {
    eq(S.historyKey("apps", { title: "Firefox" }), "apps:Firefox");
    eq(S.historyKey("apps", null), "apps:");
});

t("gather: o que você abre sobe, mas não passa um nome exato na frente", () => {
    const usado = Object.assign(it("firefox developer"), { boost: 18 });
    const r = S.gather([{ id: "apps", items: [it("fire extinguisher"), usado, it("firefox")] }], "fire", 9);
    eq(r[0].title, "firefox developer", "entre prefixos iguais, o usado vem primeiro");
    const exato = S.gather([{ id: "apps", items: [Object.assign(it("firefoxes"), { boost: 18 }), it("firefox")] }], "firefox", 9);
    eq(exato[0].title, "firefox", "o nome exato (120) ganha do prefixo com o máximo de histórico (100 + 18)");
});

t("gather: sem texto, um item que está em dois provedores (recentes e a fonte) aparece uma vez", () => {
    const a = { title: "firefox" }, b = { title: "ghostty" }, c = { title: "nautilus" };
    const r = S.gather([{ id: "recentes", idle: true, items: [b] }, { id: "apps", idle: true, items: [a, b, c] }], "", 9);
    igual(r.map((x) => x.title), ["ghostty", "firefox", "nautilus"]);
});

t("gather: o histórico não passa um nome exato na frente, nem com o peso do provedor", () => {
    // O ajuste "rede" (exato, 120 x 0,85 = 102) contra o app "rede social"
    // (começo, 100) com o histórico no máximo (+18 = 118).
    const apps = { id: "apps", items: [{ title: "rede social", boost: 18 }, { title: "redes", boost: 0 }] };
    const ajustes = { id: "ajustes", weight: 0.85, items: [{ title: "rede" }] };
    igual(S.gather([apps, ajustes], "rede", 9).map((x) => x.title), ["rede", "rede social", "redes"]);
    // Sem nome exato na lista, o histórico decide.
    const so = { id: "apps", items: [{ title: "redes", boost: 0 }, { title: "rede social", boost: 18 }] };
    igual(S.gather([so], "red", 9).map((x) => x.title), ["rede social", "redes"]);
    // Dois exatos: o histórico desempata entre eles.
    const dois = [{ id: "a", items: [{ title: "som", boost: 0 }] }, { id: "b", items: [{ title: "som", boost: 5, k: 2 }] }];
    eq(S.gather(dois, "som", 9)[0].k, 2);
});

t("cleanHistory: só entradas { n, last } com números que fazem sentido, as mais recentes", () => {
    igual(S.cleanHistory({ "apps:a": { n: 2, last: 10 }, "apps:b": { n: "9", last: 5 }, "apps:c": { n: Infinity, last: 5 },
        "apps:d": { n: 1, last: -1 }, "apps:e": null, "apps:f": 3, "": { n: 1, last: 1 }, "apps:g": { n: 2.7, last: 20 } }, 200),
        { "apps:g": { n: 2, last: 20 }, "apps:a": { n: 2, last: 10 } });
    for (const ruim of [null, [], "x", 7, undefined])
        igual(S.cleanHistory(ruim, 200), {});
    igual(Object.keys(S.cleanHistory({ a: { n: 1, last: 1 }, b: { n: 1, last: 3 }, c: { n: 1, last: 2 } }, 2)), ["b", "c"]);
    eq(S.cleanHistory({ a: { n: 1e30, last: 1 } }, 5).a.n, 1000000);
});
