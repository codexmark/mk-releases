#!/usr/bin/env bash
# O sistema de design do Maré (issue 15; catálogo em docs/design-mare.md):
# cores, tamanhos de fonte e raios só pelos tokens do Theme; os componentes
# compartilhados têm os estados (foco do teclado, pressionado, desabilitado),
# e ninguém mantém uma cópia própria deles.
. "$(dirname "$0")/../lib.sh"

sh=$REPO/shell/mare

t "nenhuma cor em hexadecimal fora do Theme.qml"
eq "" "$(grep -nE '"#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?"' "$sh"/*.qml | grep -v '/Theme.qml:' || true)"

t "o osso e o cobre com transparência vêm do Theme (boneA, copperA), não de Qt.rgba solto"
eq "" "$(grep -nE 'Qt\.rgba\((205|206|11) / 255' "$sh"/*.qml | grep -v '/Theme.qml:' || true)"

t "tamanho de fonte e raio só pela escala do Theme (nada de número solto)"
eq "" "$(grep -nE 'font\.pixelSize: [0-9]+$' "$sh"/*.qml | grep -v '/Theme.qml:' || true)"
eq "" "$(grep -nE '^\s*radius: [0-9]+$' "$sh"/*.qml | grep -v '/Theme.qml:' || true)"
# Também no meio da linha (um ternário, um Rectangle numa linha só). Ficam de
# fora o bloqueio e o descanso, que multiplicam os tamanhos pela tela.
eq "" "$(grep -nE 'font\.pixelSize: .*[^A-Za-z0-9_.][0-9]+([^0-9.]|$)' "$sh"/*.qml | grep -vE '/(Theme|LockSurface|ScreenSaver)\.qml:' || true)"
eq "" "$(grep -nE '[;{] *radius: [0-9]' "$sh"/*.qml | grep -v '/Theme.qml:' || true)"

t "a marca não mudou: cobre, osso e as superfícies de fábrica"
theme=$(<"$sh/Theme.qml")
has "$theme" 'readonly property bool folha: swatches.v === "folha"'
has "$(grep 'v: "folha"' "$sh/ThemePalettes.js")" '"#ce5e32", "#cdc4ba"'
for k in alert error night textGhost; do has "$theme" "readonly property color $k:"; done

t "os componentes compartilhados têm os estados: foco do teclado, desabilitado"
for c in PillButton MkToggle MkSlider; do
  src=$(<"$sh/$c.qml")
  has "$src" 'activeFocusOnTab: enabled' "$c"
  has "$src" 'opacity: enabled ? 1 : 0.4' "$c"
done
has "$(<"$sh/PillButton.qml")" 'color: tap.pressed ? Theme.surfaceLow : hover.hovered ? Theme.raised : "transparent"'
has "$(<"$sh/PillButton.qml")" 'Keys.onSpacePressed: btn.clicked()'
has "$(<"$sh/MkSlider.qml")" 'Keys.onRightPressed: nudge(1)'
has "$(<"$sh/MkSlider.qml")" 'readonly property real ratio: to > from ? Math.max(0, Math.min(1, (value - from) / (to - from))) : 0'

t "ninguém mantém uma cópia própria de um componente compartilhado"
eq "" "$(grep -nE 'component (Toggle|Slider|PillButton|Button)\b' "$sh"/*.qml || true)"

t "espaçamento da escala só pelo token (spaceHair a space2xl); fora da escala, o número fica e é exceção"
eq "" "$(grep -nE '^\s*(spacing|rowSpacing|columnSpacing): (2|4|6|8|10|12|14|16)$' "$sh"/*.qml || true)"
for k in spaceHair spaceXs spaceSm spaceMd space spaceLg spaceXl space2xl; do has "$theme" "readonly property int $k:"; done

t "o campo sublinhado é o MkField (foco, erro, senha, Enter), e os campos dos Ajustes, da rede e da galeria usam ele"
mf=$(<"$sh/MkField.qml")
has "$mf" 'FocusScope {'
has "$mf" 'color: field.error ? Theme.error : input.activeFocus ? Theme.line : Theme.hairline'
has "$mf" 'echoMode: field.password && !field.reveal ? TextInput.Password : TextInput.Normal'
has "$mf" 'Keys.onReturnPressed: field.accepted()'
for f in SettingsVpnPage SettingsDnsPage NetworkPanel WallpaperPanel; do
  has "$(<"$sh/$f.qml")" 'MkField {' "$f"
  eq 0 "$(grep -c 'TextInput {' "$sh/$f.qml")" "$f sem TextInput próprio"
done

t "o estado vazio é o MkEmpty (frase em sans apagada, dica opcional em mono), nos painéis de lista"
me=$(<"$sh/MkEmpty.qml")
has "$me" 'property string hint: ""'
for f in PickerPanel NotificationsPanel WallpaperPanel; do has "$(<"$sh/$f.qml")" 'MkEmpty {' "$f"; done
