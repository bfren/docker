# Build workflow

Every image builds with the reusable workflow in [.github/workflows/build.yml](../.github/workflows/build.yml).
Each image has one small workflow that calls it - copy [build.yml](build.yml) to
`<image>/.github/workflows/build.yml` and fill it in.

## What it does

- **Branch pushes** build, test and push development images - `-dev` is added to every tag, and `latest` becomes `dev`.
- **Published releases** build and push release images with `BF_PUBLISHING=1` (which removes the tests).
- Before anything is built, every sample compose file (`docker-compose*.yml` and `compose/*.yml`) is checked with
  `docker compose config`, and the build stops if one isn't valid. Variables aren't filled in, because their `.env`
  files aren't in the repository.
- Each folder is built for each platform on its own runner: amd64 and arm64 natively, anything else using QEMU.
  Tests run on the native platforms, followed by the `smoke-test` script if there is one (it is given the test image's
  tag). The platforms are then joined into one multi-platform image per folder.
- **Builds push to Quay.io only.** The finished image is created on Quay.io first, then copied to Docker Hub in one step
  per folder, so Docker Hub sees as few requests as possible and is less likely to refuse them (`429 Too Many
  Requests`). If that copy fails, re-run the merge job - Quay.io already has the image.

## The two rules for tags

1. **A tag can use `${FOLDER}` and any version file as a variable** - `${VERSION}`, `${VERSION_MAJOR}` and
   `${VERSION_MINOR}` from the repository, or the name of any upper-case file in the folder, the folder's
   `overlay/tmp`, or the repository's `overlay/tmp` (e.g. `ALPINE_REVISION` becomes `${ALPINE_REVISION}`).
2. **Never write `-dev`** - development builds add it.

If a tag uses a variable with no matching file, the build stops and says which variable it could not find.

An image with a single Dockerfile puts `latest` in its `tags`. An image with several versions names a `default-folder`
only when one version should also be `latest` (Alpine, Alpine S6, Debian, Debian S6, Nginx, PHP, ClamAV and
Redis); its `default-tags` are then `latest` and the bare version tags. Baïkal is the exception: it has no `latest`,
but its PHP 8.4 folder is the `default-folder` so that it also gets the `baikalA.B.C` tags. Everything else leaves
both out, so users choose a version.

## Examples

### A single image - Unbound

No `folders`: the Dockerfile is in the repository root. The application version comes from
`overlay/tmp/UNBOUND_MAJOR`, `UNBOUND_MINOR` and `UNBOUND_REVISION`.

```yaml
      image: unbound
      platforms: |
        linux/amd64
        linux/arm/v7
        linux/arm64
      tags: |
        latest
        ${VERSION_MAJOR}
        ${VERSION_MINOR}
        ${VERSION}
        unbound${UNBOUND_MAJOR}
        unbound${UNBOUND_MAJOR}-${VERSION}
        unbound${UNBOUND_MINOR}
        unbound${UNBOUND_MINOR}-${VERSION}
        unbound${UNBOUND_REVISION}
```

Gives `latest`, `3`, `3.1`, `3.1.17`, `unbound1`, `unbound1-3.1.17`, `unbound1.26`, `unbound1.26-3.1.17` and
`unbound1.26.2`.

### Version folders - Alpine

One folder per Alpine version, each with an `ALPINE_REVISION` file. The newest version also gets the default tags.

```yaml
      image: alpine
      folders: |
        3.20
        …
        3.24
      platforms: |
        linux/amd64
        linux/arm/v7
        linux/arm64
      tags: |
        alpine${FOLDER}
        alpine${FOLDER}-${VERSION_MAJOR}
        alpine${FOLDER}-${VERSION_MINOR}
        alpine${FOLDER}-${VERSION}
        alpine${ALPINE_REVISION}
        alpine${ALPINE_REVISION}-${VERSION}
      default-folder: "3.24"
      default-tags: |
        latest
        ${VERSION_MAJOR}
        ${VERSION_MINOR}
        ${VERSION}
```

For 3.24 gives `alpine3.24`, `alpine3.24-4`, `alpine3.24-4.0`, `alpine3.24-4.0.0`, `alpine3.24.3`,
`alpine3.24.3-4.0.0`, then `latest`, `4`, `4.0` and `4.0.0`.

### Version folders with an application - WordPress

One folder per PHP version (already named `php8.4` etc., so `${FOLDER}` needs no prefix), each with a `PHP_REVISION`
file. The WordPress version comes from `overlay/tmp/WP_MINOR` and `WP_VERSION` in the repository root. No `latest`.

