# bfren Docker ecosystem

This repository (`index`) is the parent of the ecosystem. Each image is a sibling repository in the same folder
(`../alpine`, `../alpine-s6`, `../nginx`, …), published as `bfren/<name>` on Docker Hub and `quay.io/bfren/<name>`.
`README.md` here is the ecosystem index - keep its versions (Alpine, Debian, BusyBox, Nushell, S6, application
versions) in step with the images.

On a new machine, clone `index` then run `./clone-all.sh` to clone the images alongside it (`--pull` also pulls
clean `main` branches). The image list comes from `docker-index.code-workspace` - add new images there.

## Project state

`PROJECT_STATE.md` in this repository is the handoff between sessions. It is imported below, so it is loaded at the
start of every session. Don't update it during a session - at the end of any session that changed code or decisions
(in `index` or any image), the user runs `/close-session`, which rewrites it once:

* **Last session** - what was done. Replace this section each time; don't add to it.
* **Next** - tasks in order. Keep unfinished ones, remove finished ones, add new ones.
* **Open questions** - remove them once answered.

Decisions and lessons learnt don't go in `PROJECT_STATE.md`. Each goes where someone will see it when it matters:

* **About specific code** (a pin, a workaround, an approach tried and dropped) - a comment at that code, saying what
  and why. It is read by whoever is about to change the code, and goes when the code does.
* **A lasting rule across the ecosystem** - this file (`CLAUDE.md`).
* **Needed by a pending task** - that task's line under **Next**, so it goes when the task does.

If none fits, it isn't worth keeping. The skill then commits and pushes `PROJECT_STATE.md` (only that file), so the
next session - on any machine - starts from it.

@PROJECT_STATE.md

## Image dependencies and release order

```plain
alpine ─┬─ debian ─── debian-s6 ─── mariadb
        ├─ php
        └─ alpine-s6 ─┬─ nginx ─┬─ nginx-php ─── baikal, freshrss, wordpress
                      │         └─ nginx-webdav
                      ├─ node ─── send
                      └─ aspnet, bind, caddy-proxy, clamav, ftps, postgresql,
                         redis, samba, unbound, wireguard
```

Release in this order: **alpine → debian → alpine-s6 → debian-s6 → downstream images**.

* `debian` fetches the alpine overlay at `ALPINE_BRANCH` (a git ref - branch or tag) in `Dockerfile.esh`. It can be
  built and tested against alpine's pushed `vX.Y.Z` release branch before alpine is released, but alpine must be
  tagged before debian is *released* - otherwise the release bakes in whatever the branch held at the time.
* `debian-s6` builds `FROM debian` (`BASE_VERSION`, an image tag, so debian must be released first) and fetches the
  alpine-s6 overlay at `ALPINE_BRANCH` the same way: alpine-s6's pushed branch is enough for development and testing,
  but alpine-s6 must be tagged before debian-s6 is released.
* Merging a release PR deletes its `vX.Y.Z` branch a few seconds before `auto-release` creates the `vX.Y.Z` tag. A
  build that fetches the ref in that gap fails with `repository does not contain ref vX.Y.Z` - re-run it once the tag
  exists.
* A tagged base can't be built on straight away: its images are only published when its release build finishes, a few
  minutes later. Wait for that before pushing a downstream branch, or its development build fails with `not found`.
