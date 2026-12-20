# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-20)

* New image: bind 1.0.0 released (BIND 9.20.30, an authoritative DNS server on alpine-s6 7.1.1), made for
  [Rivendell](https://github.com/bfren/rivendell) to use as its hidden primary. The published image passes its smoke
  test, and Rivendell's `scripts/deploy-check.ps1` passed with the image before it was released.
* Added bind to the index README, the workspace and the dependency diagram in `CLAUDE.md`.

## Next

1. bind: add the "release tags" ruleset to `bfren/docker-bind` - it was still missing on 2026-12-20, so `v1.0.0` can be
   moved or deleted. Copy it from another image (e.g. samba).
2. Node.js 26.15.0 (security fixes): Alpine 3.24 still had 26.13.1 on 2026-12-16. When Alpine packages it, release
   node, then send 4.0.8 on it with Send 3.5.2 (reconnects to Redis after a long outage; send 4.0.7 has 3.5.1). If
   Alpine takes more than a week or two, release send with 3.5.2 by itself.
3. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ends on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the 12 security fixes in 8.2.36
   (PHP 8.3, 8.4 and 8.5 have them). The baikal and wordpress changelogs say so; php's and nginx-php's don't.
4. Fix the tests that can fail at random when they run in parallel (bfren/docker-alpine#193) in the next alpine release.
   Until then, a single failed test in a development build may be this - debian 6.1.1's was. freshrss's
   `check__after_complete__returns_true` can fail the same way.
5. Check by hand on the released images (the builds don't cover these):
   * ftps - logins work under Podman `UserNS=auto` (logging in is checked), and
     `openssl s_client -tls1 -starttls ftp -connect <host>:21` is refused.
   * mariadb - after the first start, `/tmp/init.sql` is gone and a restart does not recreate it.
   * postgresql - `pg-restore <folder>` works end to end.
   * alpine-s6 - an unknown `BF_TZ` only warns (the cron health check works).
   * unbound - the Pi-hole example starts, Pi-hole answers through both Unbound containers, and its admin site works
     behind caddy-proxy (`docker-compose-with-proxy.yml`).
6. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
7. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
8. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
9. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
10. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
    the next release branch.

## Open questions

* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 5.
