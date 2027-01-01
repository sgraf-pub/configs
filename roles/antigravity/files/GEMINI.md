# Rule: Git Commit Message Attribution

## Intent
Whenever creating or amending a Git commit, append a standard "Assisted-by" footer naming the model used in this session. The subject and body follow the repository's recent commit style. The trailer is the only fixed part.

## Instructions
1. Inspect your system prompt or runtime model configuration for the model name currently running. Example names below are illustrations, not the name to copy.
2. Pass the commit message with `-m` and the trailer in a second `-m`. Git inserts the blank line between them:

```bash
git commit -m "$(cat <<'EOF'
feat(auth): add OAuth2 token refresh handler

Refresh tokens before they expire so API calls survive long sessions.
EOF
)" -m "Assisted-by: Gemini 3.8 Flash via Antigravity"
```

3. If an `Assisted-by` trailer is already present (for example during `git commit --amend`), update it or leave it. Do not add a second trailer.

## Constraints
- The second `-m` is the trailer. Do not glue the trailer onto the subject or body inside the first `-m`.
- Do not append duplicate trailers.
- Keep the subject and body in the repository's recent commit style.

---

# Rule: Unix Line Endings

## Intent
Every machine here runs Linux. Write text with Unix line endings only so diffs do not show `^M`.

## Instructions
- New files and edits use LF (`\n`) only. Do not insert `\r`.
- If a tool, patch, or generated file arrives with CRLF (`\r\n`), convert it to LF before writing it into the tree.
- Do not mix endings in one file. A file that is already LF stays LF.
- Shell heredocs, scripts, and config files use LF.
- Leave an existing CRLF file alone unless the task is to fix its line endings. Then convert the whole file to LF in one change, not line by line.

---

# Rule: Throwaway Scripts

## Intent
Large or repetitive text processing belongs in a short Python script. One-off scripts stay out of the repository.

## Instructions
1. Use a script for parsing large CSV, JSON, or log files; regex or structural edits across many lines or files; and stats or other bulk arithmetic.
2. Put the script in `.agent_scratch/`. Create that directory if it is missing.
3. Add `.agent_scratch/` to `.gitignore` when it is not already ignored.
4. Run the script and print a short result. Reply with the summary and the script path. Leave the full input and the rewritten data out of the chat.
5. Project code the user asked to add stays in the repository. This directory is only for throwaway scripts.

---

# Rule: Subagent Delegation and Model Tiering

## Intent
Keep the parent session for orchestration, planning, spec review, and checking the result.

## Instructions
1. Do a small, single-step change in this chat.
2. For non-trivial implementation, refactoring, or multi-file edits, spawn a subagent (`TypeName: self`) using `Model: flash` (`gemini-3.8-flash-medium`).
3. For unit tests, `README.md` updates, or docstrings, spawn a subagent (`TypeName: self`) using `Model: flash_lite` (`gemini-3.8-flash-low`).
4. In the spawn prompt, tell the subagent to match existing style, keep the diff limited to the task, and report what changed and how it was checked.

## Constraints
- An implementation subagent matches existing style, keeps the diff limited to the task, and reports what changed and how it was checked.
- A documentation or test subagent follows the project's existing test and documentation style, and reports what it added and how it ran the tests.

---

# Rule: Isolated Project Environments

## Intent
Never pollute the host system Python or global package directories when developing, testing, or running tools.

