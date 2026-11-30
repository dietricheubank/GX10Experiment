# 007 — Floating container tags can unexpectedly change working components

**Status:** OPEN  
**Observed:** September 2026

## Symptom / risk

Several Forge services have been running from floating image tags such as `main`, `main-latest`, or `latest`. Recreating or updating a container can therefore pull a different build even when no configuration change was intended.

## Known examples

- Open WebUI: `ghcr.io/open-webui/open-webui:main`
- LiteLLM: `docker.litellm.ai/berriai/litellm:main-latest`
- Grafana / Prometheus using `latest`

## Impact

A working Forge appliance can change behavior after an otherwise routine recreate or pull, complicating rollback and root-cause analysis.

## Next action

Record the exact currently working image versions/digests and replace floating tags with pinned versions where practical. Change one component at a time and keep rollback information in Git.
