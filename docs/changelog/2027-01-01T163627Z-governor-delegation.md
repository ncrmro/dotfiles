# 2027-01-01T163627Z — Require delegation in the T3 governor

The T3 governor now routes implementation, local checks, file edits, and PR
landing to dedicated execution threads. It prefers `gpt-6.2-sol` at the
`ultrafast` service tier for routine fixes, CI debugging, and PR merges.

## Verification

- `tests/fleet-packages.sh`

## Observability

Observability: N/A

## Product metrics

Product metrics: N/A
