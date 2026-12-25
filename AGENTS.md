# Our Maps - Antigravity Agent Context

Welcome! This file provides essential context, rules, and workflows for the Our Maps repository. Read this to avoid wasting time figuring out the architecture or deployment commands.

## Tech Stack & Architecture
- **Client (`client/`)**: A React Single Page Application (SPA) built with Vite. It uses Leaflet (`react-leaflet`) for mapping, and is configured as a Progressive Web App (PWA) using `vite-plugin-pwa`.
- **Server (`server/`)**: An Express.js backend using SQLite (via the `sqlite` and `sqlite3` packages) for the database. It handles API requests, Google OAuth validation, and real-time collaboration via `socket.io`.
- **Shared (`shared/`)**: Types and shared utilities that both client and server can depend on.

## Local GPU Subagent Offloading Policy (MANDATORY)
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

## Specialized Skills
Refer to skills in `.agents/skills/` for detailed operational instructions:
- `ourmaps-workflow`: Deployment rules (`docker compose -p our-maps`), database backup procedures, dev server restarts, and offline tile download constraints.
- `maplibre-geospatial`: PMTiles and DEM tile protocols, 3D terrain handling, runtime monkey-patches in `MapView.tsx`, overscaling, and dataset preservation.
- `pwa-offline-first`: Instant offline hydration, service worker caching, and IndexedDB storage.
- `playwright-testing`: E2E test execution and canvas/WebGL assertions.

## Agent Development Rules
- **Build & Test Verification**: Verify changes that affect the build or tests using `local_run_and_diagnose` from the `local-gpu-subagent` MCP server (e.g. `npm run build`, `npm --prefix client run test`, or `npm --prefix server run test`). Do not run tests or builds if the only action taken was creating a commit (or other actions that do not alter the build output).
- **Git Commits**: Do not create or modify git commits until requested. Never git push unless requested. When requested to create commits, execute Git write commands (e.g. `git add <files>` and `git commit -m "<message>"`) as separate, unchained commands with sandbox bypass requested directly so that prefix-based auto-approval rules apply seamlessly without failing on the sandbox's read-only `.git` filesystem.
- **Tidying Up Before Commits**: When asked to "tidy up", "cleanup", or "polish" changes before or alongside committing:
  1. Inspect the git diff specifically for cleanup opportunities (dead code, debugging artifacts, redundant logic, simplifications, or formatting).
  2. Apply any refactorings/cleanups.
  3. Only then stage and commit the changes.
- **Pin Count Scale**: The system supports up to 5,000 pins and 100 layers per map, but the vast majority of real maps have fewer than 100 pins across a handful of layers. When evaluating algorithmic tradeoffs (e.g. whether to use a `Set` instead of an array scan), prefer the solution that performs better at the ≤100-pin scale. Do not over-engineer for the 5,000-pin practical case if it degrades the common case or adds meaningful complexity.
- **Handling Investigations**: If the user asks you to locate bugs or inefficiencies in the code, and you find several, then list them in an implementation plan (identified by capital letters). Include a description, example user scenarios to trigger it (understandable to an end-user, in addition to any more technical description), and the best fix. Also include a status for each item (planned, implemented, skipped). Estimate a complexity of each fix (how likely it is to introduce new bugs).
- **Public Link Sharing & Permissions Design**: When an authenticated user accesses a link-shared map (`is_public = 1`), they are automatically granted `view` permissions in `map_permissions` (`addMapViewerIfLinkShared`). This is an intentional product design decision to allow seamless persistence and collaboration without requiring the map owner to add each user individually. Do not flag this behavior as a permission escalation vulnerability in security audits.
- **Unthrottled WebSocket Writes for Map Imports**: Map imports (JSON, KML, GeoJSON) can contain up to 5,000 pins and burst-emit socket events upon import. Realtime socket writes by authenticated users are intentionally not rate-limited or throttled so that large map imports complete without pin loss or corruption. Do not flag unthrottled socket writes for authenticated users as a DoS vulnerability.
- **Global Contact Discovery for Authenticated Users**: The `/api/auth/filter-contacts` endpoint allows authenticated users syncing Google Contacts to check which contacts are registered OurMaps users without limiting batch size or restricting lookups to existing map collaborators. This is an intentional product design decision to facilitate finding and sharing maps with acquaintances. Do not flag this as an account enumeration vulnerability.
- **Wildcard Pattern Matching in Collaborator Search**: The `/api/auth/search-users` endpoint deliberately supports SQLite `LIKE` wildcards (`%` and `_`) via bound parameters. This is an intentional power-user feature allowing users to search with patterns (e.g. `j_n` or `b%@example.com`). It is safe from SQL injection via parameter binding; do not escape these wildcards or flag this behavior as a vulnerability in security audits.
- **3D Terrain Ocean Color**: With 3D Terrain on, ocean color is the basemap draped on the DEM mesh. AWS terrarium tiles store real bathymetry (about −6,000 m around Hawaii) and continental shelves; underwater hillshade is those depths. MapLibre sizes the far clip from the single DEM tile under the camera (`minElevationForCurrentTile`). While panning around an island that tile is often near sea level, so the deeper ocean falls outside the clip and parts of the water stop being colored. This dropout keeps getting reintroduced by flattening below-sea-level samples (terrarium red below 128, or `dem.min` / `dem.max`) to 0 m. Leave the DEM bytes and those min/max values alone, including land that is actually below sea level (Death Valley). The required fix is `extendFarPlaneForVisibleBathymetry` in `syncOfflineTerrain`: on every `_calculateNearFarZIfNeeded`, lower `minElevationForCurrentTile` to the lowest in-view `terrainElevation` sample (`dem.min * exaggeration` from the DEM tile manager `_inViewTiles`, or `getMinMaxElevation` on renderable mesh tiles). Never raise that min. Each render resets it from the center tile before the matrices are built, so the wrap has to run on every matrix rebuild. The wrap is installed once on the shared mercator prototype; every `syncOfflineTerrain` refreshes `_visibleBathymetryMap` so an orientation remount reads the live map. Do not change `setElevation` or `getElevationForLngLatZoom`. Do not scan tiles outside the view, and do not use a fixed depth. Missing DEM tiles still 404. A 0 m tile for a miss still blanks mountains. Skirt length stays `"auto"`.
