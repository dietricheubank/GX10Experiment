# 010 — Model process originally depended on interactive SSH session

**Status:** RESOLVED  
**Observed:** August 31, 2026

## Symptom

A reboot/startup exposed that the Qwen launch path had originally been attached to an interactive terminal rather than managed as a durable service.

## Impact

Closing a session or restarting the system could leave the inference backend unavailable even though the host and containers were otherwise healthy.

## Resolution

`forge-model.service` was created and enabled under systemd. It now waits for required dependencies, restores the distributed runtime configuration, validates inter-node connectivity, launches Qwen independently of the user SSH session, and uses restart supervision.

## Lesson

Long-running Forge components must be managed by systemd or Docker restart policies, never by a user's terminal session.
