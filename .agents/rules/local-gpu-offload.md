---
trigger: always_on
description: "Mandatory policy for deterministic-first test/build/lint runs, symbol edit packets, codebase search, git diffs/history, optional test appends, and verbose CLI outputs via local-gpu-subagent."
---
# Local GPU Subagent Offloading Policy (MANDATORY)

You have access to the `local-gpu-subagent` MCP server backed by a deterministic Python compression layer and an optional local RTX 5070 Ti (`Qwen2.5-Coder-14B`). To conserve cloud quota without sacrificing accuracy, obey these routing rules on every turn:

1. **NEVER use native terminal/shell tools (`run_command`, `bash`, etc.) to run tests, builds, or typechecks first.**
   - Call `local_run_and_diagnose(command, cwd="~/work/ourmaps")`. **100% deterministic (zero LLM calls)** — works fast even when the GPU LLM is offline.
   - Pass the matching npm/npx script directly:
     - **Client Tests**: `npm --prefix client run test`
     - **Server Tests**: `npm --prefix server run test`
     - **E2E Tests**: `npx playwright test`
     - **Build**: `npm run build`
     - **Typecheck**: `npm --prefix client run typecheck`
   - Returns `PASS (exit 0)` on success, extracts complete failing `file:line — test name` lists and verbatim Expected/Received diffs for Vitest/Jest failures (stripping `happy-dom`/React stderr noise), formats deduplicated verbatim `tsc`/`oxlint`/`eslint` diagnostics, and returns noise-stripped head+tail excerpts for unrecognized failures. Leave `group_warnings` off on normal runs; pass `group_warnings=True` (or `warning_rule="..."`) only when actively cleaning linter warnings.
2. **Large File Reading & Symbol Context — use `local_edit_packet` + targeted `read_file`:**
   - `local_edit_packet` is **100% deterministic (zero LLM calls)**. Before editing or inspecting symbols in a file > 150 lines, call `local_edit_packet(file_path, symbols=[...], cwd="~/work/ourmaps")` (whole function when ≤ 120 lines, ~90 lines when longer, custom `max_lines` optional, plus capped call sites; detects imported-only symbols).
   - Use `local_edit_packet(file_path, outline=True, cwd="~/work/ourmaps")` for a compact declaration outline, or `query="..."` for deterministic keyword-matched symbol excerpts.
   - For files ≤ 150 lines, or specific line ranges located via `local_edit_packet` / `local_search_codebase`, use targeted `read_file(Path, StartLine, EndLine)`. (`local_inspect_file` has been removed.)
3. **Codebase Search & Cross-File Tracing — use `local_search_codebase(pattern, question, cwd="~/work/ourmaps", glob="")`:**
   - Use `local_search_codebase` instead of multi-turn native `grep`/`rg` + `read_file` chains and for exhaustive *"find every/all..."* searches.
   - Returns raw matches when ≤ 4,000 chars and a deterministic compact `path:line` index for 1–4 matching files (zero LLM). For 5+ files > 4 KB, it down-ranks pure imports, excludes test files when `question` asks for `"non-test"` / `"without tests"` / `"production-only"`, uses the local 14B LLM strictly as an integer-ID selector over verbatim excerpts (~4,000-char cap + `path (N hits)` index), and silently falls back to deterministic keyword ranking on transient read/timeout errors.
4. **Tests & Boilerplate — cloud by default; `local_update_test_file` optional:**
   - Write **all new test files** and **complex mocked/React/integration test edits** directly in cloud (`write_file` / `edit_file`). (`local_draft_code` has been removed.)
   - `local_update_test_file(..., append_only=True, target_describe="...", verify_command="...")` is **optional** only for simple, mechanical pure-unit test additions (e.g. `npm --prefix client run test -- <path>` or `npm --prefix server run test -- <path>`; at most **1 call per turn** — never batch in parallel; deduplicates single- and multi-line imports and restores the original file on failure, with `max_retries=1` and a 110s wall-clock budget).
5. **Git Diffs & Commit History — use `local_analyze_git_diff` and `local_git_history`:**
   - Use `local_analyze_git_diff(repo_path="~/work/ourmaps", ref_range="HEAD", paths="")` instead of native `git diff`. Returns a deterministic per-file diff stat, hunk line index, and bounded verbatim diff hunks (**zero LLM calls** by default; optional `summarize=True`).
   - Use `local_git_history(repo_path="~/work/ourmaps", query="", paths="", limit=15)` instead of native `git log`, `git show`, or `git log -S`. Returns deterministic compact commit logs with `include_patches=False` (**zero LLM calls** by default; optional `include_patches=True` and `summarize=True`).
6. **Verbose Read-Only CLI / Log Commands — `local_run_and_summarize` (optional):**
   - Use `local_run_and_summarize(command, question, cwd="~/work/ourmaps")` only for genuinely huge (> 3,500 chars) unstructured read-only outputs (e.g., `modern-web-guidance` searches, `docker logs`, large JSON/CSV inspections). Outputs ≤ 3,500 chars return raw; larger summaries are citation-verified.
7. **Local 14B Model Limits (Keep in Cloud):**
   - Most tools now run **100% deterministically** with zero LLM calls (`local_run_and_diagnose`, `local_edit_packet`, `local_analyze_git_diff`, `local_git_history`, `local_check_health`, and ≤ 4-file / ≤ 4 KB `local_search_codebase`).
   - The local 14B model (`Qwen2.5-Coder-14B`, serialized via semaphore with 90s read timeout) is used only for: 5+ file `local_search_codebase` ID reranking, optional simple pure-unit `local_update_test_file`, optional large `local_run_and_summarize`, and opt-in `summarize=True` on git tools.
   - **Keep in cloud**: code comprehension/review, architecture/security/correctness reasoning, debugging root causes, concurrency/state-machine analysis, new test files, and complex test edits.
8. **Cloud-Only Fallback (Mandatory):**
   - **Do NOT silently fall back to cloud-only** the first time in a session that a `local-gpu-subagent` tool returns `[LOCAL LLM UNAVAILABLE: ...]` (raised only for server-offline errors, not transient read timeouts which fall back automatically in search).
   - Instead, **stop and ask the user** (using `ask_question` when available, or plain text in CLI sessions) whether they want to:
     1. **Start/restart the local LLM server** (`192.168.253.103:8080`) — once they confirm it is up, call `local_check_health()` to verify connectivity and retry; or
     2. **Continue cloud-only for the rest of this session** — once approved, proceed directly with native tools (`read_file`, `run_command`, `write_file`, `edit_file`, and any fallback payload already returned) without asking again in that session.
   - All deterministic tools (`local_run_and_diagnose`, `local_edit_packet`, `local_analyze_git_diff`, `local_git_history`, ≤ 4-file / ≤ 4 KB `local_search_codebase`, and ≤ 3,500-char `local_run_and_summarize`) continue working with zero interruption even when the GPU server is offline.
