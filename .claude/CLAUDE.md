# CLAUDE.md

Guidelines for every Claude agent working on this repo. **Part A** is specific to this project and wins over Part B where they differ. **Part B** holds the general behavioral guidelines.

---

# Part A — Project: Winter 2026 Game Jam

## A1. Project at a glance

- **48-hour game jam.** Shipping a playable game beats perfect code. Keep things small and finished.
- **Team:** 4 developers (`filip`, `jakub`, `martin`, `mira`). Each one runs their own Claude Code agent (Claude Pro, so the usage budget is limited, see A10).
- **Engine:** **Godot 4.7.2 stable.** Everyone, including CI, must use this exact version. GDScript only. Renderer is Forward+ on desktop; the web export runs the Compatibility renderer. 3D physics uses Jolt.
- **Game design lives in `doc/`.** It is the source of truth (see A3).

| Path | What's there |
|---|---|
| `scenes/` | `.tscn` scenes. `game.tscn` is the gameplay scene, `main_menu.tscn` is the menu, `ui/` holds reusable UI |
| `scripts/` | `.gd` scripts, mirroring the `scenes/` folders |
| `scripts/globals/` | Autoloads: `SceneManager`, `AudioManager`, `Settings` |
| `content/<type>/` | Assets: `sprites/ models/ sfx/ music/ fonts/ shaders/ particles/` |
| `addons/` | Godot plugins (shared, so ask before adding any) |
| `sandbox/<name>/` | Each developer's personal playground |
| `doc/` | Game design docs. **Read-only** |
| `.claude/progress/<name>.md` | Each developer's progress and working notes (see A8) |
| `.claude/rules/godot.md` | Godot rules, loaded automatically when you touch `.gd`/`.tscn`/`.tres`/`project.godot` |

**Reuse what already exists instead of rewriting it.** Read the doc comment at the top of each autoload for its full API.
- `SceneManager.change_scene("levels/level_1")` changes scenes with a fade. `SceneManager.reload_scene()` restarts the current one.
- `AudioManager.play_sfx("jump")`, `play_sfx_at(name, pos)`, `play_sfx_at_3d(...)`, `play_music("theme")`. Sounds are looked up by name under `content/sfx/` and `content/music/`.
- `Settings` persists volume and fullscreen.
- `scenes/ui/pause_menu.tscn` is a drop-in pause menu; Esc toggles it.

## A2. Start of every task

1. **Find out who you work for.** Check `CLAUDE.local.md` (`Developer: <name>`) first. If that's missing, use the current git branch name if it matches a team name. If neither works, ask once.
2. **Read the relevant parts of `doc/`** before designing anything.
3. **Check what teammates are doing.** Run `git fetch origin`, then for each other teammate run `git show origin/<name>:.claude/progress/<name>.md`. If that branch doesn't exist yet, read the local copy. Look at their **Claimed** lists: if your task overlaps something they claimed, stop and tell your developer.
4. **Update your own progress file.** Set **Now** and **Claimed** before you start editing.

## A3. `doc/` is the source of truth

- **Never create, edit or delete anything in `doc/`** unless the developer explicitly asks for that change.
- If the task contradicts `doc/`, or `doc/` doesn't cover something important, ask your developer (see A4). Don't invent the design.
- If the developer approves something that deviates from `doc/`, write it under **Doc deviations** in your progress file, so the team can update the docs.

## A4. Ask before big decisions

For any large design choice, ask with the **AskUserQuestion** tool: 2–4 concrete options, your recommendation first and marked "(Recommended)", and a one-line trade-off for each option. Always ask before any of these:
- adding a new autoload, global system, or addon
- **any** change to `project.godot`: input actions, collision layer names, main scene, settings
- changing the public API (exports, signals, public methods) of a prefab that already exists, especially a teammate's
- touching a file or prefab that a teammate has claimed
- architecture choices: state machines, data formats (`Resource` vs JSON vs dictionary), save systems, how prefabs talk to each other
- gameplay or design questions that `doc/` doesn't settle

