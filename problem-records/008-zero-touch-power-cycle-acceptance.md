# 008 — Zero-touch dual-node power-cycle acceptance test

**Status:** DEFERRED

## Goal

Forge should behave like an appliance: both GX10s can restart and the complete stack returns without manual terminal commands.

## Current state

Systemd supervision for the model and restart policies for the container stack have been implemented and validated during normal operation, but a deliberate full two-node power-cycle acceptance test has been deferred.

## Acceptance criteria

After both nodes restart:

1. GX10-A and GX10-B return on their reserved management addresses.
2. Inter-node networking and SSH required for distributed inference recover automatically.
3. TensorRT-LLM starts Qwen3-235B across both nodes.
4. LiteLLM and Open WebUI become healthy.
5. Prometheus/Grafana/DCGM monitoring returns.
6. Direct LAN Forge access works without an SSH session or manual repair command.

## Next action

Run during a natural maintenance/restart opportunity rather than disrupting a currently working system solely for testing.
