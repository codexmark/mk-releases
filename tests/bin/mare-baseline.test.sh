#!/usr/bin/env bash
# bin/mare-baseline: a medição em repouso (com um /proc falso), o inventário do
# shell e a comparação entre duas medições.
. "$(dirname "$0")/../lib.sh"

mb=$REPO/bin/mare-baseline
fp=$SBX/proc

# Um processo falso: proc <pid> <ppid> <comm> <cmdline> <utime> <stime> <início>
proc() {
  mkdir -p "$fp/$1"
  printf '%s' "$4" | tr ' ' '\0' >"$fp/$1/cmdline"
  echo "$3" >"$fp/$1/comm"
  echo "$1 ($3 x) S $2 0 0 0 0 0 0 0 0 0 $5 $6 0 0 20 0 1 0 $7 0 0" >"$fp/$1/stat"
  printf 'Name:\t%s\nThreads:\t7\nVmHWM:\t2048 kB\nVmRSS:\t1024 kB\nvoluntary_ctxt_switches:\t10\nnonvoluntary_ctxt_switches:\t5\n' "$3" >"$fp/$1/status"
  printf 'Pss:  800 kB\nPrivate_Clean:  100 kB\nPrivate_Dirty:  200 kB\n' >"$fp/$1/smaps_rollup"
}

proc 1 0 systemd /sbin/init 0 0 1
proc 50 1 Hyprland Hyprland 300 100 10
proc 100 50 qs "qs -p /home/u/.config/mk/shell" 500 50 20
proc 101 100 cava "cava -p x" 1 1 30
proc 102 101 sh "sh -c x" 1 1 31
proc 200 50 qs "qs -p /usr/share/mk/apps/mkfiles/qml" 900 0 40
proc 300 50 qs "qs -p /run/mk-dev.X/shell" 1 1 99
proc 400 1 Hyprland "Hyprland -c /run/mk-dev.X/hypr/h.lua" 1 1 98

stub hyprctl 'echo "{\"tag\": \"v0.57.2\"}"'

t "idle acha o Maré e o Hyprland da sessão, não um app em qs nem os aninhados mais novos"
out=$(MARE_PROC=$fp bash "$mb" idle 1 2>"$SBX/err")
eq 0 $?
like "$out" '"mare":\{"pid":100,'
like "$out" '"hyprland_proc":\{"pid":50,'
like "$out" '"rss_kb":1024,"peak_rss_kb":2048,"pss_kb":800,"private_kb":300,"threads":7,'
has "$out" '"hyprland":"v0.57.2"'

t "idle conta os descendentes e diz quem são"
has "$out" '"children":2,"children_by_name":"cava:1,sh:1","children_cpu_pct":0.00,"reaped_cpu_pct":0.00,'

t "idle mostra o resumo legível na saída de erro"
has "$(cat "$SBX/err")" "Maré  pid 100"
has "$(cat "$SBX/err")" "Hyprland  pid 50"

t "idle sem CPU gasta no intervalo dá 0%"
has "$out" '"cpu_pct":0.00'

t "idle com MARE_PID escolhe à mão"
out=$(MARE_PROC=$fp MARE_PID=300 bash "$mb" idle 1 2>/dev/null)
like "$out" '"mare":\{"pid":300,'

t "idle sem Maré rodando falha e diz por quê"
mkdir -p "$SBX/vazio"
out=$(MARE_PROC=$SBX/vazio bash "$mb" idle 1 2>&1)
eq 1 $?
has "$out" "não está rodando"

t "idle com segundos inválidos mostra o uso"
fails env MARE_PROC=$fp bash "$mb" idle abc
fails env MARE_PROC=$fp bash "$mb" idle 0

