#!/usr/bin/env bash
# Fork tooling (Mon3yb/OmnyForever), not for upstream. Rules: docs/agents/fork-workflow.md.
#
# Installs the Core or Modules into the WoW: Forever AddOns folder from a git
# COMMIT (never from the working tree), with a backup, a reinstall copy and a
# manifest that says what is installed.
#
#   tools/install.sh [options] <folder>...     install, e.g. OmnyForever_SnackBar
#   tools/install.sh --status                  the manifest, checked against the game
#   tools/install.sh --reinstall [<folder>...] put back what the manifest records
#
# Options:
#   --commit <rev>   build from this commit, branch or tag (default HEAD)
#   --all            every folder of the commit that holds a <folder>.toc
#   --allow-dirty    install although the folder has uncommitted changes
#                    (they are NOT in the build: it comes from the commit)
#   --replace        install although the commit does not contain the build the
#                    manifest records (another branch's work would be dropped)
#   --dry-run        compare and report only, change nothing
#
# Environment (defaults are the user's PC; set them to test on a scratch folder):
#   OMNY_ADDONS      the game's Interface/AddOns folder
#   OMNY_SAVEDVARS   the account's SavedVariables folder (read only: backups)
#   OMNY_BACKUPS     where backups, reinstall copies and the manifest go
#   OMNY_MANIFEST    the manifest file (default $OMNY_BACKUPS/omnyforever-installed.tsv)
#
# What an install does, per folder:
#   1. exports the folder from the commit, without tests/, docs/, *.md and dot
#      files, and turns .lua, .toc and .xml into CRLF (the client runs on Wine)
#   2. compares with the game folder: new, changed and removed files
#   3. backs the game folder up to <folder>-backup-<YYYYMMDD>-<installed version>
#      and its SavedVariables to the same name plus -SavedVariables
#   4. replaces the game folder, checks it equals the build, and keeps the build
#      as <folder>-install-<version>-<short sha>
#   5. records version, commit, branch, date, checksum, backup and copy in the manifest
# Nothing else in AddOns is touched, and WTF is only read.
set -euo pipefail

GAME="/home/mon3y/Faugus/battlenet/drive_c/Program Files (x86)/World of Warcraft/_forever_"
ADDONS="${OMNY_ADDONS:-$GAME/Interface/AddOns}"
SAVEDVARS="${OMNY_SAVEDVARS:-$GAME/WTF/Account/MONEYBANKER/SavedVariables}"
BACKUPS="${OMNY_BACKUPS:-$HOME/Dokumente/Claude}"
MANIFEST="${OMNY_MANIFEST:-$BACKUPS/omnyforever-installed.tsv}"
HEADER=$'folder\tversion\tcommit\tbranch\tdate\tchecksum\tbackup\tcopy'

die() { echo "install.sh: $*" >&2; exit 1; }

mode=install rev=HEAD all=0 allow_dirty=0 replace=0 dry=0
folders=()
while [ $# -gt 0 ]; do
  case "$1" in
    --status) mode=status ;;
    --reinstall) mode=reinstall ;;
    --commit) [ $# -ge 2 ] || die "--commit needs a commit"; rev="$2"; shift ;;
    --all) all=1 ;;
    --allow-dirty) allow_dirty=1 ;;
    --replace) replace=1 ;;
    --dry-run) dry=1 ;;
    -h|--help) sed -n '2,/^set -euo/p' "$0" | sed '$d; s/^# \{0,1\}//'; exit 0 ;;
    -*) die "unknown option $1 (see --help)" ;;
    *) folders+=("${1%/}") ;;
  esac
  shift
done

ROOT="$(git rev-parse --show-toplevel 2>/dev/null)" || die "run it inside the OmnyForever repository"
cd "$ROOT"
[ -d "$ADDONS" ] || die "AddOns folder not found: $ADDONS"

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

# ---- helpers ---------------------------------------------------------------

valid_name() { [[ "$1" =~ ^OmnyForever(_[A-Za-z0-9]+)?$ ]]; }

toc_version() {  # <folder dir> <folder name>
  [ -f "$1/$2.toc" ] || { echo "none"; return; }
  local v
  v="$(sed -n 's/^## *Version: *//p' "$1/$2.toc" | head -n 1 | tr -d '\r' | tr -c 'A-Za-z0-9._\n-' '_')"
  echo "${v:-unknown}"
}

toc_files() {  # the file list of a TOC, one per line, without CR
  [ -f "$1" ] || return 0
  tr -d '\r' < "$1" | sed 's/[[:space:]]*$//' | grep -v -e '^#' -e '^$' || true
}

