#!/usr/bin/env bash
# A troca de papel de parede (issue 22): maré (shaders/tide.frag) ou suave
# (esmaece); com movimento reduzido, esmaece; sem movimento, na hora. A imagem
# carrega em segundo plano, no tamanho da tela.
. "$(dirname "$0")/../lib.sh"

bd=$(<"$REPO/shell/mare/Backdrop.qml")
frag=$(<"$REPO/shell/mare/shaders/tide.frag")

t "a maré só com o ajuste e sem movimento reduzido; senão, esmaece"
has "$bd" 'readonly property var shaders: ({ "mare": "tide", "tinta": "ink", "folha": "leaf" })'
has "$bd" 'readonly property string shader: Motion.reduced ? "" : (shaders[Settings.get("backdrop.transition")] || "")'
has "$bd" 'readonly property bool tide: shader !== "" && fx.status !== ShaderEffect.Error'
has "$bd" 'opacity: backdrop.tide ? 0 : backdrop.reveal'
has "$bd" 'visible: backdrop.tide && backdrop.reveal > 0'

t "a duração segue a velocidade dos Ajustes (sem movimento: na hora)"
has "$bd" 'duration: Math.round((!backdrop.tide ? 700 : backdrop.shader === "ink" ? 1400 : 1100) * Motion.speed)'

t "a imagem nova carrega em segundo plano, no tamanho da tela (memória limitada)"
eq 2 "$(grep -c 'asynchronous: true' <<<"$bd")"
eq 2 "$(grep -c 'sourceSize: Qt.size(backdrop.width, backdrop.height)' <<<"$bd")"

t "cada uniforme do shader tem a propriedade de mesmo nome no ShaderEffect"
onda=$(sed -n '/^    ShaderEffect {$/,/^    }$/p' <<<"$bd")
for u in $(sed -n '/uniform buf {/,/^};/p' <<<"$frag" | grep -oE '(float|vec[234]) [a-zA-Z0-9_]+' | awk '{print $2}' | grep -v '^qt_'); do
  like "$onda" "property (real|vector[234]d) $u:" "uniforme $u"
done
has "$onda" 'property variant source: incoming'
has "$onda" 'fragmentShader: backdrop.shader !== "" ? Qt.resolvedUrl("shaders/" + backdrop.shader + ".frag.qsb") : ""'

t "tinta e folha: os mesmos uniformes da maré (o ShaderEffect é um só), o mesmo recorte e o fio de cobre que some"
bloco() { sed -n '/uniform buf {/,/^};/p' "$REPO/shell/mare/shaders/$1.frag"; }
for s in ink leaf; do
  eq "$(bloco tide)" "$(bloco $s)" "$s"
  f=$(<"$REPO/shell/mare/shaders/$s.frag")
  has "$f" 'float scale = max(size.x / max(image.x, 1.0), size.y / max(image.y, 1.0));' "$s"
  has "$f" '* foam.a * (1.0 - progress)' "$s"
  exists "$REPO/shell/mare/shaders/$s.frag.qsb"
done
if [[ -x /usr/lib/qt6/bin/qsb ]]; then
  for s in ink leaf; do
    ok /usr/lib/qt6/bin/qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$SBX/$s.qsb" "$REPO/shell/mare/shaders/$s.frag"
    ok cmp -s "$SBX/$s.qsb" "$REPO/shell/mare/shaders/$s.frag.qsb"
  done
fi

t "o shader recorta como PreserveAspectCrop e a espuma é cobre e some no fim"
has "$frag" 'float scale = max(size.x / max(image.x, 1.0), size.y / max(image.y, 1.0));'
has "$frag" '* foam.a * (1.0 - progress)'
has "$bd" 'property vector4d foam: Qt.vector4d(Theme.copper.r, Theme.copper.g, Theme.copper.b, 0.55)'

t "o ajuste: maré de fábrica; tinta, folha e suave como alternativas"
aj=$(sed -n '/key: "backdrop.transition"/,/kw:/p' "$REPO/shell/mare/SettingsSchema.js")
has "$aj" 'def: "mare", options: [ { v: "mare", label: "maré" }, { v: "tinta", label: "tinta" },'
has "$aj" '{ v: "folha", label: "folha" }, { v: "suave", label: "suave" } ],'

t "o .qsb compilado é o do tide.frag de agora"
if command -v qsb >/dev/null || [[ -x /usr/lib/qt6/bin/qsb ]]; then
  q=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
  ok "$q" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$SBX/tide.qsb" "$REPO/shell/mare/shaders/tide.frag"
  ok cmp -s "$SBX/tide.qsb" "$REPO/shell/mare/shaders/tide.frag.qsb"
else
  exists "$REPO/shell/mare/shaders/tide.frag.qsb"
fi

t "a galeria filtra pelo nome com o motor da busca, e o campo já vem em foco (issue 22)"
wp=$(<"$REPO/shell/mare/WallpaperPanel.qml")
has "$wp" 'import "Search.js" as Search'
has "$wp" 'Search.ranked(query, Wallpaper.files.map(f => ({ title: panel.nameOf(f), path: f })), Wallpaper.files.length)'
has "$wp" 'filter.forceActiveFocus();'
has "$wp" 'onQueryChanged: page = 0'

t "papel de parede por tela: cada tela mostra a dela, ou a de todas; a cor segue a de todas (issue 22)"
wp=$(<"$REPO/shell/mare/Wallpaper.qml")
has "$wp" 'return perScreen[name] || current;'
has "$wp" 'store.setText(JSON.stringify({ path: current, primary: primary, telas: perScreen }, null, 2) + "\n");'
has "$wp" 'else if ((landed === current || everyScreenOwn) && primaryFor === current)'
has "$wp" 'function setScreen(name: string, path: string): void {'
bd=$(<"$REPO/shell/mare/Backdrop.qml")
has "$bd" 'readonly property string image: Wallpaper.pathFor(screen ? screen.name : "")'
has "$bd" 'if (backdrop.image === Wallpaper.current)'
pn=$(<"$REPO/shell/mare/WallpaperPanel.qml")
has "$pn" 'Wallpaper.setFor(panel.screenName, thumb.modelData);'
has "$pn" 'readonly property string screenName: Mare.at'
