---
name: quiescent
description: >-
  Author schema-driven Markdown AST contracts (x-quiescent), compile Forgejo issue forms
  and PR templates from JSON Schema (Draft 2020-12), and run Quiescent forge-wide graph
  indexing, scanning, validation, and MCP hybrid retrieval.
---

# Quiescent Schema, Templates & Forge-Wide Indexing

Use when authoring structured Markdown collections, compiling Forgejo issue forms or PR templates, validating schema-first repo contracts, or querying/indexing the forge-wide Quiescent knowledge graph.

## 1. Schema-Driven Markdown AST Contract (`x-quiescent`)

Never invent ad-hoc comment fences (e.g., `<!-- BEGIN:TASK -->`) for structured Markdown content. Use Quiescent's Draft 2020-12 `x-quiescent` contract defined in `~/repos/ncrmro/quiescent/packages/graph/schema/schema-hints.schema.json`:

- **Collection discovery:** Set root `x-quiescent.collectionDir` (e.g. `"Organization"`, `"Resident"`) so matching Markdown files declaring `schema: schemas/<name>.schema.json` in YAML frontmatter auto-register as first-class `<Type>:<slug>` graph nodes.
- **Declarative AST extraction (`x-quiescent.section` + `x-quiescent.extract`):**
  - `from: "table" | "keyed-list" | "table-or-keyed-list"` with `columnMap` and `booleanFields` — parses structured tables/lists directly from the Markdown AST and round-trip renders deterministically from the schema object.
  - `from: "wikilink" | "hypernode"` with `edgeType` (e.g., `"Monitors"`, `"DependsOn"`) and optional `nodeType` / `source` / `kind` filters — turns `[[Organization/keystone]]` or Forgejo/GitHub hypernodes into real Quiescent graph edges.
  - `from: "h1" | "quiescent-block"` — extracts headings or fenced `quiescent` blocks (`scope: "section" | "intro" | "document"`).
- **One schema, three outputs:** A single JSON Schema drives AST extraction, validation, and deterministic Markdown rendering while preserving `data_boundary` fail-closed rules.

## 2. Compiling Forgejo Issue Forms & PR Templates

Before authoring a form, PR template or cross-repo `file_refs`, search Quiescent MCP for existing canonical schemas, templates and lineage.

- **Issue forms (`x-quiescent.issueForm`):**
  - Declare root `x-quiescent.issueForm` in `schemas/<name>.schema.json` to compile `.forgejo/ISSUE_TEMPLATE/<slug>.yaml` forms (automatically excluding `audience: "agent"` fields/prompts and `agentRules`).
  - Sync and verify with `node scripts/sync-schema-hints.mjs --sync` and `--check` (see `~/repos/ncrmro/wiki/scripts/sync-schema-hints.mjs`).
  - Validate compiled forms against `~/repos/ncrmro/foundry/schemas/forgejo/issue-form.schema.json` (`USC-0022` schema-first repo contracts).
- **PR templates (`.forgejo/pull_request_template.md`):**
  - Anchor PR template headings and metadata fields (e.g., `PRD-*` / `RQ-*` / `USC-*` refs, `Observability`, `Product metrics`) to the same canonical Quiescent schemas and named-group regex patterns (`@quiescent/graph` `extractNamedMatches`) so forge-wide indexing extracts PR-to-product/research lineage cleanly without custom comment markers.
  - Keep managed `<!-- quiescent:hint ... -->` blocks synced via `sync-schema-hints.mjs` (preserving `<!-- quiescent:hint-dismiss ref="..." -->` and handwritten prose).

## 3. Forge-Wide Indexing, Validation & MCP Retrieval

**Evidence rule:** A fixture run verifies fixture extraction only. Decline claims of live indexing, connector health, template enforcement or deployment until verified against the relevant running system.

- **Local/Actions smoke:** In `ncrmro/quiescent`, run `pnpm run test:forge-index` after installing workspace dependencies. The CI fixture checks cross-org issue links from Markdown. See `examples/forgejo-wiki/indexing.md` for the optional DuckLake/RustFS ETL and Kubernetes Job.
- **Local/CI CLI (`qgraph`):** `node ~/repos/ncrmro/quiescent/packages/graph/bin/qgraph.mjs`
  - `qgraph scan <dir> --out graph.json` — scan Markdown + schemas into a validated graph.
  - `qgraph snapshot <dir> --out <out-dir> [--commit <sha>] [--branch <branch>] [--repo <name>]` — emit bitemporal snapshot artifacts.
  - `qgraph search <graph.json> <query> --mode hybrid|lexical` / `qgraph query <graph.json> <node-id> --hops 2` / `qgraph read <dir> <rel-path>`.
  - Programmatic validation via `@quiescent/graph`: `validateGraph`, `validateDocumentSections`, `validateResearchDocument`.
- **Live MCP (`quiescent-search` at `https://wiki.ncrmro.com/mcp`):**
  - `wiki_search` / `quiescent_search(query, mode="hybrid", limit=10, hops=2, sources?, types?)`
  - `wiki_graph_query` / `quiescent_graph_query(node_id, hops=2, edge_types?)`
  - `wiki_read_md` / `quiescent_read_md(path)`
  - Never pass `ref=` (fail-closed `400`/`403` `untrusted_ref_not_permitted`); always preserve N2K/per-org `data_boundary` isolation.
