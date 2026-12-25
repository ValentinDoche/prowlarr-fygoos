#!/bin/bash
# Integration test: install and run the built package the way FygoOS does,
# then check the socket, the localhost port, External access and the desktop
# entry. Used by the release workflow; also runs in WSL.
#   tests/integration.sh [package.fpk]
set -u
APP=prowlarr PREFIX=/app/prowlarr PORT=19696 SHARE=Prowlarr OK="200|302" # 302: Prowlarr login redirect
PKG="${1:-dist/prowlarr.fpk}"
W="$(mktemp -d)"
fails=0 busy=

check() { # name, expected (regex), actual
  if [[ "$3" =~ ^($2)$ ]]; then echo "ok   $1 ($3)"; else echo "FAIL $1: got '$3', want '$2'"; fails=$((fails + 1)); fi
}
code() { curl -s -m 5 -o /dev/null -w '%{http_code}' "$@"; }
sock() { code --unix-socket "$W/app/app.sock" "$@"; }
dump() { echo "--- error file"; cat "$W/err" 2>/dev/null; echo "--- logs"; tail -n 30 "$W"/var/*.log "$W"/var/*.out 2>/dev/null; }
listener() { ss -Hltnp "( sport = :$1 )" 2>/dev/null | sed -n 's/.*pid=\([0-9]*\).*/\1/p' | head -n 1; } # PID on a port
cleanup() {
  [ -n "$busy" ] && kill "$busy" 2>/dev/null
  bash "$W/pkg/cmd/main" stop >/dev/null 2>&1
  # A Prowlarr that restarted in a new process is not in the PID file: stop it
  # too, only if it runs from the test folder.
  local pid; pid="$(listener 49696)"
  if [ -n "$pid" ] && [[ "$(readlink "/proc/$pid/exe")" == "$(readlink -f "$W")"/* ]]; then
    kill "$pid"
    for _ in $(seq 10); do kill -0 "$pid" 2>/dev/null || break; sleep 1; done
    kill -KILL "$pid" 2>/dev/null
  fi
  rm -rf "$W"
}
trap cleanup EXIT

mkdir -p "$W/pkg" "$W/app" "$W/var"
tar -xzf "$PKG" -C "$W/pkg" && tar -xzf "$W/pkg/app.tgz" -C "$W/app" || { echo "FAIL cannot extract $PKG"; exit 1; }
export TRIM_APPDEST="$W/app" TRIM_PKGVAR="$W/var" TRIM_TEMP_LOGFILE="$W/err" TRIM_APPNAME="$APP"
if [ -n "$SHARE" ]; then
  mkdir -p "$W/share/$SHARE"
  export TRIM_DATA_SHARE_PATHS="$W/share/$SHARE"
fi
cp "$W/app/ui/config" "$W/default.config"
lan="$(hostname -I | awk '{print $1}')"
cmd() { bash "$W/pkg/cmd/$1" "${@:2}" >/dev/null 2>&1; echo $?; }

check "no CRLF in cmd/*" 0 "$(grep -l $'\r' "$W"/pkg/cmd/* | wc -l)"
check "cmd/main is executable" yes "$([ -x "$W/pkg/cmd/main" ] && echo yes || echo no)"

# HTTP/1.1 option: what Prowlarr got in its environment when it started.
http1=DOTNET_SYSTEM_NET_HTTP_SOCKETSHTTPHANDLER_HTTP2SUPPORT=false
http2_env() {
  local e; e="$(tr '\0' '\n' 2>/dev/null < "/proc/$(cat "$W/var/prowlarr.pid")/environ")"
  grep -q '^PROWLARR__SERVER__PORT=' <<< "$e" || { echo "no Prowlarr"; return; }
  grep '^DOTNET_SYSTEM_NET_HTTP_SOCKETSHTTPHANDLER_HTTP2SUPPORT=' <<< "$e" || echo unset
}
# No script writes the desktop entry: it stays the window of the package.
entry() { check "$1: desktop entry of the package" yes "$(cmp -s "$W/default.config" "$W/app/ui/config" && echo yes || echo no)"; }
settings() { xargs < "$W/var/settings"; }
stored() { sed -n "s/^$1=//p" "$W/var/settings"; }
pids() { cat "$W/var/prowlarr.pid" "$W/var/gateway.pid" | xargs; }

running() { # programs running from the test folder
  local e n=0
  for e in /proc/[0-9]*/exe; do [[ "$(readlink "$e" 2>/dev/null)" == "$(readlink -f "$W")"/app/* ]] && n=$((n + 1)); done
  echo "$n"
}

check install_callback 0 "$(wizard_port=$PORT wizard_port_access=false cmd install_callback)"
check "settings after the install: no HTTP/1.1 option" "port_access=false port=$PORT" "$(settings)"
entry "install"
r="$(cmd main start)"; check start 0 "$r"; [ "$r" = 0 ] || dump
check status 0 "$(cmd main status)"
check "HTTP/1.1 only, no stored value" "$http1" "$(http2_env)"
sleep 2
check "socket answers" "$OK" "$(sock "http://x$PREFIX/")"
check "localhost port answers" "$OK" "$(code "http://127.0.0.1:$PORT$PREFIX/")"
check "LAN blocked" 000 "$(code "http://$lan:$PORT$PREFIX/")"
check "CSP header" 1 "$(curl -s -m 5 -o /dev/null -D - -H 'Accept: text/html' --unix-socket "$W/app/app.sock" "http://x$PREFIX/" | grep -ci '^content-security-policy:')"
check "the package opens a window" "1 0" "$(grep -c '"type": "iframe"' "$W/default.config") $(grep -c '"type": "url"' "$W/default.config")"

form() { wizard_port=$PORT wizard_port_access=false cmd config_callback; } # the caller sets wizard_http1_only
read -r p g <<< "$(pids)"
check "HTTP/1.1 only, already on" 0 "$(wizard_http1_only=true form)"
check "HTTP/1.1 only, already on: no restart" "$p $g" "$(pids)"
check "HTTP/1.1 only off" 0 "$(wizard_http1_only=false form)"
check "HTTP/1.1 only off: stored" false "$(stored http1_only)"
check "HTTP/1.1 only off: variable" unset "$(http2_env)"
check "HTTP/1.1 only off: only Prowlarr restarted" "yes $g" "$(read -r a b <<< "$(pids)"; [ "$a" != "$p" ] && echo "yes $b")"
check "HTTP/1.1 only off: status" 0 "$(cmd main status)"
p="$(pids)"
check "form without the option" 0 "$(form)"
check "form without the option: still off, no restart" "false $p" "$(stored http1_only) $(pids)"
check "HTTP/1.1 only off: stop" 0 "$(cmd main stop)"
check "HTTP/1.1 only off: start" 0 "$(cmd main start)"
check "HTTP/1.1 only off: variable after a new start" unset "$(http2_env)"
check "HTTP/1.1 only on" 0 "$(wizard_http1_only=true form)"
check "HTTP/1.1 only on: stored" true "$(stored http1_only)"
check "HTTP/1.1 only on: variable" "$http1" "$(http2_env)"
check "HTTP/1.1 only on: status" 0 "$(cmd main status)"
entry "HTTP/1.1 only saved"

# wizard_open_mode: a field of the form up to 3.2.1-4, ignored since.
check "External access on" 0 "$(wizard_port=$PORT wizard_port_access=true wizard_open_mode=tab cmd config_callback)"
check "External access on: old field not stored" "port_access=true port=$PORT http1_only=true" "$(settings)"
entry "External access on"
sleep 6
check "LAN open" "$OK" "$(code "http://$lan:$PORT$PREFIX/")"

# Settings saved by 3.2.1-4 or before have an open_mode line: an upgrade leaves it
# there, without any effect, and the next save of the form drops it.
old_line() { sed -i -e '/^open_mode=/d' -e "/^port=/a open_mode=$1" "$W/var/settings"; }
old_line tab
check "settings of 3.2.1-4" "port_access=true port=$PORT open_mode=tab http1_only=true" "$(settings)"
cp "$W/var/settings" "$W/before"
check "upgrade_callback alone" 0 "$(cmd upgrade_callback)"
check "upgrade_callback alone: settings unchanged" yes "$(cmp -s "$W/before" "$W/var/settings" && echo yes || echo no)"
entry "upgrade_callback alone"
# The whole upgrade, in the order of FygoOS: install_callback runs too, without the
# values of the form. The settings must not change by a single byte.
upgrade() { # name
  cp "$W/var/settings" "$W/before"
  check "$1: stop, scripts, start" "0 0 0 0" "$(cmd main stop) $(TRIM_APP_STATUS=UPGRADE cmd install_callback) $(TRIM_APP_STATUS=UPGRADE cmd upgrade_callback) $(cmd main start)"
  check "$1: settings unchanged" yes "$(cmp -s "$W/before" "$W/var/settings" && echo yes || echo no)"
  check "$1: stop and start" "0 0" "$(cmd main stop) $(cmd main start)"
  check "$1: settings still unchanged" yes "$(cmp -s "$W/before" "$W/var/settings" && echo yes || echo no)"
  entry "$1"
}
check "HTTP/1.1 only is in the settings" true "$(stored http1_only)"
upgrade "upgrade with the option on"
sed -i 's/^http1_only=.*/http1_only=false/' "$W/var/settings"
upgrade "upgrade with the option off"
check "upgrade with the option off: variable" unset "$(http2_env)"
check "first save after an upgrade" 0 "$(wizard_port=$PORT wizard_port_access=true cmd config_callback)"
check "first save after an upgrade: only the old line is gone" yes "$(grep -v '^open_mode=' "$W/before" | cmp -s - "$W/var/settings" && echo yes || echo no)"
entry "first save after an upgrade"
sed -i '/^http1_only=/d' "$W/var/settings"
old_line window
check "settings of 3.2.1-3" "port_access=true port=$PORT open_mode=window" "$(settings)"
upgrade "upgrade from 3.2.1-3"
check "upgrade from 3.2.1-3: variable" "$http1" "$(http2_env)"
# Same without TRIM_APP_STATUS, if FygoOS gives the values of the old form.
check "old form saved again" 0 "$(wizard_port=$PORT wizard_port_access=true wizard_open_mode=tab cmd install_callback)"
check "old form saved again: only the old line is gone" yes "$(grep -v '^open_mode=' "$W/before" | cmp -s - "$W/var/settings" && echo yes || echo no)"
entry "old form saved again"
check "install form with the option" "0 false" "$(wizard_port=$PORT wizard_port_access=true wizard_http1_only=false cmd install_callback) $(stored http1_only)"

check "External access off" 0 "$(wizard_port=$PORT wizard_port_access=false wizard_open_mode=tab cmd config_callback)"
check "External access off: old field not stored" "port_access=false port=$PORT http1_only=false" "$(settings)"
entry "External access off"
sleep 6
check "LAN closed again" 000 "$(code "http://$lan:$PORT$PREFIX/")"

check "port 80 refused" 1 "$(wizard_port=80 cmd config_callback)"
echo keep > "$W/target"
mv "$W/var/settings" "$W/settings.bak" && ln -s "$W/target" "$W/var/settings"
check "symlinked settings refused" 1 "$(wizard_port=$PORT cmd config_callback)"
check "symlink target untouched" keep "$(cat "$W/target")"
rm -f "$W/var/settings" && mv "$W/settings.bak" "$W/var/settings"

# Prowlarr restarts itself (after some settings changes) inside the same process.
# If upstream changes that, prowlarr.pid goes stale and status reports it stopped.
api="http://127.0.0.1:$PORT$PREFIX/api/v1/system"
key() { sed -n 's:.*<ApiKey>\(.*\)</ApiKey>.*:\1:p' "$W/share/$SHARE/config.xml" 2>/dev/null; }
started() { curl -s -m 5 -H "X-Api-Key: $(key)" "$api/status" | sed -n 's/.*"startTime": *"\([^"]*\)".*/\1/p'; }
for _ in $(seq 60); do before="$(started)"; [ -n "$before" ] && break; sleep 1; done
pid="$(listener 49696)"
check "PID file before the restart" "[0-9]+" "$(cat "$W/var/prowlarr.pid")"
check "Prowlarr is the PID in the file" "$(cat "$W/var/prowlarr.pid")" "$pid"
check "restart through the API" "20[0-9]" "$(code -X POST -H "X-Api-Key: $(key)" "$api/restart")"
for _ in $(seq 90); do after="$(started)"; [ -n "$after" ] && [ "$after" != "$before" ] && break; sleep 1; done
check "Prowlarr restarted" yes "$([ -n "$before" ] && [ -n "$after" ] && [ "$after" != "$before" ] && echo yes || echo no)"
check "same process after the restart" "$pid" "$(listener 49696)"
check "PID file after the restart" "$pid" "$(cat "$W/var/prowlarr.pid")"
check "status after the restart" 0 "$(cmd main status)"

check stop 0 "$(cmd main stop)"
check "status after stop" 3 "$(cmd main status)"
check "socket removed" no "$([ -e "$W/app/app.sock" ] && echo yes || echo no)"
check "HTTP/1.1 only changed while stopped" 0 "$(wizard_http1_only=false form)"
check "changed while stopped: stored, not started" "false, port free" "$(stored http1_only), port $(listener 49696 | grep . || echo free)"
check "HTTP/1.1 only back on" 0 "$(wizard_http1_only=true form)"

# FygoOS may stop and start the app while config_callback restarts Prowlarr: one
# at a time, never two Prowlarr on the same data.
saving() { # change the option in the background, come back during the restart
  wizard_http1_only="$1" form > "$W/saving" & saving=$!
  for _ in $(seq 100); do [ "$(stored http1_only)" = "$1" ] && break; sleep 0.1; done
  sleep 0.3
}
saved() { wait "$saving"; cat "$W/saving"; }
one_each() { # Prowlarr and the gateway run once, with the right PID files
  [ "$(running)" = 2 ] && [ "$(cat "$W/var/prowlarr.pid")" = "$(listener 49696)" ] && [ "$(cmd main status)" = 0 ] && echo yes || echo no
}
hold() { exec 8< "$W/var"; flock -w 5 8 || check "the lock is free" yes no; } # as another start, stop or restart does
release() { exec 8<&-; }

check "overlap: start" 0 "$(cmd main start)"
check "the programs do not hold the lock" 0 "$(find $(pids | sed 's:[0-9]*:/proc/&/fd:g') -lname "$(readlink -f "$W/var")" | wc -l)"
old="$(listener 49696)"
saving false
check "start during a restart" 0 "$(cmd main start)"
check "start during a restart: waited for the new Prowlarr" "yes unset" "$([ "$(listener 49696)" != "$old" ] && one_each) $(http2_env)"
check "start during a restart: settings saved" 0 "$(saved)"
check "start during a restart: one of each" yes "$(one_each)"
saving true
check "stop and start during a restart" "0 0" "$(cmd main stop) $(cmd main start)"
check "stop and start during a restart: settings saved" 0 "$(saved)"
check "stop and start during a restart: one of each" yes "$(one_each)"
check "stop and start during a restart: variable" "$http1" "$(http2_env)"
saving false
check "stop during a restart" 0 "$(cmd main stop)"
check "stop during a restart: settings saved" 0 "$(saved)"
check "stop during a restart: nothing runs" 0 "$(running)"
check "overlap: start again" 0 "$(cmd main start)"
p="$(pids)"
check "restart with nothing to change" 0 "$(cmd main restart-prowlarr)"
check "restart with nothing to change: no restart" "$p" "$(pids)"
sed -i 's/^http1_only=.*/http1_only=true/' "$W/var/settings"
cmd main stop > "$W/stopping" & stopping=$!
sleep 0.3
check "restart during a stop" 0 "$(cmd main restart-prowlarr)"
wait "$stopping"
check "restart during a stop: nothing runs" "0 0" "$(cat "$W/stopping") $(running)"
hold
cmd main start 8<&- > "$W/starting" & starting=$!
sleep 3
check "start waits for its turn" 0 "$(running)"
release; wait "$starting"
check "start waits for its turn, then starts" "0 yes" "$(cat "$W/starting") $(one_each)"
hold
check "stop with a lock that is never released" 0 "$(cmd main stop 8<&-)"
check "stop with a lock that is never released: nothing runs" 0 "$(running)"
release
mkdir "$W/noflock" && ln -s /usr/sbin/* "$W/noflock" 2>/dev/null; ln -sf /usr/bin/* "$W/noflock"; rm -f "$W/noflock/flock"
check "without flock: start, status, stop" "0 0 0" "$(PATH="$W/noflock"; command -v flock; echo "$(cmd main start) $(cmd main status) $(cmd main stop)")"
check "without flock: nothing runs" 0 "$(running)"

# Shared folder missing (lost disk, unmounted volume): no start on an empty
# database, unless Prowlarr's data has always been in the app's own folder.
refused() { # name
  rm -f "$W/err"
  check "$1: start refused" 1 "$(cmd main start)"
  check "$1: message" 1 "$(grep -c '^Prowlarr did not start because its shared folder is missing or cannot be opened\. .*uninstall Prowlarr and install it again\.$' "$W/err")"
  check "$1: nothing runs" 0 "$(running)"
}
marker() { [ -f "$W/var/data-in-share" ] && echo yes || echo no; }
data_arg() { tr '\0' '\n' 2>/dev/null < "/proc/$(cat "$W/var/prowlarr.pid")/cmdline" | sed -n 's/^-data=//p'; }
fresh_var() { # stop first: without its PID file, an app started by mistake would stay
  cmd main stop >/dev/null
  rm -rf "$W/var" && cp -r "$W/var.bak" "$W/var"
}
check "start on the share leaves the marker" yes "$(marker)"
mv "$W/share" "$W/share.off" && cp -r "$W/var" "$W/var.bak"
refused "no share"
check "no share: no data created" "" "$(ls "$W/var" | grep -E '^(config\.xml|prowlarr\.db)$')"
check "no share: status" 3 "$(cmd main status)"
check "no share: stop" 0 "$(cmd main stop)"
cp "$W/share.off/$SHARE/config.xml" "$W/share.off/$SHARE/prowlarr.db" "$W/var/"
refused "no share, marker, old data in the app folder"
fresh_var; rm -f "$W/var/data-in-share"
refused "no share, no marker, no data"
for f in config.xml prowlarr.db; do # each file alone is enough
  fresh_var; rm -f "$W/var/data-in-share"
  cp "$W/share.off/$SHARE/$f" "$W/var/"
  r="$(cmd main start)"; check "no share, no marker, $f in the app folder: start" 0 "$r"; [ "$r" = 0 ] || dump
  check "$f in the app folder: used" "$W/var" "$(data_arg)"
  check "$f in the app folder: no marker" no "$(marker)"
  check "$f in the app folder: status" 0 "$(cmd main status)"
  check "$f in the app folder: stop" 0 "$(cmd main stop)"
  check "$f in the app folder: stopped" 0 "$(running)"
done
# Installed again: the share is back, empty, and an old marker may still be there.
fresh_var; mkdir -p "$W/share/$SHARE"
check "new share, old marker: start" 0 "$(cmd main start)"
check "new share, old marker: share used" "$W/share/$SHARE" "$(data_arg)"
check "new share, old marker: stop" 0 "$(cmd main stop)"
rm -rf "$W/share" && mv "$W/share.off" "$W/share"
# safe_write refuses a symlink: the marker cannot be written.
fresh_var; rm -f "$W/var/data-in-share"; ln -s "$W/nowhere" "$W/var/data-in-share"
check "marker not writable: start" 0 "$(cmd main start)"
check "marker not writable: not written" no "$(marker)"
check "marker not writable: stop" 0 "$(cmd main stop)"
fresh_var; rm -rf "$W/var.bak"

# With the app stopped, so that only the rule on the internal port can refuse it.
check "internal port is free" "" "$(listener 49696)"
check "internal port refused" 1 "$(wizard_port=49696 cmd config_callback)"
other=$((PORT + 1))
perl -MIO::Socket::INET -e '$s = IO::Socket::INET->new(Listen => 1, LocalAddr => "127.0.0.1", LocalPort => shift) or exit 1; sleep 120' "$other" &
busy=$!
for _ in $(seq 10); do [ -n "$(listener "$other")" ] && break; sleep 1; done
check "another process holds the port" "$busy" "$(listener "$other")"
check "busy port refused" 1 "$(wizard_port=$other cmd config_callback)"
check "refused ports not saved" "$PORT" "$(sed -n 's/^port=//p' "$W/var/settings")"
kill "$busy"; wait "$busy" 2>/dev/null; busy=
check "same port accepted once free" 0 "$(wizard_port=$other cmd config_callback)"
entry "after all the saves"

# The script only deletes under /vol* and /var/apps/*, so nothing is deleted here
# whatever the choice. Its messages tell the choices apart: none when the data is
# kept, one refusal per folder (app folder, shared folder) when it is not.
files() { (cd "$W" && find var share -type f | sort | xargs -d '\n' sha256sum); }
kept="$(files)"
uninstall() { wizard_delete_data="$1" bash "$W/pkg/cmd/uninstall_callback" 2>"$W/uninstall.err" >/dev/null; echo $?; }
intact() { [ -s "$W/share/$SHARE/config.xml" ] && [ -s "$W/share/$SHARE/prowlarr.db" ] && [ -s "$W/var/settings" ] && [ "$(files)" = "$kept" ] && echo yes || echo no; }
check "uninstall_callback, keep data" 0 "$(uninstall false)"
check "keep data: no message" "" "$(cat "$W/uninstall.err")"
check "keep data: data intact" yes "$(intact)"
check "uninstall_callback, delete data" 0 "$(uninstall true)"
check "delete data: refused outside a volume" 2 "$(grep -c '^Unexpected data folder, nothing deleted: ' "$W/uninstall.err")"
check "delete data: data intact" yes "$(intact)"
mv "$W/share" "$W/share.off"
check "uninstall_callback, delete data, no share" 0 "$(uninstall true)"
check "no share: says so, one refusal" "1 1" "$(grep -c '^Prowlarr shared folder not found' "$W/uninstall.err") $(grep -c "^Unexpected data folder, nothing deleted: $(readlink -f "$W")/var$" "$W/uninstall.err")"
mv "$W/share.off" "$W/share"
check "no share: data intact" yes "$(intact)"

if [ "$fails" -eq 0 ]; then echo "All checks passed."; else echo "$fails check(s) failed."; exit 1; fi
