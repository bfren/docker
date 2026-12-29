#!/bin/bash

set -euo pipefail


#======================================================================================================================
# Keep one open issue listing the package updates found by check-packages.nu - run by
# .github/workflows/check-packages.yml, which sets GH_TOKEN, GH_REPO and GITHUB_OUTPUT.
#
#   update-packages-issue.sh <file>    the output of check-packages.nu --markdown (empty if there are no updates)
#
# Opens, edits or closes the issue to match the file. When the list has updates that were not in the issue before, writes
# a 'message' output for the notification - so an update that is left for a few weeks is only notified once.
#======================================================================================================================

UPDATES=$(cat "${1}")
TITLE="Package updates available"


#======================================================================================================================
# Find the open issue. This repository is public, so ignore any issue with the same title that the workflow didn't open.
#======================================================================================================================

# (gh issue list --author never matches issues opened by a workflow, so use the API)
ISSUE=$(gh api "repos/${GH_REPO}/issues?state=open&per_page=100&creator=github-actions%5Bbot%5D" \
    --jq "map(select(.title == \"${TITLE}\")) | .[0].number // empty")


#======================================================================================================================
# Close the issue if everything is up to date.
#======================================================================================================================

if [[ -z "${UPDATES}" ]] ; then
    echo "Every package is up to date."
    [[ -z "${ISSUE}" ]] || gh issue close "${ISSUE}" --comment "Every package is up to date."
    exit 0
fi


#======================================================================================================================
# Open or edit the issue, and work out which updates are new.
#======================================================================================================================

if [[ -z "${ISSUE}" ]] ; then
    NEW=${UPDATES}
    URL=$(gh issue create --title "${TITLE}" --body "${UPDATES}")
else
    # GitHub can return line endings as CRLF
    OLD=$(gh issue view "${ISSUE}" --json body --jq .body | tr -d '\r')
    NEW=$(grep -Fvx -f <(echo "${OLD}") <<< "${UPDATES}" || true)
    [[ "${OLD}" == "${UPDATES}" ]] || gh issue edit "${ISSUE}" --body "${UPDATES}" > /dev/null
    URL=$(gh issue view "${ISSUE}" --json url --jq .url)
fi

if [[ -z "${NEW}" ]] ; then
    echo "No new updates since the last check: ${URL}"
    exit 0
fi

# e.g. 'Updates for nginx, samba'
IMAGES=$(sed 's/^- \*\*//; s/\*\*.*//' <<< "${NEW}" | sort -u | paste -sd, | sed 's/,/, /g')
echo "New updates for ${IMAGES}: ${URL}"
{
    echo "message<<END_OF_MESSAGE"
    echo "Updates for ${IMAGES}"
    echo "${URL}"
    echo "END_OF_MESSAGE"
} >> "${GITHUB_OUTPUT}"
