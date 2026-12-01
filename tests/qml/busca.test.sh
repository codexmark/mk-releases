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
eq "conta recentes projeto mare projetos apps ajustes folhas papeis extensoes " "$ids"
has "$lp" '{ id: "conta", first: true, items: query.trim() === "" ? [] : calcItems(query) },'
has "$lp" '{ id: "ajustes", weight: 0.85, limit: 3, items: settingsItemsB },'

t "os provedores são só listas: nenhuma função que o Search.js chame de volta"
provs=$(sed -n '/readonly property var providers: \[/,/^    \]/p' <<<"$lp")
hasnt "$provs" '=>'
hasnt "$provs" 'function'
eq 5 "$(grep -c 'idle: true' <<<"$lp")"

t "os ajustes vêm da mesma lista da busca dos Ajustes, e escolher um abre a página com a linha piscando"
has "$lp" 'Schema.entries(Settings.get("keybinds"), Settings.values, Settings.caps)'
has "$lp" 'Mare.settingsFlash = e.key;'
has "$mare" 'property string settingsFlash: ""'
has "$win" 'function onSettingsFlashChanged() {'
has "$win" 'win.go(Mare.settingsPage, Mare.settingsFlash);'
has "$win" 'if (Mare.settingsFlash === "" || !win.active)'

t "o histórico é opcional, fica fora do ajustes.json, e desligar apaga"
hist=$(<"$REPO/shell/mare/History.qml")
has "$hist" 'readonly property bool on: Settings.get("launcher.history") === true'
has "$hist" 'path: Quickshell.statePath("busca.json")'
has "$hist" 'if (!on && size > 0)'
has "$(sed -n '/key: "launcher.history"/,/kw:/p' "$REPO/shell/mare/SettingsSchema.js")" 'ctl: "switch", def: false,'
has "$lp" 'History.record(Search.historyKey(item.prov, item));'
has "$lp" '{ id: "recentes", idle: true, items: query.trim() === "" ? recentItems : [] },'

t "ações secundárias: Shift + Enter (ou Shift + clique) faz a alternativa do item, e a linha mostra qual"
has "$lp" 'const action = secondary && item.alt ? item.alt.run : item.run;'
has "$lp" 'panel.launch(panel.sel, (event.modifiers & Qt.ShiftModifier) !== 0);'
has "$lp" 'onClicked: mouse => panel.launch(row.index, (mouse.modifiers & Qt.ShiftModifier) !== 0)'
has "$lp" 'text: hint ? "⇧↵ " + row.modelData.alt.label : row.modelData.detail'
has "$lp" 'readonly property bool hint: !!(row.current && row.modelData.alt)'
has "$lp" 'label: "levar a janela atual para lá", run: () => Hypr.moveWindowTo(f.id)'
has "$lp" 'alt: { label: "abrir o lazygit no projeto", run: () => Projects.openIn(d.dir, "lazygit") }'
has "$(<"$REPO/shell/mare/Hypr.qml")" 'function moveWindowTo(id) {'

t "o histórico lido do disco passa pela conferência"
has "$(<"$REPO/shell/mare/History.qml")" 'root.entries = Search.cleanHistory(JSON.parse(text()), root.maxEntries);'
