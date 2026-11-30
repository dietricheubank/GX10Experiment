# 006 — TensorRT-LLM 1.3.0rc13 MGMN segmentation faults

**Status:** RESOLVED  
**Observed:** August 2026

## Symptom

The tested dual-node Qwen deployment crashed with MGMN leader/worker segmentation faults under TensorRT-LLM `1.3.0rc13`.

## Resolution

Forge was pinned back to the known-good TensorRT-LLM `1.2.0rc6` runtime, which successfully runs the two-node Qwen3-235B deployment.

## Decision

Do not upgrade TensorRT-LLM casually. Any runtime change must be tested on a branch with a controlled rollback plan and must prove distributed inference, tool parsing, startup, and sustained generation before replacing `1.2.0rc6`.
