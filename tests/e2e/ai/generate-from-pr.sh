#!/usr/bin/env bash
# Write Playwright e2e tests for a pull request with Claude Code and the Playwright test agents,
# then re-run the new tests to check them.
#
#   ai/generate-from-pr.sh --body ai/examples/registries-clear-filters.md [--base main]
#   ai/generate-from-pr.sh --pr 12                     # PR description and diff from GitHub (gh)
#
# Needs RANCHER_URL, TEST_USERNAME and TEST_PASSWORD (environment or tests/.env) for a Rancher that
# runs the PR's build of the extension. Options: --max-turns N (80), --model NAME (main session,
# claude-opus-5-5), --agent-model NAME (the Playwright agents, which ask for "sonnet"), --repeat N (2).
set -euo pipefail

pr='' body='' base='main' max_turns=80 model='' repeat=2
while [ $# -gt 0 ]; do
  case "$1" in
    --pr)          pr=$2; shift 2 ;;
    --body)        body=$(cd "$(dirname "$2")" && pwd)/$(basename "$2"); shift 2 ;;
    --base)        base=$2; shift 2 ;;
    --max-turns)   max_turns=$2; shift 2 ;;
    --model)       model=$2; shift 2 ;;
    # On Bedrock/Vertex the "sonnet" alias resolves to an older pinned model unless this is set.
    --agent-model) export ANTHROPIC_DEFAULT_SONNET_MODEL=$2; shift 2 ;;
    --repeat)      repeat=$2; shift 2 ;;
    -h|--help)     sed -n '2,11p' "$0"; exit 0 ;;
    *)           echo "unknown option: $1" >&2; exit 64 ;;
  esac
done
# On Amazon Bedrock the model IDs carry a region prefix; the "sonnet" alias would pick an older model.
if [ -n "${CLAUDE_CODE_USE_BEDROCK:-}" ]; then
  model=${model:-us.anthropic.claude-opus-5-5}
  export ANTHROPIC_DEFAULT_SONNET_MODEL=${ANTHROPIC_DEFAULT_SONNET_MODEL:-us.anthropic.claude-sonnet-5-5}
fi
model=${model:-claude-opus-5-5}
if [ -z "$pr" ] && [ -z "$body" ]; then
  echo "pass --pr <number> or --body <file>" >&2; exit 64
fi

cd "$(dirname "$0")/.."                       # tests/e2e: the agents, .mcp.json and CLAUDE.md live here
repo_root=$(git rev-parse --show-toplevel)
run_dir=${RUN_DIR:-$PWD/ai/.runs/$(date +%Y%m%d-%H%M%S)}
mkdir -p "$run_dir"

# --- 1. PR context -------------------------------------------------------------------------------
if [ -n "$pr" ]; then
  gh pr view "$pr" --json number,title,body,url \
    --template '# {{.title}} (#{{.number}})
{{.url}}

{{.body}}' > "$run_dir/pr.md"
  gh pr diff "$pr" --exclude yarn.lock --exclude tests/e2e/package-lock.json > "$run_dir/pr.diff"
else
  cp "$body" "$run_dir/pr.md"
  git -C "$repo_root" diff "$base...HEAD" -- . ':!yarn.lock' ':!tests/e2e/package-lock.json' > "$run_dir/pr.diff"
fi
# The GitHub token was only needed above. Keep it away from Claude and from the tests it writes and runs.
unset GH_TOKEN GITHUB_TOKEN

# Gate: only run when the PR asks for tests and lists at least one real scenario.
if ! grep -q '^## E2E test request' "$run_dir/pr.md" ||
   ! grep -E '^[[:space:]]*- (Given|When)' "$run_dir/pr.md" | grep -qv '…'; then
  echo "No filled-in '## E2E test request' section in the PR description; nothing to do." >&2
  exit 2
fi

