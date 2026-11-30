# ADR 001 — Keep TensorRT-LLM 1.2.0rc6 as the known-good runtime

**Status:** Accepted  
**Date:** 2026-09-03

## Context

Forge successfully runs the two-node Qwen3-235B deployment on TensorRT-LLM `1.2.0rc6`. Testing `1.3.0rc13` produced MGMN leader/worker segmentation faults.

## Decision

Keep `1.2.0rc6` as the production/known-good runtime until a newer release is proven through controlled testing.

## Consequences

- Do not upgrade TensorRT-LLM during unrelated troubleshooting.
- New runtime testing should occur on a branch with rollback instructions.
- A replacement runtime must prove distributed startup, sustained generation, parser behavior, and recovery before becoming the new lock.

## Revisit when

A newer TensorRT-LLM release specifically resolves the observed distributed/MGMN issues or provides a compelling stability/tool-calling improvement and passes Forge acceptance testing.
