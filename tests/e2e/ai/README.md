# AI-written e2e tests from a PR description (hack week PoC)

Results, known problems and next steps: [HACKWEEK.md](HACKWEEK.md).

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

## Run in GitHub Actions

Add the `ai-e2e` label to a pull request, or run **E2E tests by Claude** (`.github/workflows/e2e-ai.yml`) by
hand with a PR number.

1. `generate` calls `e2e-ui.yml` in AI mode. It sets up the same environment as the normal e2e job (Rancher,
   SBOMScanner, the extension built from the PR head), then runs this script with `--pr`. Its token is
   read-only, and the script unsets it before Claude starts. The run folder and `tests.patch` are uploaded
   as the `ai-e2e-<attempt>` artifact. The patch only holds `specs/`, `tests/`, `pages/` and `fixture/`.
2. `qa-pr` checks the patch again (it refuses any other path and symlinks), applies it on the PR head,
   pushes `ai-e2e/pr-<N>`, and opens a PR into the PR's branch with the agent's report as description.
   Running again updates the same QA PR.

Claude runs on Amazon Bedrock. Needs the `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY` and `AWS_SESSION_TOKEN` secrets
(run `ai/refresh-bedrock-secrets.sh`; the temporary credentials last about an hour) and *Settings > Actions > Allow GitHub Actions to create and approve pull
requests*. Only PRs from branches in the same repository; forks get no secrets.

PoC limits:
- A PR opened with `GITHUB_TOKEN` starts no workflows, so the QA PR has no CI run of its own. `generate`
  already ran the new tests twice.
- Claude has no shell, but the tests it writes are code that runs on the runner, with the Claude key in the
  environment. Only people who can add labels can start a run; keep it to PRs you trust.