```yaml
      image: wordpress
      folders: |
        php8.2
        …
        php8.5
      platforms: |
        linux/amd64
        linux/arm64
      tags: |
        ${FOLDER}
        ${FOLDER}-${VERSION_MAJOR}
        ${FOLDER}-${VERSION_MINOR}
        ${FOLDER}-${VERSION}
        ${FOLDER}-wp${WP_MINOR}
        ${FOLDER}-wp${WP_MINOR}-${VERSION}
        ${FOLDER}-wp${WP_VERSION}
        ${FOLDER}-wp${WP_VERSION}-${VERSION}
        php${PHP_REVISION}
```

For `php8.4` gives `php8.4`, `php8.4-7`, `php8.4-7.2`, `php8.4-7.2.1`, `php8.4-wp7.1`, `php8.4-wp7.1-7.2.1`,
`php8.4-wp7.1.3`, `php8.4-wp7.1.3-7.2.1` and `php8.4.26`.

## Adding an image

1. Copy [build.yml](build.yml) to `<image>/.github/workflows/build.yml` and fill in the image, folders, platforms and
   tags.
2. Point the README's workflow badge at `build.yml`.
3. Add the secrets (below), then push a `vX.Y.Z` branch and check the `-dev` tags in the run's merge jobs. `auto-pr` only
   runs when a branch is created with the workflow already in it - if the branch was pushed first, open the pull request
   by hand, titled `vX.Y.Z`.
4. Make the new Quay.io repository public - the first push creates it as private.
5. Copy the rulesets from another image, including `release-tags`. In the `main` ruleset, require the
   `build / complete` status check (it appears once the workflow has run). It passes only when every job has, and its
   name never changes - the other jobs are named after their folder and platform, so requiring those means editing the
   ruleset whenever they change.

The repository needs the `DOCKERHUB_USERNAME`, `DOCKERHUB_TOKEN` and `QUAY_TOKEN` secrets, and `PAT` for `auto-pr` and
`auto-release`. Quay.io logs in as the repository owner (`bfren`), unless a `QUAY_USERNAME` secret is passed as well.
With an `NTFY_TOKEN` secret, a release or a failed build sends a notification to ntfy; without it, nothing is sent.

## bfren-bin images

The binaries the images are built from (`quay.io/bfren-bin/busybox`, `figlet`, `nushell` and `unbound`, each from its
own repository, e.g. `bfren/busybox`) build with a second reusable workflow,
[.github/workflows/build-bin.yml](../.github/workflows/build-bin.yml). It works the same way as `build.yml` - each
platform builds on its own runner and is pushed by digest, then joined into one image - but it is much simpler:

- **Three small workflows.** `build.yml` holds the matrix and is only called by the other two:
  - `test.yml` - every push to a branch other than `main` builds `-dev` tags, docs-only pushes too, and ends with the
    `build-complete` check the ruleset requires. It is the test for a pull request.
  - `publish.yml` - a push to `main` (merging a pull request) builds the release, unless it only changes Markdown
    files, which would rebuild the same `VERSION`. It can also be run by hand. Nothing waits on it, so a publish
    workflow never blocks a pull request.
- **Release builds are never cancelled.** On other branches a newer push cancels the running build, but on `main` it
  waits, so a release is never left half-tagged.
