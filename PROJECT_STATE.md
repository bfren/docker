# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-06)

* Cascaded the new bases (alpine-s6 7.1.0, debian-s6 5.0.6, nginx 9.1.0, php 4.0.7) through the downstream images.
  Released, with every release build passing: aspnet 8.0.3, baikal 3.0.7, caddy-proxy 2.0.7, clamav 6.0.5, freshrss
  6.0.7, ftps 6.0.6, mariadb 10.1.2, nginx-php 10.0.7, node 6.0.5, postgresql 6.1.0 (adds PostgreSQL 19.0), redis
  8.0.5, samba 4.0.5 (Samba 4.23.10), send 4.0.6, unbound 4.0.5, wireguard 5.0.5 and wordpress 8.0.7.
* caddy-proxy, ftps, postgresql 17-19, samba, unbound and wireguard moved to Alpine 3.25. nginx-php's `PHP_BRANCH` is
  `v4.0.7`.
* nginx-webdav 8.0.5 is on hold: its dev build failed because Alpine 3.25 has dropped nginx `1.30.8-r3`. nginx 9.1.1
  (branch `v9.1.1`, `943185a`) moves the Alpine 3.25 edition to `1.30.8-r4` - not prepped for release yet.
* All image rulesets now require `build / complete` (bfren-bin: `build-complete`). postgresql PR #160 is closed.

## Next

1. nginx 9.1.1, then nginx-webdav:
   * nginx: check the `v9.1.1` dev build for `943185a`, move the compose Quickstart and `docker-compose.yml` (kept
     identical) from `nginx1.30-alpine3.24-9.0` to `nginx1.30-alpine3.25-9.1` on this branch, then
     `/prep-release nginx`.
     nginx-php doesn't need to follow - its images use the Alpine 3.22 and 3.24 editions.
   * nginx-webdav (`v8.0.5`, PR #197, a "Prepping for release" commit already pushed): set `FROM` to nginx 9.1.1 and
     `overlay/tmp/NGINX_BUILD` to `1.30.8-r4`, optionally add `--fallback-revision` to `overlay/tmp/install` as nginx
     has, then re-run `/prep-release nginx-webdav` - its changelog entry still names nginx 9.1.0 and build `r3`.
     `--fallback-revision` alone can't fix it: tested in the 9.1.0 image, its apk `world` pins `nginx=1.30.8-r3`, so
     the r4 module (which needs `nginx=1.30.8-r4`) can't install.
2. wordpress: WordPress 7.2 is due around 2026-12-08 (`WP_VERSION` 7.1.5, `WP_MINOR` 7.1), and NinjaFirewall has a new
   version (`NINJAFIREWALL_VERSION` 4.10.1). Update both in `overlay/tmp` on the next release branch.
3. aspnet: move both versions (`10/ALPINE_MINOR`, `11/ALPINE_MINOR`) to Alpine 3.25 once Microsoft's .NET images
   publish `alpine3.25` tags. `generate-dockerfiles.sh` has an uncommitted comment saying so, on `main` - commit it on
   the next release branch.
4. `prep-release` skill: `gh run watch` exits early (exit 0 or 1) while a run is still queued, so its result is
   unreliable. Wait with a loop on `gh run view <id> --json status` until `completed`, then read `conclusion`.
5. Delete leftover branches: `build-on-push` in figlet and unbound on GitHub (PR #1, merged), and alpine-s6's
   local-only `v7.0.5`.
6. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - on each image's next release branch, not a release of its own. None is done yet.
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
