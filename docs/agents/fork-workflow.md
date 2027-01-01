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
- That number is not claimed while the work is in progress: see rule 3 under "Parallel sessions".
- If upstream later ships the same number for something else, renumber the fork commit while
  rebasing (TOC `## Version`, CHANGELOG, Module GLOSSARY/SPEC if they name it).

## Parallel sessions and test installs
Several sessions work at once, each in its own worktree, sometimes on the same Module, and the game
has one AddOns folder. These rules keep an installed build findable and the branches mergeable.

1. **Commit before every install, and install with `tools/install.sh`.** No copying by hand.
   `tools/install.sh OmnyForever_SnackBar` builds the folder from a commit (default `HEAD`), refuses
   a folder with uncommitted changes, compares, backs up the game folder and its SavedVariables,
   copies, verifies, keeps a reinstall copy and says whether a `/reload` is enough. All of it goes to
   `~/Dokumente/Claude`, with one manifest, `omnyforever-installed.tsv` (per folder: version, commit,
   branch, date, backup, copy).
   - `tools/install.sh --status` before an install and when something looks off in game: `CHANGED`
     means the game folder is no longer the recorded build (an update from upstream, or a copy by hand).
   - `tools/install.sh --reinstall` puts every recorded build back from its commit.
   - It refuses a commit that does not contain the build the manifest records for that folder: that
     install would drop another branch's work. Merge first (rule 2); `--replace` only when dropping
     it is meant (a downgrade, or the first install after a rebase of fork `master`).
   - `OMNY_ADDONS`, `OMNY_SAVEDVARS` and `OMNY_BACKUPS` point it at a scratch folder for a trial run.
2. **One integration branch holds what is installed:** fork `master` plus the feature branches under
   test, merged (`git merge --no-ff feature/<x>`). A session whose Module another session also has
   under test merges its branch into it and installs from there, not from its own worktree. A session
   alone on its Module may install from its own branch; the script's refusal tells when that is no
   longer true.
   - **Proposal, for the user to decide** (they create branches themself): the name `test/installed`,
     kept local and in a worktree of its own (a branch can be checked out in one worktree only), so
     every session merges and installs with `git -C <that worktree> ...`. Until it exists, ask.
   - It is throwaway: never a PR, never a base for other work. After a rebase of fork `master`, set
     it back to `master` and merge the branches under test again.
3. **A feature branch does not touch the TOC `## Version`, `CHANGELOG.md` or `News.lua`.** Every
   session claiming "the next number" was the source of all merge conflicts. They are set once, in
   the last commit of the branch's PR, after it is rebased onto the current fork `master` and right
   before it merges: then the next number is unambiguous.
   - The tests allow this. `tests/news.lua` only asks that the newest `News.lua` entry equals the
     TOC's version and that each entry's version is in `CHANGELOG.md`; with all three untouched it
     passes. `tests/tocs.lua` does not look at the version: it checks the header fields and that
     every listed file exists, so do add new files to the TOC's file list on the feature branch.
   - `tests/news.lua` fails when a Module with a `News.lua` gets a new `## Version` without a
     News entry and a CHANGELOG line for it, so that last commit changes all three together.
   - A test build therefore shows the old version in game. The manifest's commit says which build
     it is, not the number. The integration branch needs no number either.
4. **Rebase fork `master` onto each upstream beta when it lands**, not weeks later ("Branches"
   above: rebase, never merge upstream in; `backup/master-<yyyymmdd>` first; the force-push needs
   the user's OK each time). Then rebase the open feature branches
   (`git rebase --onto master <old base> <branch>`), rebuild the integration branch and install it.
5. **Two sessions on the same Module whose work will be tested together: the second branches off the
   first one's branch**, not off `master`, and says so in its PR (base = the first branch, or "merge
   after #N"). When the first branch changes, the second rebases onto it.

## PR reviews
`.github/workflows/pr-review.yml` has a fresh Claude review each fork PR once, when it is opened or leaves
draft. Pushes don't start another review: put the label `claude-review` on the PR for that, e.g. after
larger changes. Read its comments before a merge; it reads code only and replaces neither the tests nor
the check in game. The workflow is fork-only, so leave it out of `omny/` branches.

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
