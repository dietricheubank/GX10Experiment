#!/usr/bin/env bash
# Forge appliance smoke test (public version).
#
# Read-only: it never restarts, changes or recreates anything.
# Every address comes from the environment. Nothing about the lab's own
# network is written in this file, so set the variables below on the head node
# (for example from a private, untracked env file) before running it.
#
# Required:
#   FORGE_WORKER_HOST    worker node address on the management network
#   FORGE_CLUSTER_PEERS  space-separated worker addresses on the cluster link(s)
#   FORGE_MODEL_URL      base URL of the model's OpenAI-compatible API
#   FORGE_GATEWAY_URL    base URL of the LiteLLM gateway
#   FORGE_WEBUI_URL      base URL of Open WebUI
#
# Optional (monitoring; failures here are warnings, not failures):
#   FORGE_MONITOR_URLS   space-separated health URLs (Prometheus, Grafana, DCGM)
#
# Optional overrides:
#   FORGE_MODEL_ID       model id expected in /v1/models (default: Qwen3-235B-A22B-FP4)
#   FORGE_MODEL_UNIT     systemd unit that supervises the model (default: forge-model.service)
#   FORGE_MODEL_CONTAINER  TensorRT-LLM container name (default: trtllm-multinode)
#
# Exit codes: 0 all critical checks passed, 1 a critical check failed,
# 2 the configuration is incomplete.

set -u

MODEL_ID="${FORGE_MODEL_ID:-Qwen3-235B-A22B-FP4}"
MODEL_UNIT="${FORGE_MODEL_UNIT:-forge-model.service}"
MODEL_CONTAINER="${FORGE_MODEL_CONTAINER:-trtllm-multinode}"
CRITICAL_CONTAINERS=(forge-webui forge-litellm "$MODEL_CONTAINER")
OPTIONAL_CONTAINERS=(forge-postgres forge-prometheus forge-grafana forge-dcgm-a)

PASS=0
WARN=0
FAIL=0

pass() { printf 'PASS  %s\n' "$*"; PASS=$((PASS + 1)); }
warn() { printf 'WARN  %s\n' "$*"; WARN=$((WARN + 1)); }
fail() { printf 'FAIL  %s\n' "$*"; FAIL=$((FAIL + 1)); }

# Report as a warning or a failure, depending on how much the check matters.
report() {
  local severity="$1"
  shift
  if [[ "$severity" == "warn" ]]; then warn "$@"; else fail "$@"; fi
}

require_config() {
  local missing=() name
  for name in FORGE_WORKER_HOST FORGE_CLUSTER_PEERS FORGE_MODEL_URL FORGE_GATEWAY_URL FORGE_WEBUI_URL; do
    [[ -n "${!name:-}" ]] || missing+=("$name")
  done
  if ((${#missing[@]} > 0)); then
    printf 'CONFIG  missing required variable: %s\n' "${missing[@]}" >&2
    printf 'CONFIG  see the header of %s for what each one means\n' "$0" >&2
    exit 2
  fi
}

check_ping() {
  local host="$1" label="$2"
  if ping -c 1 -W 2 "$host" >/dev/null 2>&1; then
    pass "$label reachable"
  else
    fail "$label unreachable"
  fi
}

check_http() {
  local url="$1" label="$2" severity="${3:-fail}"
  if curl -fsS --max-time 5 -o /dev/null "$url" 2>/dev/null; then
    pass "$label answering"
  else
    report "$severity" "$label not answering"
  fi
}

check_container() {
  local name="$1" severity="${2:-fail}" running health
  if ! docker inspect "$name" >/dev/null 2>&1; then
    report "$severity" "container $name not found"
    return
  fi
  running="$(docker inspect -f '{{.State.Running}}' "$name" 2>/dev/null || true)"
  health="$(docker inspect -f '{{if .State.Health}}{{.State.Health.Status}}{{else}}none{{end}}' "$name" 2>/dev/null || true)"
  if [[ "$running" != "true" ]]; then
    report "$severity" "container $name is not running"
  elif [[ "$health" == "unhealthy" ]]; then
    report "$severity" "container $name is unhealthy"
  else
    pass "container $name running (health=${health:-none})"
  fi
}

main() {
  require_config

  printf '==========================================\n'
  printf '             FORGE SMOKE TEST             \n'
  printf '==========================================\n'

  # 1. Hosts and cluster fabric. Ping is necessary but not sufficient: see
  #    problem record 015 in the README for why.
  check_ping "$FORGE_WORKER_HOST" 'worker node (management network)'
  local peer n=0
  for peer in $FORGE_CLUSTER_PEERS; do
    n=$((n + 1))
    check_ping "$peer" "worker node (cluster link $n)"
  done

  # 2. Container platform.
  if docker info >/dev/null 2>&1; then pass 'Docker daemon available'; else fail 'Docker daemon unavailable'; fi
  local c
  for c in "${CRITICAL_CONTAINERS[@]}"; do check_container "$c"; done
  for c in "${OPTIONAL_CONTAINERS[@]}"; do check_container "$c" warn; done

  # 3. Durable supervision: the model must not depend on someone's terminal.
  if systemctl is-active --quiet "$MODEL_UNIT" 2>/dev/null; then
    pass "$MODEL_UNIT active"
  else
    fail "$MODEL_UNIT not active"
  fi

  # 4. The known-good parser flags must be in the live launch command.
  local args
  args="$(docker top "$MODEL_CONTAINER" -eo pid,args 2>/dev/null || true)"
  if grep -q -- '--tool_parser qwen3' <<<"$args" && grep -q -- '--reasoning_parser qwen3' <<<"$args"; then
    pass 'Qwen3 tool and reasoning parser flags active'
  else
    fail 'Qwen3 parser flags missing from the live model command'
  fi

  # 5. Model, gateway and browser layers, each proven separately.
  if curl -fsS --max-time 5 "${FORGE_MODEL_URL%/}/v1/models" 2>/dev/null | grep -q "$MODEL_ID"; then
    pass "model API lists $MODEL_ID"
  else
    fail "model API did not list $MODEL_ID"
  fi
  check_http "${FORGE_GATEWAY_URL%/}/health/liveliness" 'LiteLLM gateway'
  check_http "${FORGE_WEBUI_URL%/}/api/version" 'Open WebUI'

  # 6. Monitoring matters, but it should never make inference look down.
  local url
  for url in ${FORGE_MONITOR_URLS:-}; do
    check_http "$url" 'monitoring endpoint' warn
  done

  printf '\n==========================================\n'
  printf 'Summary: %d PASS / %d WARN / %d FAIL\n' "$PASS" "$WARN" "$FAIL"
  printf '==========================================\n'

  ((FAIL == 0))
}

main "$@"
