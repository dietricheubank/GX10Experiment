# 015 — Duplicate cluster-subnet interface hung NCCL startup

**Status:** RESOLVED  
**Opened and resolved:** October 7, 2026

## Symptom

After the home network was re-addressed, every supporting service came back but the distributed Qwen3-235B backend never became ready.

- The systemd model service went into a restart loop.
- TensorRT-LLM loaded the model, then failed or stalled during distributed executor and NCCL initialization (first an `unhandled system error`, later a long hang at autotuner warmup).
- Open WebUI and LiteLLM were up but had no backend to reach.

Because MPI reachability and model loading both worked, it looked like a runtime problem. It was not.

## Root cause

The head node had **two active Ethernet interfaces on the same cluster subnet**. The worker correctly had one. The duplicate attachment made interface and route selection ambiguous for NCCL, UCX and MPI. A second, inactive cluster path was also still referenced.

## Fix

1. Keep exactly one dedicated cluster interface active on each node.
2. Take the duplicate same-subnet interface (and the inactive second path) out of the critical path.
3. Keep Wi-Fi out of cluster operation.
4. Pin NCCL, UCX and MPI TCP selection to the one known-good interface (`NCCL_SOCKET_IFNAME`, `UCX_NET_DEVICES`, `OMPI_MCA_btl_tcp_if_include`).
5. Restart the existing known-good model service. No rebuild, no runtime change.

## Lesson

Ping and SSH working between nodes is necessary but not sufficient. Several active NICs on one subnet can break collective communication even when ordinary IP connectivity looks perfect. Check interface state before touching the AI runtime.
