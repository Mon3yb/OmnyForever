# Fork workflow (Mon3yb/OmnyForever)

This repo is Mon3yb's fork of upstream **Omnyseus/OmnyForever**. These rules are for the fork only;
upstream's own docs stay as they are.

## Branches
- **Fork `master` = upstream `master` + the fork's own commits on top.** Never merge upstream into the
  fork. To catch up: `git fetch https://github.com/Omnyseus/OmnyForever.git master`, then rebase the
  fork's own commits onto it (`git rebase --onto FETCH_HEAD <old upstream base> master`).
  Commits upstream has already taken (e.g. merged from a fork PR) are dropped, not replayed.
- Merge fork PRs with squash or rebase, so fork `master` stays a straight line of own commits.
- **Before any force-push** of `master` (or another shared branch), push a backup branch first:
  `git push origin master:claude/master-backup-<yyyymmdd>`. Name the backup in the PR or reply.
- A force-push needs the user's OK each time.

## Versions
- Upstream owns the version numbers. Don't reuse one upstream has shipped or announced, for a Module
  or the suite tag (`v0.9.0-betaN`). A fork-only change takes the next number above upstream's
  current one and is marked "(fork)" in its commit subject and CHANGELOG line, under "Unreleased".
- If upstream later ships the same number for something else, renumber the fork commit while
  rebasing (TOC `## Version`, CHANGELOG, Module GLOSSARY/SPEC if they name it).

## Sending a change upstream
Sessions can't open PRs on Omnyseus/OmnyForever (the token only reaches the fork). Instead:
1. Make a branch in the fork from **upstream `master`** (not fork `master`) with only that change,
   e.g. `claude/<topic>-upstream`. Follow upstream's conventions (CLAUDE.md, GLOSSARY, SPEC, tests,
   CHANGELOG under "Unreleased") and leave fork-only commits out.
2. Run the tests (`luajit tests/run.lua` and `tests/smoke.lua` in each touched folder, `tests/tocs.lua`).
3. Write the PR description to the project files, e.g. `/mnt/project-files/omny-upstream/<topic>-pr.md`.
4. Give the user the compare link to open the PR themselves:
   `https://github.com/Omnyseus/OmnyForever/compare/master...Mon3yb:OmnyForever:<branch>`
5. Once upstream merges it, rebase fork `master` so the fork's copy of the change drops out.
