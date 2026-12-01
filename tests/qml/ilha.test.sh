#!/usr/bin/env bash
# A ilha não estica nem encolhe quando um número muda de tamanho: cada leitura
# reserva o lugar do seu texto mais largo (IslandItem.reserve, Island.js).
. "$(dirname "$0")/../lib.sh"

item=$(<"$REPO/shell/mare/IslandItem.qml")
bar=$(<"$REPO/shell/mare/Bar.qml")

t "o item da ilha aceita um texto de reserva e mede a largura por ele"
has "$item" 'property string reserve: ""'
has "$item" 'TextMetrics {'
has "$item" 'text: item.reserve'
has "$item" 'width: Math.max(implicitWidth, Math.ceil(reserved.advanceWidth))'

t "sem reserva o item fica como era: a largura do próprio texto"
has "$item" 'implicitWidth: row.implicitWidth + (plate ? 16 : 10)'

t "a reserva usa a mesma fonte do texto (família, tamanho e algarismos de largura igual)"
like "$item" 'TextMetrics \{[^}]*font\.family: item\.textFamily[^}]*font\.pixelSize: item\.textSize[^}]*font\.features: \(\{ "tnum": 1 \}\)'

t "as leituras da ilha reservam a largura: temperatura, rede, processador, memória e bateria"
has "$bar" 'import "Island.js" as Island'
has "$bar" 'text: Island.degrees(Stats.temp)'
has "$bar" 'reserve: Island.reserve.degrees'
has "$bar" 'text: Island.rate(Stats.rxRate)'
has "$bar" 'reserve: Island.reserve.rate'
has "$bar" 'text: Island.percent(Stats.cpu)'
has "$bar" 'text: Island.percent(Stats.mem)'
has "$bar" 'text: Island.percent(bar.batteryPct / 100)'
eq 3 "$(grep -c 'reserve: Island.reserve.percent' <<<"$bar")"

t "nenhuma leitura da ilha monta o texto à mão (o que mudava de largura a cada dígito)"
hasnt "$bar" 'Math.round(Stats.cpu * 100) + "%"'
hasnt "$bar" 'Math.round(Stats.mem * 100) + "%"'
hasnt "$bar" 'Stats.rate(Stats.rxRate).replace'
hasnt "$bar" 'bar.batteryPct + "%"'

# ---------------------------------------------------------------- a onda

som=$(<"$REPO/shell/mare/Sound.qml")

t "o som guarda o nível e um rastro dele, pelas contas do Wave.js"
has "$som" 'import "Wave.js" as Wave'
has "$som" 'property var trail: []'
has "$som" 'levels = Wave.smooth(levels, raw, bands)'
has "$som" 'trail = Wave.trail(trail, levels, bands)'

t "o Sound prepara as faixas para o shader uma vez por quadro, para todas as telas"
has "$som" 'levelVecs = vecs(levels)'
has "$som" 'trailVecs = vecs(trail)'
has "$som" 'levelContrast = vec(Wave.contrast(levels, bands))'
has "$som" 'trailContrast = vec(Wave.contrast(trail, bands))'
has "$som" 'readonly property int bands: 28'

t "ao desligar o som (ou o cava cair) tudo zera junto, num lugar só"
eq 2 "$(grep -c 'clear();' <<<"$som")"
clear=$(sed -n '/function clear()/,/^    }/p' <<<"$som")
for k in 'levels = [];' 'trail = [];' 'levelVecs = vecs([]);' 'trailVecs = vecs([]);' 'energy = 0;'; do
  has "$clear" "$k"
done

frag=$(<"$REPO/shell/mare/shaders/wave.frag")
onda=$(sed -n '/^            ShaderEffect {$/,/^            }$/p' <<<"$bar")

t "a ilha desenha a onda na GPU (shaders/wave.frag), não num Shape refeito a cada quadro"
has "$onda" 'fragmentShader: Qt.resolvedUrl("shaders/wave.frag.qsb")'
hasnt "$bar" 'ShapePath'
hasnt "$bar" 'import QtQuick.Shapes'

t "a onda só existe com som (Loader); em silêncio, a linha reta de 1 px no lugar"
has "$bar" 'readonly property bool waving: Sound.enabled && (Sound.audible || Sound.presence > 0.001)'
has "$bar" 'active: island.waving'
has "$bar" 'visible: waveLoader.status !== Loader.Ready'

t "cada uniforme do shader tem a propriedade de mesmo nome na ilha"
uniformes=$(sed -n '/uniform buf {/,/^};/p' <<<"$frag" | grep -oE '(float|vec[234]) [a-zA-Z0-9_]+' | awk '{print $2}' | grep -v '^qt_')
eq 24 "$(wc -l <<<"$uniformes")"
for u in $uniformes; do
  like "$onda" "property (real|vector[234]d) $u:" "uniforme $u"
done

t "as 28 faixas cabem nos sete vec4 do shader"
for i in 0 1 2 3 4 5 6; do has "$frag" "vec4 l$i;"; has "$frag" "vec4 t$i;"; done

