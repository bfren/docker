# Project state

The handoff between sessions - see "Project state" in `CLAUDE.md` for how to keep it.

## Last session (2026-12-09)

* Released, with every development and release build passing: aspnet 8.0.4 (both .NET versions on Alpine 3.25, .NET
  10.0.16 and 11.0.1 security releases), nginx 9.1.1 (Alpine 3.25 edition on nginx build `1.30.8-r4`, Quickstart and
  `docker-compose.yml` on `nginx1.30-alpine3.25-9.1`), nginx-webdav 8.0.5 (nginx 9.1.1, build `r4`), nginx-php
  10.0.8, wordpress 8.0.8 (WordPress 7.2, NinjaFirewall 4.11), baikal 3.0.8 (Baïkal 0.13.1, with its new
  `BAIKAL_SHA256`) and freshrss 6.0.8 - the last four on nginx-php 10.0.8.
* `prep-release` skill: finds the build with `gh run list --workflow build.yml` (without it, the `auto-pr` run can be
  picked up instead) and waits on it with a `gh run view` status loop rather than `gh run watch`.
* Index README: aspnet, Baïkal and WordPress versions updated.

## Next

1. Rename each image's `.github/workflows/build.yml` from `name: build` to `name: publish`, to match
   `templates/build.yml` - in all 23 image repositories (not bfren-bin), during the next Alpine revision cascade
   (expected around mid-December), on each image's release branch rather than in a release of its own. None is done
   yet. Nothing depends on the name: `build / complete` comes from the job ids, and badges use the file name.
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
