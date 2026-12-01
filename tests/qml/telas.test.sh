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
has "$mon" 'active: scope.here && (Mare.sheetMode || (item !== null && item.visible))'
has "$mon" $'SettingsWindow {\n            screen: scope.modelData\n            active: scope.here'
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
eq 6 "$(grep -c 'screenHint = "";' <<<"$mare")"

t "um passageiro (OSD, aviso) nasce na tela em foco, mesmo com outro ainda na tela"
fl=$(sed -n '/^    function flash(/,/^    }/p' <<<"$mare")
has "$fl" 'screenHint = focusedScreen;'
has "$fl" 'if (mode === transient) {'
has "$fl" 'screen = focusedScreen;'

t "o Alt+Tab e o toggleAt abrem na tela em foco, não onde um painel ficou"
has "$(sed -n '/function switchStep/,/^    }/p' <<<"$mare")" 'screenHint = focusedScreen;'
has "$mare" 'root.openAt(panel, x, root.focusedScreen);'

t "o fundo de cada tela mostra a folha dela (letra, vazio, projeto), não a em foco"
bdq=$(<"$REPO/shell/mare/Backdrop.qml")
has "$bdq" 'readonly property var monitor: Hyprland.monitors.values.find(m => backdrop.screen && m.name === backdrop.screen.name) || null'
has "$bdq" 'readonly property int wsId: ws ? ws.id : 0'
has "$bdq" 'readonly property var project: Projects.bindings[String(wsId)] || null'
hasnt "$bdq" 'Projects.name'
hasnt "$bdq" 'Projects.windowCount'

t "a tela do painel desligada: ele fecha"
has "$mare" 'function onScreensChanged() {'
has "$mare" 'root.screenAmong(root.screen, Quickshell.screens.map(s => s.name)) !== root.screen'

t "as boas-vindas ficam na tela em que apareceram (e voltam ao foco se ela sumir)"
has "$mon" 'readonly property bool welcomeHere: Quickshell.screens.length === 1 || Welcome.screen === modelData.name'
has "$mon" 'active: scope.welcomeHere && (Welcome.shown || (item !== null && item.visible))'

t "os Ajustes e as boas-vindas só existem enquanto aparecem (memória), e atendem o que foi pedido antes de nascer"
has "$mon" 'LazyLoader {'
has "$(<"$REPO/shell/mare/SettingsWindow.qml")" 'if (Mare.settingsFlash !== "" && active) {'
has "$(<"$REPO/shell/mare/SettingsWindow.qml")" $'Component.onCompleted: {\n        if (open)\n            opened();'
has "$(<"$REPO/shell/mare/Welcome.qml")" 'screen = Mare.focusedScreen;'

t "o dev-shot reproduz os cenários (foco em outra tela, hotplug)"
dev=$(<"$REPO/bin/dev-shot")
has "$dev" 'if [[ $cmd == ctl\ * ]]; then'
has "$dev" '"ctl output remove HEADLESS-1"'

t "o descanso de tela e a janela de senha (polkit) só existem enquanto aparecem; o agente existe sempre"
has "$mon" 'active: Mare.saver && !Lock.locked'
pk=$(<"$REPO/shell/mare/PolkitDialog.qml")
has "$pk" 'active: agent.isActive && !Lock.locked'
like "$pk" 'PolkitAgent \{[[:space:]]+id: agent'
hasnt "$(sed -n '/LazyLoader {/,$p' <<<"$pk")" 'PolkitAgent {'
has "$(<"$REPO/shell/mare/ScreenSaver.qml")" $'Component.onCompleted: {\n        if (visible)\n            begin();'