# --- 2. The app must be up -----------------------------------------------------------------------
if [ -z "${RANCHER_URL:-}" ] && [ -f ../.env ]; then set -a; . ../.env; set +a; fi
code=$(curl -sk -o /dev/null -w '%{http_code}' "${RANCHER_URL:-unset}/ping" || true)
if [ "$code" != 200 ]; then
  echo "Rancher at RANCHER_URL='${RANCHER_URL:-}' is not reachable (ping: $code)." >&2; exit 3
fi

# --- 3. Claude writes the tests ------------------------------------------------------------------
sed "s|{{RUN_DIR}}|$run_dir|g" "$repo_root/.github/prompts/e2e-from-pr.md" > "$run_dir/prompt.md"

args=(
  -p
  --mcp-config .mcp.json --strict-mcp-config   # only the Playwright test server, also on a dev machine
  --permission-mode default                    # anything not allowed below is denied
  --allowedTools Read Write Edit Glob Grep Agent mcp__playwright-test
  # No shell at all: Claude Code lets read-only commands (cat, env, ...) through even when Bash is not
  # allowed, and the PR text is untrusted. Tests run through the MCP server's test_run tool instead.
  --disallowedTools Bash WebFetch WebSearch
  --max-turns "$max_turns"
  --model "$model"                             # explicit: the default differs per provider and env
  --output-format stream-json --verbose
)

# One line per message or tool call; subagent lines are indented.
progress='
  (if .parent_tool_use_id then "    " else "" end) as $in
  | if .type == "assistant" then
      .message.content[]?
      | if .type == "text" then $in + "> " + (.text | gsub("\n"; " ") | .[0:200])
        elif .type == "tool_use" then $in + "* " + .name + " " + (.input | tostring | .[0:120])
        else empty end
    elif .type == "result" then
      "== \(.subtype): \(.num_turns) turns, $\(.total_cost_usd // 0 | . * 100 | round / 100), \(.duration_ms / 1000 | floor)s"
    else empty end'

echo "Run folder: $run_dir"
set +e
SLOW_MO=0 claude "${args[@]}" < "$run_dir/prompt.md" | tee "$run_dir/claude.jsonl" | jq -r --unbuffered "$progress"
claude_status=${PIPESTATUS[0]}
set -e
# The session can end several turns while background agents run; the last result holds the report.
jq -rs 'map(select(.type == "result")) | last | .result // empty' "$run_dir/claude.jsonl" > "$run_dir/report.md"

# --- 4. Check the result ourselves, don't trust the agent's word ------------------------------
specs=$(git ls-files --others --modified --exclude-standard -- tests | grep '\.spec\.ts$' || true)
if [ -z "$specs" ]; then
  echo "Claude (exit $claude_status) changed no spec files. See $run_dir/report.md" >&2; exit 1
fi
echo "Verifying: $specs"
set +e
# shellcheck disable=SC2086  # one argument per spec file
TEST_RETRIES=0 npx playwright test $specs --project=chromium --retries=0 --repeat-each="$repeat" \
  --reporter=line,html 2>&1 | tee "$run_dir/verify.log"
verify_status=${PIPESTATUS[0]}
# shellcheck disable=SC2046
(cd "$repo_root" && npx eslint --max-warnings 0 $(git ls-files --others --modified --exclude-standard -- 'tests/e2e/*.ts')) \
  > "$run_dir/lint.log" 2>&1
lint_status=$?
# CLAUDE.md conventions that lint can't see. Warnings only: they go in the QA PR for the reviewer.
# shellcheck disable=SC2086
grep -nE 'page\.(getBy[A-Za-z]+|locator)\(|waitForTimeout|(^|[^.[:alnum:]_])setTimeout\(' $specs \
  | sed 's/^/locator or wait in a spec (CLAUDE.md: page objects only, web-first waits): /' \
  > "$run_dir/conventions.log"
set -e

echo
cat "$run_dir/conventions.log"
echo "Claude exit $claude_status, tests exit $verify_status, lint exit $lint_status," \
  "convention warnings $(wc -l < "$run_dir/conventions.log" | tr -d ' ')"
echo "Report: $run_dir/report.md   Log: $run_dir/claude.jsonl"
git status --short -- .
exit $(( verify_status || lint_status ))
