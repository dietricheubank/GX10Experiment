# ADR 004 — Keep ordinary chat separate from explicit tool actions

**Status:** Accepted for stabilization  
**Date:** 2026-09-03

## Context

Qwen3 can produce malformed native tool-call JSON, especially when long generated text is inserted directly into a tool argument. This can make ordinary writing appear broken even though the model and cluster are healthy.

## Decision

Keep normal drafting, analysis, and writing as plain assistant output unless the user explicitly asks Forge to save, send, create, update, publish, search, or otherwise act on an external system.

## Consequences

- Tool invocations stay shorter and easier to diagnose.
- Ordinary chat remains useful if an external integration is unavailable.
- Consequential actions can be approval-gated independently of normal model responses.

## Revisit when

Tool-calling reliability is proven across realistic long-form and multi-step workflows with low enough failure rates to safely relax this separation.
