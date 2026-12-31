# What the .test files share. new_repo makes a throwaway repo with its own origin;
# run calls one of its scripts; check says whether what follows its name is true.
set -uo pipefail

scripts="${0:A:h:h}"
work="${$(mktemp -d):A}"
started=()
trap 'for pid in $started; do kill "$pid" 2> /dev/null; done; /bin/rm -r "$work"' EXIT

export PATH="$scripts/justchill-tests/stand-ins:$PATH"
export GIT_CONFIG_NOSYSTEM=1 GIT_CONFIG_GLOBAL="$work/gitconfig"
git config --file "$GIT_CONFIG_GLOBAL" user.name test
git config --file "$GIT_CONFIG_GLOBAL" user.email test@example.com

passed=0
failed=0
repos=0

new_repo() {
  repos=$((repos + 1))
  repo="$work/$repos/justchill"
  # The stand-ins read their answers from this folder and write down each call.
  export FAKE="$work/$repos/fake"
  mkdir -p "$FAKE" "$repo/scripts"
  : > "$FAKE/calls"
  cp "$scripts"/justchill-*(.) "$repo/scripts/"
  cat > "$repo/scripts/gate" <<< $'#!/bin/zsh\necho "gate on $JUSTCHILL_SIMULATOR" >> "$FAKE/calls"\neval "${GATE:-true}"'
  chmod +x "$repo/scripts/gate"
  echo build/ > "$repo/.gitignore"
  git init -q --bare -b trunk "$repo:h/origin.git"
  git init -q -b trunk "$repo"
  git -C "$repo" remote add origin "$repo:h/origin.git"
  commit "$repo" App/start.swift
  git -C "$repo" push -q -u origin trunk
}

# A peer called page, with one pushed commit on feat/page. Sets peer and tip.
new_peer() {
  peer="$repo-page"
  git -C "$repo" worktree add -q --detach "$peer" origin/trunk
  git -C "$peer" switch -q -c feat/page
  commit "$peer" "${1:-App/page.swift}"
  git -C "$peer" push -q -u origin feat/page
  tip="$(git -C "$peer" rev-parse HEAD)"
}

commit() {
  mkdir -p "$1/${2:h}"
  echo "$RANDOM" > "$1/$2"
  git -C "$1" add .
  git -C "$1" commit -q -m "change $2"
}

trunk_moves_on() {
  commit "$repo" App/other.swift
  git -C "$repo" push -q origin trunk
}

run() {
  local script="$1"
  shift
  exit_code=0
  /usr/bin/timeout -k 1 30 "$repo/scripts/$script" "$@" > "$work/output" 2>&1 || exit_code=$?
}

exits() { [[ "$exit_code" == "$1" ]]; }
says() { [[ "$(< "$work/output")" == *"$1"* ]]; }
called() { [[ "$(< "$FAKE/calls")" == *"$1"* ]]; }

# A real process in a folder. Sets process to its pid.
start_in() {
  (cd "$1" && exec "${@:2}") > /dev/null 2>&1 &
  process=$!
  started+=("$process")
  sleep 0.3
}

# A program called claude that only waits: the scripts know a session by that name.
build_fake_claude() {
  claude="$work/claude"
  cc -x c -o "$claude" - <<< $'#include <unistd.h>\nint main(void) { return sleep(60); }'
}

check() {
  local name="$1"
  shift
  if "$@"; then
    passed=$((passed + 1))
  else
    failed=$((failed + 1))
    echo "FAILED: $name"
    [[ ! -e "$work/output" ]] || echo "  exit code ${exit_code:-?}: $(< "$work/output")"
  fi
}

finish() {
  echo "$passed passed, $failed failed"
  exit $((failed > 0))
}