checksum() {  # one checksum over the names and contents of a folder's files
  [ -d "$1" ] || { echo "missing"; return; }
  (cd "$1" && find . -type f -print0 | LC_ALL=C sort -z | xargs -0 -r sha256sum | sha256sum | cut -c1-16)
}

to_crlf() {
  local f
  while IFS= read -r -d '' f; do
    sed -i 's/\r$//' "$f"
    if [ -s "$f" ] && [ -z "$(tail -c 1 "$f")" ]; then sed -i 's/$/\r/' "$f"; else sed -i '$!s/$/\r/' "$f"; fi
  done < <(find "$1" -type f \( -name '*.lua' -o -name '*.toc' -o -name '*.xml' \) -print0)
}

build() {  # <commit> <folder> <target dir>: the folder as it goes into the game
  local commit="$1" folder="$2" out="$3"
  mkdir -p "$out.x"
  git archive "$commit" -- "$folder" | tar -x -C "$out.x"
  mv "$out.x/$folder" "$out"
  rmdir "$out.x"
  rm -rf "$out/tests" "$out/docs"
  find "$out" -type f \( -name '*.md' -o -name '.*' \) -delete
  find "$out" -type d -empty -delete
  to_crlf "$out"
}

free_path() {  # a path that does not exist yet: <path>, <path>-2, <path>-3 ...
  local p="$1" n=2
  while [ -e "$p" ]; do p="$1-$n"; n=$((n + 1)); done
  echo "$p"
}

manifest_row() {  # <folder>: its row, or nothing
  [ -f "$MANIFEST" ] || return 0
  awk -F '\t' -v f="$1" 'NR > 1 && $1 == f' "$MANIFEST"
}

manifest_put() {  # <row>: replaces the folder's row
  local row="$1" folder
  folder="${row%%$'\t'*}"
  mkdir -p "$(dirname "$MANIFEST")"
  (
    flock 9
    { echo "$HEADER"
      { [ -f "$MANIFEST" ] && awk -F '\t' -v f="$folder" 'NR > 1 && $1 != f' "$MANIFEST"; echo "$row"; } | LC_ALL=C sort
    } > "$MANIFEST.new"
    mv "$MANIFEST.new" "$MANIFEST"
  ) 9> "$MANIFEST.lock"
}

# ---- one folder ------------------------------------------------------------

failed=0

# Runs install_one in a subshell of its own, so that any failing command in it
# stops that folder (errexit does not work inside "f || ..."). What it did comes
# back as files: $TMP/installed (a line per folder copied), $TMP/restart.
run_one() {
  local rc=0
  set +e
  ( set -e; install_one "$@" )
  rc=$?
  set -e
  if [ $rc -ne 0 ]; then
    [ $rc -eq 1 ] || echo "  FAILED: a step failed (exit $rc); see the message above. Check the game folder: tools/install.sh --status"
    failed=$((failed + 1))
  fi
}