t "com painel aberto ou em silêncio as faixas nem são lidas (nada redesenha a cada quadro)"
has "$onda" 'readonly property bool live: amp > 0.05'
has "$onda" 'readonly property var lv: live ? Sound.levelVecs : []'
has "$onda" 'readonly property var tv: live ? Sound.trailVecs : []'

t "o .qsb compilado é o do wave.frag de agora (recompile com o comando do cabeçalho)"
if command -v qsb >/dev/null || [[ -x /usr/lib/qt6/bin/qsb ]]; then
  q=$(command -v qsb || echo /usr/lib/qt6/bin/qsb)
  ok "$q" --glsl "100 es,120,150" --hlsl 50 --msl 12 -o "$SBX/wave.qsb" "$REPO/shell/mare/shaders/wave.frag"
  ok cmp -s "$SBX/wave.qsb" "$REPO/shell/mare/shaders/wave.frag.qsb"
else
  exists "$REPO/shell/mare/shaders/wave.frag.qsb"
fi
has "$frag" 'qsb --glsl "100 es,120,150" --hlsl 50 --msl 12 -o wave.frag.qsb wave.frag'

# ------------------------------------------------- o cava só com som tocando

t "o cava só roda com a onda ligada e algum programa tocando (issue 20)"
has "$som" 'import Quickshell.Services.Pipewire'
has "$som" 'running: root.enabled && root.audible && !retry.running'
has "$som" 'readonly property bool audible: playing || lingering.running'

t "tocando é link ativo saindo de stream de reprodução; pausado não conta"
has "$som" 'Pipewire.linkGroups.values.filter(g => g.source && g.source.isStream)'
has "$som" 'streams.some(g => g.state === PwLinkState.Active)'
like "$som" 'PwObjectTracker \{[^}]*objects: root\.streams'

t "quando o som para, o cava fica um pouco (a onda desce, a troca de faixa não reinicia)"
has "$som" 'readonly property int linger: 4000'
like "$som" 'onPlayingChanged: \{[^}]*if \(!playing\)[^}]*lingering\.restart\(\)'

t "o cava parado de propósito não é tratado como queda"
has "$som" 'if (root.enabled && root.audible)'
hasnt "$som" $'if (root.enabled)\n                retry.restart()'

# ------------------------------------------- leituras sem processo (issue 19)

stats=$(<"$REPO/shell/mare/Stats.qml")

t "o Stats lê o /proc direto a cada 2 s, sem processo"
has "$stats" 'path: "/proc/stat"'
has "$stats" 'path: "/proc/meminfo"'
has "$stats" 'path: "/proc/net/dev"'
like "$stats" 'Timer \{[^}]*interval: root\.interval[^}]*onTriggered: root\.tick\(\)'
eq 1 "$(grep -c 'Process {' <<<"$stats")"

t "o mare-stats só roda devagar, para o disco e o sensor"
has "$stats" 'command: ["bash", Quickshell.shellPath("scripts/mare-stats"), "lento"]'
like "$stats" 'Timer \{[^}]*interval: root\.slowInterval[^}]*onTriggered: slowReader\.running = true'
has "$stats" 'readonly property int slowInterval: 60000'

t "o IPC stats mostra as leituras"
has "$(<"$REPO/shell/mare/Mare.qml")" 'function stats(): string {'

t "folha que pede atenção ganha um ponto de cobre embaixo da letra, menos a atual (issue 24)"
has "$bar" 'readonly property bool urgent: !active && spaces.existing.some(w => w.id === wsId && w.urgent)'
has "$(sed -n '/visible: space.urgent/,/color:/p' <<<"$bar")" 'color: Theme.copper'

t "sensor que some: a temperatura volta a indisponível (0), não fica no último valor"
stats=$(<"$REPO/shell/mare/Stats.qml")
like "$stats" 'tempHistory = push\(tempHistory, Math\.min\(1, temp / 100\)\);[[:space:]]+\} else \{'
has "$stats" 'if (r.cpu !== null) {'

t "os sinais do projeto na folha (mudança, serviço) vêm do Projects, cada um com o ajuste dele, e não usam o cobre"
bq=$(<"$REPO/shell/mare/Bar.qml")
has "$bq" 'readonly property var project: Projects.leafState(wsId)'
has "$bq" 'project.dirty === true && Settings.get("island.leafChanges") === true'
has "$bq" 'project.up === true && Settings.get("island.leafServices") === true'
eq 2 "$(sed -n '/visible: space.serving/,/visible: space.urgent/p' <<<"$bq" | grep -c 'color: space.active ? Theme.ground : Theme.textDim')"

t "o resumo dos projetos só é lido com algum sinal ligado e alguma folha com projeto, uma vez por minuto"
pq=$(<"$REPO/shell/mare/Projects.qml")
has "$pq" 'readonly property bool briefOn: signals && briefDirs.length > 0'
has "$pq" 'command: ["bash", Quickshell.shellPath("scripts/mare-projects-brief")].concat(root.briefDirs)'
has "$(grep -B1 -A3 'interval: 60000' <<<"$pq")" 'running: root.briefOn'
