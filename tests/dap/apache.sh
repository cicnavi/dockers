#!/usr/bin/env bash
# Runs in the tested container, next to Apache with the mounted configuration.

set -uo pipefail
source /tests/check.sh

# The headers are what nginx-proxy passes on.
served_page() {
  local output
  output="$(curl -sS --fail --max-time 20 --retry 15 --retry-delay 1 --retry-connrefused \
    -H 'Authorization: Bearer token' -H 'X-Ssl-Client-Escaped-Cert: certificate' \
    http://localhost/)" || return 1
  echo "$output"
  [[ "$output" == "$(cat /tests/www/expected.txt)" ]]
}

check "Apache configuration" apachectl configtest
check "Apache serves PHP with the mounted configuration" served_page

exit $((failures > 0))
