#!/usr/bin/env bash
# Regression checks for ~/bin/asroot and ~/bin/sudo-askpass, run by `just test`
# (docs/adr/0134-agent-root-asroot.md). No root, real sudo, herdr or tmux is touched:
# sudo and tmux are stubs, the popup runs on a pty.
set -u

ASROOT=${ASROOT:-$HOME/bin/asroot}
ASKPASS=${ASKPASS:-$HOME/bin/sudo-askpass}
T=$(mktemp -d) || exit 1
trap 'rm -rf "$T"' EXIT
mkdir "$T/bin" "$T/rt"
fails=0 n=0

ok() { n=$((n + 1)); [[ "$2" == "$3" ]] || { fails=$((fails + 1)); printf 'FAIL %s\n  want: %q\n  got:  %q\n' "$1" "$2" "$3"; }; }

# --- command display: what the person is shown ---------------------------------------------
SUDO_ASKPASS_LIB=1 source "$ASKPASS"
show() { build_cmd "$@"; printf '%s' "$cmd"; }
ok "plain args" "apt-get install -y 'a b' 'it'\\''s'" "$(show -A -- apt-get install -y 'a b' "it's")"
ok "control chars" "rm \$'a\\tb'" "$(show -A -- rm $'a\tb')"
ok "empty arg" "echo ''" "$(show -A -- echo '')"
ok "sudo option stays visible" "-s rm x" "$(show -A -s rm x)"
ok "-c script block" $'bash -c\necho hi; id' "$(show -A -- bash -c 'echo hi; id')"
ok "-c with extra arg stays quoted" "bash -c 'echo hi' extra" "$(show -A -- bash -c 'echo hi' extra)"
ok "bidi dropped" "echo 'xy'" "$(show -A -- echo $'x\xe2\x80\xaey')"
ok "control char in -c script replaced" $'bash -c\na?b' "$(show -A -- bash -c $'a\eb')"
ok "dollar, glob and tilde quoted" "echo '\$HOME' '*' '~'" "$(show -A -- echo '$HOME' '*' '~')"
ok "C1 control shown as an escape" "echo \$'\\302\\233'" "$(show -A -- echo $'\xc2\x9b')"
ok "C1 control dropped from a script block" $'bash -c\nab' "$(show -A -- bash -c $'a\xc2\x9bb')"
ok "no argv" "(command unknown)" "$(show)"

# --- asroot: option rejection and the Ctrl+Y window, with a stub sudo -----------------------
cat >"$T/sudo" <<'EOF'
#!/usr/bin/env bash
# -n: the post-command grant probe; -A: the approval, which signals asroot (its parent) when MARK=1.
if [[ "$1" == -n ]]; then echo grant >>"$LOG"; exit 0; fi
shift 2
[[ "${MARK:-}" == 1 || "${MARK:-}" == 2 ]] && kill -USR1 "$PPID"
[[ "${MARK:-}" == 2 ]] && sleep 0.2 && kill -USR2 "$PPID"   # a retry popup answered without Ctrl+Y
"$@"
EOF
chmod +x "$T/sudo"
sed "s#/usr/bin/sudo#$T/sudo#g; s#^YOLO_GRANT=.*#YOLO_GRANT=$T/sudo#" "$ASROOT" >"$T/asroot"
chmod +x "$T/asroot"
# No test may reach the live session: its variables are dropped and the dialog commands stubbed to fail.
mkdir "$T/stub"
for c in pkexec omarchy-shell notify-send; do printf '#!/bin/sh\necho "live %s reached" >&2\nexit 99\n' "$c" >"$T/stub/$c"; done
chmod +x "$T/stub/"*
run() {
  setsid -w env -u HERDR_PANE_ID -u HERDR_SOCKET_PATH -u TMUX -u TMUX_PANE -u XDG_SESSION_ID -u SSH_CONNECTION \
    PATH="$T/stub:$PATH" LOG="$T/log" "$@" </dev/null 2>&1
  echo "rc=$?"
}
grants() { [[ -f "$T/log" ]] && wc -l <"$T/log" || echo 0; }

