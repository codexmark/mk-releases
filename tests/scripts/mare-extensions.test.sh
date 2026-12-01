#!/usr/bin/env bash
# shell/mare/scripts/mare-extensions: lista as extensões de uma pasta, uma
# linha JSON por manifesto, sem rodar nada delas (issue 25).
. "$(dirname "$0")/../lib.sh"

me=$REPO/shell/mare/scripts/mare-extensions
d=$SBX/extensoes
mkdir -p "$d/a.boa" "$d/b.lixo" "$d/c.sem" "$d/d.grande"
echo '{"api":1,"id":"a.boa"}' >"$d/a.boa/manifesto.json"
echo '{ não é json' >"$d/b.lixo/manifesto.json"
echo 'nada' >"$d/c.sem/outro.txt"
head -c 70000 /dev/zero | tr '\0' ' ' >"$d/d.grande/manifesto.json"
touch "$d/arquivo-solto.json"

t "uma linha por pasta com manifesto, com a pasta e o manifesto como estão"
out=$(bash "$me" "$d")
eq 0 $?
eq 3 "$(wc -l <<<"$out")"
has "$out" "{\"dir\":\"$d/a.boa\",\"manifesto\":{\"api\":1,\"id\":\"a.boa\"}}"

t "manifesto que não é JSON, ou grande demais, vira erro (não derruba a lista)"
has "$out" "{\"dir\":\"$d/b.lixo\",\"erro\":\"o manifesto não é JSON válido\"}"
has "$out" "{\"dir\":\"$d/d.grande\",\"erro\":\"manifesto grande demais (mais de 64 KiB)\"}"

t "pasta sem manifesto e arquivo solto ficam de fora"
hasnt "$out" "c.sem"
hasnt "$out" "arquivo-solto"

t "sem a pasta, nada e sem erro"
out=$(bash "$me" "$SBX/nao-existe")
eq 0 $?
eq "" "$out"

t "uma pasta com nome estranho continua sendo texto no JSON"
mkdir -p "$d/x\"y \$(id)"
echo '{}' >"$d/x\"y \$(id)/manifesto.json"
has "$(bash "$me" "$d")" '"dir":"'"$d"'/x\"y $(id)"'
