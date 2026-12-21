# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-21)

* Released the base images on Nushell 0.118.0: alpine 4.1.2, debian 6.1.2, alpine-s6 7.1.2 and debian-s6 5.0.8.
* Released on the new bases: php 4.0.9, nginx 9.1.3, nginx-php 10.0.10, baikal 3.0.10, freshrss 6.0.10,
  wordpress 8.0.10 and clamav 6.0.7.
  * PHP 8.3.38, 8.4.29 and 8.5.14 (15 security fixes each), with these PHP versions moving to Alpine 3.25.
  * Fixed: clamav's services run as `clamav` (docker-clamav#190), freshrss's feed updates and install run as `www`
    (docker-freshrss#235), `www` can't change what nginx loads as root (docker-nginx#229), and nginx-php's hourly
    session clean-up works.

## Next

1. Finish the Nushell 0.118.0 cascade - a revision for each of these 13 images:
   * nginx-webdav first (nginx 9.1.3), as it also gets the fix for docker-nginx#229.
   * aspnet, bind, caddy-proxy, ftps, node, postgresql, redis, samba, unbound and wireguard (alpine-s6 7.1.2), and
     mariadb (debian-s6 5.0.8). send comes after node (task 2).
   * caddy-proxy needs a code change: `bf-proxy/token.nu` uses `http get --full --allow-errors` in a `try`. In 0.118 a
     failed connection returns an empty `status` instead of an error, so "Unable to reach" is never shown and the empty
     status goes to `status_error`, which takes an `int`. alpine's `bf/http.nu` has the same fix.
   * In 0.118, statements before the first `$in` in a block no longer get the piped input. A quick search of every
     image's scripts found nothing that relies on it.
   * When all are done, change "Nushell 0.117+" in `CLAUDE.md` to 0.118+.
2. Node.js 26.15 (26.15.0 has security fixes): Alpine 3.24 still had 26.13.1 on 2026-12-21, but Alpine 3.25 has 26.15.1.
   Decide whether to move node's `26` folder to Alpine 3.25 (as PHP did) rather than wait. Release node, then send 4.0.8
   on it with Send 3.5.2 (reconnects to Redis after a long outage; send 4.0.7 has 3.5.1).
3. Early in January 2027, drop PHP 8.2 from php, nginx-php, baikal and wordpress, in that order - a major version for
   each. PHP 8.2 support ends on 2026-12-31, and Alpine 3.22 still has 8.2.35, without the security fixes in 8.2.36 (12)
   and 8.2.37 (15). All four changelogs say so.
4. mariadb: `ch.d` gives `/etc/my.cnf` and `/etc/my.cnf.d` to `dbadm`, but `mariadbd-safe` starts as root and reads
them - the same kind of problem as docker-nginx#229. Found by reading the code, not tested, and it has no issue of its
own yet. Check it, and fix it in the cascade release (task 1) if it is real.
5. Fix the tests that can fail at random when they run in parallel (bfren/docker-alpine#193, still open after 4.1.2) in
   the next alpine release. Until then, a single failed test in a development build may be this - debian 6.1.1's was.
   freshrss's `check__after_complete__returns_true` can fail the same way.
6. Check by hand on the released images (the builds don't cover these):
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
7. Open `tjs` PRs in alpine (#184), debian (#125) and alpine-s6 (#220) - not looked at yet.
8. Add a workflow to `index` that collects each image repository's `README.md` and builds a simple documentation
   website from them, hosted on GitHub Pages and published by GitHub Actions. It runs on every push to `main` in
   `index`, fetching the READMEs from each image's `main` branch. The image list comes from
   `docker-index.code-workspace`, as for `clone-all.sh`.
9. Later, in a postgresql release of its own (tested in a container): a restore regenerates `postgresql.conf` and
   `pg_hba.conf` (the README now says so), `pg-dump` stages dumps in `/tmp` on Docker's disk rather than in `/backup`,
   `11-user.nu` creates a Linux account nothing uses, and `restore main` runs `conf generate` twice.
10. caddy-proxy 3.0.0: remove `proxy-conf-schema.json` (deprecated in 2.0.4).
11. mariadb: `test.nu` and the README's testing line still default to 13.0 - optionally move to the newest version on
   the next release branch.

## Open questions

* What TLS versions does vsftpd 3.0.5 on Alpine allow by default, now `ssl_tlsv1` is gone? Checked by task 6.
