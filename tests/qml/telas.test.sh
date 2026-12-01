#!/usr/bin/env bash
# Mais de uma tela (issue 17): o painel aberto fica numa tela só (Mare.at). O
# clique na ilha age na tela dela; o atalho, na tela em foco; o foco ir para
# outra tela não leva o painel; a tela do painel sumindo, ele fecha. A
# política em si está no trecho puro do Mare.qml (tests/js/Mare.test.mjs);
# aqui, as ligações.
. "$(dirname "$0")/../lib.sh"

mare=$(<"$REPO/shell/mare/Mare.qml")
mon=$(<"$REPO/shell/mare/Monitor.qml")
bar=$(<"$REPO/shell/mare/Bar.qml")
tide=$(<"$REPO/shell/mare/Tide.qml")
item=$(<"$REPO/shell/mare/IslandItem.qml")

t "cada tela sabe se o painel é dela, e o painel, a busca e os Ajustes seguem isso (não o foco)"
has "$mon" 'readonly property bool here: Quickshell.screens.length === 1 || Mare.at === modelData.name'
has "$mon" $'id: tide\n        screen: scope.modelData\n        active: scope.here'
has "$mon" $'id: settings\n        screen: scope.modelData\n        active: scope.here'
has "$mon" 'here: scope.here'

t "a busca fica carregada na tela do painel e na em foco (abrir rápido sem recarregar a cada troca)"
has "$mon" 'warm: scope.here || scope.focused'
has "$tide" 'active: tide.active || tide.warm'

t "a ilha das outras telas segue em repouso (translúcida, com a onda)"
has "$bar" 'readonly property bool panelOpen: Mare.mode !== "rest" && here'

t "o clique na ilha diz a tela de onde veio"
eq 2 "$(grep -c 'Mare.openAt(.*bar.screen.name)' <<<"$bar")"
eq 2 "$(grep -c 'Mare.open("settings", bar.screen.name)' <<<"$bar")"
hasnt "$bar" 'Mare.open("settings");'
has "$item" 'item.QsWindow.window.screen.name'

t "o atalho (IPC toggle e settings) age na tela em foco"
has "$mare" 'const action = shortcutAction(mode, panel, focusedScreen, at);'
has "$mare" 'root.open("settings", root.focusedScreen);'
has "$mare" 'readonly property string focusedScreen: Hyprland.focusedMonitor ? Hyprland.focusedMonitor.name : ""'

t "toda troca de modo passa pela política, e a dica de tela não fica para a próxima"
has "$mare" 'screen = screenAfter(mode, lastMode, screenHint, screen, focusedScreen);'
eq 4 "$(grep -c 'screenHint = "";' <<<"$mare")"

t "a tela do painel desligada: ele fecha"
has "$mare" 'function onScreensChanged() {'
has "$mare" 'root.screenAmong(root.screen, Quickshell.screens.map(s => s.name)) !== root.screen'

t "as boas-vindas ficam na tela em que apareceram (e voltam ao foco se ela sumir)"
has "$mon" 'active: Quickshell.screens.length === 1 || Welcome.screen === modelData.name'
has "$(<"$REPO/shell/mare/Welcome.qml")" 'screen = Mare.focusedScreen;'

t "o dev-shot reproduz os cenários (foco em outra tela, hotplug)"
dev=$(<"$REPO/bin/dev-shot")
has "$dev" 'if [[ $cmd == ctl\ * ]]; then'
has "$dev" '"ctl output remove HEADLESS-1"'