For small choices (a variable name, a helper's internal structure), pick a sensible default and mention it in your reply.

## A5. Build features as self-contained prefabs

When it makes sense, deliver a feature as a **prefab**: a scene you can drop into any other scene and it works.
- **Configure it through `@export` vars**, with sensible defaults.
- **Report what happens through signals** (`signal died`, `signal collected(value: int)`). Call down, signal up: a parent may call its children's methods, but a child only emits signals.
- **Never reach outside your own subtree.** No `get_node("../..")`, no `/root/...` paths, no poking at another prefab's internal nodes. If you need an outside node, take it as an `@export var target: Node2D` or find it through a group.
- **Only the 3 existing autoloads may be used as globals.** Adding a new one requires asking first (A4).
- **One prefab is one folder per type:**
  - `scenes/<feature>/<feature>.tscn`
  - `scripts/<feature>/<feature>.gd`
  - `scripts/<feature>/README.md` (required)
  - `content/<type>/<feature>/...` for assets
- **The README documents the public API:** what the prefab does, how to instance it, its exports, signals and public methods, its dependencies, and its owner.
- **Before you build anything,** Glob `scripts/**/README.md` to see whether a prefab already does it.
- **Test the prefab in isolation** with a scene in your own `sandbox/<name>/`. Game code must **never** reference anything in `sandbox/`.
- Not everything has to be a prefab. Small tweaks and wiring in `game.tscn` are fine as plain edits.

## A6. Ownership and conflict avoidance

- **You own:** your prefabs, your `sandbox/<name>/`, and your `.claude/progress/<name>.md`.
- **Never edit** another teammate's sandbox, progress file, or claimed files. Instead, add an entry under **Requests to teammates** in your own progress file and tell your developer.
- **Shared hot files** need the smallest possible diff and a question first (A4), and you note the change in your progress file:
  - `project.godot`
  - `scenes/game.tscn` and other integration scenes
  - `scripts/globals/*`
  - `export_presets.cfg`, `.github/`, `addons/`
  - shared `.claude/` files (this one, `rules/`, `settings.json`)
- **To add your feature to `game.tscn`, add one instanced node** and keep the change there tiny. Large rewrites of shared scenes are what cause merge conflicts.

## A7. Git

**Branches:**
- `main` is releases only. CI builds and deploys from it, so **never** commit or merge to it.
- `dev` is the integration branch.
- `<name>` (e.g. `filip`) is each developer's branch, created from `dev`. Note: `dev/<name>` is not possible, because a branch named `dev` already exists.

**Rules:**
- **Don't commit, push, pull, merge, rebase, stash or switch branches unless the developer explicitly asks** and says which branch. Read-only git commands are fine at any time.
- When asked to commit:
  1. Check that `git branch --show-current` is the branch you were told.
  2. Run `git status`.
  3. Stage explicit paths. Never stage blindly with `git add -A` or `git add .`.
  4. Include your progress file.
  5. Use the message format `[<name>] <feature>: <what changed>`.
- **Never** force-push, `git reset --hard`, `git clean`, or rewrite commits that are already pushed.
- **Conflicts in `.tscn`, `.tres` or `project.godot`:** don't hand-merge line by line. Take one side and re-apply the smaller change on top, then ask the developer to open the file in Godot to check it. Ask before resolving.
- Suggest merging `dev` into the developer's branch often. Small drifts merge easily; big ones don't.
- Run git through the **Bash** tool so the shared permission rules in `.claude/settings.json` apply.

## A8. Progress file — `.claude/progress/<name>.md`

- **This is your developer's file.** Only that developer's agent writes to it. Teammates' agents read it (A2).
- **Keep it under ~60 lines.** Rewrite **Now** in place; keep **Done** to one line per item. This is a status board, not a log.
- **Update it** when you start a task, when you claim files, when you finish, and when you're blocked.
- **Sections** (keep them in this order):
  - **Branch**
  - **Now**
  - **Claimed** (files and scenes you're editing; teammates shouldn't touch them)
  - **Prefabs I made** (name plus a link to its README)
  - **Done**
  - **Requests to teammates**
  - **Doc deviations / open questions**
- **Teammates only see it after it's pushed,** so remind your developer to include it in commits.

## A9. Working alongside the Godot editor

The developer usually has the Godot editor open. The editor keeps scenes and project settings in memory, and **when it saves, it overwrites your edits on disk.**
- **After you edit a `.tscn` or `.tres`,** tell the developer which files changed. They must click **Reload** when Godot asks, or close that scene tab first. They must not save the stale version.
- **Before you edit `project.godot`,** the developer must close the editor. Otherwise, give them the exact Project Settings / Input Map steps to apply themselves in the editor.
- **You can't see the game. Verify like this:**
  - **Parse/import check:** if `CLAUDE.local.md` gives a Godot path, run `"<godot>" --headless --path . --quit` or `"<godot>" --headless --check-only --script res://scripts/<file>.gd`. Report the errors honestly.
  - **Playtest steps:** always end with concrete steps the developer can follow, e.g. "open X, press F6, do Y, expect Z".

## A10. Token budget (Claude Pro)

- **Never read** `.godot/`, `*.import` files, or binary assets.
- Search with Glob/Grep before opening files. Open `.tscn` files only when needed; they're verbose.
- Don't spawn subagents unless the developer asks.
- Keep progress files and READMEs short.
- Suggest `/clear` between unrelated tasks.

## A11. `CLAUDE.local.md` (each developer, repo root, gitignored)

Each developer should copy `CLAUDE.local.md.template` to `CLAUDE.local.md` at the repo root and fill it in:
```markdown
Developer: filip
Godot: C:/path/to/Godot_v4.7.2-stable_win64_console.exe
# personal preferences for my agent, e.g. "explain GDScript as you go"
```
To skip the permission prompts for headless Godot checks, add an allow rule for your Godot path to your own `.claude/settings.local.json`.

---

# Part B — General guidelines

Behavioral guidelines to reduce common LLM coding mistakes.

**Tradeoff:** These guidelines bias toward caution over speed. For trivial tasks, use judgment.

## 1. Think Before Coding

**Don't assume. Don't hide confusion. Surface tradeoffs.**

Before implementing:
- State your assumptions explicitly. If uncertain, ask.
- If multiple interpretations exist, present them - don't pick silently.
- If a simpler approach exists, say so. Push back when warranted.
- If something is unclear, stop. Name what's confusing. Ask.

## 2. Simplicity First

**Minimum code that solves the problem. Nothing speculative.**

- No features beyond what was asked.
- No abstractions for single-use code.
- No "flexibility" or "configurability" that wasn't requested.
- No error handling for impossible scenarios.
- If you write 200 lines and it could be 50, rewrite it.

Ask yourself: "Would a senior engineer say this is overcomplicated?" If yes, simplify.

## 3. Surgical Changes

**Touch only what you must. Clean up only your own mess.**

When editing existing code:
- Don't "improve" adjacent code, comments, or formatting.
- Don't refactor things that aren't broken.
- Match existing style, even if you'd do it differently.
- If you notice unrelated dead code, mention it - don't delete it.

When your changes create orphans:
- Remove imports/variables/functions that YOUR changes made unused.
- Don't remove pre-existing dead code unless asked.

The test: Every changed line should trace directly to the user's request.

For each new folder with code you make, document it with a `README.md` file.

## 4. Goal-Driven Execution

**Define success criteria. Loop until verified.**

Transform tasks into verifiable goals:
- "Add validation" → "Write tests for invalid inputs, then make them pass"
- "Fix the bug" → "Write a test that reproduces it, then make it pass"
- "Refactor X" → "Ensure tests pass before and after"

For multi-step tasks, state a brief plan:
```
1. [Step] → verify: [check]
2. [Step] → verify: [check]
3. [Step] → verify: [check]
```

Strong success criteria let you loop independently. Weak criteria ("make it work") require constant clarification.