* Each image's `generate-dockerfiles.sh` pins its base with `BASE_VERSION`. When a base is being released, set the pin
  to the version that *will* be released, even before it is tagged, then cascade through the ecosystem in release
  order - each image is released once its base is tagged. A `-dev` suffix (e.g. `6.6.0-dev`, "built against an
  unreleased base") is only used during a major update across the ecosystem - change it to the released version and
  re-run `generate-dockerfiles.sh` before releasing.

## Changelog

Images with a `CHANGELOG.md` (`../alpine` is the reference) follow [Keep a Changelog 1.1.0](https://keepachangelog.com/en/1.1.0/).

* One `## [X.Y.Z] - YYYY-MM-DD` section per release, newest first, matching `VERSION`. Until the release is tagged use
  `- Unreleased` instead of the date, and set the date when tagging.
* Build each entry from `git log` and `git diff` since the last `vX.Y.Z` tag - read the diff, not just commit
  messages, which can be vague or out of date.
* Group under `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`, in that order, leaving out empty
  groups. Prefix breaking changes (the reason for a major bump) with `**Breaking:**`.
* Write for people using the image: what changed and how it affects them. Leave out build plumbing that has no effect
  on the published image (CI experiments, cache tests, branch pointers).
* When the base image changes, say which version it moved to and link to its changelog rather than repeating it.
* End with a compare link for each version:
  `[X.Y.Z]: https://github.com/bfren/docker-<name>/compare/vPREVIOUS...vX.Y.Z`.
* To add a changelog to a new image, start it at the version being released, with changes since the last tag.

## Versions

* `VERSION`, `VERSION_MAJOR` and `VERSION_MINOR` in each image repository. `bump.sh` (run from an image directory)
  bumps the revision.
* Every image builds with the reusable workflow `index/.github/workflows/build.yml`, called from one small
  `<image>/.github/workflows/build.yml` that lists its folders, platforms and tags once. `index/templates/README.md` is
  the full guide - read it before changing tags.
  * Builds push to Quay.io only, and the merge job copies the finished image to Docker Hub once - per-platform jobs
    pushing to Docker Hub hit its rate limit (429) when many images built at once.
  * Branch pushes are development builds: the tests run, `-dev` is added to every tag and `latest` becomes `dev`.
    Never write `-dev` in a tag.
  * Published releases push release images with `BF_PUBLISHING=1`, which removes the tests.
  * Tags can use `${FOLDER}` and version files as variables (`${VERSION}`, `${VERSION_MAJOR}`, `${ALPINE_REVISION}`…).
    The folder named in `default-folder` also gets `default-tags` - see `templates/README.md` for which images use it
    and which get `latest`.
  * Callers use `bfren/docker/.github/workflows/build.yml@main`.
* The bfren-bin images (`quay.io/bfren-bin/busybox`, `figlet`, `nushell` and `unbound`, from `bfren/<name>`) build
  with `index/.github/workflows/build-bin.yml` instead - see "bfren-bin images" in `index/templates/README.md`.
  Each repository has three workflows: `test.yml` builds `-dev` tags on every branch push (docs-only too) and holds
  the required check, `publish.yml` builds the release when a merge into `main` changes more than Markdown, and
  `build.yml` holds the matrix both call - a publish workflow never blocks a pull request. Release tags are never
  overwritten, so bump `VERSION` before merging anything but docs.
* A new image copies `index/templates/build.yml` and follows "Adding an image" in `index/templates/README.md`.
* Major: breaking changes. Minor: new features or behaviour. Revision: fixes, and rebuilds for upstream updates (e.g. a
  new base image or BusyBox version with no behaviour change).
  * An image's bump comes from its own changes. Taking a new base is a revision, even when the base was a minor
    release (debian-s6 5.0.6 took debian 6.1.0) - the changelog links to the base's. A breaking change in the base is a
    major bump here too. Otherwise every minor base release would cascade as a minor through about 20 images.
  * Adding an OS edition (e.g. an Alpine 3.25 folder, with `latest` moving to it) is a minor bump, even when it comes
    with a new base (nginx 9.1.0). Moving an image's only OS version is a revision.
* Every image and bfren-bin repository has a `release-tags` ruleset: `v*` tags can't be deleted or moved, by anyone. A
  broken release is never deleted and re-made under the same version - fix it and release the next revision (or, for a
  bfren-bin image, the next `VERSION`). `main` is protected too, so every change goes through a branch and pull
  request. Image repositories allow squash merges only; bfren-bin repositories also allow merge commits. `index` has
  no rulesets: commit straight to `main` (commits must be signed, and force pushes are blocked), unless a change needs
  testing first - e.g. the shared workflows - which goes on a branch.
* Rulesets require one status check whose name never changes - `build / complete` in image repositories and
  `build-complete` (in `test.yml`) in bfren-bin repositories - never the matrix jobs, whose names change with the
  versions and folders.
* Commits made in a Claude cloud session are signed with the session's own key, so GitHub shows them as unverified and
  they can't be pushed to `index`'s `main`. A pull request can still merge them: GitHub signs the merge commit it
  creates (that got bfren/nushell#7 in), and should sign a squash commit the same way, though that is unconfirmed.
  Otherwise re-sign them locally (`git rebase --exec 'git commit --amend --no-edit -S' origin/main`) and force-push the
  branch.
  Recreating them through the GitHub API (e.g. `push_files`) doesn't help: those commits came out unsigned too, and
  lost `run.sh`'s executable bit.
* In an image repository, every merged pull request is a release: `auto-release` creates a release named after the PR
  title whenever one is merged, and the release rebuilds and pushes that `VERSION`'s images. So the only PRs ever
  merged are `vX.Y.Z` release branches (opened by `auto-pr`). A change that isn't worth a release (e.g. a README fix)
  waits on the next release branch - never open a separate PR for it.
* `auto-pr` doesn't link issues. When a release fixes one, add `Closes #N` to the pull request's description, so merging
  closes it - `(#N)` in a commit message only mentions it.

## README conventions

Every image README follows the structure of `../alpine/README.md` (the reference):

1. Title, badges, then `[Docker Hub] - [Quay.io] - [bfren ecosystem]` links
2. Introduction - what it is, what it adds to its base image, when to use it (and when to use something else)
3. Quickstart - a minimal working example
4. Features - emoji bullet list
5. Tags - table of tag patterns with examples, then a supported-versions table where relevant
6. Configuration - environment variables (Variable / Values / Description / Default) and build arguments
7. How It Works (and image-specific sections)
8. Testing, Troubleshooting, FAQs
9. Licence and Copyright - keep the existing years

Rules:

* **Every table is aligned**: each column padded to its longest cell, separator dashes to match. After editing any
  README run `python3 tools/fmt_tables.py apply <README.md>` (from this repository), then `check` - it must report
  `0 table(s) misaligned`.
  * **Exception - the index `README.md`**: its Base Images and Applications tables share the same column widths so they
    line up with each other. Use `--shared` (`python3 tools/fmt_tables.py apply --shared README.md`), which gives tables
    with the same number of columns the same widths and keeps any existing extra padding. Check it with
    `check --shared` too - plain `check` reports the shared tables as misaligned. When adding a row, keep it in
    alphabetical order and copy the badge and link format of the rows around it.
* **Don't duplicate a parent image's documentation.** Summarise and link to it (Debian links to Alpine for the full guide,
  Debian + S6 to Alpine + S6, nginx-based images to nginx), then document only what is different.
* **Tag examples use the version being released** (from `VERSION`), not the last published one.
* **Never copy facts from another README - check them against the source**, because READMEs drift:

  | Fact                                | Source                                                              |
  | ----------------------------------- | ------------------------------------------------------------------- |
  | Health-check timing                 | `HEALTHCHECK` line in `Dockerfile.esh`                              |
  | Environment variables and defaults  | `ENV` block in `Dockerfile.esh`, and `overlay/etc/bf/init.d/*.nu`   |
  | Published tags and platforms        | `.github/workflows/build.yml`                                       |
  | Supported OS / application versions | `generate-dockerfiles.sh` and the per-version directories           |
  | Base image and pinned versions      | `generate-dockerfiles.sh` (`BASE_VERSION`, `ALPINE_BRANCH`, …)      |
  | Commands and modules                | `overlay/etc/nu/scripts/<module>/` and `overlay/usr/bin/bf/`        |

* If a claim can't be verified from the code (e.g. a package's behaviour on an older Alpine), say so or leave it out.
* British English, short sentences, hyphens (` - `) rather than em dashes.
* Compose examples use the list syntax for `environment` (`- KEY=value`), without quotes around values.
  * A compose Quickstart is also the image's `docker-compose.yml` - keep the two identical, with a link to the file
    under the example. Passwords go in `.env`, and images are `quay.io/bfren/...`. `build.yml` checks every
    `docker-compose*.yml` and `compose/*.yml` before building.
  * Never show a `:ro` mount under a path in the image's `ch.d` - the start-up `chown` / `chmod` fails on a read-only
    file and stops the container.

## Code conventions

* Nushell 0.118+, functional style: small composable functions. `hide-env` can't hide `CURRENT_FILE`, `FILE_PWD` or
  `PWD` (it errors, even with `--ignore-errors`).
* In a condition, put a command call in brackets: `if (current) == $tz`. Without them (`if current == $tz`) Nushell
  compares the word `current` as text, so the condition is never true - and nothing fails. After removing a function,
  search for calls to it: a leftover call can run another command with the same name without an error (a leftover
  `clean` in `bf/tz.nu` ran `bf clean`, which empties `/tmp`).
* Keep options meant for debugging (e.g. `handle --debug`, `dump --always`, `ch --debug`) even when nothing calls
  them - don't remove them as unused.
* Run externals through `bf handle` (e.g. `{ ^cmd } | bf handle --code-only`, `--ignore-error`), not raw `complete`.
* When you make a choice someone might undo, or drop an approach after trying it, comment the reason at the code it
  concerns (e.g. why a package is pinned to a revision, or why a restore deletes `/data` rather than moving it).
* Cron jobs run as root, because BusyBox `crond` can't run jobs when it isn't root. A job that doesn't need root drops
  it with `s6-setuidgid <user>` (see freshrss's `fr-actualize` and send's `send-cleanup`). Test it under `crond` in a
  container after a first start: files created as root during start-up can stop it working until the next restart.
* Remember that a failing external (non-zero exit) aborts a Nushell script - `pidof`, `grep` etc. exit 1 when they find
  nothing.
* Tests live in `overlay/etc/nu/scripts/tests/*.nu`, exported from `tests/mod.nu`, named `<function>__<behaviour>`.
  `/test` runs them **in parallel in one container**, so each test must be self-contained: use temporary directories,
  never modify shared files (e.g. `/etc/nginx`), and never depend on which processes are running - stub commands on
  `PATH` instead.
* Test with `./test.nu [version]` in each image repository (`./test.nu --all` tests every version); test both ends
  of the supported version range when behaviour depends on the OS version.
