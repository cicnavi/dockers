#!/usr/bin/env bash
#
# Tests a DAP image: bin/test-dap.sh VERSION [IMAGE]
#
# IMAGE is cicnavi/dap:VERSION by default. The checks are in tests/dap. They
# need no network and no other container.

set -euo pipefail

if [[ $# -lt 1 || $# -gt 2 ]]; then
  echo "Usage: bin/test-dap.sh VERSION [IMAGE]" >&2
  exit 2
fi
version="$1"
image="${2:-cicnavi/dap:$version}"
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo "== $image"
status=0

# The image as it is, like in CI jobs
docker run --rm --network none --user 1000 -v "$root/tests/dap:/tests:ro" \
  "$image" bash /tests/cli.sh "$version" || status=1

# Apache with the configuration mounted like in compose.yml
container="$(docker run -d --network none --user 1000 \
  -v "$root/tests/dap:/tests:ro" \
  -v "$root/tests/dap/www:/var/www/html:ro" \
  -v "$root/dap/$version/apache-config:/etc/apache2/config-from-host:ro" \
  -v "$root/dap/$version/php-config:/usr/local/etc/php/conf.d/from-host:ro" \
  -v "$root/dap/shared/apache-config:/etc/apache2/shared-config-from-host:ro" \
  "$image")"
trap 'docker rm -f "$container" > /dev/null' EXIT
if ! docker exec "$container" bash /tests/apache.sh; then
  status=1
  docker logs "$container"
fi

exit "$status"
