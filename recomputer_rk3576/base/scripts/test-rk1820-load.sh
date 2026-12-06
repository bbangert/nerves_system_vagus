#!/bin/sh
#
# Runs rootfs_overlay/usr/sbin/rk1820-load against a fake sysfs, uptime and
# kmsg with stub modprobe and sleep.
#
# Usage: scripts/test-rk1820-load.sh [shell]   (default: sh)

set -eu

DIR=$(cd "$(dirname "$0")/.." && pwd)
HOOK=$DIR/rootfs_overlay/usr/sbin/rk1820-load
SHELL_UNDER_TEST=${1:-sh}
REAL_SLEEP=$(command -v sleep)

T=$(mktemp -d)
trap 'rm -rf "$T"' EXIT
failures=0

fail() {
    echo "FAIL: $*" >&2
    failures=$((failures + 1))
}

# Every stub sleep advances the fake uptime by a second and, while $T/hold
# exists without $T/sleep-gate, blocks: the background loop is then provably
# still running after the hook has returned. A loop that outlives any sane
# deadline is killed, so a missing deadline fails the test instead of hanging.
mkdir "$T/bin"
cat >"$T/bin/sleep" <<EOF
#!/bin/sh
echo x >>"$T/sleeps"
if [ "\$(grep -c . "$T/sleeps")" -gt 100 ]; then kill "\$PPID"; exit 0; fi
read -r up _ <"$T/uptime"
echo "\$((\${up%%.*} + 1)).00 0.00" >"$T/uptime"
while [ -e "$T/hold" ] && [ ! -e "$T/sleep-gate" ]; do "$REAL_SLEEP" 0.05; done
EOF
cat >"$T/bin/modprobe" <<EOF
#!/bin/sh
echo "\$*" >>"$T/modprobe.log"
[ ! -e "$T/modprobe-fails" ] || { echo "stub failure" >&2; exit 1; }
EOF
chmod +x "$T/bin/sleep" "$T/bin/modprobe"

reset() {
    rm -rf "$T/sys" "$T/sleeps" "$T/modprobe.log" "$T/kmsg" "$T/hold" \
        "$T/sleep-gate" "$T/modprobe-fails"
    mkdir -p "$T/sys/sys/bus/pci/devices"
    echo "2.50 4.00" >"$T/uptime"
    : >"$T/kmsg"
}

add_pci() {
    d=$T/sys/sys/bus/pci/devices/$1
    mkdir -p "$d"
    echo "$2" >"$d/vendor"
    echo "$3" >"$d/device"
}

count() {
    if [ -e "$1" ]; then grep -c . "$1" || true; else echo 0; fi
}

# Holding the extra fd open makes the command substitution wait for the
# hook's background loop too, since it inherits that fd.
run_hook() {
    status=$(
        PATH="$T/bin:$PATH" SYSFS_ROOT="$T/sys" UPTIME="$T/uptime" \
            KMSG="$T/kmsg" MODPROBE=modprobe \
            "$SHELL_UNDER_TEST" "$HOOK" 3>&1 >/dev/null 2>&1 && echo 0 || echo $?
    )
}

wait_for() {
    i=0
    while ! [ "$(count "$1")" -ge "$2" ]; do
        i=$((i + 1))
        [ "$i" -le 200 ] || return 1
        "$REAL_SLEEP" 0.05
    done
}

reset
add_pci 0000:00:00.0 0x1d87 0x3576
add_pci 0000:01:00.0 0x1d87 0x182a
run_hook
[ "$status" = 0 ] || fail "card present: exit $status"
[ "$(count "$T/modprobe.log")" = 1 ] || fail "card present: modprobe ran $(count "$T/modprobe.log") times, expected 1"
[ "$(cat "$T/modprobe.log" 2>/dev/null)" = pcie-rkep ] || fail "card present: modprobe args '$(cat "$T/modprobe.log" 2>/dev/null)'"
[ "$(count "$T/sleeps")" = 0 ] || fail "card present: slept before loading"

reset
run_hook
[ "$status" = 0 ] || fail "no PCI devices: exit $status"
[ "$(count "$T/modprobe.log")" = 0 ] || fail "no PCI devices: modprobe ran"
sleeps=$(count "$T/sleeps")
[ "$sleeps" = 28 ] || fail "no PCI devices: waited $sleeps s from uptime 2 s, expected to stop at 30 s"

reset
add_pci 0000:00:00.0 0x1d87 0x3576
add_pci 0001:01:00.0 0x144d 0x182a
run_hook
[ "$(count "$T/modprobe.log")" = 0 ] || fail "other devices only: modprobe ran"

reset
echo "45.00 80.00" >"$T/uptime"
run_hook
[ "$(count "$T/sleeps")" = 0 ] || fail "past the deadline: still waited"
[ "$(count "$T/modprobe.log")" = 0 ] || fail "past the deadline: modprobe ran"

reset
add_pci 0000:01:00.0 0x1d87 0x182a
: >"$T/modprobe-fails"
run_hook
[ "$status" = 0 ] || fail "modprobe failure: exit $status"
grep -q '^rk1820-load: modprobe pcie-rkep failed: stub failure$' "$T/kmsg" ||
    fail "modprobe failure: kmsg has '$(cat "$T/kmsg")'"

# Card enumerates late: the hook must return at once, then load it.
reset
: >"$T/hold"
if PATH="$T/bin:$PATH" SYSFS_ROOT="$T/sys" UPTIME="$T/uptime" KMSG="$T/kmsg" \
    MODPROBE=modprobe timeout 5 "$SHELL_UNDER_TEST" "$HOOK" >/dev/null 2>&1; then
    wait_for "$T/sleeps" 1 || fail "late card: the loop never slept"
    [ "$(count "$T/modprobe.log")" = 0 ] || fail "late card: modprobe ran before the card appeared"
    add_pci 0000:01:00.0 0x1d87 0x182a
    : >"$T/sleep-gate"
    wait_for "$T/modprobe.log" 1 || fail "late card: modprobe never ran"
    "$REAL_SLEEP" 0.2
    [ "$(count "$T/modprobe.log")" = 1 ] || fail "late card: modprobe ran $(count "$T/modprobe.log") times"
else
    fail "late card: the hook blocked or failed instead of returning at once"
    : >"$T/sleep-gate"
fi

if [ "$failures" -ne 0 ]; then
    echo "test-rk1820-load: $failures failure(s)" >&2
    exit 1
fi
echo "test-rk1820-load: OK ($SHELL_UNDER_TEST)"
