# 003 — Docker daemon failed because of invalid BuildKit database state

**Status:** RESOLVED  
**Observed:** August 25, 2026

## Symptom

`docker ps` could not connect to the daemon and `docker.service` repeatedly failed.

## Evidence

`dockerd` exited during BuildKit initialization with an `invalid database` error while creating the BuildKit instance.

## Impact

The container platform was unavailable, blocking Forge services even though the host itself was up.

## Resolution

Docker subsequently started successfully after the invalid BuildKit state was cleared/recovered during troubleshooting.

## Lesson

When Docker is unavailable, inspect `journalctl -u docker` before rebuilding containers. A daemon-level BuildKit failure can make the entire Forge stack appear broken even when service definitions are intact.
