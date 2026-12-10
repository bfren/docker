# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-10)

* Unbound 1.26.3 (a security release - 11 CVEs, including possible remote code execution in DNS-over-QUIC):
  bfren-bin/unbound 261209 released (source checksum and NLnet Labs PGP signature verified), then unbound 4.0.6
  released on it. Every development and release build passed.
* Index README: Unbound version updated.

## Next

1. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - in all 23 image repositories (not bfren-bin), during the next Alpine revision cascade
   (expected around mid-December), on each image's release branch rather than in a release of its own. None is done
   yet (unbound 4.0.6 went out without it). Nothing depends on the name: `build / complete` comes from the job ids,
   and badges use the file name.
2. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work under Podman `UserNS=auto` (logging in is checked), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - an unknown `BF_TZ` only warns (the cron health check works).
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
3. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
4. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
5. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
6. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
7. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
   the next release branch.

## Open questions

* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 2.