ok "leading option rejected" $'asroot: the command must not start with \'-\': -s\nrc=2' "$("$ASROOT" -s rm x 2>&1; echo "rc=$?")"
ok "option after -- rejected" $'asroot: the command must not start with \'-\': -u\nrc=2' "$("$ASROOT" -- -u root id 2>&1; echo "rc=$?")"
ok "VAR=value first rejected" $'asroot: the command must not start with VAR=value: LD_PRELOAD=/x.so\nrc=2' "$("$ASROOT" LD_PRELOAD=/x.so true 2>&1; echo "rc=$?")"
ok "--yolo out of range" $'asroot: --yolo takes 1s to 60m, or off\nrc=2' "$("$ASROOT" --yolo 61m 2>&1; echo "rc=$?")"
ok "no terminal, no reason: rejected" "rc=2" "$(run "$T/asroot" true | tail -1)"
ok "no terminal, blank reason: rejected" "rc=2" "$(run "$T/asroot" -m ' ' true | tail -1)"
rm -f "$T/log"
ok "no Ctrl+Y: no grant" "rc=0" "$(run MARK=0 "$T/asroot" -m why true)"
ok "no Ctrl+Y: grant calls" 0 "$(grants)"
ok "Ctrl+Y and success: window" $'asroot: yolo open for 5m\nrc=0' "$(run MARK=1 "$T/asroot" -m why true)"
ok "Ctrl+Y and success: grant calls" 1 "$(grants)"
ok "Ctrl+Y but failure: exit code kept, no window" 7 "$(run MARK=1 "$T/asroot" -m why sh -c 'exit 7' | sed -n 's/^rc=//p')"
ok "Ctrl+Y but failure: grant calls" 1 "$(grants)"
ok "Ctrl+Y then a later plain answer: no window" "rc=0" "$(run MARK=2 "$T/asroot" -m why true)"
ok "plain answer last: grant calls unchanged" 1 "$(grants)"

# --- asroot at the desk: the reason reaches polkit's dialog, or a toast without Omarchy's shell ---
mkdir "$T/desk"
printf '#!/bin/sh\n[ "$2" = 9 ] && echo yes || echo no\n' >"$T/desk/loginctl"
printf '#!/bin/sh\ncat "$MUX" 2>/dev/null\n' >"$T/desk/tmux"
printf '#!/bin/sh\necho "pkexec|$*"\n' >"$T/desk/pkexec"
printf '#!/bin/sh\n[ -z "$NOSHELL" ] || exit 1\nprintf "%%s|" "$@" >>"$LABEL"\n' >"$T/desk/omarchy-shell"
printf '#!/bin/sh\nprintf "%%s|" toast "$@" >>"$LABEL"\n' >"$T/desk/notify-send"
chmod +x "$T/desk/"*
desk() { rm -f "$T/label"; run env -u SSH_CONNECTION -u HERDR_PANE_ID -u TMUX XDG_SESSION_ID=1 PATH="$T/desk:$PATH" LABEL="$T/label" "$@"; }
ok "desk: pkexec gets the command alone" $'pkexec|pacman -S a b\nrc=0' "$(desk "$T/asroot" -m $'install\nit' pacman -S 'a b')"
ok "desk: reason labels that command line" "omarchy.polkit|expect|pacman -S a b|Agent: install it|" "$(cat "$T/label")"
ok "desk: toast when the shell is unreachable" $'pkexec|id\nrc=0' "$(desk NOSHELL=1 "$T/asroot" -m why id)"
ok "desk: toast carries the reason" "toast|Agent wants root|why|" "$(cat "$T/label")"

ok "desk: --tty skips the dialog" $'hi\nrc=0' "$(desk "$T/asroot" --tty -m why echo hi)"

