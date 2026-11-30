# 005 — High RAM and swap pressure while Qwen3-235B is loaded

**Status:** MONITORING  
**Observed:** August 31–September 3, 2026

## Symptom

GX10-A commonly runs with very high unified-memory utilization while the distributed Qwen3-235B model is loaded. One snapshot showed roughly 108 GiB used of 121 GiB visible memory, about 13 GiB available, and roughly 3.9 GiB of swap in use.

## Evidence

`nvidia-smi` showed the main Python inference process consuming roughly 99 GB of GPU/unified memory. This is expected for the selected model but leaves limited headroom for other services and transient allocations.

## Risk

Resource pressure can amplify unrelated symptoms such as sluggish SSH, swap use, process churn, or failures during large requests.

## Current approach

Do not treat high memory use alone as an outage while Qwen is healthy and responding. Keep the service mix on the head node intentionally small.

## Next action

Add memory/swap trend panels and alerts to the Forge Operations dashboard and capture pressure during any future outage before restarting services.
