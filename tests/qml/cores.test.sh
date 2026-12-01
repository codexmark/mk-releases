#!/usr/bin/env bash
# As cores a partir do papel de parede (issue 21): só as superfícies mudam, e
# pouco (Chroma.js, testado no node); a marca fica. O Maré grava o contrato
# $XDG_STATE_HOME/mk/paleta.json e o MkTunes lê o mesmo arquivo.
. "$(dirname "$0")/../lib.sh"

theme=$(<"$REPO/shell/mare/Theme.qml")
app=$(<"$REPO/apps/mktunes/qml/Theme.qml")
chroma=$(<"$REPO/shell/mare/Chroma.js")

t "as superfícies do Maré vêm do Chroma, com o modo dos Ajustes e a cor do papel de parede"
has "$theme" 'readonly property var palette: Chroma.palette(adapt, Wallpaper.shownPrimary)'

t "a cor troca junto com a imagem: só quando a nova já está no fundo e o matugen respondeu por ela"
wp=$(<"$REPO/shell/mare/Wallpaper.qml")
has "$wp" 'else if ((landed === current || everyScreenOwn) && primaryFor === current)'
has "$(<"$REPO/shell/mare/Backdrop.qml")" 'Wallpaper.landed = Wallpaper.current;'
for k in ground surfaceLow surface raised; do has "$theme" "readonly property color $k: palette.$k"; done

t "a marca não muda: cobre, texto e linhas continuam constantes"
has "$theme" 'readonly property color copper: "#ce5e32"'
has "$theme" 'readonly property color text: "#cdc4ba"'
has "$theme" 'readonly property color hairline: Qt.rgba(205 / 255, 196 / 255, 186 / 255, 0.13)'

t "o ajuste: sutil de fábrica, original volta às cores de sempre"
has "$(<"$REPO/shell/mare/SettingsSchema.js")" 'key: "theme.adapt", label: "Cor do papel de parede",'
has "$(sed -n '/key: "theme.adapt"/,/kw:/p' "$REPO/shell/mare/SettingsSchema.js")" 'def: "sutil", options: [ { v: "sutil", label: "sutil" }, { v: "original", label: "original" } ],'

t "o contrato: o Maré grava e o MkTunes lê o mesmo arquivo, na versão 1"
has "$theme" '"/mk"'
has "$theme" 'path: paletteDir + "/paleta.json"'
has "$app" '/mk/paleta.json"'
has "$app" 'd.versao !== 1'
has "$app" 'watchChanges: true'
has "$chroma" 'var VERSION = 1;'

t "o terminal do Mk segue o tom: o Maré grava o ghostty-paleta e o config do Ghostty o inclui"
has "$theme" 'readonly property string ghosttyText: Chroma.ghostty(adapt, Wallpaper.shownPrimary)'
has "$theme" 'path: Settings.dir + "/ghostty-paleta"'
has "$theme" 'command: ["pkill", "-USR2", "-x", "ghostty"]'
has "$(<"$REPO/config/ghostty/config")" 'config-file = ?../ghostty-paleta'

t "sem contrato, o MkTunes usa as mesmas superfícies de fábrica do Maré"
for k in ground surface raised; do
  want=$(grep -oE "$k: \"#[0-9a-f]{6}\"" <<<"$(grep '^var base' <<<"$chroma")" | cut -d'"' -f2)
  has "$app" "readonly property color $k: shared ? shared.$k : \"$want\"" "$k"
done
