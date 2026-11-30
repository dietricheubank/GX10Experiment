# 011 — Raw Qwen tool-call markup / tool UX leaks into chat

**Status:** OPEN  
**Observed:** late August / early September 2026

## Symptom

Tool-enabled conversations can expose raw or awkward Qwen tool-call behavior instead of a clean natural-language assistant experience. This is especially noticeable in Forge Deep and when built-in tools are selected automatically.

## Impact

The system feels fragile and technical even when the underlying inference backend is healthy.

## Current direction

Keep normal chat, writing, and analysis tool-free unless an external action is actually required. Keep tool-enabled workflows explicit and narrowly scoped.

## Next action

Finish the human-facing Fast/Deep behavior so tool calls are invisible when successful and failures are contained rather than surfacing raw markup or parser errors to the user.