# --- which client the person is at: stub ss, real processes as clients ----------------------
# The herdr server is this shell, so the nested case can find it by ancestry.
cat >"$T/desk/ss" <<'EOF'
#!/bin/sh
case "$1" in -xl*) cat "$SS.listen" 2>/dev/null ;; *) cat "$SS.conn" ;; esac
EOF
chmod +x "$T/desk/ss"
clients=()
client() { # environment...; sets pid
  env -i "$@" sleep 60 &
  pid=$!
  clients+=("$pid")
}
attach() { # socket, client pids...
  local sock=$1 p; shift
  for p; do
    echo "u_str ESTAB 0 0 $sock 1$p * 2$p users:((\"herdr\",pid=$$,fd=1))"
    echo "u_str ESTAB 0 0 * 2$p * 1$p users:((\"herdr\",pid=$p,fd=1))"
  done
}
client XDG_SESSION_ID=1; at_desk=$pid
client XDG_SESSION_ID=1 SSH_CONNECTION=x; over_ssh=$pid
client XDG_SESSION_ID=9; remote_login=$pid
sleep 0.2
pane() { desk HERDR_PANE_ID=w1:p1 HERDR_SOCKET_PATH="$T/$1.sock" HERDR_BIN_PATH=/bin/false SS="$T/ss" MUX="$T/mux" "${@:2}"; }
terminal=$'hi\nrc=0' dialog=$'pkexec|echo hi\nrc=0'
attach "$T/herdr-client.sock" "$at_desk" "$over_ssh" >"$T/ss.conn"
ok "any SSH client: terminal" "$terminal" "$(pane herdr "$T/asroot" -m why echo hi)"
attach "$T/herdr-client.sock" "$at_desk" >"$T/ss.conn"
ok "desk clients only: dialog, whatever the server inherited" "$dialog" "$(pane herdr SSH_CONNECTION=x "$T/asroot" -m why echo hi)"
attach "$T/herdr-client.sock" "$remote_login" >"$T/ss.conn"
ok "the client's login session is the one asked about" "$terminal" "$(pane herdr "$T/asroot" -m why echo hi)"
: >"$T/ss.conn"
ok "no client attached: the pane's own environment" "$terminal" "$(pane herdr SSH_CONNECTION=x "$T/asroot" -m why echo hi)"
echo "$over_ssh" >"$T/mux"
ok "tmux client over SSH: terminal" "$terminal" "$(desk TMUX=sock,1,0 TMUX_PANE=%1 MUX="$T/mux" "$T/asroot" -m why echo hi)"
attach "$T/herdr-client.sock" "$at_desk" >"$T/ss.conn"
ok "tmux inside herdr: its SSH client counts" "$terminal" "$(pane herdr TMUX=sock,1,0 TMUX_PANE=%1 "$T/asroot" -m why echo hi)"
{ attach "$T/inner-client.sock" "$at_desk"; attach "$T/outer/herdr-client.sock" "$over_ssh"; } >"$T/ss.conn"
echo "u_str LISTEN 0 9 $T/outer/herdr-client.sock 1 * 0 users:((\"herdr\",pid=$$,fd=1))" >"$T/ss.listen"
ok "nested session: an outer SSH client counts" "$terminal" "$(pane inner "$T/asroot" -m why echo hi)"
kill "${clients[@]}"
ok "nothing may follow --yolo" $'asroot: --yolo and its length go last\nrc=2' "$("$ASROOT" --yolo 5m --tty 2>&1; echo "rc=$?")"

# --- popup parent: arguments handed to the popup, and the Ctrl+Y signal ---------------------
cat >"$T/bin/tmux" <<'EOF'
#!/usr/bin/env bash
case "$*" in
  *session_attached*) echo 1 ;; *window_width*) echo "200 50" ;; *window_name*) echo w ;;
  new-pane*) for a in "$@"; do
      [[ "$a" == SUDO_ASKPASS_* ]] && echo "$a" >>"$LOG.args"
      [[ "$a" == SUDO_ASKPASS_REPLY=* ]] && echo "$ANSWER" >"${a#*=}"
    done ;;
