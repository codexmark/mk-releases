#!/usr/bin/env bash
# bin/mare-frames: o resumo do tempo de quadro a partir do log do Qt
# (qt.scenegraph.time.renderloop), com um log falso.
. "$(dirname "$0")/../lib.sh"

mf=$REPO/bin/mare-frames
log=$SBX/qs.log

# Uma linha do Qt: quadro <janela> <intervalo> <sync> <render> <swap>
quadro() {
  printf ' DEBUG qt.scenegraph.time.renderloop: [window 0x%s][render thread 0x1] syncAndRender: start, elapsed since last call: %d ms\n' "$1" "$2"
  printf ' DEBUG qt.scenegraph.time.renderloop: [window 0x%s][render thread 0x1] syncAndRender: frame rendered in %dms, sync=%d, render=%d, swap=%d\n' "$1" "$(($3 + $4 + $5))" "$3" "$4" "$5"
}

: >"$log"
echo ' DEBUG qt.scenegraph.time.renderloop: [window 0xa][gui thread] Frame prepared, polish=2 ms' >>"$log"
for _ in $(seq 1 18); do quadro a 16 0 1 15 >>"$log"; done
quadro a 40 3 7 5 >>"$log"
quadro b 500 9 1 0 >>"$log"

t "resume custo (sync+render), espera do swap, intervalos, atrasados e janelas"
out=$(bash "$mf" resumo "$log" 2>"$SBX/err")
eq 0 $?
has "$out" '"frames":20,'
has "$out" '"cost_p50":1,"cost_p95":10,"cost_p99":10,"cost_max":10,'
has "$out" '"swap_p50":15,"over_8ms":2,'
has "$out" '"gap_p50":16,"gap_p95":40,"late":1,"windows":2}'
has "$(cat "$SBX/err")" "20 quadros em 2 janelas"

t "intervalo de 100 ms ou mais não é animação (não entra nos intervalos nem nos atrasados)"
has "$out" '"late":1,'

t "o limite de atraso segue o ritmo da medição: a 30 por segundo, 33 ms não é atraso"
: >"$log"
for _ in $(seq 1 10); do quadro c 33 0 0 0 >>"$log"; done
quadro c 70 0 0 0 >>"$log"
out=$(bash "$mf" resumo "$log" 2>/dev/null)
has "$out" '"gap_p50":33,'
has "$out" '"late":1,'

t "com <log>.inicio, conta só o que veio depois (a subida não é o cenário)"
: >"$log"
quadro d 16 50 50 0 >>"$log"
stat -c %s "$log" >"$log.inicio"
quadro d 16 1 1 0 >>"$log"
out=$(bash "$mf" resumo "$log" 2>/dev/null)
has "$out" '"frames":1,"cost_p50":2,'
rm -f "$log.inicio"

t "log sem quadros dá zeros, não erro"
echo "nada aqui" >"$log"
out=$(bash "$mf" resumo "$log" 2>/dev/null)
has "$out" '"frames":0,'

t "sem log, ou sem subcomando, falha e diz por quê"
fails bash "$mf" resumo "$SBX/nao-existe"
fails bash "$mf"
fails bash "$mf" medir

t "o dev-shot guarda o log e marca o começo dos comandos"
dev=$(<"$REPO/bin/dev-shot")
has "$dev" 'cp "$tmp/qs.log" "$MK_DEV_LOG"'
has "$dev" 'stat -c %s "$tmp/qs.log" >"$MK_DEV_LOG.inicio"'

t "sessao: reinicia o Maré com o registro, espera, guarda o log e reinicia de novo sem ele"
mkdir -p "$XDG_CONFIG_HOME/mk/shell/scripts" "$XDG_CACHE_HOME/mk"
: >"$XDG_CONFIG_HOME/mk/shell/scripts/mare-start"
quadro e 16 1 1 0 >"$XDG_CACHE_HOME/mk/mare.log"
stub hyprctl ''
calls_reset
out=$(MK_FRAMES_SETTLE=0 MK_FRAMES_OUT=$SBX/sessao.log bash "$mf" sessao 5 2>"$SBX/err")
eq 0 $?
has "$out" '"frames":0,'
c=$(<"$SBX/calls")
like "$c" 'hyprctl dispatch hl\.dsp\.exec_cmd\("QT_LOGGING_RULES=qt\.scenegraph\.time\.renderloop=true bash .*/mk/shell/scripts/mare-start --restart"\)'
like "$c" 'hyprctl dispatch hl\.dsp\.exec_cmd\("bash .*/mk/shell/scripts/mare-start --restart"\)'
eq 2 "$(grep -c 'hyprctl dispatch' <<<"$c")"
exists "$SBX/sessao.log"
has "$(cat "$SBX/err")" "o Maré voltou ao normal"

t "sessao: segundos fora de 5 a 3600, ou sem o Maré instalado, recusa sem mexer em nada"
calls_reset
fails bash "$mf" sessao 2
fails bash "$mf" sessao abc
rm -f "$XDG_CONFIG_HOME/mk/shell/scripts/mare-start"
fails bash "$mf" sessao 10
eq "" "$(<"$SBX/calls")"
