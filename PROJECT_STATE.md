# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-21)

* Released on the Nushell 0.118.0 bases: aspnet 8.0.6, caddy-proxy 2.0.9, ftps 6.0.8, nginx-webdav 8.0.7, node 6.0.7,
  postgresql 6.1.2, redis 8.0.7, samba 4.0.7, send 4.0.8, unbound 4.0.8 and wireguard 5.0.7.
  * node's `26` folder moved to Alpine 3.25, with Node.js 26.15.1 (security fixes) and npm 12. send takes it, with Send
    3.5.2.
  * caddy-proxy's `proxy-token` still says "Unable to reach" when a connection fails on Nushell 0.118.0.
* Prepared but not released: bind 1.0.1 and mariadb 10.1.4 - see task 1.
* Confirmed in a container that `dbadm` could change what `mariadbd-safe` loads as root, and fixed it in mariadb 10.1.4.

## Next

1. Finish the Nushell 0.118.0 cascade - two images left:
   * bind 1.0.1 (docker-bind#2): ready to merge - the development build passed for `38fc960`.
   * mariadb 10.1.4 (docker-mariadb#246): check that the development build for `3b2cb14` passed (run 50854413888, still
     running at the end of the session), then merge. It has the `/etc/my.cnf` fix, which worked on a local build after a
     first start and a restart.
   * send 4.0.8: check that its release build passed (run 50854467330, also still running).
   * When all are done, change "Nushell 0.117+" in `CLAUDE.md` to 0.118+.
2. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ends on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the security fixes in 8.2.36 (12)
   and 8.2.37 (15). All four changelogs say so.
3. Fix the tests that can fail at random when they run in parallel (bfren/docker-alpine#193, still open after 4.1.2) in
   the next alpine release. Until then, a single failed test in a development build may be this - debian 6.1.1's was.
   freshrss's `check__after_complete__returns_true` can fail the same way.
4. Check by hand on the released images (the builds don't cover these):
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
5. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
6. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
7. In the next postgresql release, change `postgresql18-6.0` to the current minor version in the README's Quickstart
   and `docker-compose.yml` (keep them identical) - the 6.0 tag no longer gets updates.
8. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
9. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
10. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.

## Open questions

* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 4.
