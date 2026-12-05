# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-05)

* Added Alpine 3.25 and BusyBox 1.38.0. Released alpine 4.1.0, debian 6.1.0, alpine-s6 7.1.0 and debian-s6 5.0.6, in
  release order - every release build passed. alpine and alpine-s6 add a 3.25 edition, and `latest` and the version
  tags now point to it.
* bfren-bin: released busybox, figlet, nushell and unbound `261205`, all built on Alpine 3.25. Their workflows are now
  named `publish`. busybox's 1.38.0 patches now come from Alpine `3.25-stable` instead of edge, and both patch sets
  were refreshed: the patches are unchanged, only `SOURCE` moved (1.37.0-r32, 1.38.0-r9). nushell's release build lost
  a race creating the GitHub release in one matrix job - "re-run failed jobs" fixed it.
* index: `mirror-base-images.sh` mirrors Alpine 3.25 (3.25.0 is on Quay). README lists BusyBox 1.38.0 and Alpine
  3.25.0.
* Checked esh on BusyBox 1.38.0: output is byte-identical to 1.37.0 and to GNU awk.

## Next

1. Cascade the new bases through the downstream images, in release order. Each one is a revision unless it has
   changes of its own (see "Versions" in `CLAUDE.md`):
   * php: `BASE_VERSION` 4.1.0.
   * mariadb: debian-s6 5.0.6.
   * The alpine-s6 images: `BASE_VERSION` 7.1.0, then nginx's children once nginx is tagged.
   * Images pinned to Alpine 3.24 move to 3.25: postgresql and unbound (`generate-dockerfiles.sh`), and caddy-proxy,
     ftps, nginx-webdav, samba, unbound and wireguard (`Dockerfile`). unbound also needs `UNBOUND_BUILD="261205"`
     (dynamically linked against Alpine 3.25, so not before its base is 3.25). Check that each application's packages
     exist in Alpine 3.25.
2. Switch the other 19 image rulesets (aspnet onwards) from the `build / merge (…)` checks to `build / complete` -
   every release build runs the `complete` job.
3. postgresql: close PR #160 (`v6.1.0`) and delete its branch - it adds PostgreSQL 19, which is only in Alpine edge.
   Check whether Alpine 3.25 has PostgreSQL 19, and add it if so.
4. nginx-php: `PHP_BRANCH` is still `v4.0.5` - set it to the php version the cascade releases (only `overlay/etc` is
   used).
5. figlet and unbound: delete the leftover `build-on-push` branches (PR #1, merged). alpine-s6 has a local-only
   `v7.0.5` branch (renamed to 7.1.0) to delete.
6. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - on each image's next release branch, not a release of its own.
7. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work (including under Podman `UserNS=auto`), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - the container is healthy (cron check), and an unknown `BF_TZ` only warns.
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
   * freshrss - logging in works (FreshRSS 1.31.0 replaced its bcrypt challenge login).
8. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
9. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
10. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
    `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
    `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
11. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
12. freshrss has a leftover `v5.0.1` branch on GitHub, from before 6.0.x - delete it if nothing needs it.
13. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.

## Open questions

* Does `mariadb-install-db` write `mariadb_upgrade_info`? If not, `server_is_not_initialised` stays true and the
  `mariadb` run script regenerates `/tmp/init.sql` on every restart, before it is removed again. Checked by task 7.
* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 7.
* Does Pi-hole v6 accept the Unbound containers as `FTLCONF_dns_upstreams: ${IP_RANGE}.2;${IP_RANGE}.200`? The format
  matches Pi-hole's documentation but hasn't been run. Checked by task 7.
