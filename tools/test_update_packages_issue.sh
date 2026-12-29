#!/bin/bash
# Self-check for update-packages-issue.sh, with a stand-in for gh - run with: bash tools/test_update_packages_issue.sh

set -euo pipefail

SCRIPT=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/update-packages-issue.sh
TMP=$(mktemp -d)
trap 'rm -rf "${TMP}"' EXIT
cd "${TMP}"

# gh keeps the open issue's body in the file 'issue', and logs each change to 'calls'
mkdir bin
cat > bin/gh <<'EOF'
#!/bin/bash
case "$1 $2" in
    "api repos/example/index/issues?"*"creator=github-actions%5Bbot%5D") [[ ! -f issue ]] || echo 7 ;;
    "issue view") if [[ $* == *url* ]] ; then echo https://example.com/7 ; else sed 's/$/\r/' issue ; fi ;;
    "issue create") echo create >> calls ; printf '%s' "${!#}" > issue ; echo https://example.com/7 ;;
    "issue edit") echo edit >> calls ; printf '%s' "${!#}" > issue ;;
    "issue close") echo close >> calls ; rm issue ;;
    *) echo "unexpected: gh $*" >&2 ; exit 1 ;;
esac
EOF
chmod +x bin/gh
export PATH=${TMP}/bin:${PATH} GH_REPO=example/index GITHUB_OUTPUT=${TMP}/output

# run with a list of updates, then print the changes made to the issue and the first line of the message
run() {
    : > calls ; : > output
    printf '%s' "$1" > updates.md
    bash "${SCRIPT}" updates.md > /dev/null
    echo "$(cat calls)|$(sed -n 2p output)"
}
check() { [[ $1 == "$2" ]] || { printf 'expected: %s\ngot:      %s\n' "$2" "$1" ; exit 1 ; } ; }

NGINX='- **nginx** (alpine3.25): `nginx` 1-r0 → 1-r1 on Alpine 3.25'
NGINX2='- **nginx** (alpine3.24): `nginx` 1-r0 → 1-r1 on Alpine 3.24'
SAMBA='- **samba** (.): `samba` 4-r0 → 4-r1 on Alpine 3.25'

check "$(run '')" '|'                                                               # nothing to do
check "$(run "${NGINX}"$'\n'"${NGINX2}")" 'create|Updates for nginx'                # an image is only named once
check "$(run "${NGINX}"$'\n'"${NGINX2}")" '|'                                       # unchanged: no second message
check "$(run "${NGINX}"$'\n'"${NGINX2}"$'\n'"${SAMBA}")" 'edit|Updates for samba'   # only the new update is named
check "$(run "${SAMBA}")" 'edit|'                                                   # updates released: no message
check "$(run '')" 'close|'                                                          # all done

echo 'update-packages-issue: all checks passed'
