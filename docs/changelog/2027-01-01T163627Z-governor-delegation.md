# 2027-01-01T163627Z — Require delegation in the T3 governor

The T3 governor now routes implementation, local checks, file edits, and PR
landing to dedicated execution threads. It uses Sol Ultrafast for scouting
and routine PR landing, Neon for implementation, and independent Astra,
Fable, and Neon threads for adversarial review.

## Verification

- `tests/fleet-packages.sh`

## Observability

Observability: N/A

## Product metrics

Product metrics: N/A