esac
exit 0
EOF
chmod +x "$T/bin/tmux"
cat >"$T/bin/herdr" <<'EOF2'
#!/usr/bin/env bash
# The CLI fallback of the popup open: record each --env, answer through the reply path.
[[ "$*" == *"plugin pane open"* ]] || exit 0
echo "$*" >>"$LOG.herdr"
while (($#)); do
  if [[ "$1" == --env ]]; then
    echo "$2" >>"$LOG.args"
    [[ "$2" == SUDO_ASKPASS_REPLY=* ]] && echo "$ANSWER" >"${2#*=}"
    shift
  fi
  shift
done
exit 0
EOF2
chmod +x "$T/bin/herdr"
# outer plays asroot (a trap on USR1), its child plays sudo, whose child is the helper
cat >"$T/outer.sh" <<'EOF'
trap 'echo got-usr1' USR1
trap 'echo got-usr2' USR2
export ASROOT_PID=${FAKE_PID:-$$} ASROOT_YOLO_SECS=300
bash -c "bash $ASKPASS | sed 's/^/pw=/'; true"
EOF
parent() {
  rm -f "$T/log.args"
  env -u HERDR_PANE_ID -u HERDR_SOCKET_PATH XDG_RUNTIME_DIR="$T/rt" PATH="$T/bin:$PATH" TMUX=x TMUX_PANE=%1 LOG="$T/log" \
    SUDO_ASKPASS_TIMEOUT=5 ASKPASS="$ASKPASS" timeout 20 env "$@" bash "$T/outer.sh" 2>&1
}
ok "ok answer: password out, plain-answer signal" $'pw=pw1\ngot-usr2' "$(parent ANSWER='ok pw1' | sort -r)"
ok "cancel: no password" "" "$(parent ANSWER=cancel)"
ok "yolo answer: password out, signal" $'pw=pw2\ngot-usr1' "$(parent ANSWER='yolo pw2' | sort -r)"
parent ANSWER='ok p' >/dev/null
args=$(<"$T/log.args")
ok "every popup argument is KEY=VALUE" 0 "$(grep -vc '^SUDO_ASKPASS_[A-Z_]*=' <<<"$args")"
ok "reply path passed once" 1 "$(grep -c '^SUDO_ASKPASS_REPLY=' <<<"$args")"
ok "Ctrl+Y offered to asroot's sudo" 1 "$(grep -c '^SUDO_ASKPASS_YOLO_SECS=300$' <<<"$args")"
# The herdr path adds the waiting-flag argument, the one that once glued itself to the reply path.
parent_herdr() { parent HERDR_PANE_ID=w1:p1 HERDR_BIN_PATH="$T/bin/herdr" "$@"; }
ok "herdr path: password out" $'pw=pw3\ngot-usr2' "$(parent_herdr ANSWER='ok pw3' | sort -r)"
args=$(<"$T/log.args")
ok "herdr path: every argument is KEY=VALUE" 0 "$(grep -vc '^SUDO_ASKPASS_[A-Z_]*=' <<<"$args")"
ok "herdr path: reply and flag passed once each" "1 1" "$(grep -c '^SUDO_ASKPASS_REPLY=' <<<"$args") $(grep -c '^SUDO_ASKPASS_FLAG=.*/asroot-waiting/w1:p1$' <<<"$args")"
rm -f "$T/log.herdr"
parent_herdr ANSWER='ok p' TMUX="x,$$,0" >/dev/null
ok "tmux among the ancestors: its pane, not herdr's popup" "1 0" "$(grep -c '^SUDO_ASKPASS_REPLY=' "$T/log.args") $([[ -f "$T/log.herdr" ]] && echo 1 || echo 0)"
parent ANSWER='ok p' FAKE_PID=1 >/dev/null
ok "Ctrl+Y not offered when sudo's parent is not that asroot" 0 "$(grep -c YOLO_SECS "$T/log.args" 2>/dev/null)"

# --- popup keys, on a pty ----------------------------------------------------------------------
ptyrun() { # keys, then prints the reply
  python3 -I - "$T" "$ASKPASS" "$1" <<'EOF'
import base64, os, pty, select, sys, time
t, askpass, keys = sys.argv[1:4]
fifo = t + "/reply"
if not os.path.exists(fifo): os.mkfifo(fifo)
rf = os.open(fifo, os.O_RDWR | os.O_NONBLOCK)
env = dict(os.environ, SUDO_ASKPASS_REPLY=fifo, SUDO_ASKPASS_CMD=base64.b64encode(b"echo hi").decode(),
           SUDO_ASKPASS_YOLO_SECS="300")
flag = os.environ.get("TFLAG")
if flag: env["SUDO_ASKPASS_FLAG"] = flag
pid, fd = pty.fork()
if pid == 0: os.execvpe("bash", ["bash", askpass, "--prompt"], env)
def drain():
    out = b""
    while select.select([fd], [], [], 0.2)[0]:
        try: out += os.read(fd, 65536)
        except OSError: break
    return out
drain(); time.sleep(1)  # the popup drops keys typed before it appeared
during = os.path.exists(flag) and open(flag).read().strip() == str(pid) if flag else None
out = b""
for chunk in keys.encode().decode("unicode_escape").encode("latin-1").split(b"|"):
    os.write(fd, chunk); time.sleep(0.15); out += drain()
time.sleep(0.3)
try: print(os.read(rf, 100).decode().strip())
except BlockingIOError: print("none")
print(out.count(b"\r\x1b[K"), "redraws")
if flag: print("flag during:", during, "after:", os.path.exists(flag))
EOF
}
# The prompt is drawn once on entry and once per toggle, never per key; each draw clears two lines.
ok "Ctrl+Y anywhere, backspace" $'yolo abd\n4 redraws' "$(ptyrun 'ab|\x19|c|\x7f|d|\r')"
ok "arrow and delete keys swallowed" $'ok abc\n2 redraws' "$(ptyrun 'ab|\x1b[3~|\x1b[A|c|\r')"
mkdir -p "$T/rt/asroot-waiting"
ok "waiting flag lives with the popup" $'cancel\n2 redraws\nflag during: True after: False' "$(TFLAG="$T/rt/asroot-waiting/w1:p1" ptyrun '\x03')"
ok "Ctrl+C refuses" $'cancel\n2 redraws' "$(ptyrun '\x03')"

((fails == 0)) && echo "asroot: $n checks passed" || { echo "asroot: $fails of $n checks failed"; exit 1; }
