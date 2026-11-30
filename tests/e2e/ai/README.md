# AI-written e2e tests from a PR description (hack week PoC)

`generate-from-pr.sh` reads a PR's description and diff, has Claude Code drive the Playwright test agents
(planner, generator, healer in `../.claude/agents/`) against a running Rancher, then re-runs the new
tests itself with `--retries=0 --repeat-each=2` and lints them.

- What to test comes from the **E2E test request** section of the PR template
  (`.github/pull_request_template.md`). The script exits 2 if that section is missing or still has the
  template placeholders.
- How to write tests comes from `../CLAUDE.md`.
- The prompt is `.github/prompts/e2e-from-pr.md`.

## Run locally

Needs Claude Code (`claude`) logged in, `jq`, and a Rancher that runs the PR's build of the extension.

```sh
cd tests/e2e
source ~/.e2e-local/env          # RANCHER_URL, TEST_USERNAME, TEST_PASSWORD
ai/generate-from-pr.sh --body ai/examples/registries-clear-filters.md --base hackweek/ai-e2e-agent \
  --agent-model claude-sonnet-5-5   # on Vertex/Bedrock; the "sonnet" alias is an older model there
ai/generate-from-pr.sh --pr 12   # from GitHub; set GH_REPO=<owner>/<repo> when working in a fork
```

Each run writes `ai/.runs/<timestamp>/`: `prompt.md`, `pr.md`, `pr.diff`, `claude.jsonl` (full agent
transcript), `report.md` (the agent's report, used as the QA PR description), `verify.log`, `lint.log`.

The browser is visible locally; set `CI=1` to run headless like GitHub Actions.

Discard a run's changes with `git restore -- specs tests pages fixture` plus `git clean` of any new files.