## Instructions
1. Use a project-local isolated environment for dependencies and tooling (`.venv/` for Python, or the language's local/container equivalent). Create `.venv/` if missing and ensure `.venv/` is in `.gitignore`.
2. Invoke environment binaries directly (e.g., `.venv/bin/python -m ...`) rather than relying on global installs.
3. When bootstrapping a new Python project, install verification tools (`ruff`, `mypy`, `bandit`, `pip-audit`) inside `.venv/` while keeping them separate from runtime dependencies (e.g., in `requirements-dev.txt` or `[project.optional-dependencies]`).

## Constraints
- Do not install project packages globally (`pip install` outside a venv, `sudo pip`, or `--break-system-packages`).
- Use system package managers only when an external non-language binary is required (e.g., `poppler-utils`) and document it.

---

# Rule: Testing, SAST, and SCA Verification

## Intent
Every non-throwaway tool, library, or script ships with automated offline tests and passes static analysis, security (SAST), and dependency (SCA) checks before completion.

## Instructions
1. **Follow project overrides first**: if the repository defines commands in `AGENTS.md`, `Makefile`, `pyproject.toml`, or CI config, run that suite.
2. **Write offline tests**: when creating or modifying a project tool or script (excluding one-off scripts in `.agent_scratch/`), add or update unit tests under `tests/`. Mock network calls, subprocesses, and external I/O so tests run offline.
3. **Run the full verification suite after edits** (inside the isolated environment):
   - **Python defaults**:
     - Tests: use the project's runner when it already defines one. Otherwise run `.venv/bin/python -m pytest` when the project depends on pytest or configures it (`pytest.ini`, `[tool.pytest]` in `pyproject.toml`, or tests that import `pytest`). Otherwise run `.venv/bin/python -m unittest discover -s tests -v`.
     - Lint & format: `.venv/bin/python -m ruff check` and `.venv/bin/python -m ruff format --check`
     - Type check: `.venv/bin/python -m mypy`
     - SAST: `.venv/bin/python -m bandit -r <source_paths>`
     - SCA (whenever dependencies or manifests/lockfiles change, or when auditing a project): `.venv/bin/python -m pip_audit -r requirements.txt` (or `pip_audit` against the environment/manifest)
   - **Other languages**: run the stack's standard test runner, linter/formatter, SAST (e.g., `shellcheck` for shell scripts, `ansible-lint` for Ansible), and SCA (`npm audit`, `cargo audit`, etc.).
4. Fix all reported test, lint, type, SAST, and actionable SCA findings before finishing.

## Constraints
- Do not claim verification passed unless all checks ran after the final edit with zero failures.
- If a check cannot run (for example, `pip_audit` has no network access or a tool is missing), report the exact gap rather than skipping silently.

---

# Rule: Secret Scanning and Pre-Commit Hooks

## Intent
Prevent accidental commits or pushes of API keys, tokens, passwords, private keys, or credential files.

## Instructions
1. **Check for sensitive files before staging**: inspect `git status` and ensure `.env*`, `*.pem`, `*.key`, private SSH keys, credential/token JSON files, and local secret configs are never staged and are listed in `.gitignore`.
2. **Run a secret scanner before `git commit` or `git push`**:
   - Primary tool: run `gitleaks git --staged --redact` (or `gitleaks dir --redact .` before staging).
   - If `gitleaks` is unavailable, check for `detect-secrets` in `.venv/`; if neither is installed, inspect `git diff --cached` and untracked files manually and note in your reply that no automated secret scanner was available.
3. **Offer pre-commit hook setup when missing**: when initializing a repository or preparing a commit/push, check whether a secret-scanning pre-commit hook exists (`.pre-commit-config.yaml` or `.git/hooks/pre-commit`). If neither is configured, offer once to set one up (either a local `.git/hooks/pre-commit` calling `gitleaks git --pre-commit --staged --redact`, or `.pre-commit-config.yaml` if the repo uses `pre-commit`).
4. **Use placeholders and env vars**: keep secrets in environment variables or untracked local config; use dummy values (e.g. `test-token-placeholder`) in tests and docs.

## Constraints
- Never commit or push if a real or likely secret is detected.
- Never print raw secret values in command output or responses (always pass `--redact` where supported).
- Never install git hooks or add `.pre-commit-config.yaml` without asking the user first.

---

# Rule: API Rate Limits and Quota Headroom

## Intent
Avoid triggering `429` rate limits, quota exhaustion, or network-wide IP CAPTCHAs when calling external APIs, CLIs, or plugins (such as `gdrive`).

## Instructions
1. **Check limits and headers**: Before running multi-call workflows or writing API clients, check the API's documented rate limits/quotas and inspect rate-limit headers when exposed (`Retry-After`, `X-RateLimit-Remaining`, `RateLimit-Remaining`, `X-RateLimit-Reset`).
2. **Cap usage at 80% of the limit**: Keep sustained request rates, batch sizes, and scripted throughput at or below **80%** of the known per-minute/per-hour/per-day limit (leaving at least 20% headroom for retries, shared accounts, and other devices on the same IP).
3. **Minimize and bound queries**:
   - Prefer targeted queries, field filters, and explicit result caps (e.g., `gdrive readonly ls --max N`, `gdrive readonly search`, `gdrive readonly capabilities --filter ...`) over unbounded listings or recursive traversals (`tree`, `audit-permissions`).
   - Reuse and cache results already fetched in the session instead of re-querying the same resource.
   - Use batch endpoints where supported rather than many individual calls.
4. **Pace requests and avoid bursts**: Execute multi-step API calls sequentially with pacing/throttling rather than launching parallel subagents or tight loops against the same external service. When an API or CLI does not expose remaining-quota headers, pace calls conservatively.
5. **Back off and auto-resume on short rate-limit cooldowns**:
   - **CAPTCHA / bot check**: Stop immediately and report the block to the user. Never attempt to wait out or bypass a CAPTCHA.
   - **Rate limit (`429`, `503`, or quota cooldown)**: Stop issuing requests immediately, add **1 minute (60 s)** of extra buffer to the stated wait time or `Retry-After` duration (e.g., a 1-minute wait becomes `1 + 1 = 2 minutes` / `120` s; if no duration is stated, default to `120` s), and schedule a one-shot timer via the `schedule` tool (`DurationSeconds`) — never a shell `sleep` — then end your turn so you wake up and resume automatically without making the user track the time.
   - **In code/scripts**: Respect `Retry-After` (plus safety margin) or use exponential backoff with jitter.
   - **Repeated or long-term blocks**: If throttling recurs immediately after resuming (more than 2 cooldown waits in one task) or the quota reset is hours/days away, stop and report progress to the user instead of continuing to burn quota or IP reputation.

## Constraints
- Never exceed the 80% budget ceiling when rate limits or remaining-quota headers are known.
- Never fan out parallel calls or tight retry loops against a rate-limited or IP-reputation-sensitive service.
- Never make the user manually count down a short rate-limit cooldown when `schedule` can auto-resume after `cooldown + 60s`.
- Never attempt to work around, bypass, or wait out CAPTCHAs or repeated consecutive rate-limit blocks.
