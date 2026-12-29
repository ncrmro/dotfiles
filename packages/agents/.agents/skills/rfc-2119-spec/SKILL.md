---
name: rfc-2119-spec
description: >-
  Author, audit, and tighten normative RFC 2119 / BCP 14 specifications that separate
  portable product-level MUST invariants from optional SHOULD/MAY use cases and dogfooding integrations.
---

# RFC 2119 Specification (`rfc-2119-spec`)

Use when authoring or reviewing a normative requirements specification (`docs/requirements.md`, `docs/rfc-2119-requirements.md`, or a product `SPEC.md`).

## 1. BCP 14 Boilerplate (Required)

Open every normative spec with the standard BCP 14 notice:

> The key words "MUST", "MUST NOT", "REQUIRED", "SHALL", "SHALL NOT", "SHOULD", "SHOULD NOT", "RECOMMENDED", "NOT RECOMMENDED", "MAY", and "OPTIONAL" in this document are to be interpreted as described in BCP 14 ([RFC 2119](https://www.rfc-editor.org/rfc/rfc2119), [RFC 8174](https://www.rfc-editor.org/rfc/rfc8174)) when, and only when, they appear in all capitals, as shown here.

## 2. Product-Level vs. Use-Case / Dogfooding Discipline

Never elevate a single operator's stack or dogfooding workflow into a product-level `MUST`:

- **`MUST` / `MUST NOT` (Product Core):** Portable, minimal, independently testable invariants that hold for *every* supported deployment of the product (e.g., auth boundaries, idempotency, exit codes, schema contracts).
- **`SHOULD` / `SHOULD NOT` (Recommended Practice):** Strong defaults or dogfooding conventions that operators may override with a documented reason (e.g., optional Grafana dashboards, event annotations, Kimball/DuckDB backfills).
- **`MAY` / `OPTIONAL` (Use Cases & Extensions):** Optional integrations, site-specific overlays, or reference examples. Keep site-specific selectors, private URLs, and deployment state in operator runbooks or `docs/usecases/`—never in the core product spec.

## 3. Requirement Structure & Testability

1. **Stable IDs:** Give every normative clause a stable, monotonic ID (e.g., `REQ-1.1` or `FR-001`) that is never renumbered once merged.
2. **One invariant per clause:** Split compound sentences so each ID can pass or fail independently.
3. **Explicit verification:** Every `MUST` clause maps to a concrete verification signal (unit test, CLI exit code, schema validator, E2E test, or idempotent replay test).
4. **Separate normative from illustrative:** Mark reference measurements, example queries, and architecture diagrams explicitly as non-normative.

## 4. Review & Tightening Checklist

- Flag any lowercase `must`/`should` that accidentally carries normative intent, or any ALL-CAPS `MUST` attached to an optional integration (downgrade to `SHOULD` or `MAY`).
- Flag untestable adjectives ("fast", "clean", "reliable") and replace with falsifiable thresholds or explicit state transitions.
- Preserve existing requirement IDs on edits; deprecate or supersede rather than silently rewriting concluded invariants.
