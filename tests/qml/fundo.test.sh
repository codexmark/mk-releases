#!/usr/bin/env bash
# A troca de papel de parede (issue 22): maré (shaders/tide.frag) ou suave
# (esmaece); com movimento reduzido, esmaece; sem movimento, na hora. A imagem
# carrega em segundo plano, no tamanho da tela.
. "$(dirname "$0")/../lib.sh"

bd=$(<"$REPO/shell/mare/Backdrop.qml")
frag=$(<"$REPO/shell/mare/shaders/tide.frag")

t "a maré só com o ajuste e sem movimento reduzido; senão, esmaece"
has "$bd" 'readonly property bool tide: Settings.get("backdrop.transition") === "mare" && !Motion.reduced'
has "$bd" 'opacity: backdrop.tide ? 0 : backdrop.reveal'
has "$bd" 'visible: backdrop.tide && backdrop.reveal > 0'

t "a duração segue a velocidade dos Ajustes (sem movimento: na hora)"
has "$bd" 'duration: Math.round((backdrop.tide ? 1100 : 700) * Motion.speed)'

t "a imagem nova carrega em segundo plano, no tamanho da tela (memória limitada)"
eq 2 "$(grep -c 'asynchronous: true' <<<"$bd")"
eq 2 "$(grep -c 'sourceSize: Qt.size(backdrop.width, backdrop.height)' <<<"$bd")"

t "cada uniforme do shader tem a propriedade de mesmo nome no ShaderEffect"
onda=$(sed -n '/^    ShaderEffect {$/,/^    }$/p' <<<"$bd")
for u in $(sed -n '/uniform buf {/,/^};/p' <<<"$frag" | grep -oE '(float|vec[234]) [a-zA-Z0-9_]+' | awk '{print $2}' | grep -v '^qt_'); do
  like "$onda" "property (real|vector[234]d) $u:" "uniforme $u"
done
has "$onda" 'property variant source: incoming'
has "$onda" 'fragmentShader: Qt.resolvedUrl("shaders/tide.frag.qsb")'

t "o shader recorta como PreserveAspectCrop e a espuma é cobre e some no fim"
has "$frag" 'float scale = max(size.x / max(image.x, 1.0), size.y / max(image.y, 1.0));'
has "$frag" '* foam.a * (1.0 - progress)'
has "$bd" 'property vector4d foam: Qt.vector4d(Theme.copper.r, Theme.copper.g, Theme.copper.b, 0.55)'

t "o ajuste: maré de fábrica, suave como alternativa"
has "$(sed -n '/key: "backdrop.transition"/,/kw:/p' "$REPO/shell/mare/SettingsSchema.js")" 'def: "mare", options: [ { v: "mare", label: "maré" }, { v: "suave", label: "suave" } ],'

t "o .qsb compilado é o do tide.frag de agora"
if command -v qsb >/dev/null || [[ -x /usr/lib/qt6/bin/qsb ]]; then
  q=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
  ok "$q" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$SBX/tide.qsb" "$REPO/shell/mare/shaders/tide.frag"
  ok cmp -s "$SBX/tide.qsb" "$REPO/shell/mare/shaders/tide.frag.qsb"
else
  exists "$REPO/shell/mare/shaders/tide.frag.qsb"
fi
