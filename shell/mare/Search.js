.pragma library

// O motor da busca (LauncherPanel.qml), sem nada do Maré: testado no node
// (tests/js/Search.test.mjs). A busca junta provedores; cada um entrega
// itens, e aqui eles são pontuados e ordenados. A tela só desenha.
//
// Um provedor é só dado:
//   { id, items: [item], weight (1), limit (sem limite),
//     idle (aparece com a busca vazia), first (vai antes do resto, sem nota) }
// `items` é uma lista pronta, nunca uma função: esta biblioteca não chama de
// volta código do QML. (Chamar funções criadas no QML a partir daqui, a cada
// tecla, derrubava o Quickshell numa sessão com o Qt mais novo que o do
// pacote; veja a nota em foldedOf.)
// Um item:
//   { title, detail, keywords, ...o que a tela usa (icon, glyph, accent, run) }

// Sem acento e sem caixa: "Área" e "area" são a mesma coisa.
function fold(s) {
    return String(s === null || s === undefined ? "" : s).toLowerCase()
        .normalize("NFD").replace(/[̀-ͯ]/g, "");
}

// As palavras do que se digitou, já dobradas.
function words(typed) {
    return fold(typed).split(/\s+/).filter(function (w) { return w.length > 0; });
}

// Uma palavra (dobrada) num texto (dobrado): igual 120, prefixo 100, início
// de palavra 80, trecho 60, letras na ordem 30 (só com `loose`), nada 0.
function score(w, text, loose) {
    if (w === "" || text === "")
        return 0;
    if (text === w)
        return 120;
    var i = text.indexOf(w);
    if (i === 0)
        return 100;
    if (i > 0) {
        // Começo de alguma palavra do texto, não só da primeira ocorrência.
        for (var at = i; at > 0; at = text.indexOf(w, at + 1))
            if (" -_./›·(".indexOf(text[at - 1]) >= 0)
                return 80;
        return 60;
    }
    if (loose === false)
        return 0;
    var j = 0;
    for (var k = 0; k < text.length && j < w.length; k++)
        if (text[k] === w[j])
            j++;
    return j === w.length ? 30 : 0;
}

// A nota de um item: cada palavra digitada precisa aparecer no título, no
// detalhe ou nas palavras-chave (esses dois valem metade); a nota é a média.
// Letras salteadas só contam no título: no detalhe e nas palavras-chave, que
// são longos, quase tudo casaria ("onda" achava "o passeio pelo Mk, de
// novo"). O texto inteiro igual ao título vale 120. Nenhuma palavra: 0.
// O texto dobrado de cada item, guardado no próprio item (`_fold`): dobrar
// (normalize) a cada tecla os mesmos ~300 textos era a maior parte do custo.
// Quando um provedor refaz a lista, os itens novos são outros objetos e
// dobram de novo. (Antes era um WeakMap; com o Quickshell compilado para um
// Qt mais velho que o instalado, a busca derrubava o processo ao digitar, e
// esta biblioteca passou a usar só o básico do JavaScript.)
function foldedOf(item) {
    var f = item._fold;
    if (!f || f.title === undefined) {
        f = { title: fold(item.title), detail: fold(item.detail), keys: fold(item.keywords) };
        item._fold = f;
    }
    return f;
}

function match(ws, item) {
    if (ws.length === 0)
        return 0;
    var f = foldedOf(item);
    var title = f.title, detail = f.detail, keys = f.keys;
    if (title === ws.join(" "))
        return 120;
    var sum = 0;
    for (var i = 0; i < ws.length; i++) {
        var s = Math.max(score(ws[i], title), score(ws[i], detail, false) * 0.5, score(ws[i], keys, false) * 0.5);
        if (s === 0)
            return 0;
        sum += s;
    }
    return sum / ws.length;
}

// Os `max` itens que mais combinam, do melhor para o pior; empate fica na
// ordem da lista. Sem texto, os primeiros da lista.
function ranked(typed, all, max) {
    var ws = words(typed);
    if (ws.length === 0)
        return all.slice(0, max);
    var scored = [];
    for (var i = 0; i < all.length; i++) {
        var s = match(ws, all[i]);
        if (s > 0)
            scored.push({ item: all[i], score: s, at: i });
    }
    scored.sort(function (a, b) { return b.score - a.score || a.at - b.at; });
    return scored.slice(0, max).map(function (r) { return r.item; });
}

// Os itens de um provedor; um sem lista (faltando, nulo, torto) fica de
// fora, sem levar a busca junto.
function itemsOf(p) {
    return p && Array.isArray(p.items) ? p.items : [];
}

// A busca inteira: os provedores `first` (a conta) vão antes; o resto é
// pontuado junto (nota × peso, até `limit` por provedor) e ordenado. Sem
// texto, só os provedores `idle`, na ordem. Empate: a ordem dos provedores.
function gather(providers, typed, max) {
    var ws = words(typed);
    var head = [], pool = [], n = 0;
    for (var p = 0; p < providers.length; p++) {
        var prov = providers[p];
        if (ws.length === 0) {
            if (prov.idle)
                pool = pool.concat(itemsOf(prov));
            continue;
        }
        var items = itemsOf(prov);
        if (prov.first) {
            head = head.concat(items);
            continue;
        }
        var weight = prov.weight === undefined ? 1 : prov.weight;
        var mine = [];
        for (var i = 0; i < items.length; i++) {
            var s = match(ws, items[i]);
            if (s > 0)
                mine.push({ item: items[i], score: s * weight, at: n++ });
        }
        mine.sort(function (a, b) { return b.score - a.score || a.at - b.at; });
        pool = pool.concat(prov.limit === undefined ? mine : mine.slice(0, prov.limit));
    }
    if (ws.length === 0)
        return pool.slice(0, max);
    pool.sort(function (a, b) { return b.score - a.score || a.at - b.at; });
    return head.concat(pool.map(function (r) { return r.item; })).slice(0, max);
}
