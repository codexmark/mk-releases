#!/usr/bin/env bash
# Settings.qml e o IPC de ajustes (Mare.qml) validam pelo mesmo contrato do
# esquema (SettingsSchema.js: check, valid, clean): o que não serve é recusado
# sem mudar nada, e o que se lê já é o que vale (issue 16).
. "$(dirname "$0")/../lib.sh"

st=$(<"$REPO/shell/mare/Settings.qml")
mare=$(<"$REPO/shell/mare/Mare.qml")

t "get lê o valor que vale (Schema.clean), não o cru do ajustes.json"
has "$st" 'readonly property var effective: Schema.clean(values)'
like "$st" 'function get\(key\) \{[[:space:]]*return effective\[key\];'
hasnt "$st" 'return values[key] !== undefined ? values[key] : defaults[key];'

t "set recusa pelo Schema.check antes de mudar qualquer coisa, e diz por quê"
like "$st" 'const why = Schema\.check\(key, value\);[[:space:]]*if \(why !== ""\)[[:space:]]*return why;[[:space:]]*if \(get\(key\)'
has "$st" 'return "o ajustes.json está ilegível; escolha começar do zero nos Ajustes";'

t "set grava de novo um valor inválido guardado quando pedem o de fábrica"
has "$st" 'if (get(key) === value && (values[key] !== undefined) === (value !== defaults[key]))'

t "o IPC set responde recusado e tenta o texto puro só se o JSON não servir"
has "$mare" 'import "SettingsSchema.js" as Schema'
has "$mare" 'return "recusado: " + key + ": " + why;'
has "$mare" 'if (why !== "" && parsed !== value && Schema.check(key, value) === "")'
hasnt "$mare" 'Settings.set(key, JSON.parse(value));'

t "o IPC get diz o valor que vale, ou que a chave não existe"
has "$mare" 'function get(key: string): string {'
has "$mare" 'return JSON.stringify(Settings.get(key));'

t "o reinício do hypridle passa os caminhos como argumentos do sh, com regex escapada"
has "$st" 'pkill -x -f \"hypridle -c ($1|$2)\" && sleep 0.3 && setsid -f hypridle -c \"$3\"'
has "$st" '"sh", root.regexQuote(root.dir + "/hypridle.conf"), root.regexQuote(root.dir + "/hypr/hypridle.conf"), root.idlePath]'
hasnt "$st" '" + root.dir + "/hypridle.conf|'

t "regexQuote escapa o que o pkill leria como regex"
has "$st" 'return String(text).replace(/[.*+?^${}()|[\]\\]/g, "\\$&");'

t "ajustes.json que quebra com o Maré rodando não derruba o que valia"
like "$st" 'root\.broken = true;[^}]*if \(!root\.loaded\)[[:space:]]*root\.values = \{\};'

t "edição do ajustes.json por fora com uma mudança do painel por gravar: as duas valem (issue 16)"
st=$(<"$REPO/shell/mare/Settings.qml")
has "$st" 'pending = Schema.diffInto(pending, values, next);'
has "$st" 'root.values = Schema.applyPending(parsed, root.pending);'
has "$st" 'root.pending = ({});'
eq 5 "$(grep -c "change(" <<<"$st")" "change(...) em set, reset, answered e startFresh, mais a definição"

t "gravação que falha (disco cheio, somente leitura): avisa e guarda a mudança para tentar de novo"
has "$st" 'onSaveFailed: {'
has "$st" 'root.pending = Schema.applyPendingOver(root.flushing, root.pending);'
has "$st" 'onSaved: root.flushing = ({})'

t "o ajustes.json que existe e não abre avisa; faltar é o normal de uma instalação nova"
has "$(sed -n '/onLoadFailed: error => {/,/^        }/p' "$REPO/shell/mare/Settings.qml")" 'if (error !== FileViewError.FileNotFound)'

t "o IPC set diz que o Hyprland ainda vai responder, e o status diz como ficou"
mq=$(<"$REPO/shell/mare/Mare.qml")
has "$mq" '+ (Schema.touchesHypr(key) && Settings.hyprBusy ? " (aguardando o hyprland: confira com status)" : "");'
has "$mq" 'function status(): string {'
has "$(<"$REPO/shell/mare/Settings.qml")" 'readonly property string status: Schema.statusText(hyprBusy, saving, lastError)'
