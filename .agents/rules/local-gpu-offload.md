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
   - Passing runs (`exit 0`) succeed locally with zero LLM calls even if the GPU LLM is offline. Leave `group_warnings` off (default `PASS (exit 0)`) on normal runs; pass `group_warnings=True` (or `warning_rule="..."`) only when actively cleaning linter warnings.
2. **NEVER read files over 150 lines directly into cloud context first; use `local_edit_packet` before editing known symbols and skip `local_inspect_file` for single small files (≤ 150 lines).**
   - Before editing known symbols in a file > 150 lines, call `local_edit_packet(file_path, symbols=[...], cwd="~/work/ourmaps")` first (100% deterministic, zero GPU wait; returns whole short functions / ~40 lines for long ones plus capped call sites) instead of chaining `read_file` calls.
   - Use `local_inspect_file(file_path, question, cwd="~/work/ourmaps", extra_file_paths=...)` only for **focused comprehension questions** on 1 large file (> 150 lines) or 2–3 small related files (≤ 32 KB total). For single files ≤ 150 lines, skip both and read directly with your native file-reading tool.
   - **Never** use `local_inspect_file` for **exhaustive "find every/all occurrences" audits** (use `local_search_codebase` instead) or to read **known symbols/exact code before editing** (use `local_edit_packet`, or a targeted line-range native `read_file` once lines are located). `local_inspect_file` slices large files (32 KB cap) and emits a `[Coverage: ...]` notice when partial; treat partial-slice answers as non-exhaustive.
3. **Use `local_search_codebase(pattern, question, cwd="~/work/ourmaps", glob="")`** instead of multi-turn native `grep`/`rg` + `read_file` chains when tracing usages or flows across files, and instead of `local_inspect_file` for exhaustive *"find every/all..."* searches. It reranks matches across all files for `question` and returns ~4,000-char capped verbatim `path:line` excerpts + a `path (N hits)` index (skipping the LLM when raw matches ≤ 3,000 chars).
4. **Use `local_draft_code` and `local_update_test_file` for tests and boilerplate:**
   - Split responsibility strictly: **cloud decides exact inputs, edge cases, and expected values; local writes the test code and runs `verify_command`**.
   - For new files, call `local_draft_code(specification, reference_file_path, output_path="<path>", cwd="~/work/ourmaps", source_file_paths=[...], source_symbols=[...], verify_command="...")` (e.g. `npm --prefix client run test -- <path>`, `npm --prefix server run test -- <path>`, or `npx playwright test <path>`; pass `overwrite=True` only when intentionally replacing an existing file; pass `source_symbols` to scope large source modules) so the local LLM writes directly to disk and runs local verification/repair before returning. Do NOT natively `read_file` `reference_file_path` or `source_file_paths` just to pass them in.
   - For existing test files ≤ 12,000 chars, call `local_update_test_file(file_path, specification, reference_file_path, cwd="~/work/ourmaps", source_file_paths=[...], source_symbols=[...], verify_command="...")`. For test files > 12,000 chars, call `local_update_test_file(..., append_only=True, target_describe="...")` to splice new tests without rewriting the file (use targeted native edits only when modifying existing middle lines). Verify with `local_run_and_diagnose` if `verify_command` was omitted.
5. **Use `local_analyze_git_diff` and `local_git_history` for git diffs and commit archaeology:**
   - Use `local_analyze_git_diff(repo_path="~/work/ourmaps", task=..., ref_range="HEAD", paths="")` for working-tree, staged (`"--cached"`), commit-range (`"a..b"`), or single-commit (`"<sha>^!"`) diffs.
   - Use `local_git_history(repo_path="~/work/ourmaps", task=..., query="", paths="")` instead of native `git log`, `git show`, or `git log -S`.
6. **Use `local_run_and_summarize(command, question, cwd="~/work/ourmaps")`** for read-only informational commands with large outputs (e.g., `modern-web-guidance` searches, `docker logs`, CSV/JSON inspections).
7. **Local 14B Model Limits (Keep in Cloud):**
   - The local backend is a 14B model (`Qwen2.5-Coder-14B`, 32k context) — ideal for deterministic tools (`local_run_and_diagnose`, `local_edit_packet`, `local_search_codebase`), focused single-file comprehension, failure diagnosis, and boilerplate/test drafting with verification.
   - **Do NOT offload to the local LLM**: exhaustive codebase audits (*"find every/all..."*), cross-file architectural/security/correctness reasoning, subtle concurrency/state-machine analysis, or deciding test edge cases and expected assertions. Keep those in the cloud model using deterministic verbatim excerpts (`local_search_codebase` / `local_edit_packet`).
8. **Cloud-Only Fallback (Mandatory):**
   - **Do NOT silently fall back to cloud-only** the first time in a session that a `local-gpu-subagent` tool returns `[LOCAL LLM UNAVAILABLE: ...]`.
   - Instead, **stop and ask the user** (using `ask_question` when available, or plain text in CLI sessions) whether they want to:
     1. **Start/restart the local LLM server** (`192.168.253.103:8080`) — once they confirm it is up, call `local_check_health()` to verify connectivity and retry; or
     2. **Continue cloud-only for the rest of this session** — once approved, proceed directly with native tools (`read_file`, `run_command`, `write_file`, `edit_file`, and any fallback payload already returned) without asking again in that session.
   - Non-LLM fast paths (passing `local_run_and_diagnose` runs on `exit 0`, `local_run_and_diagnose(..., group_warnings=True)`, known-symbol `local_edit_packet`, small `local_search_codebase` results `<= 3,000` chars, small-file `local_inspect_file`, short outputs) continue working without interrupting the user.
