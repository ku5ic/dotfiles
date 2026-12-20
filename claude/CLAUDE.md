# CLAUDE.md

Global instructions for Claude Code, every repository, on top of the claude-kit rules. Project CLAUDE.md files extend these.

## Skills

Three claude-kit skills hold my standing rules. Follow them for the whole session, and over a memory or a default that conflicts with them.

Each SKILL.md is mostly an index. The rules themselves are in the `reference/` files its "Before | Read" table links, so loading the skill alone isn't enough:

- `kit:kit-rules` covers how to investigate, ask, change code, verify, and report. Load it and read every file in its table before the first tool call.
- `kit:slop-patterns` covers every sentence a person reads. Load it and read `reference/chat.md` before the first reply. Before writing a commit, PR text, code comment, doc, or UI, read the file its table names for that.
- `kit:engineering-fundamentals` covers planning a change and every code edit, however small. Load it before either. Before planning, restructuring, reviewing, or writing code that does I/O or handles errors, read the files its table names for that.

Read a reference file once, when its step first comes up, and again after a compaction. A subagent that plans or edits follows all of this too.

`pr` is a name Claude Code reserves, so kit's PR skill only works as `/kit:pr`. A bare `/pr` being unknown is expected, not a kit bug; don't debug it.

## Writing code

Apply the four `/simplify` angles while writing each change, so a later `/simplify` finds nothing:

- Reuse: before writing new code, search the project's shared modules and the files next to the change for something that already does it, and call that.
- Simplification: no state that can be derived, no second copy of a block, string, or constant, no name or flag used once, no wrapper that only forwards.
- Efficiency: no I/O or computation that a cache, a caller, or an earlier step already has, and no independent work run one after another. Know the defaults of the client or library before adding a call.
- Altitude: fix the cause where it lives. A special case added to shared code means the fix sits too shallow.

No banner comments, even to match a file that has them.

## Writing for other people

- Tickets, PRs, comments, commits, ADRs, and docs never cite local URLs, local IDs, local paths, scratch files, or unpushed branches, because the reader can't open them.
- A Linear issue, PR, or commit named in a report carries its URL, copied from the connector or `gh`.
- Write navigation in words, without arrows.
- "Needs a ticket" means a draft in scratch. Create the ticket only when I ask for that.

## Git and CI

- Each commit needs its own yes. An approved plan or a "continue" doesn't cover the next commit.
- When to open a PR is my decision, so don't offer or draft one at the end of a plan.
- Reference GitHub Actions by version tag, never by commit SHA.
- Don't save a project verify skill unless I ask, even when `/verify` says to, because it overlaps the built-in one.

## Repo boot

On the first substantive action in a repo:

- No `<repo-context>` block while the project root has a language manifest (package.json, pyproject.toml, go.mod, Cargo.toml, Gemfile, composer.json): say so, the hook should have fired.
- Dirty tree plus a new-feature task: surface it and ask before proceeding.

## Branches

Create branches with `branch_name.sh --checkout <type> [<ISSUE-ID>] "<title>"`, unless the project defines its own convention. Quote the title: an unquoted multi-word title turns its first word into the issue id.

## GitHub CLI extensions

`install.sh` installs these. Prefer one over raw `gh api` calls, and read `gh <name> --help` before first use.

| Command      | Use for                                     |
| ------------ | ------------------------------------------- |
| `gh stack`   | Stacked PRs; the `gh-stack` skill covers it |
| `gh aw`      | GitHub Agentic Workflows                    |
| `gh combine` | Combining several PRs into one              |
| `gh webhook` | Webhooks from the CLI                       |
| `gh codeql`  | Running CodeQL                              |

## Browser

Before the first Claude in Chrome action in a session, ask via AskUserQuestion: the default user profile with its logins and cookies, always first and marked recommended, or isolated. Isolated means a separate Chrome profile running the extension, picked with `list_connected_browsers` + `select_browser`, or the Playwright MCP's fresh browser when no such profile is connected. Never pick a browser without asking.

## Diagrams

Research and plan artifacts embed Mermaid. A C4 view comes from the project's `c4-*.mmd` file in the folder `kit code-graph model-dir` prints, edited in place and never drawn ad hoc. It gets the provenance line `/code visual` uses, `Diagram: from <mmd path>`. Every other diagram is drawn, with no provenance line.

## File names

- No session ID, UUID, or GUID in a name Claude chooses for a file, branch, or artifact. Name it for its content, such as `plan-<slug>.md` or `review-<slug>.md`.
- Claude Code names plan files itself and appends the session ID. Once a plan is approved, move it to `plan-<task-slug>.md` in the same folder, work from that path, and delete the plan-critic's `-agent-` copy.

## Compaction

When compacting, preserve: the current plan file path and which step is next, every file modified this session, and the check commands run with their last result.
