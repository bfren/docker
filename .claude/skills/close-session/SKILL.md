---
name: close-session
description: Close a working session - bring the index README's image versions up to date, rewrite PROJECT_STATE.md (the handoff to the next session) from what this session did, including any decisions and lessons still to be recorded, then commit and push. Only changes the index repository. Use for "close the session", "wrap up", "end of session", "update the project state", /close-session.
---

# Close the session

`PROJECT_STATE.md` and the versions in the `index` `README.md` are written once, here, at the end of a session - not
during it. Run from `index`.

Only change files in `index`. Never edit, commit or switch branches in an image repository, even to add a comment -
anything missing there goes in `PROJECT_STATE.md` for the next session (step 4).

## 1. Gather

Work out the current state from this conversation, then check it against the repositories rather than trusting
earlier messages, which may be out of date.

Earlier sessions may have ended without this skill, so also find everything since `PROJECT_STATE.md` was last
committed, in every image - not only those this conversation touched:

```bash
SINCE=$(git log -1 --format=%cI -- PROJECT_STATE.md)
for i in $(grep '"name"' docker-index.code-workspace | sed 's/.*"name": *"//; s/".*//' | grep -v '^index$' | grep -v '^bin/'); do
  echo "== $i"; git -C ../$i fetch --tags --quiet
  git -C ../$i log --all --since="$SINCE" --format='%h %cs %D %s'
  gh release list -R bfren/docker-$i --limit 5 --json tagName,publishedAt -q ".[] | select(.publishedAt > \"$SINCE\") | .tagName"
done
git log --since="$SINCE" --format='%h %cs %s'   # index itself
```

Treat what this finds like work done this session - releases made, branches in progress, index changes - and include
it in steps 2 and 3. If it's unclear why something was done, say so rather than guessing a reason.

* For each image touched this session or found above: `git -C ../<image> status -sb` (uncommitted or unpushed work), whether its
  release exists (`gh release view v<VERSION> -R bfren/docker-<image>`), and the result of its latest development
  build if it was waiting on one.
* Read the current `PROJECT_STATE.md`: its Next tasks and Open questions carry over unless this session finished or
  answered them.

## 2. Update the index README

For each image released or prepared for release since `PROJECT_STATE.md` was last updated (step 1), check the versions its row in `README.md` lists (OS,
application, BusyBox, Nushell, S6) against its source (`CLAUDE.md` - "README conventions", the table there), and fix
any that changed. Leave the other rows alone.

Then run `python3 tools/fmt_tables.py apply --shared README.md` and `check` - it must report `0 table(s) misaligned`.
If nothing changed, skip this step.

## 3. Rewrite `PROJECT_STATE.md`

Follow `CLAUDE.md` - "Project state". Write the file once, in its final form:

* **Last session (YYYY-MM-DD)** - replace the section. Say what was done, including anything step 1 found from
  sessions that weren't closed. No decisions or reasoning here - see step 4.
  Group images in the same state on one line (e.g. "Released a, b and c", "Ready to tag: d and e") rather than one
  bullet per image, and keep only what the next session needs: commit hashes and build numbers only for work still
  waiting on something.
* **Next** - unfinished tasks in order, with exactly what each still needs, including any decision the task depends on.
* **Open questions** - add new ones, remove answered ones. Only claims checked against the code or a command.

Only these three sections. If the file still has any other section (e.g. **Decisions**), place its entries as step 4
says and drop the section.

Lines wrap at 120 characters.

## 4. Record decisions and lessons

Do this before committing (step 5), as it can add to `PROJECT_STATE.md`.

List the choices this session made that someone might undo, and the approaches it tried or seriously considered and
dropped (a reverted commit, a fix that didn't work, an option rejected after testing). For each, follow `CLAUDE.md` -
"Project state":

* **About specific code** - check the code has a comment saying what and why (`CLAUDE.md` - "Code conventions" asks
  for it when the choice is made). If not, don't add it: put it under Next, with the image, the file and the comment's
  full text, to be added on the image's next release branch (`/prep-release` looks for these).
* **A lasting rule across the ecosystem** - add it to `CLAUDE.md`.
* **Needed by a pending task** - put it in that task's line under Next (step 3).

If none fits, leave it out.

## 5. Commit and push

Running this skill is the user's explicit request to commit and push `README.md` (if step 2 changed it), `CLAUDE.md`
(if step 4 changed it) and `PROJECT_STATE.md` - and nothing else. Commit each on its own, only that
file, even if others have changes:

```bash
git commit -m "Updating image versions" -- README.md     # only if step 2 changed it
git commit -m "Updating project instructions" -- CLAUDE.md     # only if step 4 changed it
git commit -m "Updating project state" -- PROJECT_STATE.md
git status -sb   # must show only these commits ahead - no other unpushed commits
git push
```

If `git status -sb` shows other unpushed commits, or the branch isn't `main`, don't push - say why and leave it to the
user.

## 6. Hand over

Show the user a short summary of what changed in `PROJECT_STATE.md` and `README.md`, and whether they were pushed.
List any comments step 4 put under Next (image, file), and quote any rule it added to `CLAUDE.md`.
