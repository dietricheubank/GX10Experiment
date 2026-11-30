#!/usr/bin/env bash
# Tests for scripts/forge-smoke.sh.
#
# The real script talks to ping, docker, systemctl and curl. Here each of those
# is replaced by a small stub on PATH, so the tests run anywhere (including CI)
# and can simulate a healthy stack and specific failures.

set -u

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SCRIPT="$ROOT/scripts/forge-smoke.sh"
TESTS=0
FAILED=0

STUBS="$(mktemp -d)"
trap 'rm -rf "$STUBS"' EXIT

# Each stub reads a FAKE_* variable so a test can break one layer at a time.
make_stubs() {
  cat >"$STUBS/ping" <<'STUB'
#!/usr/bin/env bash
host="${*: -1}"
[[ " ${FAKE_DOWN_HOSTS:-} " == *" $host "* ]] && exit 1
exit 0
STUB
  cat >"$STUBS/docker" <<'STUB'
#!/usr/bin/env bash
case "$1" in
  info) [[ -z "${FAKE_DOCKER_DOWN:-}" ]] ;;
  inspect)
    name="${*: -1}"
    [[ " ${FAKE_MISSING:-} " == *" $name "* ]] && exit 1
    if [[ "$*" == *State.Running* ]]; then
      [[ " ${FAKE_STOPPED:-} " == *" $name "* ]] && echo false || echo true
    elif [[ "$*" == *State.Health* ]]; then
      echo healthy
    fi ;;
  top)
    if [[ -n "${FAKE_NO_PARSER:-}" ]]; then echo "1 trtllm-serve"; else
      echo "1 trtllm-serve --tool_parser qwen3 --reasoning_parser qwen3"; fi ;;
esac
STUB
  cat >"$STUBS/systemctl" <<'STUB'
#!/usr/bin/env bash
[[ -z "${FAKE_UNIT_DOWN:-}" ]]
STUB
  cat >"$STUBS/curl" <<'STUB'
#!/usr/bin/env bash
url="${*: -1}"
[[ " ${FAKE_DOWN_URLS:-} " == *" $url "* ]] && exit 22
[[ "$url" == */v1/models ]] && echo '{"data":[{"id":"nvidia/Qwen3-235B-A22B-FP4"}]}'
exit 0
STUB
  chmod +x "$STUBS"/*
}

# Run the smoke test with stubs first on PATH and a complete, fake config.
run_smoke() {
  env PATH="$STUBS:$PATH" \
    FORGE_WORKER_HOST=worker.test \
    FORGE_CLUSTER_PEERS="peer1.test peer2.test" \
    FORGE_MODEL_URL=http://model.test \
    FORGE_GATEWAY_URL=http://gateway.test \
    FORGE_WEBUI_URL=http://webui.test \
    FORGE_MONITOR_URLS="http://metrics.test/-/healthy" \
    "$@" bash "$SCRIPT"
}

expect() {
  local name="$1" want_code="$2" want_text="$3" got_code="$4" output="$5"
  TESTS=$((TESTS + 1))
  if [[ "$got_code" != "$want_code" ]]; then
    printf 'not ok %d - %s (exit %s, wanted %s)\n%s\n' "$TESTS" "$name" "$got_code" "$want_code" "$output"
    FAILED=$((FAILED + 1))
  elif [[ -n "$want_text" && "$output" != *"$want_text"* ]]; then
    printf 'not ok %d - %s (missing "%s")\n%s\n' "$TESTS" "$name" "$want_text" "$output"
    FAILED=$((FAILED + 1))
  else
    printf 'ok %d - %s\n' "$TESTS" "$name"
  fi
}

case_run() {
  local name="$1" code="$2" text="$3" out rc
  shift 3
  out="$(run_smoke "$@" 2>&1)"
  rc=$?
  expect "$name" "$code" "$text" "$rc" "$out"
}

make_stubs

case_run 'healthy stack passes' 0 'Summary: 17 PASS / 0 WARN / 0 FAIL'
case_run 'cluster link down fails' 1 'FAIL  worker node (cluster link 2) unreachable' FAKE_DOWN_HOSTS=peer2.test
case_run 'missing parser flags fail' 1 'Qwen3 parser flags missing' FAKE_NO_PARSER=1
case_run 'model unit down fails' 1 'forge-model.service not active' FAKE_UNIT_DOWN=1
case_run 'stopped model container fails' 1 'container trtllm-multinode is not running' FAKE_STOPPED=trtllm-multinode
case_run 'model API down fails' 1 'model API did not list' FAKE_DOWN_URLS=http://model.test/v1/models
case_run 'monitoring down only warns' 0 'WARN  container forge-grafana not found' FAKE_MISSING=forge-grafana
case_run 'monitoring URL down only warns' 0 'WARN  monitoring endpoint not answering' FAKE_DOWN_URLS=http://metrics.test/-/healthy

# Missing configuration stops before any check runs.
out="$(env -u FORGE_MODEL_URL PATH="$STUBS:$PATH" FORGE_WORKER_HOST=w FORGE_CLUSTER_PEERS=p \
  FORGE_GATEWAY_URL=http://g FORGE_WEBUI_URL=http://u bash "$SCRIPT" 2>&1)"
expect 'missing config exits 2' 2 'missing required variable: FORGE_MODEL_URL' "$?" "$out"

# The public script must never carry a literal address.
TESTS=$((TESTS + 1))
if grep -nE '([0-9]{1,3}\.){3}[0-9]{1,3}' "$SCRIPT"; then
  printf 'not ok %d - script contains an IP address\n' "$TESTS"
  FAILED=$((FAILED + 1))
else
  printf 'ok %d - script contains no IP address\n' "$TESTS"
fi

printf '\n%d tests, %d failed\n' "$TESTS" "$FAILED"
((FAILED == 0))
