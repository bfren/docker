# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2027-01-02)

* Released `v270102` of all four bfren-bin images (busybox, figlet, nushell and unbound). BusyBox has Alpine's fixes for
  CVE-2025-60876, CVE-2026-124747 and CVE-2026-38755 in 1.38.0 and 1.37.0, and for CVE-2026-38753 and CVE-2026-38754 in
  1.37.0 (1.38.0 already had them). The other three only gained ntfy notifications.
* alpine (`v4.1.5`) and debian (`v6.1.4`) are moved to the 270102 builds of BusyBox, figlet and Nushell, and pushed.
  debian's development build passed; alpine's was still running.
* Every image has an unreleased release branch open, now all pushed, with the 2027 copyright years. All but freshrss,
  caddy-proxy and ftps, which have already released it, also have the ntfy change (bfren/bfren#1). unbound's (`v4.0.10`)
  adds a private domain exception to the sample compose files too. No image was released this session.

## Next

1. Release the BusyBox security fixes through the ecosystem, in release order. No published image has them yet.
   * alpine 4.1.5 - check that its development build passed. The changelog has no 4.1.5 entry: add the three BusyBox
     fixes under Security (CVE-2025-60876 and CVE-2026-124747 in `wget`, CVE-2026-38755 in `ash`), linking to
     [270102](https://github.com/bfren/busybox/releases/tag/v270102). Say that `wget` now refuses URLs containing
     unencoded spaces or control characters, and that `ash` stops with an error when function calls are nested 1,000
     deep.
   * debian 6.1.4 - the same changelog entry, and move `ALPINE_BRANCH` from `v4.1.4` to `v4.1.5`. Release it after
     alpine.
   * Then alpine-s6, debian-s6 and the images built on them, moving each `BASE_VERSION` (and debian-s6's
     `ALPINE_BRANCH`). Include the changes in task 3. For php, nginx-php, baikal and wordpress, this can be the same
     release as task 2.
2. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ended on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the security fixes in 8.2.36
   (12) and 8.2.37 (15). The changelogs say so.
3. In the next release of each of these images (none needs a release of its own - each has a release branch open, with
   the ntfy change):
   * alpine - add to the 4.1.2 changelog entry that Nushell 0.118.0 makes the image about 26 MB bigger (11 MB
     compressed). The official binaries are now built for speed (`opt-level = 3`) rather than size - probably the main
     cause, but not measured. We chose to accept this rather than go back to 0.117.0 or compile Nushell ourselves.
   * alpine-s6 - in `overlay/etc/s6-overlay/s6-rc.d/cron/run`, add above the `svc launch` line: "crond has to run as
     root - as any other user, BusyBox crond can't run jobs, even that user's own (can't set groups: Operation not
     permitted). Jobs that don't need root drop it themselves with s6-setuidgid (docker-alpine-s6#228)".
   * mariadb - in the README, suggest `stop_grace_period` for large databases (Docker allows 10 seconds by default; a
     small one stops in about 4), and say that a server crash now stops the container, so it needs a restart policy
     (`mariadbd-safe` used to restart the server inside it). Add the crash change to the 10.1.5 changelog entry too.
     Add 13.1 and 13.2 to `test.nu`, which `--all` misses (the build tests them), and optionally move its default and
     the README's testing line from 13.0 to the newest version.
4. User namespaces (bfren/docker-alpine#194): test the images and document how. It needs a host with rootless Podman,
   or a Docker daemon with `userns-remap` - ask before changing the daemon on the Windows machine. If `ch.d` fails on a
   bind mount, keep stopping the container but with a clear error naming the path, not a warning - nginx's
   `/etc/nginx` ownership relies on `ch.d`. `BF_ENABLE_INIT_CH` already turns `ch.d` off. The capability list in the
   issue's comment is out of date - the index README has the tested one. Not yet checked with it: aspnet, freshrss,
   node, send, wordpress, a WireGuard tunnel, any cron job, and mariadb since 10.1.5 changed how the server starts (the
   index README still says that MariaDB does not stop cleanly).
   Image READMEs can link to the index section on their next release.
5. Read-only root filesystem (bfren/docker-alpine#195): not doing the whole issue, which is a major version for most
   images. Two parts are worth doing on their own. `tzdata` at build time is done (alpine 4.1.3). Still to do: set the
   ownership of the image's own files when it is built, so `ch.d` only touches volumes and `/run` at start-up. Before
   any more, answer the open question about `/run` below. The issue's list of start-up writes misses postgresql's
   `bf user add` (`11-user.nu`) and wordpress's config symlink and plugin templates. The environment store is now
   `$BF_ETC/env.d`, so moving it to `/run` would need its own variable.
6. Check by hand on the released images (the builds don't cover these):
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - an unknown `BF_TZ` only warns, and a valid one is set without network access. Both worked on local
     builds of 7.1.3 (Alpine 3.20 and 3.25).
   * caddy-proxy - the 2.1.3 permissions on `/sites` on a bind mount from a real host.
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
   * freshrss - a first install succeeds without a restart, and cron's feed update leaves nothing in `/data` that `www`
     doesn't own. Both worked on a local build before the move to Nushell 0.118.0.
   * clamav - `freshclam` downloads the real database as `clamav`, and `clamd` reloads it. Only checked offline, with a
     small test database, before the move to Nushell 0.118.0.
   * send - a file uploads and downloads. Reconnecting after a Redis outage worked on a local
     build, but only its health check page was used.
7. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
8. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
9. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
10. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
11. `index` package check: when an update is added to an issue that is already open, check that the issue is edited and
    only the new update is sent to ntfy - only tested with a stand-in for `gh`. In `check-packages.yml`, add to the
    comment at the top: "There is one issue here, not one in each image's repository, because the workflow's own token
    can't open issues in other repositories - that would need a PAT."

## Open questions

* Does s6-overlay need `/run` mounted `exec`? The comment on bfren/docker-alpine#195 suggests `/run:noexec`, which
  would stop the container if it does. Not checked.
* Should bfren/busybox stop building 1.36.1? Alpine's `3.20-stable` has had no BusyBox commit since November 2025, so it
  gets no fixes for the CVEs above (whether they affect it has not been checked), and alpine and debian only use 1.38.0.
