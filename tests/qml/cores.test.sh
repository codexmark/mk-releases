#!/usr/bin/env bash
# As cores a partir do papel de parede (issue 21): só as superfícies mudam, e
# pouco (Chroma.js, testado no node); a marca fica. O Maré grava o contrato
# $XDG_STATE_HOME/mk/paleta.json e o MkTunes lê o mesmo arquivo.
. "$(dirname "$0")/../lib.sh"

theme=$(<"$REPO/shell/mare/Theme.qml")
app=$(<"$REPO/apps/mktunes/qml/Theme.qml")
chroma=$(<"$REPO/shell/mare/Chroma.js")

t "as superfícies da Folha vêm do Chroma, com o modo dos Ajustes e a cor do papel de parede"
has "$theme" 'readonly property var palette: Chroma.palette(adapt, Wallpaper.shownPrimary)'

t "a cor troca junto com a imagem: só quando a nova já está no fundo e o matugen respondeu por ela"
wp=$(<"$REPO/shell/mare/Wallpaper.qml")
has "$wp" 'else if ((landed === current || everyScreenOwn) && primaryFor === current)'
has "$(<"$REPO/shell/mare/Backdrop.qml")" 'Wallpaper.landed = Wallpaper.current;'
for k in ground surfaceLow surface raised; do has "$theme" "readonly property color $k: folha ? palette.$k :"; done

t "o papel de parede não muda as cores de texto, destaque e linha da paleta escolhida"
has "$theme" 'readonly property color copper: swatches.colors[4]'
has "$theme" 'readonly property color text: swatches.colors[5]'
has "$theme" 'readonly property color hairline: alpha(text, 0.13)'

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
has "$theme" 'command: ["pkill", "-USR2", "-f", "--", "ghostty .*--config-file='
has "$theme" 'Settings.regexQuote(Settings.dir + "/ghostty/config")]'
hasnt "$theme" '"-x", "ghostty"'
has "$(<"$REPO/config/ghostty/config")" 'config-file = ?../ghostty-paleta'

t "sem contrato, o MkTunes usa as mesmas superfícies de fábrica do Maré"
for k in ground surface raised; do
  want=$(grep -oE "$k: \"#[0-9a-f]{6}\"" <<<"$(grep '^var base' <<<"$chroma")" | cut -d'"' -f2)
  has "$app" "readonly property color $k: shared ? shared.$k : \"$want\"" "$k"
done

t "a cor é sempre da imagem pedida: trocar de imagem com o mare-palette rodando roda de novo no fim"
wp=$(<"$REPO/shell/mare/Wallpaper.qml")
has "$wp" 'if (root.pending !== root.paletteFor) {'
has "$wp" 'root.primaryFor = root.paletteFor;'

t "imagem que não carrega é largada (volta a anterior), e o nome do arquivo vai codificado na URL"
has "$wp" 'function reject(path, name) {'
has "$wp" 'return path ? "file://" + String(path).split("/").map(encodeURIComponent).join("/") : "";'
bd=$(<"$REPO/shell/mare/Backdrop.qml")
has "$bd" 'Wallpaper.reject(backdrop.image, backdrop.screen ? backdrop.screen.name : "");'
hasnt "$bd" '"file://" +'

t "a capa do player só vem da rede se a pessoa ligar (Ajustes › Som)"
has "$(<"$REPO/shell/mare/MediaPanel.qml")" 'source: art.startsWith("file://") || art.startsWith("/") || Settings.get("media.remoteArt") ? art : ""'
has "$(sed -n '/key: "media.remoteArt"/,/kw:/p' "$REPO/shell/mare/SettingsSchema.js")" 'ctl: "switch", def: false,'
