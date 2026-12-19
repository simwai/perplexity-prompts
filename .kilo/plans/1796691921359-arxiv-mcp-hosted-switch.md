# Plan: Switch arXiv MCP to hosted HTTP instance

## Goal

Replace the locally-run arXiv MCP server (`uvx arxiv-mcp-server`) with the public hosted HTTP instance (`https://arxiv.caseyjhand.com/mcp`) in both MCP config files, eliminating the local uvx/Python dependency for arXiv.

## Affected files

1. `kilo.json` — arXiv server entry (currently lines 66-73)
2. `.mcp.json` — arXiv server entry (currently lines 35-42)

## Change detail (identical in both files)

Before:

```json
"arxiv": {
  "type": "local",
  "command": ["uvx", "arxiv-mcp-server"],
  "timeout": 30000
},
```

After:

```json
"arxiv": {
  "type": "http",
  "url": "https://arxiv.caseyjhand.com/mcp"
},
```

## Decisions

- Option A (hosted HTTP) selected by user; no uvx install required; works immediately.
- Both config files must be updated together to stay in sync (AGENTS.md documents them as synced files).
- AGENTS.md Tier 1 docs block (lines 90-96) documents `arxiv` as a stdio command — update the doc block to match the new HTTP entry for consistency.

## Validation

- After edits, confirm both JSON files parse as valid JSON.
- Confirm `arxiv` entries are identical in structure across `kilo.json` and `.mcp.json` (type: http, same url).

## Out of scope

- Removing `scripts/ensure-uvx.ps1` (uvx may be used elsewhere).
- Removing `uvx` from PATH or uninstalling uv.
- Any runtime testing of the arXiv MCP connection.

## Execution

An implementation-capable agent should:

1. Edit `kilo.json` and `.mcp.json` per the change detail above.
2. Optionally update AGENTS.md Tier 1 docs block for arxiv.
3. Validate JSON syntax in both files.
4. Report the diff.
