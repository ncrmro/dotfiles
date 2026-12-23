# Agent session palette spike

The `zellij` package includes an `agent-sessions` command for a low-fidelity
agent status palette. It stores short-lived JSON leases under
`$XDG_RUNTIME_DIR/agent-sessions/`. Run these commands inside two Zellij panes
to test listing and focus behavior:

```shell
agent-sessions set demo-one working --agent codex --step "test the palette"
agent-sessions set demo-two waiting --agent pi --tab another-tab --step "wait for input"
agent-sessions list
agent-sessions fzf
```

The command reads `ZELLIJ_SESSION_NAME` and `ZELLIJ_PANE_ID` when writing a
lease. Press Enter in FZF to focus a selected pane in the current Zellij
session, or Ctrl-R to reload the list. Cross-session desktop focus is not part
of this spike. Leases become `stale` after five minutes by default (override
with `AGENT_SESSIONS_STALE_AFTER`). A later `agent-sessions set demo-one idle`
preserves existing metadata.
