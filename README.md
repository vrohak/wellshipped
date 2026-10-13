# vrohak-skills

My Claude Code skills as a plugin. `/ship` plans, builds, reviews, verifies and lands a change, and
most other skills are steps it runs. The rest stand alone. `models/roles.md` sets which model runs
each review, exploration and build seat, and at what effort, and `agents/` holds the seat types
they run as. `worktrees.md` sets where sessions
change a repo and keep a task's working files, and which branch their work lands on, and
`worktree.sh` adds and removes each task's worktree.

## Requirements

- **Opus as the session model.** Sessions that run these skills still make some changes that
  land, such as resolving conflicts when `/ship` lands work, and `models/roles.md` lets only Opus
  make changes that land.
- **Claude Code 2.1.248 or newer**, for the seat types in `agents/`. They give each seat only the
  tools it needs, and keep the prompt cache of `/ship`'s author and verifier for an hour.
- **Subagent nesting on**, which it is by default: `/ship`'s author starts its own writers, so
  `CLAUDE_CODE_MAX_SUBAGENT_SPAWN_DEPTH` must be unset or at least 2.
- **`worktree.baseRef` set to `head`** in your user settings. `/ship`'s author merges writers that
  work in worktrees of their own, which then start from the author's last commit. The default,
  `fresh`, starts them from the remote's default branch, without the author's work.
- **A claude.ai sign-in.** `report`, `improve-codebase-architecture` and `prototype` publish their
  pages with Claude Code's Artifact tool, and `to-questionnaire` writes a Claude Doc. Without it, a
  report can still go into a pull request or the chat, a logic prototype is a local file and a
  questionnaire a Markdown file.
- **The GitHub CLI**, signed in, for `issues`, `pr`, `wayfinder` and pull requests from `/ship`.
- **Usage to spare.** A `/ship` run starts many Opus subagents: an author, reviewers, triage, a
  checker and a verifier. Expect it to take a large share of a smaller plan's limits.
- **Optional: the [Codex CLI](https://github.com/openai/codex)**, signed in, for GPT seats. The
  account needs the model `models/codex-run.sh` sets, and the script needs `timeout` on PATH,
  which macOS doesn't include. Without Codex, GPT seats run on Opus, and a GPT seat that fails
  is rerun on Opus.
- **For `spin-up`:** PowerShell 7 on Windows, which starts the session. To open a window for it,
  Windows Terminal on Windows, or tmux on Linux with Claude Code running inside it. Without them,
  it prints the command that opens the session.

## Install

You need read access to this repo, and git credentials Claude Code can use for it
(`gh auth setup-git` sets them up). In each repo where you want the skills:

```sh
claude plugin install vrohak-skills --marketplace vrohak/vrohak-skills --scope local
```

`--scope local` turns the plugin on for you in that repo only; `--scope user` turns it on
everywhere. Call skills by name, such as `/ship`. If another command has the same name, use
`/vrohak-skills:ship`.

Turn on updates once: `/plugin` → Marketplaces → vrohak-skills → Enable auto-update. Every push
here is a new version. To update by hand, run `claude plugin marketplace update vrohak-skills`
and `claude plugin update vrohak-skills@vrohak-skills`, then restart Claude Code.

## Editing

This repo is checked out at `~/.claude/skills/vrohak-skills/`, where Claude Code loads it in place
as `vrohak-skills@skills-dir`. Edits apply after `/reload-plugins`. Don't also install it from the
marketplace: the installed copy takes precedence, and local edits stop applying.

Skills link to each other, `models/` and `worktrees.md` by relative path, so the links work
wherever the plugin is installed. The manifest has no `version`, so every commit counts as a new
version.

## Credits

Some skills started as copies of MIT-licensed skills. They are maintained here and don't follow
upstream. The license texts are in [LICENSES](LICENSES).

- arena, blast-radius, create-verification-skill, how, interrogate, maintain-verification-skill
  and unslop come from [pstack](https://github.com/cursor/plugins/tree/main/pstack),
  copyright Lauren Tan, forked at `d0ef80d`. triage-findings includes guidance from interrogate's
  lead judgment.
- codebase-design, domain-modeling, grilling, improve-codebase-architecture, prototype,
  to-questionnaire, wait-what and wayfinder come from
  [mattpocock/skills](https://github.com/mattpocock/skills), copyright Matt Pocock.
