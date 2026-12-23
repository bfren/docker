---
name: prep-release
description: Prepare a bfren image for release - check every commit since the last tag, add any missing code comments, bring the changelog and README up to date, make sure the base image is a released version (not -dev), and write the release notes. Use for "prep for release", "prepare <image> for release", "get <image> ready to release", /prep-release <image>.
argument-hint: <image> [<image> ...]
---

# Prepare an image for release

Run from `index`. Each argument is a sibling image repository (`../<image>`). Do the images in release order
(`CLAUDE.md` - "Image dependencies and release order"). Don't wait for one image's development build before preparing
the next - watch the builds in the background and check them in the report. An image whose base is earlier in the
same run is blocked (step 1) until that base is tagged.

The only commit this skill makes is the changelog, README and any missing comments (step 3), and the only push is that
commit (step 4).
Never commit or push anything else, and never tag or merge - leave other changes in the working tree and say what is
ready. Running this skill is the user's explicit request to push that commit, under the conditions in step 4.

Do only what the steps say. In particular, don't check that pinned images exist (the development build fails if one
doesn't), and don't read other repositories' history - link to their releases instead (step 2).

## 1. Find the range and check the base

```bash
cd ../<image>
git fetch --tags --quiet
git branch --show-current          # should be vX.Y.Z, matching VERSION
cat VERSION VERSION_MAJOR VERSION_MINOR
git tag --sort=-v:refname | head -1 # the previous release, vPREVIOUS
git status -sb                      # uncommitted work - include it, and say it is uncommitted; "ahead" means unpushed
```

A branch can have the same name as a tag (e.g. `v1.0.7`), so use `refs/tags/vPREVIOUS` in the commands below.

Stop and ask if the branch is not `v<VERSION>`, or if `VERSION_MAJOR` / `VERSION_MINOR` don't match `VERSION`. Check
that the bump fits the changes (`CLAUDE.md` - "Versions"): a breaking change needs a major bump.

Then check the base - it must be a released version, never a `-dev` build:

* `BASE_VERSION` and `ALPINE_BRANCH` in `generate-dockerfiles.sh`. Images without one pin the base in the `Dockerfile`
  itself: the `FROM quay.io/bfren/...` line (freshrss, ftps, nginx-webdav, samba, send, wireguard) or
  `ARG BASE_IMAGE=` (caddy-proxy).
* `grep -n -- '-dev' generate-dockerfiles.sh Dockerfile* */Dockerfile 2>/dev/null` must find no base pin.
* `gh release view v<BASE_VERSION> -R bfren/docker-<base>` must find the release.

If `BASE_VERSION` (or the `FROM` / `BASE_IMAGE` pin) isn't released, the image is **blocked**: carry on with steps 2
and 3, but don't push (step 4), and test locally instead (step 5).

An unreleased `ALPINE_BRANCH` (debian, debian-s6) is not blocking if that branch has been pushed to GitHub - the
overlay is fetched by git ref, so the development build can test it:

```bash
git ls-remote --heads https://github.com/bfren/docker-<base>.git <ALPINE_BRANCH>   # <base> is alpine or alpine-s6
```

If it finds the branch, push and let the development build test the image as usual, but say in the report (step 7)
that the Alpine image must be tagged before this one is released. If neither the branch nor the tag exists, the image
is blocked.

## 2. Read every change

```bash
git log --format='%h %s%n%b' refs/tags/vPREVIOUS..HEAD
git diff --stat refs/tags/vPREVIOUS HEAD
git diff refs/tags/vPREVIOUS HEAD -- . ':!*/Dockerfile' ':!.github' ':!VERSION*' ':!CHANGELOG.md'
```

Read the diff, not just the commit messages. The per-version `Dockerfile`s are generated from `Dockerfile.esh` - read
one of them only to confirm the regenerated output. Sort each change into what affects the published image (for the
changelog) and build or development work (for the release notes only).

For a new bfren-bin build (`BUSYBOX_BUILD`, `NU_BUILD`, `FIGLET_BUILD`, `UNBOUND_BUILD`), say which versions it
contains and link to its release (`https://github.com/bfren/<bin>/releases/tag/v<BUILD>`), whose notes list what
changed - don't read the bin repository's sources or history. Do the same for a base image: link to its changelog.

Then look for missing comments, so they are in this release rather than left over after it:

* Each choice in the diff that someone might undo, and each approach tried or considered and dropped (including in this
  conversation), needs a comment at the code it concerns, saying what and why (`CLAUDE.md` - "Code conventions").
* Comments for this image waiting under Next in `PROJECT_STATE.md`.

Add any that are missing - comments only, never a change to the code. If one belongs in `Dockerfile.esh`, re-run
`generate-dockerfiles.sh` as well. If a file already has uncommitted changes, don't touch it: give the comment in the
report instead. Don't guess a reason - if it isn't clear why something was done, ask in the report.

If reading the diff finds a bug, or anything else that needs a change to the code, stop and tell the user before step 3.
Don't commit anything and don't leave a test or other file changed for a fix that hasn't been made - once the user has
fixed and committed it, start again from step 1.

## 3. Changelog and README

Follow `CLAUDE.md` - "Changelog". Check that:

* The top entry is `## [<VERSION>]` and covers every user-facing change from step 2 - add what's missing, and fix
  entries the diff contradicts. Breaking changes start with `**Breaking:**`.
* A base image change names the new version and links to the base's changelog.
* The date is today's (`date +%F`), replacing `Unreleased`.
* The compare link is `[<VERSION>]: https://github.com/bfren/docker-<image>/compare/vPREVIOUS...v<VERSION>`.

