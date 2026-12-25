---
trigger: always_on
description: "Mandatory policy for deterministic-first test/build/lint runs, tree-sitter skeletons, TypeScript intel, ast-grep search/rewrite, affected_tests/knip repo maps, difft semantic diffs, deterministic summarize + spill handles, and host CLI slicers via local-gpu-subagent."
---
# Local GPU Subagent Offloading Policy (MANDATORY)

You have access to the `local-gpu-subagent` MCP server (11 deterministic-first tools) backed by a Python/tree-sitter/CLI compression layer and an optional local RTX 5070 Ti (`Qwen2.5-Coder-14B`). To conserve cloud quota without sacrificing accuracy, obey these routing rules on every turn:

1. **NEVER use native terminal/shell tools (`run_command`, `bash`, etc.) to run tests, builds, or typechecks first.**
   - Call `local_run_and_diagnose` (`cwd="~/work/ourmaps"`). **100% deterministic (zero LLM calls)**.
   - Pass a single `command` (`npm --prefix client run test`, `npm --prefix server run test`, `npx playwright test`, `npm run build`, `npm --prefix client run typecheck`) or batch multiple checks in one call via `commands=[...]` (returns `PASS (exit 0) [N/N passed: ...]` when all pass, or compact diagnostics only for failing commands).
   - Supports Vitest/Jest failures (stripping `happy-dom`/React stderr noise), `tsc`/`oxlint`/`eslint`/`ruff`/`pyright` deduplicated verbatim diagnostics, and noise-stripped head+tail excerpts (+ spill-to-scratch handle when truncated). Leave `group_warnings` off on normal runs; pass `group_warnings=True` (or `warning_rule="..."`) only when actively cleaning linter warnings.
2. **Large File Reading, Skeletons, Outlines & Multi-Range Reads — use `local_edit_packet` + targeted `read_file`:**
   - `local_edit_packet` is **100% deterministic (zero LLM calls)**.
   - Use `local_edit_packet(file_path, skeleton=True, cwd="~/work/ourmaps")` first on unfamiliar large TS/TSX/JS/JSX/Python/CSS files to inspect imports, types/interfaces, component props, and signatures with bodies collapsed to `{ ... }` and `Lstart-Lend` ranges.
   - Use `local_edit_packet(file_path, outline=True, cwd="~/work/ourmaps")` for compact `Lstart-Lend` outlines (including React landmarks, Markdown `#`–`####` headings, and CSS `@layer`/`@keyframes`/`:root` blocks).
   - Use `local_edit_packet(file_path, line_ranges=["120-165", "890-930"], cwd="~/work/ourmaps")` to read multiple non-contiguous slices in one call instead of chaining `read_file` turns.
   - Use `local_edit_packet(file_path, symbols=[...], cwd="~/work/ourmaps")` before editing known symbols (AST-hardened boundaries, capped call sites, detects `imported_only`), or `query="..."` for keyword-matched excerpts.
   - For files ≤ 150 lines, or a single targeted range, use `read_file(Path, StartLine, EndLine)`.
3. **Codebase Search & Structural Rewrites — use `local_search_codebase` and `local_ast_rewrite`:**
   - Use `local_search_codebase(pattern=..., ast_pattern=..., lang=..., question="", cwd="~/work/ourmaps", glob="", mode="auto", exclude_tests=False, definitions_only=False)` instead of multi-turn `grep`/`rg` chains.
   - Prefer `ast_pattern="..."` (via `ast-grep`, 0 LLM) when matching syntax without comment/string/import noise. Always invoke `ast-grep` directly (never `sg`) if using CLI.
   - Regex modes: `mode="files"` (0 LLM), `mode="compact"` (1-line `path:line: code` index, 0 LLM), `mode="hunks"`, or `mode="auto"` (raw ≤ 4 KB, compact for 1–4 files / exhaustive queries, else 14B ID reranker with TF-IDF fallback).
   - For bulk structural refactors, use `local_ast_rewrite(ast_pattern, rewrite, cwd="~/work/ourmaps", lang=..., glob=..., paths=..., dry_run=True)` — preview the diff with `dry_run=True` first, then pass `dry_run=False` to apply.
4. **TypeScript Code Intelligence — use `local_ts_intel`:**
   - Use `local_ts_intel(action="definition"|"references"|"type_at"|"diagnostics", file_path, line=0, col=0, symbol="...", cwd="~/work/ourmaps")` (**0 LLM calls**) for exact inferred types, semantic-only references, jump-to-definition, and fast single-file diagnostics (warm workspace `ts.createLanguageService` worker with TS 7 `tsc --lsp` fallback).
