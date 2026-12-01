#!/usr/bin/env bash
# As extensões locais (issue 25): achadas e validadas pelo Extensions.qml /
# Extensions.js; nada roda sem ser ligado; um painel entra sem tocar no
# switch central; a sessão segura não roda nenhuma.
. "$(dirname "$0")/../lib.sh"

sh=$REPO/shell/mare
ext=$(<"$sh/Extensions.qml")
mare=$(<"$sh/Mare.qml")
tide=$(<"$sh/Tide.qml")

t "a pasta fica ao lado dos ajustes (fora do que o mk-update troca), e a sessão segura existe"
has "$ext" 'readonly property string dir: Settings.dir + "/extensoes"'
has "$ext" 'readonly property bool safe: Quickshell.env("MK_SEM_EXTENSOES") === "1"'

t "só roda o que foi ligado (Ext.active), e um painel que falhou sai nesta sessão"
has "$ext" 'readonly property var active: Ext.active(found, enabled, safe).filter(e => !failed[e.id])'
has "$(<"$sh/SettingsSchema.js")" '"extensions.enabled": [],'

t "o painel de extensão entra por um Loader próprio: o switch central não sabe de extensão"
has "$tide" 'active: Extensions.isPanel(tide.mode)'
has "$tide" 'Extensions.fail(tide.mode, "o painel não carregou (o motivo está no log do Maré)");'
hasnt "$(sed -n '/sourceComponent: {/,/^                }/p' <<<"$tide")" 'ext'

t "o Maré aceita os modos ext:<id> das extensões ligadas, em toggle, open e openAt"
has "$mare" 'return panels.indexOf(panel) >= 0 || Extensions.isPanel(panel);'
eq 3 "$(grep -c 'if (!known(panel))' <<<"$mare")"
has "$mare" 'function extension(id: string, action: string): string {'

t "a busca abre os itens pelo xdg-open, com argumentos e sem shell"
has "$(<"$sh/LauncherPanel.qml")" 'run: () => Quickshell.execDetached(["xdg-open", i.target])'

t "os exemplos do repositório têm manifesto e o painel tem o arquivo dele"
for f in mk.exemplo-links/manifesto.json mk.exemplo-relogio/manifesto.json mk.exemplo-relogio/Painel.qml; do
  exists "$REPO/examples/extensoes/$f"
done

t "o texto do manifesto e dos itens é desenhado puro (sem marcação), e o nome tem limite"
eq 2 "$(sed -n '/model: Extensions.found/,/onClicked: Extensions.setEnabled/p' "$REPO/shell/mare/SettingsWindow.qml" | grep -c 'textFormat: Text.PlainText')"
eq 2 "$(grep -c 'textFormat: Text.PlainText' "$REPO/shell/mare/LauncherPanel.qml")"
has "$(<"$REPO/shell/mare/Extensions.qml")" 'm.nome.slice(0, 60)'
