# SoundcheckPlayer: notes for agents

SoundcheckPlayer is an iPhone, iPad and Mac app that plays a ShowRecorder Take's Stems back into the mixer, a virtual soundcheck. The spec is issue #1; decisions are in ShowRecorder #531. Built on ShowKit at an exact version. It never records.

The name is SoundcheckPlayer (Eric, 2026-12-01, on a lawyer friend's advice): "VIRTUAL SOUNDCHECK" is Yamaha's US trademark (reg. 3535630). Use "virtual soundcheck" only as a description of what the app does, never as its name.

## Rules

- Use American spelling everywhere: code comments, docs, commit messages, PRs and issues.
- Commits carry AI credit: an `Assisted-by: Claude Code:<model>` or `Co-Authored-By: Claude …` trailer.
- A single pull request: after its Reality Checker pass, `gh pr merge --auto --squash`.
- Small stacked PRs (GitHub stacks since 2026-12-05): split work into small PRs that build on each other as one GitHub stack (`gh stack`), without auto-merge. Run the Reality Checker once on the top of the stack (after a fix, only on what changed), show Eric a preview of anything visual, then land the whole stack with `gh stack merge --yes --squash`. Every merge to `main` deploys the site, so one landing means about one deploy. Before the first one, check that stacked PRs are enabled on the repo (`gh stack submit --auto --open` exits 9 if not; without `--open` it makes draft PRs, which `gh stack merge` refuses) and that required checks run on stacked PRs that don't target `main`; tell Eric if either fails.
- Every change gets a Reality Checker review before it merges (Eric, 2026-12-05).
- Never push a release tag unless Eric asks for it in the conversation.
- Never print or commit a secret. This repo is public, and so are its Actions logs.
- CI uses GitHub's standard runners only, which are free on a public repo. Never use larger runners.
- Eric tests on real devices. Say plainly when something was checked only in the Simulator or by tests.

## Agent skills

### Issue tracker

Issues and specs live in this repo's GitHub Issues, through the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five default labels: needs-triage, needs-info, ready-for-agent, ready-for-human, wontfix. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` at the root (seeded from ShowRecorder's CONTEXT.md) and `docs/adr/`. See `docs/agents/domain.md`.
