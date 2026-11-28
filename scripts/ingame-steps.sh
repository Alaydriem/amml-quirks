# The steps of quirks' in-game run, for amml's runner (docs/ingame.md in amml). scripts/ingame.sh calls the runner
# twice and sets QUIRKS_RUN: a is the shipped build (the keep-alive fires), b is the test-no-keep-alive build (no input
# until the idle guard refuses the idle screen). The logs are `modmanager` and `quirks`.

# the run this call of the runner is: a or b
run="${QUIRKS_RUN:-a}"
# how long run b waits with no input for the refusal
idle_seconds="${QUIRKS_IDLE_SECONDS:-1080}"

# Passes when no line of this run of log $1 matches $2 (the opposite of check)
none() {
  local log="$1" pattern="$2" label="$3" got
  got=$(count_lines "$log" "$pattern")
  if [ "$got" -eq 0 ]; then ok "$label"; else fail "$label" "$log log: $got lines '$pattern'"; fi
}

ingame_play() {
  wait_line modmanager "manager enabled" 180 || true
  wait_line quirks "attached to the mod manager" 180 || true
  wait_line loader 'top screen name .*hud_screen' 180 || return 0
  alive || return 0
  if [ "$run" = "a" ]; then
    # the first fire is due 60 s after enable
    wait_line quirks "idle keep-alive: fired" 120 || true
    wait_line loader "note_activity" 10 || true
  else
    wait_line quirks "idle guard: refused the idle screen" "$idle_seconds" || true
    # later asks are refused too; the game must stay in the world
    sleep 20
  fi
}

ingame_check() {
  if [ "$run" = "a" ]; then
    check quirks "attached to the mod manager" "A: quirks attached to the mod manager"
    check quirks "idle keep-alive: on .*every_seconds=60" "A: idle keep-alive: on every_seconds=60"
    check quirks "idle keep-alive: fired .*count=1" "A: idle keep-alive: fired count=1"
    check loader 'note_activity .*"result":"ok"' "A: loader note_activity result=ok"
    check loader 'area adapter .*client\.activity' "A: loader area adapter client.activity"
    check loader 'event offered .*client\.idle_screen_open' "A: loader event offered client.idle_screen_open"
    check quirks "idle keep-alive: off .*why=.?disabled" "A: idle keep-alive: off why=disabled at close"
    info "note_activity" "$(run_lines loader | grep -m 1 -o -E 'note_activity.*' || echo none)"
  else
    check quirks "this test build never fires" "B: the test build is installed"
    check quirks "idle guard: refused the idle screen" "B: idle guard: refused the idle screen"
    check loader "idle screen thread" "B: loader idle screen thread"
    none loader 'top screen name .*idle' "B: no idle screen shown"
    none quirks "idle keep-alive: fired" "B: no keep-alive fire in the test build"
    info "idle screen thread" "$(run_lines loader | grep -m 1 -o -E 'idle screen thread.*' || echo none)"
  fi
  return 0
}