t "inventory lista superfícies, timers sempre ligados e processos"
sh=$SBX/shell
mkdir -p "$sh/scripts"
touch "$sh/scripts/mare-x"
cat >"$sh/Bar.qml" <<'EOF'
PanelWindow {
    WlrLayershell.namespace: "mare-island"
    WlrLayershell.layer: WlrLayer.Top
    Timer { interval: 500; repeat: true; running: true }
    Timer { interval: 100; running: root.open; onTriggered: { if (x) { y() } } }
    Process { id: p; command: ["true"] }
    Loader { active: false }
}
EOF
printf 'pragma Singleton\nimport QtQuick\nQtObject { }\n' >"$sh/Mare.qml"
echo 'function f() {}' >"$sh/Util.js"
out=$(bash "$mb" inventory "$sh")
eq 0 $?
has "$out" '| QML | 2 |'
has "$out" '| JavaScript | 1 |'
has "$out" '| Bar.qml | `mare-island` | Top |'
has "$out" '| Bar.qml | `500` | `true` | `**sempre**` |'
has "$out" '| Bar.qml | `100` | `false` | `root.open` |'
has "$out" '2 timers, 1 sempre ligados.'
has "$out" '## Processos (`Process`): 1'
has "$out" '## Loaders: 1'
has "$out" '## Singletons: 1'
has "$out" '`mare-x`'

t "inventory do shell de verdade roda e acha a ilha"
out=$(bash "$mb" inventory)
has "$out" '`mare-island`'

t "compare mostra a diferença campo a campo"
echo '{"mare":{"cpu_pct":1,"rss_kb":1000,"threads":10},"hyprland_proc":null}' >"$SBX/a.json"
echo '{"mare":{"cpu_pct":0.5,"rss_kb":1200,"threads":10},"hyprland_proc":null}' >"$SBX/b.json"
out=$(bash "$mb" compare "$SBX/a.json" "$SBX/b.json")
has "$out" '| mare.rss_kb | 1000 | 1200 | +200 (+20%) |'
has "$out" '| mare.cpu_pct | 1 | 0.5 | -0.5 (-50%) |'
has "$out" '| mare.threads | 10 | 10 | +0 (+0%) |'

t "check confere a medição contra as metas e sai com 1 quando alguma passa"
echo '{"mare":{"cpu_pct":0.3,"reaped_cpu_pct":0.05,"children":3,"private_kb":250000}}' >"$SBX/bom.json"
echo '{"mare":{"cpu_pct":0.9,"reaped_cpu_pct":0.05,"children":3,"private_kb":290000}}' >"$SBX/ruim.json"
out=$(bash "$mb" check "$SBX/bom.json" 268)
eq 0 $?
hasnt "$out" 'PASSOU'
out=$(bash "$mb" check "$SBX/ruim.json" 268)
eq 1 $?
has "$out" 'PASSOU CPU do Maré em repouso: 0.9% (limite 0.5%)'
has "$out" 'PASSOU memória privada: 290000 kB (limite 274432 kB)'
out=$(bash "$mb" check "$SBX/bom.json")
hasnt "$out" 'memória privada'
echo '{"mare":null}' >"$SBX/sem.json"
fails bash "$mb" check "$SBX/sem.json"
fails bash "$mb" check "$SBX/bom.json" abc

t "sem subcomando mostra o uso"
fails bash "$mb"
fails bash "$mb" compare "$SBX/nao-existe"

t "idle sem placa que diga a ocupação: gpu null"
mkdir -p "$SBX/sys-vazio"
out=$(MARE_PROC=$fp MARE_SYS=$SBX/sys-vazio bash "$mb" idle 1 2>/dev/null)
has "$out" '"gpu":null}'

t "idle com a placa (amdgpu): média, máximo e memória de vídeo, amostrados no intervalo"
gs=$SBX/sys/class/drm/card1/device
mkdir -p "$gs"
echo 40 >"$gs/gpu_busy_percent"
echo 104857600 >"$gs/mem_info_vram_used"
out=$(MARE_PROC=$fp MARE_SYS=$SBX/sys bash "$mb" idle 1 2>"$SBX/err")
like "$out" '"gpu":\{"busy_avg":40\.0,"busy_max":40,"samples":[0-9]+,"vram_used_mb":100\}\}'
has "$(cat "$SBX/err")" "GPU  ocupação média 40.0%"
