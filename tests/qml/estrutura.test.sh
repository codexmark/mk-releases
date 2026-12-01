#!/usr/bin/env bash
# A estrutura do shell que nenhum compilador confere: cada painel registrado
# tem arquivo e entrada no Tide, cada página dos Ajustes tem o seu arquivo,
# cada script chamado pelo QML existe.
. "$(dirname "$0")/../lib.sh"

mare=$REPO/shell/mare

# O registro dos painéis (Panels.js): "id:arquivo" por linha.
reg=$(sed -nE 's/^\s*\{ id: "([a-z]+)", file: "([A-Za-z]*)".*/\1:\2/p' "$mare/Panels.js")
mapfile -t panels < <(cut -d: -f1 <<<"$reg")

t "o registro dos painéis foi lido (a lista não mudou de formato), e o Mare usa ele"
ok test "${#panels[@]}" -ge 17
has "$(<"$mare/Mare.qml")" 'readonly property var panels: Registry.ids(Registry.panels)'

t "todo painel do registro tem o arquivo, e o Tide carrega pelo registro (sem switch)"
while IFS=: read -r p file; do
  [[ -z $file ]] && continue
  [[ -f $mare/$file.qml ]] || _fail "falta o arquivo $file.qml (painel $p)"
done <<<"$reg"
tide=$(<"$mare/Tide.qml")
has "$tide" 'source: Registry.fileOf(tide.mode) !== "" ? Qt.resolvedUrl(Registry.fileOf(tide.mode) + ".qml") : ""'
hasnt "$tide" 'switch (tide.mode)'

t "todo *Panel.qml está no registro (nenhum painel órfão)"
for f in "$mare"/*Panel.qml; do
  n=$(basename "$f" .qml)
  grep -q ":$n$" <<<"$reg" || _fail "$n.qml não está no Panels.js"
done

t "toda página com arquivo próprio (file no SettingsSchema.js) tem o arquivo, e todo Settings*Page.qml é de uma página"
pages=$(sed -nE 's/.*\{ key: "([a-z]+)", name: "[^"]+", num: "[0-9]+", file: "([A-Za-z]+)" \}.*/\1:\2/p' "$mare/SettingsSchema.js")
eq 7 "$(grep -c . <<<"$pages")"
while IFS=: read -r page file; do
  [[ -f $mare/$file.qml ]] || _fail "falta $file.qml (página $page)"
done <<<"$pages"
for f in "$mare"/Settings*Page.qml; do
  n=$(basename "$f" .qml)
  grep -q ":$n$" <<<"$pages" || _fail "$n.qml não é de nenhuma página do esquema"
done
has "$(<"$mare/SettingsWindow.qml")" 'readonly property string pageFile: Schema.pageFile(page)'

t "a página DNS: registrada nos Ajustes, com a lógica no Dns.js e o sistema pelo scripts/mare-dns"
has "$(<"$mare/SettingsSchema.js")" '{ key: "dns", name: "DNS", num: "14", file: "SettingsDnsPage" }'
dns=$(grep -v '^[[:space:]]*//' "$mare/SettingsDnsPage.qml")
has "$dns" 'import "Dns.js" as Dns'
has "$dns" 'Quickshell.shellPath("scripts/mare-dns")'
# O QML só liga: nada de regra de endereço nem de tabela de provedor nele.
hasnt "$dns" "1.1.1.1"
hasnt "$dns" "9.9.9.9"
hasnt "$dns" "pkexec"
hasnt "$dns" "nmcli"
# Diz o que fica de fora (o texto mora no Dns.js) e oferece o caminho de volta.
has "$dns" "Dns.limits"
has "$dns" "voltar para o da rede"
has "$dns" '"testar"'
# A janela de senha fica atrás da folha: a página sai da frente ao ler "elevating".
has "$dns" "elevating"
has "$dns" "Mare.close()"

t "o painel de rede não troca mais o DNS por conexão: mostra e leva aos Ajustes"
rede=$(<"$mare/NetworkPanel.qml")
hasnt "$rede" "setDns"
eq 'command: ["bash", Quickshell.shellPath("scripts/mare-dns"), "estado"]' "$(grep 'scripts/mare-dns' "$mare/NetworkPanel.qml" | sed 's/^ *//')"
has "$rede" "Dns.summary(panel.dnsState)"
has "$rede" 'Mare.settingsPage = "dns"'