Then the README (`CLAUDE.md` - "README conventions"). Check only the facts that step 2 changed, each against its
source (the table there) - not the whole README:

* Tag examples use `<VERSION>`, with any OS or application revision that changed.
* Any pinned version, supported version, environment variable, default, build argument or command that the diff
  changed.

Run `python3 tools/fmt_tables.py apply ../<image>/README.md` and `check` - it must report `0 table(s) misaligned`.

Then commit them together, with the files step 2 added comments to - only these files, even if others have changes - so
they are all in the release. Don't push yet:

```bash
git commit -m 'Prepping for release' -- CHANGELOG.md README.md <files with new comments>
```

If `HEAD` is already an unpushed `Prepping for release` (or older `Prepping CHANGELOG.md for release`) commit from an
earlier run, amend it instead (`git commit --amend --no-edit -- <the same files>`), so there is still only one.
If none of them has changes, skip the commit and say so.

## 4. Push

Skip this step if the image is blocked (step 1). Otherwise push the commit, so the development build tests the image
you are releasing:

```bash
git status -sb   # must show only "[ahead 1]" - no other unpushed commits, no modified or untracked files
git push
```

Push only when the commit from step 3 is the only unpushed commit and the working tree is clean - `git push` sends
every unpushed commit, and a build without uncommitted changes would test the wrong image. If anything else is
unpushed or uncommitted, don't push: say what is in the way, and that it needs committing and pushing by the user. If
nothing is unpushed, there is nothing to push.

After a push, the push cancels any running build for the branch (`cancel-in-progress`) and starts one for `HEAD`.
Find it (it can take a few seconds to appear) and watch it in the background, then move on - to step 6, or to the
next image:

```bash
gh run list -R bfren/docker-<image> --workflow build.yml --branch v<VERSION> --commit $(git rev-parse HEAD) --limit 1 --json databaseId,status
```

`--workflow build.yml` is needed because the push also starts `auto-pr`, which finishes first and would otherwise be
the run you wait for. Then wait for the build in the background, checking its status until it is `completed`, and
read the conclusion only after that:

```bash
id=<databaseId>
while [ "$(gh run view $id -R bfren/docker-<image> --json status -q .status)" != "completed" ]; do sleep 30; done
gh run view $id -R bfren/docker-<image> --json conclusion -q .conclusion   # must be "success"
```

Don't use `gh run watch` - it can exit early (with 0 or 1) while a run is still queued, so its exit code doesn't say
whether the build passed.

## 5. Test

The development build for the current `HEAD` is the test - it runs the image's tests on each native platform, so don't
also run them locally. It must pass, and a build for an earlier commit doesn't count. Check the background watch from
step 4 in the report.

Only when the image is blocked (nothing was pushed, so nothing else tests it), run `./test.nu --all` in the image
repository (just `./test.nu` for an image with no per-version folders) - it must pass.

## 6. Release notes

Skip this step for an image that is not ready to merge (step 7).

These become the squash-merge message, so write plain text that reads well without Markdown rendering. Don't start
with the version - GitHub adds the PR title (`vX.Y.Z (#N)`) as the first line:

```plain
Major updates
* <Verb>ing ...

Minor updates
* <Verb>ing ...

Documentation updates
* <Verb>ing ...

Build updates
* <Verb>ing ...

Development updates
* <Verb>ing ...

Full changelog: https://github.com/bfren/docker-<image>/blob/v<VERSION>/CHANGELOG.md#<anchor>
```

* Sort each change by what it touches:
  * **Major / Minor updates** - the image itself (overlay, scripts, packages, base and bfren-bin versions). Major is
    for breaking changes and the most important ones, Minor for the rest - including internal changes to the image's
    own scripts.
  * **Documentation updates** - the README, comments and other documentation.
  * **Build updates** - workflow files, tags and how the image is built and published.
  * **Development updates** - the development environment: workspace files, build tools and helper scripts.
* Every bullet starts with an `-ing` verb, has no full stop, and is one short line. Leave out empty sections.
* Unlike the changelog, include build and development changes, but not CI experiments, cache tests or branch pointers.
* The anchor is the heading with the brackets and dots removed and spaces turned into hyphens:
  `## [4.0.0] - 2026-11-05` gives `#400---2026-11-05`.

## 7. Report

Wait for any development builds still running, then decide for each image whether it is **ready to merge**. Release
notes are the signal to merge, so an image is only ready when all of these are true:

* the commit from step 3 is pushed, nothing else is unpushed, and the working tree is clean
* the development build for the current `HEAD` passed (or, for a blocked image, the local tests in step 5)
* its base is released, and for debian and debian-s6 the Alpine image at `ALPINE_BRANCH` is tagged
* nothing found in step 2 is still waiting for a fix or an answer

Never give the release notes for an image that is not ready - not even marked as a draft. Start its report with
**Not ready to merge**, then list what is left to do and who does it. Write the notes on a later run, when nothing is
left.

For an image that is ready, give its release notes in a code block. For every image, list:

* what was changed (files, and what was added to the changelog or README), quoting any comments added
* every check that failed or could not be run, and why
* whether the commit was pushed, and if not, why
* what is left before merging, if anything - e.g. a fix the user needs to make, the base not released yet, the dev
  build failed, or "release <alpine image> first" when `ALPINE_BRANCH` isn't tagged yet

Don't update `PROJECT_STATE.md` or the `index` `README.md` - `/close-session` does both once, at the end of the
session.
