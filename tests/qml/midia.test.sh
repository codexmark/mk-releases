#!/usr/bin/env bash
# O painel de mídia (issue 20): a capa carrega em segundo plano e pequena, e
# sem capa, ou com uma que não carrega, fica a nota no lugar.
. "$(dirname "$0")/../lib.sh"

mp=$(<"$REPO/shell/mare/MediaPanel.qml")
capa=$(sed -n '/id: cover/,/^                }/p' <<<"$mp")

t "a capa carrega em segundo plano, no tamanho do quadro"
has "$capa" 'asynchronous: true'
has "$capa" 'sourceSize.width: 192'
has "$capa" 'visible: status === Image.Ready'

t "sem capa, ou com uma que não carrega, a nota fica no lugar (nada de quadrado vazio)"
has "$mp" 'visible: cover.status !== Image.Ready'
hasnt "$mp" "panel.p.trackArtUrl === \"\""
