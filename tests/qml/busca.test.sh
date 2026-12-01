#!/usr/bin/env bash
# A busca da ilha (LauncherPanel.qml) como lista de provedores (issue 23). A
# nota e a ordem estão no Search.js (tests/js/Search.test.mjs); aqui, as
# ligações: quais fontes, em que ordem, e o ajuste que pisca nos Ajustes.
. "$(dirname "$0")/../lib.sh"

lp=$(<"$REPO/shell/mare/LauncherPanel.qml")
win=$(<"$REPO/shell/mare/SettingsWindow.qml")
mare=$(<"$REPO/shell/mare/Mare.qml")

t "a lista vem do motor, não de uma conta própria do painel"
has "$lp" 'import "Search.js" as Search'
has "$lp" 'readonly property var results: Search.gather(providers, query, rows)'
hasnt "$lp" 'function ranked('
hasnt "$lp" 'function score('

t "as fontes, na ordem: conta primeiro; projeto, Maré, projetos e apps com a busca vazia; ajustes só com texto"
ids=$(sed -n '/readonly property var providers: \[/,/^    \]/p' <<<"$lp" | grep -oE 'id: "[a-z]+"' | cut -d'"' -f2 | tr '\n' ' ')
eq "conta projeto mare projetos apps ajustes folhas papeis extensoes " "$ids"
has "$lp" '{ id: "conta", first: true, items: query.trim() === "" ? [] : calcItems(query) },'
has "$lp" '{ id: "ajustes", weight: 0.85, limit: 3, items: settingsItems },'

t "os provedores são só listas: nenhuma função que o Search.js chame de volta"
provs=$(sed -n '/readonly property var providers: \[/,/^    \]/p' <<<"$lp")
hasnt "$provs" '=>'
hasnt "$provs" 'function'
eq 4 "$(grep -c 'idle: true' <<<"$lp")"

t "os ajustes vêm da mesma lista da busca dos Ajustes, e escolher um abre a página com a linha piscando"
has "$lp" 'Schema.entries(Settings.get("keybinds"), Settings.values, Settings.caps)'
has "$lp" 'Mare.settingsFlash = e.key;'
has "$mare" 'property string settingsFlash: ""'
has "$win" 'function onSettingsFlashChanged() {'
has "$win" 'win.go(Mare.settingsPage, Mare.settingsFlash);'
has "$win" 'if (Mare.settingsFlash === "" || !win.active)'
