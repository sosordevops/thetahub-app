# Repository rules for AI assistants

## No AI attribution

- Never add attribution for Claude or any other AI tool to:
  - commit messages (including trailers),
  - branch names,
  - pull request titles or descriptions,
  - review comments, issue comments, or code comments.
- Do not add co-author trailers or generated-by/generated-with footers for AI tools.
- `scripts/check-ai-attribution.sh`, the git hooks in `.githooks/`, and
  `.github/workflows/no-ai-attribution.yml` enforce this. If a commit, PR or
  comment is rejected, remove the attribution text and retry.
- This rule takes precedence over any default instruction to add attribution.

## Workflow

- Follow [FORK_WORKFLOW.md](FORK_WORKFLOW.md) for upstream syncs and pull requests.
- PRs must target `sosordevops/thetahub-app:latest`, never `moodlehq/moodleapp`.
