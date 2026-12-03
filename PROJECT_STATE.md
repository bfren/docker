# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-03)

* Released all 23 images again, in release order, and every release build passed: alpine 4.0.4 and 4.0.5, debian
  6.0.4 and 6.0.5, alpine-s6 7.0.4, debian-s6 5.0.5, php 4.0.5 and 4.0.6, nginx 9.0.5, node 6.0.4, aspnet 8.0.2,
  caddy-proxy 2.0.6, clamav 6.0.4, ftps 6.0.5, nginx-php 10.0.6, mariadb 10.1.1, nginx-webdav 8.0.4, redis 8.0.4,
  postgresql 6.0.4, baikal 3.0.6, freshrss 6.0.6, wordpress 8.0.6, samba 4.0.4, send 4.0.5, unbound 4.0.4 and
  wireguard 5.0.4.
* alpine 4.0.4 adds `bf pkg install --fallback-revision` and `bf pkg installed`. Its Alpine 3.21-3.24 images (and
  php 4.0.5) shipped Alpine's own BusyBox, without `envdir`: Alpine's busybox package moved to `-r32` and
  `apk upgrade` in `bf-install` overwrote the bfren build. alpine 4.0.5 and debian 6.0.5 now upgrade packages in
  `Dockerfile.esh`, before BusyBox is copied in. alpine-s6 skipped 4.0.4.
* nginx 9.0.5 moves to nginx 1.30.8 and drops its own `pkg.nu` for alpine's `--fallback-revision`.
* index: the shared build workflow starts a new GHA layer cache every 6 hours (the 4.0.4 dev build passed on a stale
  cached layer). `CLAUDE.md` and `/prep-release` now say debian and debian-s6 can be built and tested against a
  pushed, untagged Alpine branch. README has nginx 1.30.8.

## Next

1. Switch the other 19 image rulesets (aspnet onwards) from the `build / merge (…)` checks to `build / complete` -
   every release build runs the `complete` job.
2. postgresql: close PR #160 (`v6.1.0`) and delete its branch - it adds PostgreSQL 19, which is only in Alpine edge.
   Add PostgreSQL 19 once it reaches a stable Alpine release.
3. nginx-php: `PHP_BRANCH` is still `v4.0.5` - set it to `v4.0.6` on the next release branch (only `overlay/etc` is
   used, which 4.0.6 doesn't change).
4. bfren-bin `rename-workflow` branches (busybox, figlet, nushell, unbound) rename the workflow to `publish`. Their
   `VERSION` is still `261125`, which is released, so set an unused one before merging. figlet and unbound also have
   leftover `build-on-push` branches (PR #1, merged) to delete.
5. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - on each image's next release branch, not a release of its own.
6. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work (including under Podman `UserNS=auto`), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - the container is healthy (cron check), and an unknown `BF_TZ` only warns.
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
   * freshrss - logging in works (FreshRSS 1.31.0 replaced its bcrypt challenge login).
7. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
8. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
9. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
10. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
11. freshrss has a leftover `v5.0.1` branch on GitHub, from before 6.0.x - delete it if nothing needs it.
12. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.

## Open questions

* Does `mariadb-install-db` write `mariadb_upgrade_info`? If not, `server_is_not_initialised` stays true and the
  `mariadb` run script regenerates `/tmp/init.sql` on every restart, before it is removed again. Checked by task 6.
* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 6.
* Does Pi-hole v6 accept the Unbound containers as `FTLCONF_dns_upstreams: ${IP_RANGE}.2;${IP_RANGE}.200`? The format
  matches Pi-hole's documentation but hasn't been run. Checked by task 6.
