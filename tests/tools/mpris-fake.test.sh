#!/usr/bin/env bash
# tests/tools/mpris-fake: o player MPRIS falso do bin/mare-media-check
# (issue 20), num D-Bus só deste teste. E o IPC media do Maré, por leitura.
. "$(dirname "$0")/../lib.sh"

fake=$REPO/tests/tools/mpris-fake

t "o player falso responde pelo D-Bus: estado, metadados, pedidos do Maré"
command -v dbus-run-session >/dev/null || { echo "  (sem dbus-run-session: pulado)"; exit 0; }
# O cliente fala pelo Gio (o gdbus é guardado: teste nenhum fala com o D-Bus
# de verdade); aqui o barramento é só deste teste (dbus-run-session).
cat >"$SBX/cliente.py" <<'PY'
from gi.repository import Gio, GLib
c = Gio.bus_get_sync(Gio.BusType.SESSION, None)
def call(iface, method, args=None):
    return c.call_sync("org.mpris.MediaPlayer2.teste", "/org/mpris/MediaPlayer2", iface, method, args, None, 0, 2000, None).unpack()
get = lambda i, p: call("org.freedesktop.DBus.Properties", "Get", GLib.Variant("(ss)", (i, p)))[0]
P = "org.mpris.MediaPlayer2.Player"
print("status", get(P, "PlaybackStatus"))
print("identity", get("org.mpris.MediaPlayer2", "Identity"))
print("title", get(P, "Metadata")["xesam:title"])
call(P, "Seek", GLib.Variant("(x)", (30000000,)))
print("position", get(P, "Position"))
call(P, "Pause")
print("status", get(P, "PlaybackStatus"))
PY
out=$(cd "$SBX" && timeout 20 dbus-run-session -- bash -c '
  mkfifo in; '"$fake"' teste "Teste" <in >saida 2>&1 & exec 3>in
  for _ in $(seq 1 40); do grep -q pronto saida 2>/dev/null && break; sleep 0.1; done
  printf "track Faixa|Artista|Álbum|200|\nplay\n" >&3; sleep 0.3
  python3 cliente.py
  echo quit >&3; sleep 0.2; cat saida')
has "$out" "status Playing"
has "$out" "identity Teste"
has "$out" "title Faixa"
has "$out" "position 30000000"
has "$out" "status Paused"
has "$out" "chamou Seek 30.0"
has "$out" "chamou Pause"

t "o IPC media devolve o player em destaque em JSON e aciona o mesmo que o painel"
mare=$(<"$REPO/shell/mare/Mare.qml")
has "$mare" 'function media(action: string): string {'
for a in 'p.togglePlaying();' 'p.next();' 'p.previous();' 'p.seek(s);'; do has "$mare" "$a"; done
has "$(<"$REPO/bin/mare-media-check")" 'MK_DEV_DBUS=1'