- **Quay.io only**, as `quay.io/bfren-bin/<image>` - nothing goes to Docker Hub, and there are no tests or folders.
- **Release tags only come from `main`.** Runs on any other branch add `-dev` to every tag.
- **Release tags never change**, because images pin them. A tag that uses `${VERSION}` (the only variable) is a
  release tag - on `main` the workflow stops before building if one already exists, so set `VERSION` to today's date
  (`yymmdd`, or `yymmdd.2`, `.3` and so on for another release that day) before merging. Tags without it (e.g.
  Nushell's `alpine`) move with each build, and `-dev` tags may be overwritten.
- **Each release is also a GitHub release**, `v<VERSION>`, created on the commit that was built, with notes generated
  from the merged pull requests. Callers must grant `contents: write` (see the example). Every image is labelled
  with that commit (`org.opencontainers.image.revision`), so `docker buildx imagetools inspect` shows where it came
  from.
- Every build gets the `VERSION` and `NATIVE` build arguments. `NATIVE` is `false` under QEMU - BusyBox uses it to
  skip its test suite, which QEMU cannot run reliably.
- Every image is built for `linux/amd64`, `linux/arm64` and `linux/arm/v7`.
- **Notifications are sent by the callers**, using each repository's `NTFY_TOKEN` secret - `build-bin.yml` runs once per
  version, so it would send one for each. `test.yml` sends failed builds, and `publish.yml` the result of every release.

To build several versions, call it from a job with a matrix - each call must have different tags. BusyBox's
`build.yml`:

```yaml
name: build

# the image's builds, called by test.yml (branches, -dev tags) and publish.yml (main, release tags), so the matrix is
# only listed here

on:
  workflow_call:
    secrets:
      QUAY_TOKEN:
        required: true

jobs:
  build:
    strategy:
      fail-fast: false
      matrix:
        busybox: [ "1.36.1", "1.37.0", "1.38.0" ]
    permissions:
      # to create the release
      contents: write
    uses: bfren/docker/.github/workflows/build-bin.yml@main
    with:
      image: busybox
      build-args: |
        BUSYBOX=${{ matrix.busybox }}
      tags: |
        ${{ matrix.busybox }}-${VERSION}
    secrets:
      QUAY_TOKEN: ${{ secrets.QUAY_TOKEN }}
```

`test.yml`:

```yaml
name: test

# development builds: every push to a branch other than main builds -dev tags - documentation-only pushes too, so every
# pull request gets the build-complete check the ruleset requires; publish.yml builds the release once it is merged

on:
  push:
    branches-ignore: ['main']
    tags-ignore: ['**']

# a newer push cancels the older run, so it cannot finish last and overwrite the newer images
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: true

jobs:
  build:
    permissions:
      # build-bin.yml's merge job asks for it to create releases, which it only does on main
      contents: write
    uses: ./.github/workflows/build.yml
    secrets:
      QUAY_TOKEN: ${{ secrets.QUAY_TOKEN }}

  # one check whose name does not change, for the ruleset to require - the matrix jobs are named after their versions,
  # so requiring them means editing the ruleset whenever a version is added or removed
  build-complete:
    if: always()
    needs: build
    runs-on: ubuntu-latest
    steps:
      -
        name: Check every build passed
        # needs.build.result is 'success' only if every job in the matrix succeeded
        run: test "${RESULT}" = "success" || { echo "The build matrix finished with result '${RESULT}'." ; exit 1 ; }
        env:
          RESULT: ${{ needs.build.result }}

  # every push builds, so only a failure is worth a notification - here and not in build-bin.yml, which runs once per
  # version
  notify:
    if: ${{ !cancelled() && needs.build.result == 'failure' }}
    needs: build
    uses: bfren/bfren/.github/workflows/notify.yml@main
    with:
      name: ${{ github.event.repository.name }}
      results: ${{ toJSON(needs.*.result) }}
      failure-message: Binary Image Build Failed
    secrets:
      NTFY_TOKEN: ${{ secrets.NTFY_TOKEN }}
```

`publish.yml`:

```yaml
name: publish

# release builds: a push to main (a merged pull request) builds the release tags and the GitHub release - nothing waits
# on this workflow, as test.yml tested the branch before it was merged

on:
  push:
    branches: ['main']
    # docs-only pushes would rebuild the same VERSION, which is refused
    paths-ignore: ['**.md']
  workflow_dispatch:

# a newer run waits, so a release is never cancelled halfway through tagging
concurrency:
  group: ${{ github.workflow }}-${{ github.ref }}
  cancel-in-progress: false

jobs:
  build:
    permissions:
      # to create the release
      contents: write
    uses: ./.github/workflows/build.yml
    secrets:
      QUAY_TOKEN: ${{ secrets.QUAY_TOKEN }}

  # one notification for the whole matrix; always() is needed or a failed build would skip it
  notify:
    if: always()
    needs: build
    uses: bfren/bfren/.github/workflows/notify.yml@main
    with:
      name: ${{ github.event.repository.name }}
      results: ${{ toJSON(needs.*.result) }}
      success-message: Binary Images Published
      failure-message: Failed to Publish Binary Images
    secrets:
      NTFY_TOKEN: ${{ secrets.NTFY_TOKEN }}
```

The `main` ruleset requires only the `build-complete` check. The matrix jobs are named after their versions (e.g.
`build / build (1.37.0) / merge`), so requiring those would mean editing the ruleset whenever a version is added or
removed.

With `VERSION` set to `261106`, gives `1.36.1-261106`, `1.37.0-261106` and `1.38.0-261106` (each with `-dev` when built
from another branch).
