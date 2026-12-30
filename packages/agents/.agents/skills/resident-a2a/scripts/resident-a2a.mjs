#!/usr/bin/env node
/**
 * Local CLI bridge for messaging live Ocean resident agents (`luce`, `vega`, `drago`)
 * over A2A HTTP (`POST /a2a/v1/turns` / `GET /.well-known/agent.json`) with verified
 * Kanidm `pi-cli` OIDC auth and canonical 6-field caller provenance.
 */

import {execFileSync} from 'node:child_process';
import {hostname} from 'node:os';

const CANONICAL_SLUG_RE = /^[a-z0-9]+(?:-[a-z0-9]+)*$/;
const ALLOWED_AGENTS = new Set(['luce', 'vega', 'drago']);

function parseArgs(argv) {
  const opts = {
    agent: 'vega',
    baseUrl: process.env.RESIDENT_A2A_BASE_URL || 'https://wiki.ncrmro.com/a2a',
    message: '',
    contextId: `local-${hostname()}-${Date.now()}`,
    mode: 'pi',
    view: '',
    pins: [],
    boostFavorites: true,
    searchMode: 'hybrid',
    searchEnabled: true,
    orgBoundary: process.env.RESIDENT_ORG_BOUNDARY || 'org:ncrmro',
    clientAgent: process.env.RESIDENT_CLIENT_AGENT || 'local-agent',
    sessionName: process.env.RESIDENT_SESSION_NAME || 'cli',
    browserPage: null,
    evals: false,
    card: false,
    dryRun: false,
    json: false,
  };

  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--agent' && argv[i + 1]) opts.agent = argv[++i].trim().toLowerCase();
    else if (arg === '--base-url' && argv[i + 1]) opts.baseUrl = argv[++i].trim();
    else if ((arg === '--message' || arg === '-m') && argv[i + 1]) opts.message = argv[++i];
    else if (arg === '--context-id' && argv[i + 1]) opts.contextId = argv[++i].trim();
    else if (arg === '--mode' && argv[i + 1]) opts.mode = argv[++i].trim();
    else if (arg === '--view' && argv[i + 1]) opts.view = argv[++i].trim();
    else if (arg === '--pins' && argv[i + 1]) {
      opts.pins = argv[++i]
        .split(',')
        .map((s) => s.trim())
        .filter(Boolean);
    } else if (arg === '--search-mode' && argv[i + 1]) opts.searchMode = argv[++i].trim();
    else if (arg === '--org-boundary' && argv[i + 1]) opts.orgBoundary = argv[++i].trim();
    else if (arg === '--client-agent' && argv[i + 1]) opts.clientAgent = argv[++i].trim();
    else if (arg === '--session-name' && argv[i + 1]) opts.sessionName = argv[++i].trim();
    else if (arg === '--browser-page' && argv[i + 1]) opts.browserPage = argv[++i].trim();
    else if (arg === '--no-boost') opts.boostFavorites = false;
    else if (arg === '--no-search') opts.searchEnabled = false;
    else if (arg === '--evals') opts.evals = true;
    else if (arg === '--card') opts.card = true;
    else if (arg === '--dry-run') opts.dryRun = true;
    else if (arg === '--json') opts.json = true;
    else if (arg === '--help' || arg === '-h') {
      console.log(
        'Usage: resident-a2a.mjs --agent <luce|vega|drago> [--card | --message "..."] [--view <slug>] [--pins <slug,...>] [--mode pi|core] [--no-boost] [--evals] [--json]',
      );
      process.exit(0);
    }
  }
  return opts;
}

function getBearerToken() {
  if (process.env.RESIDENT_A2A_TOKEN) return process.env.RESIDENT_A2A_TOKEN.trim();
  try {
    return execFileSync('kanidm-device-token', ['pi-cli'], {
      encoding: 'utf8',
      stdio: ['ignore', 'pipe', 'pipe'],
      timeout: 15_000,
    }).trim();
  } catch (err) {
    throw new Error(
      `Failed to obtain Kanidm pi-cli token (set RESIDENT_A2A_TOKEN or enroll kanidm-device-token): ${err.message}`,
    );
  }
}

async function main() {
  const opts = parseArgs(process.argv.slice(2));
  if (!ALLOWED_AGENTS.has(opts.agent)) {
    throw new Error(`Unsupported resident agent "${opts.agent}" (expected luce, vega, or drago)`);
  }
  if (opts.view && !CANONICAL_SLUG_RE.test(opts.view)) {
    throw new Error(`--view must be canonical lowercase kebab-case (got "${opts.view}")`);
  }
  for (const pin of opts.pins) {
    if (!CANONICAL_SLUG_RE.test(pin) && !/^[A-Z][A-Za-z0-9]*:[a-z0-9-]+$/.test(pin)) {
      throw new Error(`Invalid pin "${pin}": expected lowercase kebab-case terminal slug or Type:slug`);
    }
  }

  const base = opts.baseUrl.replace(/\/+$/, '');
  const agentBase = `${base}/${opts.agent}`;

  if (opts.card) {
    const res = await fetch(`${agentBase}/.well-known/agent.json`, {
      signal: AbortSignal.timeout(15_000),
    });
    if (!res.ok) throw new Error(`Agent card request failed (HTTP ${res.status})`);
    console.log(JSON.stringify(await res.json(), null, 2));
    return;
  }

  if (!opts.message.trim()) {
    throw new Error('Provide --message "..." (or --card to inspect the Agent Card).');
  }

  const token = getBearerToken();
  const clientName = opts.evals ? 'evals' : 'resident-agent';
  const res = await fetch(`${agentBase}/a2a/v1/turns`, {
    method: 'POST',
    headers: {
      'Content-Type': 'application/json',
      Authorization: `Bearer ${token}`,
      'Client-Name': clientName,
    },
    body: JSON.stringify({
      contextId: opts.contextId,
      messageId: `local-${Date.now()}`,
      body: opts.message,
      mode: opts.mode,
      client_name: clientName,
      dry_run: opts.dryRun,
      provenance: {
        client_agent: opts.clientAgent,
        host: hostname(),
        session_name: opts.sessionName,
        surface: 'a2a-skill',
        browser_page: opts.browserPage,
        org_boundary: opts.orgBoundary,
      },
      search: {
        enabled: opts.searchEnabled,
        mode: opts.searchMode,
        view: opts.view || undefined,
        pins: opts.pins.length ? opts.pins : undefined,
        boost_favorites: opts.boostFavorites,
      },
    }),
    signal: AbortSignal.timeout(90_000),
  });

  const payload = await res.json().catch(() => null);
  if (!res.ok || !payload) {
    throw new Error(`A2A turn failed (HTTP ${res.status}): ${JSON.stringify(payload)}`);
  }
  if (opts.json) {
    console.log(JSON.stringify(payload, null, 2));
  } else {
    console.log(payload.replyText || JSON.stringify(payload, null, 2));
  }
}

main().catch((err) => {
  console.error(err.message);
  process.exit(1);
});
