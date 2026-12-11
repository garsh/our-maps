---
trigger: always_on
description: "Mandatory policy to offload test runs, builds, large file reads, codebase searches, git diffs/history, test drafting/updates, and verbose CLI outputs to the local-gpu-subagent MCP server."
---
# Local GPU Subagent Offloading Policy (MANDATORY)

You have access to the `local-gpu-subagent` MCP server backed by a local RTX 5070 Ti. To conserve cloud quota, you MUST obey these routing rules on every turn:

1. **NEVER use native terminal/shell tools (`run_command`, `bash`, etc.) to run tests, builds, or typechecks first.**
   - Whenever executing tests, builds, or typechecks (either requested by the user or when verifying changes), you MUST call the MCP tool `local_run_and_diagnose(command, cwd="~/work/ourmaps")`.
   - Pass the matching npm/npx script directly to `local_run_and_diagnose`:
     - **Client Tests**: `npm --prefix client run test`
     - **Server Tests**: `npm --prefix server run test`
     - **E2E Tests**: `npx playwright test`
     - **Build**: `npm run build`
     - **Typecheck**: `npm --prefix client run typecheck`
   - Passing runs (`exit 0`) succeed locally with zero LLM calls even if the GPU LLM is offline.
2. **NEVER read files over 150 lines directly into cloud context first; skip `local_inspect_file` for single small files (≤ 150 lines).**
   - For files over 150 lines, call `local_inspect_file(file_path, question, cwd="~/work/ourmaps", extra_file_paths=...)` first to get exact file paths, line numbers, and function signatures, then read only the targeted line range if editing is required. Always pass an absolute `file_path` (or provide `cwd="~/work/ourmaps"`), and pass `extra_file_paths=[...]` when answering a question spanning 2–5 related files in one turn.
   - For single files ≤ 150 lines, skip `local_inspect_file` and read the file directly with your native file-reading tool.
3. **Use `local_search_codebase(pattern, question, cwd="~/work/ourmaps", glob="")`** instead of multi-turn native `grep`/`rg` + `read_file` chains when tracing usages or flows across files.
4. **Use `local_draft_code` and `local_update_test_file` for test scaffolding and boilerplate:**
   - For new files, call `local_draft_code(specification, reference_file_path, output_path="<path>", cwd="~/work/ourmaps", source_file_paths=[...], verify_command="...")` (e.g. `npm --prefix client run test -- <path>`, `npm --prefix server run test -- <path>`, or `npx playwright test <path>`; pass `overwrite=True` only when intentionally replacing an existing file) so the local LLM sees the actual source module(s) under test, writes directly to disk, and runs local verification/repair before returning. Do NOT natively `read_file` `reference_file_path` or `source_file_paths` just to pass them in.
   - For incremental updates to existing test files ≤ 12,000 chars, prefer `local_update_test_file(file_path, specification, reference_file_path, cwd="~/work/ourmaps", source_file_paths=[...], verify_command="...")` (use targeted native edits for larger files). Verify with `local_run_and_diagnose` if `verify_command` was omitted.
5. **Use `local_analyze_git_diff` and `local_git_history` for git diffs and commit archaeology:**
   - Use `local_analyze_git_diff(repo_path="~/work/ourmaps", task=..., ref_range="HEAD", paths="")` for working-tree, staged (`"--cached"`), commit-range (`"a..b"`), or single-commit (`"<sha>^!"`) diffs.
   - Use `local_git_history(repo_path="~/work/ourmaps", task=..., query="", paths="")` instead of native `git log`, `git show`, or `git log -S`.
6. **Use `local_run_and_summarize(command, question, cwd="~/work/ourmaps")`** for read-only informational commands with large outputs (e.g., `modern-web-guidance` searches, `docker logs`, CSV/JSON inspections).
7. **Cloud-Only Fallback (Mandatory):**
   - **Do NOT silently fall back to cloud-only** the first time in a session that a `local-gpu-subagent` tool returns `[LOCAL LLM UNAVAILABLE: ...]`.
   - Instead, **stop and ask the user** (using `ask_question` when available, or plain text in CLI sessions) whether they want to:
     1. **Start/restart the local LLM server** (`192.168.253.103:8080`) — once they confirm it is up, call `local_check_health()` to verify connectivity and retry; or
     2. **Continue cloud-only for the rest of this session** — once approved, proceed directly with native tools (`read_file`, `run_command`, `write_file`, `edit_file`, and any fallback payload already returned) without asking again in that session.
   - Non-LLM fast paths (passing `local_run_and_diagnose` runs on `exit 0`, small-file `local_inspect_file`, short outputs) continue working without interrupting the user.
