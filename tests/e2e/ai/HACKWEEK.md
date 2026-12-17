# Hack week 2026-11-30: AI-written e2e tests from a PR

Status: **proof of concept**, not rolled out. How to use the tooling is in [README.md](README.md).

## Idea

A developer opens a PR and fills in the **E2E test request** section of the PR template. A maintainer adds the
`ai-e2e` label. GitHub Actions then runs Claude Code, which drives the Playwright planner, generator and healer
agents against a live Rancher with the PR's build of the extension. The new tests are re-run, linted, and sent
back as a second PR (the "QA PR") into the feature branch for a human to review.

## What was built

- PR template section and prompt (`.github/prompts/e2e-from-pr.md`).
- `generate-from-pr.sh`: local loop and CI entry point, with verification (`--retries=0 --repeat-each=2`, lint, HTML report).
- `e2e-ai.yml`: `generate` job (read-only token) and `qa-pr` job (write token, no Claude, re-checks the patch paths).
- Claude runs on Amazon Bedrock; `refresh-bedrock-secrets.sh` copies temporary AWS credentials into the fork's secrets.

## Results

Three demo PRs in the fork, each stacked on `hackweek/ai-e2e-agent`:

| Demo PR | Feature | QA PR | Outcome |
|---|---|---|---|
| #1 `demo/registries-clear-filters` | Clear filters button | #4 | Tests written and passing |
| #2 `demo/vex-uri-validation` | VEX hub URI must be https | #6 | Tests written and passing |
| #3 `demo/registry-name-length` | 63-character name limit, with a deliberate off-by-one (`>=`) | #5 | Agent marked the test `test.fixme` instead of weakening it |

- Cost per PR: about $0.57 to $0.66 (Opus main session about two thirds, Sonnet agents about one third).
- CI time per PR: 12 to 16 minutes.
- The PR text for #3 never hinted at the bug; the agent found it from the behavior.

## Known problems

- **Credentials expire.** Bedrock credentials copied into secrets last about an hour. Label PRs right after running
  `refresh-bedrock-secrets.sh`. A long-lived IAM key needs the CLZ owner and has not been requested.
- **Silent failure.** The run for #2 was cut off by an expired credential and CI still showed success. Not fixed.
- **Intermittent console error** `Cannot read properties of undefined (reading 'getters')` on the registries page,
  flagged by the agents and not reproduced in verify runs.
- The QA PR gets no CI run of its own, because a PR opened with `GITHUB_TOKEN` starts no workflows.
- Only PRs from branches in the same repository get secrets.

## Pitfalls found (cost a 54-minute run)

- On Vertex or Bedrock the `sonnet` agent alias resolves to an older model and is slow. Pass the model explicitly
  (`--agent-model claude-sonnet-5-5`) and always pass `--model` for the main session.
- `--allowedTools` still lets read-only Bash through; only `--disallowedTools Bash` blocks it, including in subagents.
  Tests then run through the MCP `test_run` tool.
- In a fork of a fork, `github.event.pull_request.head.repo.fork` is true even for its own branches. Compare
  `head.repo.full_name == github.repository` instead.
- Demo branches need the tooling branch merged in, or the PR runs the old workflow copy.

## Next steps to make it real

1. Get a long-lived Bedrock key, or another way to authenticate CI.
2. Fail the job loudly on Claude API errors.
3. Decide who reviews QA PRs and what makes one mergeable.
4. Trial it on a real feature PR, for example the passed scenarios from #817.
