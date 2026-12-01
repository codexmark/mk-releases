#!/usr/bin/env bash
# shell/mare/scripts/mare-projects-brief: o resumo de vários projetos de uma
# vez (mudança no git, serviço no ar), para os sinais das folhas na ilha
# (issue 24). git, docker e ss por stub, e um /proc falso.
. "$(dirname "$0")/../lib.sh"

sh_=$REPO/shell/mare/scripts/mare-projects-brief
proc=$SBX/proc
a=$SBX/w/loja b=$SBX/w/site c="$SBX/w/com espaço"
mkdir -p "$a/api" "$b" "$c" "$SBX/w/loja-antiga" "$proc"

# git: git.<nome da pasta> diz o que o status responde; sem o arquivo, não é
# repositório.
stub git '
dir=$2
f=$SBX/git.$(basename "$dir")
[[ -e $f ]] || { echo "fatal: not a git repository" >&2; exit 128; }
cat "$f"'
stub docker '[[ $1 == ps ]] && cat "$SBX/docker.dirs" 2>/dev/null'
stub ss 'cat "$SBX/ss.out" 2>/dev/null'
escuta() { mkdir -p "$proc/$1"; ln -sfn "$2" "$proc/$1/cwd"; echo "LISTEN 0 511 *:$3 *:* users:((\"node\",pid=$1,fd=20))" >>"$SBX/ss.out"; }
run() { PROC=$proc bash "$sh_" "$@"; }

t "sem pasta nenhuma: {} e nenhum comando"
eq '{}' "$(run)"
eq "" "$(cat "$SBX/calls" 2>/dev/null)"

t "git: com mudança, limpo, e sem como saber (não é repositório) fica nulo"
echo " M a.txt" >"$SBX/git.loja"
: >"$SBX/git.site"
out=$(run "$a" "$b" "$c")
eq true "$(jq -r --arg d "$a" '.[$d].dirty' <<<"$out")"
eq false "$(jq -r --arg d "$b" '.[$d].dirty' <<<"$out")"
eq null "$(jq -r --arg d "$c" '.[$d].dirty' <<<"$out")"

t "nada rodando: up falso em todos"
eq "false false false" "$(jq -r '[.[].up] | join(" ")' <<<"$out")"

t "container do compose rodando naquela pasta: up; a vizinha de nome parecido não"
printf '%s\n' "$SBX/w/loja-antiga" "$c" >"$SBX/docker.dirs"
out=$(run "$a" "$b" "$c")
eq false "$(jq -r --arg d "$a" '.[$d].up' <<<"$out")"
eq true "$(jq -r --arg d "$c" '.[$d].up' <<<"$out")"

t "processo escutando de dentro da pasta (ou de uma subpasta): up; de outra pasta, não"
rm -f "$SBX/docker.dirs"
escuta 100 "$a/api" 3000
escuta 200 "$SBX/w/loja-antiga" 4000
out=$(run "$a" "$b")
eq true "$(jq -r --arg d "$a" '.[$d].up' <<<"$out")"
eq false "$(jq -r --arg d "$b" '.[$d].up' <<<"$out")"

t "um docker e um ss para todos, um git status por pasta; nada além de ler"
calls_reset
run "$a" "$b" "$c" >/dev/null
eq 1 "$(grep -c '^docker ps' "$SBX/calls")"
eq 1 "$(grep -c '^ss ' "$SBX/calls")"
eq 3 "$(grep -c '^git -C .* status --porcelain' "$SBX/calls")"
eq "" "$(grep -vE '^(docker ps|ss |git -C .* status --porcelain)' "$SBX/calls" || true)"

t "pasta que não existe fica de fora; a saída é JSON válido"
out=$(run "$a" "$SBX/w/sumiu")
eq 1 "$(jq 'length' <<<"$out")"
