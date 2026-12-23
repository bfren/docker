# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-23)

* Released alpine 4.1.3 and 4.1.4. `tzdata` is now part of the image, so `bf tz` needs no network access (`bf tz clean`
  is gone), the saved environment is in `$BF_ETC/env.d`, and the tests that failed at random are fixed
  (bfren/docker-alpine#193, closed). 4.1.3 went out without its changelog entry and README tags, and with `bf tz`
  setting the timezone again when already set - 4.1.4 put all three right. Both release builds passed.
* index: added "Dropping capabilities" to the README (optional compose hardening, checked on 14 released images), and
  `/prep-release` now gives release notes only when nothing is left to do before merging.
* Opened bfren/docker-mariadb#247 (`docker stop` never shuts MariaDB down cleanly), and posted test results on
  bfren/docker-alpine-s6#228 (cron as non-root).
* Reviewed bfren/docker-alpine#194 (user namespaces) and #195 (read-only root) - see tasks 5 and 6.

## Next

1. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ends on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the security fixes in 8.2.36 (12)
   and 8.2.37 (15). All four changelogs say so.
2. Cascade alpine 4.1.4 through the ecosystem in release order (debian, alpine-s6, debian-s6, then downstream) - a
   revision for each. Until an image is on it, a single failed test in its development build may still be the random
   failure from bfren/docker-alpine#193. On the way:
   * alpine-s6 - in `overlay/etc/bf/init.d/03-tz.nu`, replace the comment above the `try` with: "set timezone - this
     fails for an unknown timezone; keep the current timezone rather than stopping the container" (`tzdata` is in the
     image since alpine 4.1.3, so nothing is installed and no network access is needed).
   * debian - the README's comparison table says Alpine's `bf tz` "Installs `tzdata`, then removes it". It now uses the
     `tzdata` in the image, as Debian does.
   * aspnet - `overlay/tmp/install` installs `tzdata` itself, which the base now does. Remove it.
   * freshrss - `check__after_complete__returns_true` (`tests/install.nu`) calls `bf env load` on the shared store, so
     it can still fail at random. Give it its own store as alpine's `tests/env.nu` does: set `$env.BF_ETC` to a
     temporary folder containing `env.d`.
3. Fix bfren/docker-mariadb#247 in the next mariadb release: `docker stop` waits for its timeout and the container is
   killed (exit 137), with Docker's defaults. Probably `mariadbd-safe` not passing `SIGTERM` on - not confirmed, and
   only `mariadb11.8-10.1` was tested. The issue suggests launching `mariadbd` directly.
4. Cron as non-root (bfren/docker-alpine-s6#228): `crond`, the crontab and `bf-cron` stay as they are, running as root -
   BusyBox `crond` can't run jobs when it is not root (`can't set groups: Operation not permitted`), and `bf-cron`
   can't run as another user. Wrap the jobs that don't need root in `s6-setuidgid <user>`, as freshrss's
   `fr-actualize` does, each tested in its image, in that image's next release: wordpress `wp-cron` (`www`), send
   `send-cleanup` (`node`), caddy-proxy `proxy-pem` (`www`) and mariadb `force-upgrade` (`dbadm`). Then close the
   issue.
5. User namespaces (bfren/docker-alpine#194): test the images and document how. It needs a host with rootless Podman,
   or a Docker daemon with `userns-remap` - ask before changing the daemon on the Windows machine. If `ch.d` fails on a
   bind mount, keep stopping the container but with a clear error naming the path, not a warning - nginx's
   `/etc/nginx` ownership relies on `ch.d`. `BF_ENABLE_INIT_CH` already turns `ch.d` off. The capability list in the
   issue's comment is out of date - the index README has the tested one. Not yet checked with it: aspnet, freshrss,
   node, send, wordpress, a WireGuard tunnel, and any cron job. Image READMEs can link to the index section on their
   next release.
6. Read-only root filesystem (bfren/docker-alpine#195): not doing the whole issue, which is a major version for most
   images. Two parts are worth doing on their own. `tzdata` at build time is done (alpine 4.1.3). Still to do: set the
   ownership of the image's own files when it is built, so `ch.d` only touches volumes and `/run` at start-up. Before
   any more, answer the open question about `/run` below. The issue's list of start-up writes misses postgresql's
   `bf user add` (`11-user.nu`) and wordpress's config symlink and plugin templates. The environment store is now
   `$BF_ETC/env.d`, so moving it to `/run` would need its own variable.
7. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work under Podman `UserNS=auto` (logging in is checked), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - an unknown `BF_TZ` only warns (the cron health check works).
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
   * freshrss - a first install succeeds without a restart, and cron's feed update leaves nothing in `/data` that `www`
     doesn't own. Both worked on a local build before the move to Nushell 0.118.0.
   * clamav - `freshclam` downloads the real database as `clamav`, and `clamd` reloads it. Only checked offline, with a
     small test database, before the move to Nushell 0.118.0.
   * send - a file uploads and downloads. Reconnecting after a Redis outage worked on a local
     build, but only its health check page was used.
8. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
9. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
10. In the next postgresql release, change `postgresql18-6.0` to the current minor version in the README's Quickstart
    and `docker-compose.yml` (keep them identical) - the 6.0 tag no longer gets updates.
11. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
    `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
    `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
12. In the next caddy-proxy release, add to the `hash_cache` comment in `overlay/etc/nu/scripts/bf-proxy/routes.nu`:
    "The cache holds plaintext passwords in memory, and Caddy has no option to hash them - accepted, as anyone who can
    read Caddy's memory can also see passwords arriving with each request."
13. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
14. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.
15. Rivendell's deploy instructions (bfren/rivendell#65) can use `userHeader` instead of an extra file in
    `/sites/<primary>.d`. It needs caddy-proxy 2.1 or later.

## Open questions

* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 7.
* Does s6-overlay need `/run` mounted `exec`? The comment on bfren/docker-alpine#195 suggests `/run:noexec`, which
  would stop the container if it does. Not checked.
