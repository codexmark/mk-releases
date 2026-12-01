.pragma library

// As folhas por assunto (issue 24), do lado do Maré. As classes de cada
// folha moram no config/hypr/mare/folhas.lua (a fonte); aqui ficam os nomes,
// o pedaço de Lua que os Ajustes mandam ao Hyprland e a primeira folha que
// um projeto pode usar. Testado no node (tests/js/Folhas.test.mjs); os nomes
// são conferidos contra o folhas.lua (tests/config/folhas.test.lua).

var folhas = [
    { id: 1, name: "desenvolvimento", desc: "editores, IDEs e ferramentas de código" },
    { id: 2, name: "infraestrutura", desc: "máquinas virtuais, bancos, SSH, redes" },
    { id: 3, name: "mídia", desc: "players de música e vídeo, gravação e edição" },
    { id: 4, name: "livre", desc: "nada vem para cá sozinho" },
    { id: 5, name: "personalizado", desc: "os apps que você escolher" }
];

// O assunto da folha `id`, ou "" (uma folha de projeto, da ζ em diante).
function nameOf(id, on) {
    if (on === false)
        return "";
    for (var i = 0; i < folhas.length; i++)
        if (folhas[i].id === id)
            return folhas[i].name;
    return "";
}

// A primeira folha que um projeto pode usar: depois das cinco, com elas
// ligadas; senão, a 1.
function firstFree(on) {
    return on === false ? 1 : folhas.length + 1;
}

// Uma classe de janela que dá para pôr no Lua sem virar outra coisa: letras,
// números e . _ - +, com espaços simples no meio ("GitHub Desktop",
// "VirtualBox Manager"); o resto é recusado.
function validClass(c) {
    return typeof c === "string" && c.length <= 128 && /^[A-Za-z0-9._+-]+( [A-Za-z0-9._+-]+)*$/.test(c);
}

// As classes da folha personalizada, limpas: só as válidas, sem repetir, na
// ordem.
function cleanClasses(list) {
    var out = [];
    if (!Array.isArray(list))
        return out;
    for (var i = 0; i < list.length; i++)
        if (validClass(list[i]) && out.indexOf(list[i]) < 0)
            out.push(list[i]);
    return out;
}

// A chamada que o ajustes.lua e o eval fazem: redeclara as regras do
// folhas.lua com as escolhas. pcall: um Hyprland com a configuração de antes
// (sem o módulo) não quebra o resto do arquivo.
function luaCall(on, follow, classes) {
    var c = cleanClasses(classes).map(function (x) { return "\"" + x + "\""; });
    return "do local ok, folhas = pcall(require, \"mare.folhas\"); if ok then folhas.aplicar({ ligado = "
        + (on === false ? "false" : "true") + ", junto = " + (follow === false ? "false" : "true")
        + ", proprias = { " + c.join(", ") + " } }) end end\n";
}
