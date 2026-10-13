# Model roles

Skills that start seats look up their models here. Change a role on its line and every skill follows.

| Role | Seats |
|---|---|
| arena runners | Opus, GPT |
| arena cross-judge | GPT |
| blast-radius panel | Opus, GPT |
| interrogate reviewers | Opus, GPT |
| how explorer | GPT |
| how explainer | Opus |
| ultracheck fact-checkers | Opus, GPT |
| ultracheck scout | Opus |
| ultracheck judge | Opus |
| ship author | Opus |
| implement writers | Opus |
| implement checkers | Opus |
| ship triage | Opus |
| verifier | Opus |

A panel role (arena runners, blast-radius panel, interrogate reviewers, ultracheck fact-checkers) runs one seat per entry, so the list length sets the count. The arena cross-judge must come from a different model family than the session running the arena, so when it can't run on GPT, the arena goes without one.

## Fanning out

Fan out with subagents: Opus seats through the Agent tool and GPT seats through `codex-run.sh`, as below. Start every seat of a fan-out in one message so they run in parallel. Keep a fan-out under 15 seats; with more items than that, give each seat a group of items.

Seats that share a prompt get it as one file in the scratchpad: GPT seats run that file through `codex-run.sh`, and each Opus seat's prompt tells it to read the file and follow it, adding only what differs per seat, such as its label and output file.

## Only Opus implements

GPT seats read, review, explore, judge and propose. They never make a change that lands: not code, tests, docs or config. A GPT seat may write temporary files, such as a probe test or a throwaway prototype, in a scratch directory that is deleted afterwards. Opus writes every permanent change. When a GPT proposal wins, Opus implements it; it never copies GPT's files into the project.

A role that writes permanent changes, such as the ship author and implement writers, must be Opus.

## Running a seat

A seat sees nothing of the current conversation. Its prompt carries everything it needs, including the path of each skill file it follows, since seats have no Skill tool. Point it at code by path or command rather than pasting the code, which would stay in this session's context, re-read on every later call.

A read-only seat changes nothing in the project except the output file its prompt names. An Opus one may still write scratch files, such as a probe, in the scratchpad.

**Opus.** Use the Agent tool with `model: opus` and `effort: xhigh`, so a seat's effort doesn't follow the session's, and one of this plugin's seat types, which carry only the tools a seat needs: `subagent_type: vrohak-skills:author` for the ship author, which starts the implement writers and is sent more work later, `vrohak-skills:long-seat` for the verifier, which waits on long jobs, and `vrohak-skills:seat` for every other seat. Tell a read-only seat in its prompt what it may write. Give a seat that writes code `isolation: "worktree"`, except the ship author, which works in the task's worktree, and remove its worktree once you have its work, as [worktrees.md](../worktrees.md#removing-a-worktree) describes.

**GPT.** Start GPT seats only through `codex-run.sh`, which sits next to this file. Write the prompt to a file in the scratchpad, then run it by its full path with the Bash tool and `run_in_background: true`:

```bash
bash <this folder>/codex-run.sh <read-only|scratch> <workdir> <prompt-file> <output-file>
```

- `read-only` reads and runs commands in `<workdir>`, usually the project, and cannot write anywhere.
- `scratch` can write only inside `<workdir>`, which must be under the scratchpad or another temp directory. It can still read the project by its path. For a prototype that needs the project's files, create a worktree there with `git worktree add`, and remove it with `git worktree remove` when done.

When the background command finishes, read `<output-file>`. The model and reasoning effort are set in `codex-run.sh`. If a GPT seat fails, or its answer says it could not read the files, run that seat on Opus, unless it is the arena cross-judge, and say so in the report. When the script exits 127, the Codex CLI isn't installed: treat every GPT seat that way for the rest of the session.

**Waiting.** A seat reports back when it finishes: an Opus seat with its reply, a GPT seat when its background command exits. Wait for that. Don't check output files, schedule wake-ups or keep a task list of seats while they run: every such turn re-reads the whole conversation.
