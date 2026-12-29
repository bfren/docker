# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-29)

* Added a weekly check for Alpine package updates to `index` (`check-packages.yml`, Mondays at 07:00 UTC). It lists them
  in one issue in bfren/docker and sends new ones to ntfy. Issues are now turned on there, and it has an `NTFY_TOKEN`
  secret. Every pinned package was up to date.
* The freshrss 6.0.12 release build passed, so its images are published. No image was released this session.
* unbound's release branch (`v4.0.10`, pushed) has a new commit from 2026-12-26: a private domain exception in the
  sample compose files.
* The next release branches of freshrss (6.0.13), caddy-proxy (2.1.4) and ftps (6.0.11) contain only the version bump
  and have not been pushed. They are not on the Windows machine, so they are only where the 2026-12-26 session ran.
  Every other image still has the ntfy change (bfren/bfren#1) on an unreleased release branch, which is pushed.

## Next

1. Finish bfren/rivendell#163 in the rivendell repository: ask for caddy-proxy 2.1.3 or later in `deploy/README.md` and
   `scripts/deploy-check.ps1` (which uses the `2.1` tag), have `deploy-check.ps1` check that `20-secret.json` is still
   mode 600 after a regenerate, and take out the README's warning. The
   2.1.3 permissions on `/sites` have not been checked on a bind mount from a real host.
2. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ends on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the security fixes in 8.2.36 (12)
   and 8.2.37 (15). The changelogs say so.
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
