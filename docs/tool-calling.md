# Tool Calling

## Current status

Forge serves `nvidia/Qwen3-235B-A22B-FP4` through TensorRT-LLM with both of the required parser flags enabled:

```text
--tool_parser qwen3
--reasoning_parser qwen3
```

The September 3, 2026 failure observed in Open WebUI was not a missing parser configuration. A long built-in `write_note` call produced malformed JSON and LiteLLM returned an `Unterminated string` bad-request error.

## Operating decision

- Keep TensorRT-LLM on the known-good runtime and retain the Qwen3 parser flags.
- Do not use built-in Notes as an automatic destination for ordinary writing requests.
- Normal writing, analysis, and drafting should remain plain assistant responses unless the user explicitly asks Forge to save, publish, send, create, or update something.
- Tool-enabled workflows should be isolated from ordinary chat so a failed tool invocation does not make normal Forge usage feel broken.
- Prefer short, narrowly-scoped tool arguments. Long-form content should be generated separately and only passed to a write action when required.
- Do not change to a different parser merely to mask malformed model output without a controlled test.

## Integration direction

External integrations are planned for GitHub, Atlassian, Microsoft 365, and Teams with broad useful read/write permissions where allowed. Consequential actions such as delete, merge, deploy, permission changes, external sending, or meeting cancellation should remain approval-gated until explicitly relaxed.
