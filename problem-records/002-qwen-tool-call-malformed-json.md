# 002 — Qwen3 malformed JSON during native tool calls

**Status:** OPEN  
**Observed:** September 1–3, 2026

## Symptom

Open WebUI/LiteLLM occasionally fails a tool-enabled request with JSON parsing errors such as `Unterminated string` or `JSONDecodeError`. A short tool call can succeed while a longer generated payload fails.

## Evidence

The running TensorRT-LLM process already includes the intended flags:

```text
--tool_parser qwen3
--reasoning_parser qwen3
```

Earlier logs also showed streaming/tool parsing errors such as an expected array receiving an object.

## Current conclusion

This is not caused by a missing Qwen parser flag. The model can still produce malformed native function-call JSON, particularly when large generated text is placed directly into a tool argument.

## Workaround

Keep ordinary writing and analysis as plain assistant output. Use tools for explicit actions such as search, create, update, send, or publish. Prefer narrow tool arguments and avoid automatically routing long narratives through a write tool.

## Next action

Stabilize tool workflows before enabling broad autonomous actions. Keep TensorRT-LLM on the known-good runtime unless a controlled test proves a better tool-calling path.
