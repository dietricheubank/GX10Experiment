# Architecture

Forge is a two-node ASUS GX10 / NVIDIA DGX Spark AI system that runs one large model across both machines.

## Logical flow

```text
Browser
  -> Open WebUI
  -> LiteLLM gateway
  -> TensorRT-LLM OpenAI-compatible API
  -> Qwen3-235B-A22B-FP4
  -> tensor parallel (TP=2) across node A + node B
```

## Node roles

- **Node A (head):** user-facing services, the model launcher, the gateway and the monitoring stack.
- **Node B (worker):** the second half of the distributed model.

The two nodes talk over a dedicated ConnectX-7 link for collective communication, separate from the home network that people use to reach the browser interface.

## Design goals

- Appliance-style startup and recovery: power on, wait, open the browser.
- Reproducible runtime configuration kept outside the containers.
- Clear separation between user-facing services and distributed inference.
- Minimal manual intervention, and no long-running process tied to a terminal.
- No secrets, addresses or host names in Git.
