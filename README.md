# GX10 Experiment: Forge

[![Script checks](https://github.com/dietricheubank/GX10Experiment/actions/workflows/checks.yml/badge.svg)](https://github.com/dietricheubank/GX10Experiment/actions/workflows/checks.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

Two ASUS GX10 (NVIDIA DGX Spark) systems running **one** 235-billion-parameter model together, operated like a home appliance: power on, wait, open the browser, pick Fast or Deep.

**The decision behind it:** use both machines for one capable model instead of two small ones, keep the runtime that is proven to work rather than the newest one, and treat every outage as a question of *which layer* failed before changing anything.

**Read the write-up:** [Forge case study](https://dietricheubank.github.io/case-studies/forge.html)

## Status at a glance

_Last confirmed working state: October 7, 2026._

| Area | State |
|---|---|
| Local use over the home network | Working. This is the primary path. |
| Distributed model (Qwen3-235B, TP=2 across both nodes) | Working. Starts at boot under systemd. |
| Fast and Deep routes on one backend | Working through the gateway. |
| Monitoring (Prometheus, Grafana, NVIDIA DCGM) | Baseline in place. Memory and swap alerts still to add. |
| Full power-cycle recovery with no manual steps | Not yet acceptance-tested ([008](problem-records/008-zero-touch-power-cycle-acceptance.md)). |
| Tool calling | Works for short, explicit actions. Long tool arguments can break ([002](problem-records/002-qwen-tool-call-malformed-json.md)). |
| Tool integrations (GitHub, Atlassian, Microsoft 365) | Planned, approval-gated, not connected. |

## What's in this repository

| Path | What it is |
|---|---|
| [`decisions/`](decisions/) | Decisions that shouldn't be reopened without new evidence, with what would change them. |
| [`problem-records/`](problem-records/) | Every significant failure: symptom, evidence, root cause, fix, lesson. |
| [`docs/architecture.md`](docs/architecture.md) | Node roles and the request path. |
| [`docs/recovery-runbook.md`](docs/recovery-runbook.md) | Layer-by-layer recovery, and what not to do first. |
| [`docs/tool-calling.md`](docs/tool-calling.md) | How tool calling is kept from breaking ordinary chat. |
| [`versions.lock`](versions.lock) | The exact software versions proven to work together. |
| [`scripts/forge-smoke.sh`](scripts/forge-smoke.sh) | Read-only health check for the whole stack. |
| [`tests/`](tests/) | Tests for the smoke script, run in CI with ShellCheck. |

This is a sanitized slice of the private Forge repository. Everything about how the lab is reached from outside the home stays private.

## Hardware and software

- Two ASUS GX10 / NVIDIA DGX Spark systems, each with an NVIDIA GB10 and 128 GB unified memory
- Direct ConnectX-7 links between the systems at 200 Gb/s; two-node NCCL validation with zero errors
- DGX Spark 7.5.0, driver 580.173.02, CUDA 13.0, Docker 29.2.1
- TensorRT-LLM 1.2.0rc6 serving `nvidia/Qwen3-235B-A22B-FP4` with tensor parallelism across both GB10s
- LiteLLM gateway with usage attribution, Open WebUI in the browser
- Prometheus, Grafana and dual-node DCGM telemetry
- systemd supervision for the distributed model

![Illustrative local AI architecture](https://raw.githubusercontent.com/dietricheubank/dietricheubank.github.io/main/assets/ai-architecture.svg)

*Illustrative architecture graphic. It is not a network export and omits private host configuration.*

```text
Browser -> Forge Fast / Forge Deep -> Open WebUI -> LiteLLM -> TensorRT-LLM
        -> Qwen3-235B-A22B-FP4 -> TP=2 across two NVIDIA GB10 systems
```

## Fast and Deep without a model zoo

```text
Forge Fast  -> same Qwen backend, thinking disabled
Forge Deep  -> same Qwen backend, thinking enabled
```

Two clearly different ways to work, without loading a second large model or maintaining another runtime ([decision 003](decisions/003-qwen3-235b-tp2.md)).

## Performance baseline

```text
Wall-clock time:     46.118 seconds
Prompt tokens:       45
Completion tokens:   700
Approx. throughput:  15.2 completion tokens/sec end-to-end
Short-prompt TTFT:   ~0.25 seconds
```

This is one historical observation, not a controlled benchmark. To produce a comparable one:

1. Record model revision, quantization, runtime version, TP degree, context limit and generation settings.
2. Use a fixed synthetic prompt set with short and long inputs, and record real token counts.
3. Measure cold start separately. For warm inference, do one warm-up, then at least five measured requests per scenario.
4. Test streaming at concurrency one first; label higher concurrency as a separate workload.
5. Report median and range for time to first token, end-to-end latency and completion tokens per second, including failures and timeouts. Say whether reasoning tokens count as completion tokens.

## Lessons that changed how it runs

- **Newest isn't best.** TensorRT-LLM 1.3.0rc13 segfaulted in multi-node mode; 1.2.0rc6 is stable ([006](problem-records/006-tensorrt-llm-1-3-mgmn-segfaults.md), [decision 001](decisions/001-known-good-runtime.md)).
- **A working model isn't a durable service.** After a reboot the model didn't come back because it had been started from a terminal. It now runs under systemd with preflight checks and restart-on-failure ([010](problem-records/010-model-tied-to-interactive-session.md)).
- **Ping isn't proof.** Two active NICs on one cluster subnet hung NCCL startup even though every ping and SSH test passed. The fix was interface cleanup, not a rebuild ([015](problem-records/015-duplicate-cluster-interface-nccl-hang.md)).
- **Keep chat and actions apart.** Long generated text inside a tool argument produces malformed JSON, so ordinary writing stays plain output and tools are for explicit actions ([decision 004](decisions/004-tool-actions-explicit.md)).
- **Pin what works.** Floating image tags can change a working stack on a routine recreate ([007](problem-records/007-floating-container-tags.md)).

## Running the smoke test

On the head node, set the addresses from a private, untracked env file, then:

```bash
export FORGE_WORKER_HOST=... FORGE_CLUSTER_PEERS="..." \
       FORGE_MODEL_URL=... FORGE_GATEWAY_URL=... FORGE_WEBUI_URL=...
bash scripts/forge-smoke.sh
```

It checks the worker and cluster links, Docker and the expected containers, the systemd model unit, the live parser flags, and the model, gateway and browser layers separately. Monitoring problems are warnings, never failures. Run `bash tests/test-forge-smoke.sh` to test the script itself with stubbed commands.

## What comes next

1. Finish natural Fast and Deep behavior and contain tool-call failures ([011](problem-records/011-raw-tool-markup-in-chat.md)).
2. Pin the remaining floating image tags.
3. Add memory and swap alerts to the operations dashboard.
4. Run the full power-cycle acceptance test at the next natural restart.
5. Move from infrastructure work to useful research and automation workflows.

## How I built this

I designed, built and run the lab, and every result here comes from it. I work with Claude (Anthropic's AI) as a pair. This public version was prepared with it: Claude sanitized the private records, rewrote the smoke test so every address comes from the environment, and wrote the tests that check it.

## Security

No passwords, SSH keys, model or API tokens, gateway keys, database credentials, addresses or host names belong here. CI fails if a private IP address appears in the repository. Organizational or regulated data is only used where the environment has been approved for it.

## License

[MIT](LICENSE). This is a documented case study, not an installer. Check hardware compatibility, current NVIDIA runtime and model support, and your own security posture before adapting it.
