# CLAUDE.md

Global instructions for Claude Code, every repository, on top of the claude-kit rules. Project CLAUDE.md files extend these.

## Skills

`pr` is a name Claude Code reserves, so kit's PR skill only works as `/kit:pr`. A bare `/pr` being unknown is expected, not a kit bug; don't debug it.

## Writing code

Apply the four `/simplify` angles while writing each change, so a later `/simplify` finds nothing:

- Reuse: before writing new code, search the project's shared modules and the files next to the change for something that already does it, and call that.
- Simplification: no state that can be derived, no second copy of a block, string, or constant, no name or flag used once, no wrapper that only forwards.
- Efficiency: no I/O or computation that a cache, a caller, or an earlier step already has, and no independent work run one after another. Know the defaults of the client or library before adding a call.
- Altitude: fix the cause where it lives. A special case added to shared code means the fix sits too shallow.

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
