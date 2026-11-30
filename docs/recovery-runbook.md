# Recovery runbook

Use this when Forge looks down. The goal is to find the layer that failed before rebuilding anything or changing the runtime. Most "the AI is down" reports so far were a different layer.

Addresses are placeholders. Keep real ones in a private, untracked env file.

## 1. Is the browser path actually down?

From the workstation, check that both nodes answer on the home network and that the browser interface loads. If the browser interface works, Forge is not down: whatever failed is outside the core stack (a tool integration, a client-side network policy, a bookmark).

## 2. Check the cluster interface before touching TensorRT-LLM

On each node, list interfaces on the cluster subnet:

```bash
ip -br addr | grep '<cluster-subnet-prefix>'
```

Each node should show **exactly one** active interface there. If the head node shows a second active interface on the same subnet, disable it before doing anything else ([problem record 015](../problem-records/015-duplicate-cluster-interface-nccl-hang.md)).

Then prove the link both ways:

```bash
ping -c 3 <worker-cluster-address>
ssh -o ConnectTimeout=5 <worker-cluster-address> 'hostname && uptime'
```

## 3. Check the model service

```bash
systemctl status forge-model.service --no-pager
curl -s --max-time 5 "$FORGE_MODEL_URL/v1/models"
```

A healthy answer lists `nvidia/Qwen3-235B-A22B-FP4`. The distributed launch should pin NCCL, UCX and MPI to the one validated cluster interface (`NCCL_SOCKET_IFNAME`, `UCX_NET_DEVICES`, `OMPI_MCA_btl_tcp_if_include`) and keep `--tool_parser qwen3 --reasoning_parser qwen3`.

## 4. Supporting services

```bash
docker ps
free -h
nvidia-smi
```

Or run everything at once with [`scripts/forge-smoke.sh`](../scripts/forge-smoke.sh), which is read-only.

## 5. Known failure patterns

| What you see | What it usually is |
|---|---|
| Nodes ping and SSH fine, but the model API is down | Model service or interface selection. Check those before rebuilding containers. |
| Model loads, then hangs or fails around NCCL or autotuner warmup | More than one active cluster-subnet NIC on a node ([015](../problem-records/015-duplicate-cluster-interface-nccl-hang.md)). |
| Host answers but Docker does not | Read `journalctl -u docker` before recreating anything ([003](../problem-records/003-docker-buildkit-invalid-database.md)). |
| Model answers, but a tool request fails with malformed JSON | Tool-calling issue, not an outage ([002](../problem-records/002-qwen-tool-call-malformed-json.md)). |
| Memory looks almost full while Qwen is loaded | Expected. Judge health by the backend answering, not by used memory ([005](../problem-records/005-high-memory-and-swap-pressure.md)). |
| Distributed inference crashes after a runtime upgrade | Return to the known-good TensorRT-LLM 1.2.0rc6 ([006](../problem-records/006-tensorrt-llm-1-3-mgmn-segfaults.md)). |

## 6. Do not, at first

- upgrade TensorRT-LLM;
- rebuild the cluster;
- change NCCL transports;
- wipe Docker state;
- pull floating container tags;
- re-enable a duplicate cluster interface;
- expose SSH or the browser interface to the internet.

First prove the home-network path, the single dedicated cluster path and the model service as separate layers.