# install_one <folder> <commit sha, or ""> <branch> <build dir, when there is no commit> <check ancestry 0|1>
#             <the commit to record, when the build comes from a copy>
install_one() {
  local folder="$1" commit="$2" branch="$3" from="$4" check="$5" record="${6:-$2}"
  local game="$ADDONS/$folder" new="$TMP/build/$folder"
  echo
  echo "== $folder"

  rm -rf "$new"; mkdir -p "$TMP/build"
  if [ -n "$commit" ]; then
    git cat-file -e "$commit:$folder/$folder.toc" 2>/dev/null || { echo "  FAILED: $commit has no $folder/$folder.toc"; return 1; }
    build "$commit" "$folder" "$new"
  else
    cp -r "$from" "$new"
  fi
  local version sum short
  version="$(toc_version "$new" "$folder")"
  sum="$(checksum "$new")"
  short="${record:0:7}"
  echo "  build:     $version from ${commit:-$from} ($branch)"

  # What the manifest says is installed, and whether the game still has it.
  local row old_commit="" old_sum="" old_branch=""
  row="$(manifest_row "$folder")"
  if [ -n "$row" ]; then
    IFS=$'\t' read -r _ _ old_commit old_branch _ old_sum _ _ <<< "$row"
    if [ "$(checksum "$game")" != "$old_sum" ]; then
      echo "  note:      the game folder is not the build the manifest records (${old_commit:0:7}, $old_branch): it was changed outside this script"
    elif [ "$check" = 1 ] && [ -n "$commit" ] && [ "$old_commit" != "$commit" ] && git cat-file -e "$old_commit^{commit}" 2>/dev/null \
        && ! git merge-base --is-ancestor "$old_commit" "$commit" && ! git diff --quiet "$old_commit" "$commit" -- "$folder"; then
      if [ "$replace" = 1 ]; then
        echo "  note:      replacing ${old_commit:0:7} ($old_branch), which is not contained in ${commit:0:7} (--replace)"
      else
        echo "  REFUSED:   the installed build ${old_commit:0:7} ($old_branch) is not contained in ${commit:0:7}."
        echo "             This install would drop its changes. Merge that branch in first (the integration"
        echo "             branch, docs/agents/fork-workflow.md), or pass --replace to install anyway."
        return 1
      fi
    fi
  fi

  # Compare.
  local added=() changed=() removed=() f
  if [ -d "$game" ]; then
    while IFS= read -r f; do
      if [ ! -f "$game/$f" ]; then added+=("$f"); elif ! cmp -s "$new/$f" "$game/$f"; then changed+=("$f"); fi
    done < <(cd "$new" && find . -type f | sed 's|^\./||' | LC_ALL=C sort)
    while IFS= read -r f; do
      [ -f "$new/$f" ] || removed+=("$f")
    done < <(cd "$game" && find . -type f | sed 's|^\./||' | LC_ALL=C sort)
    echo "  installed: $(toc_version "$game" "$folder")"
    echo "  new: ${#added[@]}, changed: ${#changed[@]}, removed: ${#removed[@]}"
    for f in "${added[@]}"; do echo "    new      $f"; done
    for f in "${changed[@]}"; do echo "    changed  $f"; done
    for f in "${removed[@]}"; do echo "    removed  $f"; done
  else
    echo "  installed: nothing (the folder is new in the game)"
  fi

  local need=0
  if [ ! -d "$game" ] || [ ${#added[@]} -gt 0 ]; then need=1
  elif [ "$(toc_files "$new/$folder.toc")" != "$(toc_files "$game/$folder.toc")" ]; then need=1; fi

  local backup="-" copy="$BACKUPS/$folder-install-$version-$short"
  if [ -d "$game" ] && [ $(( ${#added[@]} + ${#changed[@]} + ${#removed[@]} )) -eq 0 ]; then
    echo "  the game folder already equals this build: nothing copied"
    [ -n "$row" ] && backup="$(cut -f 7 <<< "$row")"
    [ "$dry" = 1 ] && return 0
  else
    if [ "$dry" = 1 ]; then
      echo "  dry run: nothing changed ($([ $need = 1 ] && echo "would need a client restart" || echo "a /reload would be enough"))"
      return 0
    fi
    mkdir -p "$BACKUPS"
    if [ -d "$game" ]; then
      backup="$(free_path "$BACKUPS/$folder-backup-$(date +%Y%m%d)-$(toc_version "$game" "$folder")")"
      cp -r "$game" "$backup"
      diff -r "$game" "$backup" > /dev/null || { echo "  FAILED: the backup differs from the game folder, nothing replaced"; return 1; }
      echo "  backup:    $backup"
      # SavedVariables: the account's file and any character's, read only.
      local wtf sv n=0
      wtf="$(dirname "$SAVEDVARS")"
      if [ -d "$wtf" ]; then
        while IFS= read -r -d '' sv; do
          mkdir -p "$backup-SavedVariables/$(dirname "${sv#"$wtf"/}")"
          cp -p "$sv" "$backup-SavedVariables/${sv#"$wtf"/}"
          n=$((n + 1))
        done < <(find "$wtf" -type f -path "*/SavedVariables/$folder.lua" -print0)
      fi
      echo "  backup:    $backup-SavedVariables ($n file(s))"
    fi
    rm -rf "$game"
    cp -r "$new" "$game"
    diff -r "$new" "$game" > /dev/null || { echo "  FAILED: the game folder does not equal the build after copying"; return 1; }
    echo "  copied and verified: the game folder equals the build"
    if [ $need = 1 ]; then touch "$TMP/restart"; fi
    echo "$folder" >> "$TMP/installed"
  fi

  if [ -n "$from" ]; then copy="$from"; else rm -rf "$copy"; cp -r "$new" "$copy"; fi
  echo "  copy:      $copy"
  manifest_put "$folder"$'\t'"$version"$'\t'"$record"$'\t'"$branch"$'\t'"$(date '+%Y-%m-%d %H:%M')"$'\t'"$sum"$'\t'"$backup"$'\t'"$copy"
}

advice() {
  echo
  if [ "$dry" = 1 ]; then echo "Dry run: nothing was changed."
  elif [ ! -s "$TMP/installed" ]; then echo "Nothing was copied into the game."
  elif [ -e "$TMP/restart" ]; then echo "Restart the client: new files or a changed TOC file list (a /reload is not enough)."
  else echo "A /reload is enough: no new files, no changed TOC file list."
  fi
  echo "Manifest: $MANIFEST"
  [ $failed -eq 0 ] || { echo "$failed folder(s) FAILED or were refused."; exit 1; }
}

# ---- modes -----------------------------------------------------------------

case "$mode" in
status)
  [ -f "$MANIFEST" ] || { echo "No manifest yet: $MANIFEST"; exit 0; }
  echo "Manifest: $MANIFEST"
  echo "AddOns:   $ADDONS"
  echo
  bad=0
  printf '%-10s %-28s %-10s %-8s %-16s %s\n' STATE FOLDER VERSION COMMIT DATE BRANCH
  while IFS=$'\t' read -r folder version commit branch date sum backup copy; do
    game="$ADDONS/$folder" state=ok extra=""
    if [ ! -d "$game" ]; then state=MISSING; bad=1
    elif [ "$(checksum "$game")" != "$sum" ]; then
      state=CHANGED; bad=1
      extra="  <- the game has $(toc_version "$game" "$folder"), not this build"
    fi
    printf '%-10s %-28s %-10s %-8s %-16s %s%s\n' "$state" "$folder" "$version" "${commit:0:7}" "$date" "$branch" "$extra"
  done < <(tail -n +2 "$MANIFEST")
  for game in "$ADDONS"/OmnyForever*; do
    [ -d "$game" ] || continue
    folder="$(basename "$game")"
    [ -n "$(manifest_row "$folder")" ] || printf '%-10s %-28s %-10s %s\n' untracked "$folder" "$(toc_version "$game" "$folder")" "(not installed by this script)"
  done
  echo
  if [ $bad = 1 ]; then
    echo "CHANGED or MISSING: the game folder is no longer the recorded build (an update, or an install by hand)."
    echo "Put the recorded builds back with: tools/install.sh --reinstall"
    exit 1
  fi
  echo "Every recorded folder equals its build."
  ;;

reinstall)
  [ -f "$MANIFEST" ] || die "no manifest yet: $MANIFEST"
  [ "$all" = 0 ] || die "--all is for installs; --reinstall without folders takes every folder of the manifest"
  if [ ${#folders[@]} -eq 0 ]; then mapfile -t folders < <(tail -n +2 "$MANIFEST" | cut -f 1); fi
  for folder in "${folders[@]}"; do
    row="$(manifest_row "$folder")"
    [ -n "$row" ] || { echo; echo "== $folder"; echo "  FAILED: not in the manifest"; failed=$((failed + 1)); continue; }
    IFS=$'\t' read -r _ _ commit branch _ _ _ copy <<< "$row"
    if git cat-file -e "$commit^{commit}" 2>/dev/null; then
      run_one "$folder" "$commit" "$branch" "" 0
    elif [ -d "$copy" ]; then
      echo; echo "note: commit $commit is not in this repository, using the reinstall copy"
      run_one "$folder" "" "$branch" "$copy" 0 "$commit"
    else
      echo; echo "== $folder"; echo "  FAILED: commit $commit is not in this repository and the copy $copy is gone"
      failed=$((failed + 1))
    fi
  done
  advice
  ;;

install)
  commit="$(git rev-parse --verify --quiet "$rev^{commit}")" || die "not a commit: $rev"
  head="$(git rev-parse --verify --quiet HEAD)" || head=""
  branch="$(git rev-parse --abbrev-ref "$rev" 2>/dev/null || true)"
  if [ -z "$branch" ] || [ "$branch" = HEAD ]; then branch="(no branch)"; fi
  if [ "$all" = 1 ]; then
    while IFS= read -r d; do
      git cat-file -e "$commit:$d/$d.toc" 2>/dev/null && folders+=("$d")
    done < <(git ls-tree -d --name-only "$commit")
  fi
  [ ${#folders[@]} -gt 0 ] || die "name the folders to install, e.g. OmnyForever_SnackBar (or --all); see --help"

  # Check everything first, so a refused folder stops the whole run before any copy.
  for folder in "${folders[@]}"; do
    valid_name "$folder" || die "$folder is not a folder of this suite (OmnyForever or OmnyForever_<Module>)"
    git cat-file -e "$commit:$folder/$folder.toc" 2>/dev/null || die "$rev has no $folder/$folder.toc"
    if [ "$commit" = "$head" ] && [ -n "$(git status --porcelain -- "$folder")" ]; then
      if [ "$allow_dirty" = 1 ]; then
        echo "warning: $folder has uncommitted changes; they are NOT in this build (it comes from ${commit:0:7})"
      else
        git status --short -- "$folder" >&2
        die "$folder has uncommitted changes. Commit them first: installs come from a commit, so the build can be found again. (--allow-dirty installs the commit without them.)"
      fi
    fi
  done
  for folder in "${folders[@]}"; do
    run_one "$folder" "$commit" "$branch" "" 1
  done
  advice
  ;;
esac
