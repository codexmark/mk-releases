.pragma library

// Extensões do Maré (issue 25), a parte sem estado: o manifesto, a validação,
// os itens de busca e os alvos que podem ser abertos. Testado no node
// (tests/js/Extensions.test.mjs). O Extensions.qml acha as pastas e guarda o
// que está ligado.
//
// Onde: ~/.config/mk/extensoes/<id>/manifesto.json (fora das pastas que o
// mk-update substitui). Nada carrega sozinho: cada extensão achada aparece
// nos Ajustes (Sobre o Mk › Extensões) e só roda depois de ligada. Com
// MK_SEM_EXTENSOES=1 o Maré sobe sem nenhuma (sessão segura).
//
// O manifesto, versão 1 da API:
//   {
//     "api": 1,
//     "id": "autor.nome",            namespace: letras minúsculas, números e
//                                    hífen, com pelo menos um ponto; igual ao
//                                    nome da pasta
//     "nome": "Nome legível",
//     "versao": "1.0.0",
//     "descricao": "opcional",
//     "tipo": "busca" | "painel",
//     "busca": { "itens": [ { "titulo", "detalhe"?, "palavras"?, "abrir" } ] },
//     "painel": { "arquivo": "Painel.qml" }
//   }
// "busca" é só dado: cada item abre um endereço (http/https) ou um caminho
// da pasta pessoal pelo xdg-open, sem shell. "painel" é um arquivo QML que
// roda DENTRO do Maré, com os mesmos privilégios dele (o seu usuário): não
// há isolamento. Só ligue painéis que você mesmo escreveu ou leu.
//
// Compatibilidade: a API muda de versão quando um campo muda de sentido; um
// manifesto de outra versão aparece como "incompatível" e não carrega. Campos
// novos opcionais não mudam a versão. Depreciação: um campo que sai fica
// aceito (e ignorado) por uma versão do Mk antes de virar erro.

var API = 1;
var MAX_ITEMS = 200;

function idOk(id) {
    return typeof id === "string" && id.length <= 64 && /^[a-z0-9-]+(\.[a-z0-9-]+)+$/.test(id);
}

function text(v, max) {
    return typeof v === "string" && v.trim().length > 0 && v.length <= (max || 200);
}

