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
has "$out" '"gap_p50":16,"gap_p95":40,"late":1,"gap_100ms":0,"windows":2}'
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

t "intervalos de 100 a 500 ms são contados à parte (gap_100ms)"
has "$(bash "$mf" resumo "$SBX/sessao.log" 2>/dev/null)" '"gap_100ms":0,'

t "conferir: dentro das metas passa; p99 alto, quadro acima de 8 ms ou nada medido falham"
echo '{"frames":120,"cost_p99":4,"over_8ms":0}' >"$SBX/bom.json"
echo '{"frames":120,"cost_p99":11,"over_8ms":3}' >"$SBX/ruim.json"
echo '{"frames":0,"cost_p99":0,"over_8ms":0}' >"$SBX/zero.json"
ok bash "$mf" conferir "$SBX/bom.json"
out=$(bash "$mf" conferir "$SBX/ruim.json" 2>&1)
eq 1 $?
has "$out" 'custo p99 de 11 ms'
has "$out" '3 quadro(s) acima de 8 ms'
fails bash "$mf" conferir "$SBX/zero.json"
fails bash "$mf" conferir "$SBX/nao-existe.json"

t "medir: sem log (o aninhado não subiu) ou sem nenhum quadro, falha em vez de dar zeros"
printf '#!/usr/bin/env bash\nexit 1\n' >"$SBX/shot-falha"
printf '#!/usr/bin/env bash\necho "sem quadros" >"$MK_DEV_LOG"\nexit 0\n' >"$SBX/shot-vazio"
chmod +x "$SBX/shot-falha" "$SBX/shot-vazio"
out=$(MK_DEV_SHOT=$SBX/shot-falha bash "$mf" medir "$SBX/m.json" 2>&1)
eq 1 $?
has "$out" 'o aninhado não subiu'
out=$(MK_DEV_SHOT=$SBX/shot-vazio bash "$mf" medir "$SBX/m.json" 2>&1)
eq 1 $?
has "$out" 'nenhum quadro desenhado'

t "medir: o dev-shot sair com 1 por avisos no log não invalida a medição (era recusada)"
cat >"$SBX/shot-avisos" <<'SH'
#!/usr/bin/env bash
cp "$FRAMES_FIXTURE" "$MK_DEV_LOG"
exit 1
SH
chmod +x "$SBX/shot-avisos"
for _ in 1 2 3; do quadro a 16 0 1 15; done >"$SBX/bons.log"
out=$(FRAMES_FIXTURE=$SBX/bons.log MK_DEV_SHOT=$SBX/shot-avisos bash "$mf" medir "$SBX/m.json" 2>/dev/null)
eq 0 $?
like "$out" '"frames":[1-9]'

t "sessao: interrompida, devolve o Maré sem o registro"
has "$(<"$mf")" "trap 'volta; echo \"interrompido: o Maré voltou ao normal\" >&2; exit 130' INT TERM HUP"
