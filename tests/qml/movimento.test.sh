#!/usr/bin/env bash
# Os perfis de movimento (issue 15): Motion.reduced (o ajuste "Reduzir
# movimento" ou a velocidade "sem") e Motion.decorative (nem reduzido nem
# modo jogo). Nada se mexe sozinho fora do decorativo; as transições ficam.
. "$(dirname "$0")/../lib.sh"

sh=$REPO/shell/mare
motion=$(<"$sh/Motion.qml")

t "o Motion tem os perfis, e o modo jogo tira os enfeites"
has "$motion" 'readonly property bool reduced: Settings.get("motion.reduce") === true || speed === 0'
has "$motion" 'readonly property bool decorative: !reduced && !Modes.game'

t "reduzido: o painel chega sem passar do ponto"
has "$motion" 'readonly property var spatialCurve: reduced ? [0.2, 0, 0, 1, 1, 1] : [0.38, 1.21, 0.22, 1, 1, 1]'
has "$(<"$sh/Tide.qml")" 'return Motion.reduced ? 1.6 : d;'
eq 0 "$(grep -c 'damping: [0-9]' "$sh/Tide.qml")"

t "sem o shader da onda, a ilha fica com a linha reta"
has "$(<"$sh/Bar.qml")" 'visible: waveLoader.status !== Loader.Ready || !waveLoader.item'
has "$(<"$sh/Bar.qml")" "|| waveLoader.item.status === ShaderEffect.Error"

t "o ajuste existe em Ajustes › Movimento, desligado por padrão"
has "$(<"$sh/SettingsSchema.js")" '{ page: "movimento", group: "TUDO", key: "motion.reduce", label: "Reduzir movimento",'
has "$(sed -n '/key: "motion.reduce"/,/kw:/p' "$sh/SettingsSchema.js")" 'ctl: "switch", def: false,'

t "todo loop infinito do shell só roda com enfeite (ou é o descanso de tela, que tem o seu 'still')"
while IFS=: read -r f n; do
  base=${f##*/}
  ctx=$(sed -n "$((n - 1)),$((n + 1))p" "$f")
  if [[ $base == ScreenSaver.qml ]]; then
    has "$(<"$f")" 'readonly property bool still: Motion.reduced' "$base"
  else
    like "$ctx" 'running: .*Motion\.decorative' "$base:$n"
  fi
done < <(grep -n 'loops: Animation.Infinite' "$sh"/*.qml | cut -d: -f1,2)
eq 4 "$(grep -c 'loops: Animation.Infinite' "$sh"/*.qml | awk -F: '{s += $2} END {print s}')" "loops infinitos (um novo entra nesta conta)"

t "pulso e cursor, sem enfeite, ficam acesos e parados (nunca congelados no meio)"
has "$(<"$sh/BluetoothPanel.qml")" 'opacity: Motion.decorative ? pulse : 1'
has "$(<"$sh/LockSurface.qml")" 'opacity: Motion.decorative ? blink : 1'

t "a onda do som é enfeite: sem ele, nem o cava roda"
has "$(<"$sh/Sound.qml")" 'readonly property bool enabled: Settings.get("island.sound") && Motion.decorative'
has "$(<"$sh/Sound.qml")" 'running: root.enabled && root.audible && !retry.running'