5. **Repo Structure, Dependencies, Affected Tests & Unused Exports — use `local_repo_map`:**
   - `local_repo_map` is **100% deterministic (zero LLM calls)**. Use it instead of ad-hoc `find` / `wc -l` / walker scripts:
     - `mode="tree"` (`cwd="~/work/ourmaps"`, `path=...`, `glob=...`): line counts + exported symbols (`git ls-files`, `fd` fallback).
     - `mode="deps"` (`cwd="~/work/ourmaps"`, `path="<file>"`): outgoing imports, incoming source importers, covering tests.
     - `mode="affected_tests"` (`cwd="~/work/ourmaps"`, `path="a.ts,b.ts"` or empty for git-changed files): reverse-import BFS (up to 6 hops) returning direct + transitive test files so you can run targeted tests while iterating.
     - `mode="unused_exports"` (`cwd="~/work/ourmaps"`, `path="client"` or `"server"`, `use_knip=True` default): runs `knip` for accurate unused files, exports, types, and deps (falling back to the built-in heuristic scanner).
6. **Tests & Boilerplate — cloud by default; `local_update_test_file` optional:**
   - Write **all new test files** and **complex mocked/React/integration test edits** directly in cloud (`write_file` / `edit_file`).
   - `local_update_test_file(..., append_only=True, target_describe="...", verify_command="...")` is **optional** only for simple pure-unit appends (e.g. `npm --prefix client run test -- <path>` or `npm --prefix server run test -- <path>`; max 1 call per turn; rollback on failure, 110s cap).
7. **Git Diffs & Commit History — use `local_analyze_git_diff` and `local_git_history`:**
   - Use `local_analyze_git_diff(repo_path="~/work/ourmaps", ref_range="HEAD", paths="", semantic=False)` (0 LLM default; skips lockfiles/generated bundles when `paths` is empty). Pass `semantic=True` (`difft`) to suppress whitespace/JSX reindentation noise. Opt-in `summarize=True`.
   - Use `local_git_history(repo_path="~/work/ourmaps", query="", paths="", limit=15)` (`include_patches=False` default, 0 LLM; opt-in `include_patches=True` / `summarize=True`).
8. **Verbose Read-Only CLI / Log Commands — `local_run_and_summarize` & Host CLI Slicers:**
   - Outputs ≤ 3,500 chars return raw. Larger outputs default to **0-LLM** IDF-ranked top-K numbered chunk excerpts + spill-to-scratch handle (`/tmp/local-gpu-mcp-spill/...`) — inspect slices with `local_edit_packet(line_ranges=[...])`. Pass `summarize=True` only when prose summarization is explicitly desired.
   - Host CLI slicers: `yq` (YAML/TOML/JSON), `htmlq` (HTML CSS selectors), `duckdb` (SQL on CSV/JSON/Parquet), `fd` (`.gitignore`-aware file discovery), `scc` (LOC/language breakdown), `ast-grep` (never `sg`), `difft` (semantic AST diff).
9. **Local 14B Model Limits (Keep in Cloud):**
   - Nearly all workflows run **100% deterministically** with zero LLM calls.
   - The local 14B model (`Qwen2.5-Coder-14B`, semaphore-serialized, 90s read timeout) is used only for: 5+ file regex `local_search_codebase` ID reranking, optional simple pure-unit `local_update_test_file`, and opt-in `summarize=True` on `local_run_and_summarize` / git tools.
   - **Keep in cloud**: code comprehension/review, architecture/security/correctness reasoning, debugging root causes, concurrency/state-machine analysis, new test files, and complex test edits.
10. **Cloud-Only Fallback (Mandatory):**
   - **Do NOT silently fall back to cloud-only** the first time in a session that a `local-gpu-subagent` tool returns `[LOCAL LLM UNAVAILABLE: ...]` (raised only for server-offline errors, not transient read timeouts which fall back automatically in search).
   - Instead, **stop and ask the user** (using `ask_question` when available, or plain text in CLI sessions) whether they want to:
     1. **Start/restart the local LLM server** (`192.168.253.103:8080`) — once they confirm it is up, call `local_check_health()` to verify connectivity and retry; or
     2. **Continue cloud-only for the rest of this session** — once approved, proceed directly with native tools without asking again in that session.
   - All deterministic tools continue working with zero interruption even when the GPU server is offline.
