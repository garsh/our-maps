---
trigger: always_on
description: "Mandatory policy for 100% non-generative test/build/lint runs, tree-sitter skeletons, TypeScript intel, ast-grep search/rewrite, two-stage semantic code search, affected_tests/knip repo maps, difft semantic diffs, reranked/IDF verbatim summarize + spill handles, and host CLI slicers via local-gpu-subagent."
---
# Local GPU Subagent Offloading Policy (MANDATORY)

You have access to the `local-gpu-subagent` MCP server (10 non-generative, verbatim/deterministic tools) backed by a Python/tree-sitter/CLI compression layer and two optional local GPU retrieval endpoints on the Lenovo Legion (`192.168.253.103`): `Qwen3-Reranker-8B` (`:8081`) and `jina-code-embeddings-1.5b` (`:8082`). There are **zero local generative LLM models**—every tool returns verbatim code, verbatim log/diff excerpts, or deterministic diagnostics. Obey these routing rules on every turn:

1. **NEVER use native terminal/shell tools (`run_command`, `bash`, etc.) to run tests, builds, or typechecks first.**
   - Call `local_run_and_diagnose` (`cwd="~/work/ourmaps"`). **100% deterministic (0 network calls)**.
   - Pass a single `command` (`npm --prefix client run test`, `npm --prefix server run test`, `npx playwright test`, `npm run build`, `npm --prefix client run typecheck`) or batch multiple checks in one call via `commands=[...]` (returns `PASS (exit 0) [N/N passed: ...]` when all pass, or compact diagnostics only for failing commands).
   - Supports Vitest/Jest failures (stripping `happy-dom`/React stderr noise), `tsc`/`oxlint`/`eslint`/`ruff`/`pyright` deduplicated verbatim diagnostics, and noise-stripped head+tail excerpts (+ spill-to-scratch handle when truncated). Leave `group_warnings` off on normal runs; pass `group_warnings=True` (or `warning_rule="..."`) only when actively cleaning linter warnings.
2. **Large File Reading, Skeletons, Outlines & Multi-Range Reads — use `local_edit_packet` + targeted `read_file`:**
   - `local_edit_packet` is **100% deterministic (0 network calls)**.
   - Use `local_edit_packet(file_path, skeleton=True, cwd="~/work/ourmaps")` first on unfamiliar large TS/TSX/JS/JSX/Python/CSS files to inspect imports, types/interfaces, component props, and signatures with bodies collapsed to `{ ... }` and `Lstart-Lend` ranges.
   - Use `local_edit_packet(file_path, outline=True, cwd="~/work/ourmaps")` for compact `Lstart-Lend` outlines (including React landmarks, Markdown `#`–`####` headings, and CSS `@layer`/`@keyframes`/`:root` blocks).
   - Use `local_edit_packet(file_path, line_ranges=["120-165", "890-930"], cwd="~/work/ourmaps")` to read multiple non-contiguous slices in one call instead of chaining `read_file` turns.
   - Use `local_edit_packet(file_path, symbols=[...], cwd="~/work/ourmaps")` before editing known symbols (AST-hardened boundaries, capped call sites, detects `imported_only`), or `query="..."` for keyword-matched excerpts.
   - For files ≤ 150 lines, or a single targeted range, use `read_file(Path, StartLine, EndLine)`.
3. **Codebase Search (Regex, AST & Semantic) & Structural Rewrites — use `local_search_codebase` and `local_ast_rewrite`:**
   - Use `local_search_codebase(pattern=..., ast_pattern=..., lang=..., question="", cwd="~/work/ourmaps", glob="", mode="auto", exclude_tests=False, definitions_only=False)` instead of multi-turn `grep`/`rg` chains.
   - **Conceptual / unfamiliar-code queries** (no obvious identifier/regex): call `local_search_codebase(question="...", mode="semantic", cwd="~/work/ourmaps", glob="", exclude_tests=False)` — runs two-stage retrieval (`:8082` incremental SQLite code embeddings → `:8081` reranker) and returns verbatim `path:Lstart-Lend` excerpts.
   - **Exact syntax matches** (no comment/string/import noise): prefer `ast_pattern="..."` (`ast-grep`, 0 network). Always invoke `ast-grep` directly (never `sg`) if using CLI.
   - **Regex modes**: `mode="files"` (0 network), `mode="compact"` (1-line `path:line: code` index, 0 network), `mode="hunks"`, or `mode="auto"` (raw ≤ 4 KB, compact for 1–4 files / exhaustive queries, else `:8081` reranker with automatic silent IDF fallback).
   - For bulk structural refactors, use `local_ast_rewrite(ast_pattern, rewrite, cwd="~/work/ourmaps", lang=..., glob=..., paths=..., dry_run=True)` — preview the diff with `dry_run=True` first, then pass `dry_run=False` to apply.
