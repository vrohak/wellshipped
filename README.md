# vrohak-skills

My Claude Code skills as a plugin. `/ship` plans, builds, reviews, verifies and lands a change, and
most other skills are steps it runs. The rest stand alone. Each of `/ship`'s reviews, fix checks
and verifications starts a new session, so no session's context carries the whole run.
`models/roles.md` sets which model runs each review, exploration and build seat, and at what
effort, and `agents/` holds the seat types they run as. `worktrees.md` sets where sessions
change a repo and keep a task's working files, which branch their work lands on and when a task
is done, and `worktree.sh` adds and removes each task's worktree and clears what finished tasks
leave, background sessions whose window was closed included.

## Requirements

- **Opus as the session model.** `/ship` and `/implement` write code in the session that runs
  them, and `models/roles.md` lets only Opus make changes that land. Make it your default model:
  `/ship`'s later sessions start with your default model, effort and permission mode, so an
  autopilot run also needs a default permission mode that doesn't stop to ask.
- **Ask rules for landing, pushing and pull requests** in your user settings. The skills rely on
  them to ask before each landing, push and PR: the permission prompt is your go-ahead, in auto
  mode too, and no skill asks in another way. Without them, a session lands and pushes without
  asking. In `~/.claude/settings.json`:

  ```json
  "permissions": {
    "ask": [
      "Bash(git push *)", "PowerShell(git push *)",
      "Bash(git -C * push *)", "PowerShell(git -C * push *)",
      "Bash(gh pr create *)", "PowerShell(gh pr create *)",
      "Bash(gh pr merge *)", "PowerShell(gh pr merge *)"
    ]
  }
  ```

- **Claude Code 2.1.248 or newer**, for the seat types in `agents/`. They give each seat only the
  tools it needs, and keep the prompt cache of `/ship`'s verifier for an hour.
- **Git Bash and PowerShell 7 on Windows.** Claude Code's Bash tool runs Git Bash, and the skills
  run their scripts with that tool: `bash` in PowerShell finds WSL's first. The scripts use
  PowerShell 7 where Git Bash falls short: to start `spin-up`'s sessions and to see which sessions
  a window shows.
- **`worktree.baseRef` set to `head`** in your user settings. `implement` merges writers that work
  in worktrees of their own, which then start from the session's last commit. The default,
  `fresh`, starts them from the remote's default branch, without the session's work.
- **A claude.ai sign-in.** `report`, `improve-codebase-architecture` and `prototype` publish their
  pages with Claude Code's Artifact tool, and `to-questionnaire` writes a Claude Doc. Without it, a
  report can still go into a pull request or the chat, a logic prototype is a local file and a
  questionnaire a Markdown file.
- **The GitHub CLI**, signed in, for `issues`, `next-issues`, `pr`, `wayfinder` and pull requests
  from `/ship`.
- **Usage to spare.** A `/ship` run starts many Opus subagents: reviewers, checkers and a
  verifier, and a big change gets its reviewers once for each of its areas, plus one for how
  they fit together. Expect it to take a large share of a smaller plan's limits.
- **Optional: the [Codex CLI](https://github.com/openai/codex)**, signed in, for GPT seats. The
  account needs the model `models/codex-run.sh` sets, in a CLI version recent enough to offer
  it, and the script needs `timeout` on PATH, which macOS doesn't include. Without Codex, GPT
  seats run on Opus, and a GPT seat that fails is rerun on Opus.
- **For `spin-up`, which `/ship` uses between phases and `next-issues` uses to start batches:**
  Windows Terminal on Windows, or tmux on Linux with Claude Code running inside it, to open a
  window for the session. Without them, it prints the command that opens the session. Turn on
  **Push when actions required** in `/config` (`inputNeededNotifEnabled` in your user settings),
  so a session reaches your phone when it stops on a permission prompt or question. It pushes
  only over Remote Control, which `spin-up` turns on for a session started from one that has it.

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
marketplace: the installed copy takes precedence, and local edits stop applying. Landing on `main`
there makes a change live for every new session.

Skills link to each other, `models/` and `worktrees.md` by relative path, so the links work
wherever the plugin is installed. The manifest has no `version`, so every commit counts as a new
version.

After changing how `worktree.sh add` catches a target up with its remote, run
`bash worktree-test.sh`, which checks it in scratch repositories.

## License and credits

This plugin is under the [MIT license](LICENSE). Some skills started as copies of MIT-licensed
skills. They are maintained here and don't follow upstream. Their copyright notices are in
[LICENSES](LICENSES) and must stay with any copy of them.

- arena, blast-radius, create-verification-skill, how, interrogate, maintain-verification-skill
  and unslop come from [pstack](https://github.com/cursor/plugins/tree/main/pstack),
  copyright Lauren Tan, forked at `d0ef80d`. triage-findings includes guidance from interrogate's
  lead judgment.
- codebase-design, domain-modeling, grilling, improve-codebase-architecture, prototype,
  to-questionnaire, wait-what and wayfinder come from
  [mattpocock/skills](https://github.com/mattpocock/skills), copyright Matt Pocock.