t "todo script scripts/mare-* citado no QML existe e é executável"
while read -r s; do
  [[ -x $mare/scripts/$s ]] || _fail "o QML chama scripts/$s, que não existe ou não tem +x"
done < <(grep -ohE 'scripts/mare-[a-z-]+' "$mare"/*.qml | sed 's|scripts/||' | sort -u)

t "todo script de scripts/ é usado por alguém (QML, outro script, config ou bin)"
for s in "$mare"/scripts/*; do
  n=$(basename "$s")
  mapfile -t others < <(find "$mare/scripts" -type f ! -name "$n")
  grep -rqF -- "$n" "$mare"/*.qml "$REPO/config" "$REPO/bin" "$REPO/installer/mk-install" "$REPO/migrations" \
    "${others[@]}" || _fail "ninguém chama scripts/$n"
done

t "todo tipo QML próprio usado existe como arquivo"
# Tipos com inicial maiúscula seguidos de { que não são do Qt/Quickshell:
# confere só os que têm cara de ser do Maré (terminam em Panel, Page ou
# Block, ou começam com Mk/Settings).
while read -r type; do
  [[ -f $mare/$type.qml ]] || grep -qE "component $type:" "$mare"/*.qml || _fail "tipo $type usado e não existe $type.qml"
done < <(grep -ohE '^\s*(Mk[A-Z][A-Za-z]+|Settings[A-Z][A-Za-z]+|[A-Z][A-Za-z]+(Panel|Page|Block)) \{' "$mare"/*.qml | tr -d ' {' | sort -u)

t "singletons: todo arquivo com 'pragma Singleton' é referenciado"
for f in "$mare"/*.qml; do
  grep -q '^pragma Singleton' "$f" || continue
  n=$(basename "$f" .qml)
  mapfile -t others < <(find "$mare" -maxdepth 1 -name '*.qml' ! -name "$n.qml")
  grep -lqE "\b$n\b" "${others[@]}" || _fail "singleton $n sem uso"
done

t "o fundo não traz nenhum lugar escrito à mão: a cidade e as coordenadas vêm do clima"
fundo=$(<"$mare/Backdrop.qml")
hasnt "$fundo" "PORTO VELHO"
out=$(grep -nE '[0-9]+°[0-9]+′' "$mare/Backdrop.qml" || true)
eq "" "$out"
has "$fundo" "Place.coords(Weather.data.lat, Weather.data.lon)"
has "$fundo" "Place.label(Weather.data.city, Weather.data.country)"

t "papel de parede de fábrica: o Maré aplica um dos que vêm com ele, uma vez, só em instalação nova"
w=$(<"$mare/Wallpaper.qml")
fabrica=$(sed -nE 's/.*readonly property string factory: bundled \+ "\/([^"]+)".*/\1/p' "$mare/Wallpaper.qml")
[[ -n $fabrica ]] || _fail "não achei o papel de parede de fábrica no Wallpaper.qml"
exists "$mare/wallpapers/$fabrica"
# Só com a migração já feita (o mk-update reinicia o Maré antes de rodá-la) e
# sem a marca, e nunca por cima de uma escolha da pessoa.
has "$w" "fresh && !marked"
has "$w" 'current === ""'
exists "$REPO/migrations/user/20261128-papel-de-fabrica.sh"

t "o painel Sistema abre o MkPulso (o monitor do Mk), não mais o btop num terminal"
sis=$(<"$mare/SystemPanel.qml")
has "$sis" 'Hypr.exec("mkpulso")'
hasnt "$sis" '"btop"'
exists "$REPO/apps/mkpulso/bin/mkpulso"

t "desbloquear devolve o teclado à janela que estava em foco"
# Visto na VM: com o ponteiro parado em cima da ilha, depois de desbloquear
# nenhuma janela ficava com o foco e o que se digitava se perdia.
trava=$(<"$mare/Lock.qml")
has "$trava" "Hyprland.activeToplevel"
has "$(sed -n '/function lock()/,/^    }/p' "$mare/Lock.qml")" "hadFocus ="
has "$trava" "Hypr.focusWindow(hadFocus)"
# Só um endereço de janela de verdade entra no comando.
like "$trava" '\^\(0x\)\?\[0-9a-f\]\+\$'