// Um alvo que o item pode abrir, já resolvido, ou "" se não pode: http(s)
// sem espaços, ou um caminho absoluto (ou com ~/) dentro da pasta pessoal,
// sem "..". Nada de outros esquemas (file:, javascript:, comandos), nada de
// caracteres de controle, e nada de usuário no endereço
// (https://banco.com@outro.site abre o outro.site). Sem saber a pasta
// pessoal, nenhum caminho vale.
function target(t, home) {
    if (typeof t !== "string" || t.length === 0 || t.length > 2000 || /[\s\x00-\x1f\x7f]/.test(t))
        return "";
    if (/^https?:\/\//i.test(t))
        return /^https?:\/\/[^\/?#@\\]+([\/?#]|$)/.test(t) ? t : "";
    if (typeof home !== "string" || home.charAt(0) !== "/" || home.replace(/\/+$/, "") === "")
        return "";
    home = home.replace(/\/+$/, "");
    var p = t.indexOf("~/") === 0 ? home + t.slice(1) : t;
    if (p.charAt(0) !== "/" || p.split("/").indexOf("..") >= 0)
        return "";
    return p === home || p.indexOf(home + "/") === 0 ? p : "";
}

// Confere um manifesto (já lido como objeto) achado na pasta `dir`. Devolve
// { ok, erros: [...], ext } ; ext só quando ok.
function validate(m, dir, home) {
    var erros = [];
    if (m === null || typeof m !== "object" || Array.isArray(m))
        return { ok: false, erros: ["o manifesto não é um objeto JSON"], ext: null };
    if (m.api !== API)
        erros.push(typeof m.api === "number" ? "incompatível: feita para a API " + m.api + ", o Maré tem a " + API
            : "falta \"api\" (a versão da API)");
    var pasta = String(dir || "").replace(/\/+$/, "").split("/").pop();
    if (!idOk(m.id))
        erros.push("\"id\" precisa ser autor.nome (minúsculas, números, hífen)");
    else if (m.id !== pasta)
        erros.push("o \"id\" (" + m.id + ") não é o nome da pasta (" + pasta + ")");
    if (!text(m.nome, 60))
        erros.push("falta \"nome\"");
    if (!text(m.versao, 20))
        erros.push("falta \"versao\"");
    var ext = { id: m.id, nome: m.nome, versao: m.versao, descricao: text(m.descricao, 300) ? m.descricao : "",
        tipo: m.tipo, dir: dir, itens: [], arquivo: "" };
    if (m.tipo === "busca") {
        var itens = m.busca && Array.isArray(m.busca.itens) ? m.busca.itens : null;
        if (!itens || itens.length === 0)
            erros.push("uma extensão de busca precisa de \"busca.itens\"");
        else if (itens.length > MAX_ITEMS)
            erros.push("itens demais: no máximo " + MAX_ITEMS);
        else
            for (var i = 0; i < itens.length; i++) {
                var it = itens[i] || {};
                var alvo = target(it.abrir, home);
                if (!text(it.titulo, 80))
                    erros.push("item " + (i + 1) + ": falta \"titulo\"");
                else if (alvo === "")
                    erros.push("item " + (i + 1) + ": \"abrir\" precisa ser http(s) ou um caminho da pasta pessoal");
                else
                    ext.itens.push({ titulo: it.titulo, detalhe: text(it.detalhe, 120) ? it.detalhe : "",
                        palavras: text(it.palavras, 300) ? it.palavras : "", abrir: alvo });
            }
    } else if (m.tipo === "painel") {
        var arq = m.painel && m.painel.arquivo;
        if (typeof arq !== "string" || !/^[A-Za-z0-9_-]+\.qml$/.test(arq))
            erros.push("um painel precisa de \"painel.arquivo\" (um .qml na própria pasta)");
        else
            ext.arquivo = dir.replace(/\/+$/, "") + "/" + arq;
    } else {
        erros.push("\"tipo\" precisa ser \"busca\" ou \"painel\"");
    }
    return erros.length === 0 ? { ok: true, erros: [], ext: ext } : { ok: false, erros: erros, ext: null };
}

// O modo do Maré de um painel de extensão (namespace próprio: não colide com
// os painéis do Mk nem com o IPC).
function panelMode(id) {
    return "ext:" + id;
}

function panelId(mode) {
    return typeof mode === "string" && mode.indexOf("ext:") === 0 && idOk(mode.slice(4)) ? mode.slice(4) : "";
}

// As extensões que rodam: válidas, ligadas e fora da sessão segura.
function active(found, enabled, safe) {
    if (safe || !Array.isArray(found) || !Array.isArray(enabled))
        return [];
    return found.filter(function (f) { return f.ok && enabled.indexOf(f.ext.id) >= 0; })
        .map(function (f) { return f.ext; });
}

// Os itens de busca das extensões ligadas, no formato do Search.js (o run é
// posto por quem chama, com o alvo). O detalhe sempre diz "extensão <nome>":
// um item chamado "Ajustes" não se passa por coisa do Mk.
function searchItems(exts) {
    var out = [];
    for (var i = 0; i < exts.length; i++)
        if (exts[i].tipo === "busca")
            for (var j = 0; j < exts[i].itens.length; j++) {
                var it = exts[i].itens[j];
                out.push({ title: it.titulo, detail: (it.detalhe ? it.detalhe + " · " : "") + "extensão " + exts[i].nome,
                    keywords: it.palavras, target: it.abrir, ext: exts[i].id });
            }
    return out;
}