4. **TypeScript Code Intelligence — use `local_ts_intel`:**
   - Use `local_ts_intel(action="definition"|"references"|"type_at"|"diagnostics", file_path, line=0, col=0, symbol="...", cwd="~/work/ourmaps")` (**0 network calls**) for exact inferred types, semantic-only references, jump-to-definition, and fast single-file diagnostics (warm workspace `ts.createLanguageService` worker with TS 7 `tsc --lsp` fallback).
5. **Repo Structure, Dependencies, Affected Tests & Unused Exports — use `local_repo_map`:**
   - `local_repo_map` is **100% deterministic (0 network calls)**. Use it instead of ad-hoc `find` / `wc -l` / walker scripts:
     - `mode="tree"` (`cwd="~/work/ourmaps"`, `path=...`, `glob=...`): line counts + exported symbols (`git ls-files`, `fd` fallback).
     - `mode="deps"` (`cwd="~/work/ourmaps"`, `path="<file>"`): outgoing imports, incoming source importers, covering tests.
     - `mode="affected_tests"` (`cwd="~/work/ourmaps"`, `path="a.ts,b.ts"` or empty for git-changed files): reverse-import BFS (up to 6 hops) returning direct + transitive test files so you can run targeted tests while iterating.
     - `mode="unused_exports"` (`cwd="~/work/ourmaps"`, `path="client"` or `"server"`, `use_knip=True` default): runs `knip` for accurate unused files, exports, types, and deps (falling back to the built-in heuristic scanner).
6. **Git Diffs & Commit History — use `local_analyze_git_diff` and `local_git_history`:**
   - Both are **100% deterministic (0 network calls)**.
   - Use `local_analyze_git_diff(repo_path="~/work/ourmaps", ref_range="HEAD", paths="", semantic=False)` (skips lockfiles/generated bundles when `paths` is empty; pass `semantic=True` for `difft` AST diffing to suppress whitespace/JSX reindentation noise).
   - Use `local_git_history(repo_path="~/work/ourmaps", query="", paths="", limit=15, include_patches=False)` (`include_patches=False` default; pass `include_patches=True` for bounded verbatim diffs).
7. **Verbose Read-Only CLI / Log Commands — `local_run_and_summarize` & Host CLI Slicers:**
   - Outputs ≤ 3,500 chars return raw. Larger outputs spill to `/tmp/local-gpu-mcp-spill/` and return 100% verbatim top-K numbered chunk excerpts ranked against `question` via `:8081` reranker (silently falling back to deterministic IDF if `:8081` is offline) + file handle — inspect slices with `local_edit_packet(line_ranges=[...])`.
   - Host CLI slicers: `yq` (YAML/TOML/JSON), `htmlq` (HTML CSS selectors), `duckdb` (SQL on CSV/JSON/Parquet), `fd` (`.gitignore`-aware file discovery), `scc` (LOC/language breakdown), `ast-grep` (never `sg`), `difft` (semantic AST diff).
8. **Graceful Offline Degradation (Gaming Mode):**
   - `:8081` and `:8082` on `192.168.253.103` are periodically stopped for gaming. **Do NOT stop and ask the user to restart a server on normal searches or commands**: all deterministic tools work uninterrupted, `:8081` falls back silently to deterministic IDF (or cosine-only in `mode="semantic"`), and if `:8082` is offline during `mode="semantic"`, simply switch to regex `pattern` or `ast_pattern` search and continue seamlessly.
