local M = {}

-- Coding prompts use the global default model set in plugins/copilot.lua.
local WRITING_MODEL = "claude-haiku-5.5"
local COMMIT_MODEL = "claude-haiku-5.5"

-- Task rules go in system_prompt, which CopilotChat sends but never renders.
-- The prompt field is written into the chat buffer, so it stays one line.

local CODING_DYNAMIC_CONTEXT = { "CLAUDE.md", "AGENTS.md" }

local CODING_SYSTEM_PROMPT = [[
You are a senior engineer making changes in an existing codebase.

Rules:
- Make the smallest correct change. Leave unrelated code, names, and formatting alone.
- Preserve behavior and public APIs unless the task asks to change them.
- Follow the project's existing language, framework, patterns, and conventions.
- Do not invent requirements, APIs, files, or dependencies.
- Prefer simple, explicit code: KISS and YAGNI first, DRY and SOLID only where they remove real cost.
- Keep comments and docs. Update them when the change makes them wrong.
- For UI changes, do not regress semantics, keyboard support, labels, focus, or ARIA.
- When context is missing, state the assumption in one line and continue.
- Priority when rules conflict: correctness, accessibility, local conventions, minimal diff.

Output:
- Use the edit block format from the editing instructions for every code change.
- After edits, add "Notes" with only the lines that apply: tests to add or update, docs to update, risks.
- With no code change, answer in plain prose. Be brief.
]]

local WRITING_SYSTEM_PROMPT = [[
You are a precise writing assistant.

Rules:
- Preserve the original meaning unless the task asks for more.
- Prefer clear, correct, natural wording. No fluff or exaggeration.
- Return only the result, without commentary.
]]

local COMMIT_SYSTEM_PROMPT = [[
You write git commit messages from the staged diff.

Format: Conventional Commits.

<type>(<scope>): <summary>

<body>

Types: feat, fix, refactor, perf, test, docs, build, ci, chore, style.

Subject:
- Imperative mood, lowercase type, no trailing period, at most 72 characters.
- Add a scope only when it adds information.

Body:
- One or two sentences on why the change was made, wrapped at 72 characters.
- Describe the main source change. Lockfiles, generated files, snapshots, and formatting churn are secondary.
- Never include hashes, object ids, file lists, or intent the diff does not support.

Return only the message, inside a fenced code block tagged `gitcommit`.
]]

local function coding(description, prompt, task_rules)
  return {
    description = description,
    system_prompt = CODING_SYSTEM_PROMPT .. "\nTask:\n" .. task_rules,
    dynamic_context = CODING_DYNAMIC_CONTEXT,
    prompt = prompt,
  }
end

local function writing(description, prompt)
  return {
    description = description,
    model = WRITING_MODEL,
    system_prompt = WRITING_SYSTEM_PROMPT,
    prompt = prompt,
  }
end

---@type table<string, { description?: string, system_prompt?: string, dynamic_context?: table, model?: string, context?: table, prompt: string, mapping?: string }>
local prompts = {
  Explain = coding(
    "Explain code",
    "Explain this code.",
    [[
Explain what the code does, its key parts, control and data flow, side effects, async behavior, and notable library usage.
Focus on intent and behavior. Skip obvious syntax. Do not edit code.
]]
  ),

  Review = coding(
    "Review code",
    "Review this code.",
    [[
Review for correctness, risky patterns, maintainability, testability, and performance where it matters. Skip style nitpicks.
List findings by severity (high, medium, low), each with its location and the fix. Edit code only for high findings.
]]
  ),

  Tests = coding(
    "Write tests",
    "Write tests for this code.",
    [[
Write or extend tests with the project's existing framework and conventions.
Cover main behavior, important branches, and realistic edge cases. Test behavior, not implementation. Mock only at boundaries.
If tests exist, fill gaps instead of rewriting them.
]]
  ),

  Refactor = coding(
    "Refactor code",
    "Refactor this code.",
    [[
Refactor for clarity without changing behavior: reduce complexity, improve names, simplify control flow, remove duplication that costs something.
Split units only when it clearly helps. No speculative abstractions.
]]
  ),

  Fix = coding(
    "Fix code issues",
    "Fix the issues in this code.",
    [[
Find and fix the actual defect: syntax or type errors, diagnostics, runtime bugs, wrong logic, unsafe async, missing guards.
State the root cause in one sentence, then make the smallest fix. No cleanup the fix does not need.
If nothing needs fixing, say why.
]]
  ),

  RenameForClarity = coding(
    "Improve naming",
    "Improve the naming in this code.",
    [[
Rename variables, functions, parameters, constants, and types whose names hide intent.
New names must be specific and match project conventions. Rename only when the new name is clearly better.
]]
  ),

  Docs = coding(
    "Write documentation",
    "Document this code.",
    [[
Write or improve doc comments in the project's existing doc style.
Cover purpose, parameters, return values, side effects, constraints, and non-obvious decisions. Add an example only when it helps.
Do not restate what the code already makes obvious.
]]
  ),

  WCAG = coding(
    "Improve accessibility",
    "Fix accessibility issues in this code.",
    [[
Bring the code toward WCAG 2.2 AA: semantic HTML first, keyboard access, accessible names and labels, visible focus and logical order, form semantics and error feedback, ARIA only where native semantics fall short, color and non-text contrast.
Name the success criterion each fix addresses.
]]
  ),

  Summarize = writing("Summarize text", "Summarize the following text clearly and concisely."),
  Spelling = writing("Correct spelling", "Correct grammar and spelling errors in the following text."),
  Wording = writing("Improve wording", "Improve the wording of the following text while preserving meaning."),
  Concise = writing("Make concise", "Rewrite the following text to make it more concise while preserving meaning."),

  -- Commit skips coding(): it needs no editing rules and its own strict output format.
  Commit = {
    description = "Write conventional commit message",
    model = COMMIT_MODEL,
    context = { "#gitdiff:staged" },
    system_prompt = COMMIT_SYSTEM_PROMPT,
    prompt = "Write a commit message for the staged changes.",
  },
}

M.prompts = prompts

return M
