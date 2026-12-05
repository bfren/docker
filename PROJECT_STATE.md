# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-05)

* Released php 4.0.7 (alpine 4.1.0) and nginx 9.1.0 (alpine-s6 7.1.0, adds an Alpine 3.25 edition with nginx
  1.30.8 - `latest` and the version tags now point to it). Their release builds were still queued at the end of the
  session.

## Next

1. Cascade the new bases through the downstream images, in release order. Each one is a revision unless it has
   changes of its own (see "Versions" in `CLAUDE.md`):
   * Check the php 4.0.7 and nginx 9.1.0 release builds passed.
   * mariadb: debian-s6 5.0.6.
   * The other alpine-s6 images: `BASE_VERSION` 7.1.0. nginx is tagged, so nginx-php and nginx-webdav can follow,
     then nginx-php's children.
   * Images pinned to Alpine 3.24 move to 3.25: postgresql and unbound (`generate-dockerfiles.sh`), and caddy-proxy,
     ftps, nginx-webdav, samba, unbound and wireguard (`Dockerfile`). unbound also needs `UNBOUND_BUILD="261205"`
     (dynamically linked against Alpine 3.25, so not before its base is 3.25). Check that each application's packages
     exist in Alpine 3.25.
2. Switch the other 19 image rulesets (aspnet onwards) from the `build / merge (…)` checks to `build / complete` -
   every release build runs the `complete` job.
3. postgresql: close PR #160 (`v6.1.0`) and delete its branch - it adds PostgreSQL 19, which is only in Alpine edge.
   Check whether Alpine 3.25 has PostgreSQL 19, and add it if so.
4. nginx-php: `PHP_BRANCH` is still `v4.0.5` - set it to `v4.0.7` (only `overlay/etc` is used).
5. figlet and unbound: delete the leftover `build-on-push` branches (PR #1, merged). alpine-s6 has a local-only
   `v7.0.5` branch (renamed to 7.1.0) to delete, and nginx (`v9.1.0`) and php (`v4.0.7`) merged local branches.
6. nginx: on the next release branch, move the compose Quickstart and `docker-compose.yml` (kept identical) from
   `nginx1.30-alpine3.24-9.0` to `nginx1.30-alpine3.25-9.1`.
7. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - on each image's next release branch, not a release of its own.
8. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work (including under Podman `UserNS=auto`), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - the container is healthy (cron check), and an unknown `BF_TZ` only warns.
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
   * freshrss - logging in works (FreshRSS 1.31.0 replaced its bcrypt challenge login).
9. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
10. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
    website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
    `index`, fetching the READMEs from each image's `main` branch. The image list comes from
    `docker-index.code-workspace`, as for `clone-all.sh`.
11. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
    `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
    `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
12. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
13. freshrss has a leftover `v5.0.1` branch on GitHub, from before 6.0.x - delete it if nothing needs it.
14. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.

## Open questions

* Does `mariadb-install-db` write `mariadb_upgrade_info`? If not, `server_is_not_initialised` stays true and the
  `mariadb` run script regenerates `/tmp/init.sql` on every restart, before it is removed again. Checked by task 7.
* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 7.
* Does Pi-hole v6 accept the Unbound containers as `FTLCONF_dns_upstreams: ${IP_RANGE}.2;${IP_RANGE}.200`? The format
  matches Pi-hole's documentation but hasn't been run. Checked by task 7.
