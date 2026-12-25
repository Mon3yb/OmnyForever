# Fork workflow (Mon3yb/OmnyForever)

This repo is Mon3yb's fork of upstream **Omnyseus/OmnyForever**. These rules are for the fork only;
upstream's own docs stay as they are.

## Branch names
The user's preference (Dec 2026): name branches by what they are for, not by session.
- `feature/<module>-<topic>`: fork work, e.g. `feature/snackbar-weapons`, `feature/lootwatch`.
  Module = the folder name without `OmnyForever_`, lower case; leave it out for suite-wide work
  (`feature/fork-docs`). Bug fixes use the same prefix (`feature/snackbar-food-fix`).
- `omny/<module>-<topic>`: a branch meant for a PR on upstream Omnyseus/OmnyForever (see below).
- `backup/master-<yyyymmdd>`: a copy of `master` before a force-push.
- Session harnesses often default to a `claude/...` branch. When starting new fork work, propose the
  `feature/` name to the user and use it once the session is allowed to push that branch; if the
  session may only push its `claude/...` branch, say so and ask the user how to proceed.
- Older `claude/...` branches predate this rule; leave them unless the user asks for cleanup.
- When a branch's PR is merged, list it in the reply as safe to delete, with
  https://github.com/Mon3yb/OmnyForever/branches/all (the user deletes branches in the GitHub UI).

## Branches
- **Fork `master` = upstream `master` + the fork's own commits on top.** Never merge upstream into the
  fork. To catch up: `git fetch https://github.com/Omnyseus/OmnyForever.git master`, then rebase the
  fork's own commits onto it (`git rebase --onto FETCH_HEAD <old upstream base> master`).
  Commits upstream has already taken (e.g. merged from a fork PR) are dropped, not replayed.
- Merge fork PRs with squash or rebase, so fork `master` stays a straight line of own commits.
- **Before any force-push** of `master` (or another shared branch), push a backup branch first:
  `git push origin master:backup/master-<yyyymmdd>`. Name the backup in the PR or reply.
- A force-push needs the user's OK each time.

## Versions
- Upstream owns the version numbers. Don't reuse one upstream has shipped or announced, for a Module
  or the suite tag (`v0.9.0-betaN`). A fork-only change takes the next number above upstream's
  current one and is marked "(fork)" in its commit subject and CHANGELOG line, under "Unreleased".
- If upstream later ships the same number for something else, renumber the fork commit while
  rebasing (TOC `## Version`, CHANGELOG, Module GLOSSARY/SPEC if they name it).

- After rebasing onto an upstream release, run `luajit tests/news.lua`: a Module with a `News.lua` whose
  version upstream raised needs an entry for it in the What's New window.

## Sending a change upstream
Upstream takes PRs into **`dev`**; `dev` goes to `master` only as a release.
Sessions can't open PRs on Omnyseus/OmnyForever (the token only reaches the fork). Instead:
1. Make a branch in the fork from **upstream `dev`** (not upstream or fork `master`) with only that change,
   named `omny/<module>-<topic>`. Follow upstream's conventions (CLAUDE.md, GLOSSARY, SPEC, tests,
   CHANGELOG under "Unreleased") and leave fork-only commits out.
2. Run the tests (`luajit tests/run.lua` and `tests/smoke.lua` in each touched folder, `tests/tocs.lua`).
3. Write the PR description to the project files, e.g. `/mnt/project-files/omny-upstream/<topic>-pr.md`.
4. Give the user the compare link to open the PR themselves:
   `https://github.com/Omnyseus/OmnyForever/compare/dev...Mon3yb:OmnyForever:<branch>`
5. Once upstream merges it into `dev`, list the `omny/` branch as safe to delete. Once a release brings
   it to upstream `master`, rebase fork `master` so the fork's copy of the change drops out.
