#!/usr/bin/env bash
#
# Builds, tests and publishes the DAP images. Run it with --help for the usage.

set -euo pipefail

REPOSITORY="cicnavi/dap"
# 74, 80 and 81 are frozen: their images stay on Docker Hub as they are, and are
# not rebuilt.
VERSIONS=( "82" "83" "84" "85" "86" "08" )
# How many images are built at the same time. Each build compiles on all cores.
PARALLEL_BUILDS=3

usage() {
  cat <<USAGE
Usage: bin/build-dap.sh [--no-build] [--no-push] [VERSION...]

Builds the images of the given versions (by default all: ${VERSIONS[*]}) from
fresh base images and without the build cache, tests them, and pushes them to
Docker Hub. Nothing is pushed unless all of them are built and pass the tests.

Until then an image is only tagged locally, as $REPOSITORY:VERSION-next. Each
one is pushed under two tags: VERSION, and VERSION-DATE-TIME, which is never
moved, so that it can be used to roll back.

  --no-build  Test and push the VERSION-next images left by an earlier run
              (after --no-push, or a failed push) instead of building new ones.
  --no-push   Stop after the tests, and keep the VERSION-next images.
USAGE
}

build=1
push=1
selected=()
for arg in "$@"; do
  case "$arg" in
    --no-build) build=0 ;;
    --no-push) push=0 ;;
    -h|--help) usage; exit ;;
    *)
      if [[ " ${VERSIONS[*]} " != *" $arg "* ]]; then
        echo "Unknown option or version: $arg" >&2
        usage >&2
        exit 2
      fi
      if [[ " ${selected[*]} " != *" $arg "* ]]; then
        selected+=( "$arg" )
      fi
      ;;
  esac
done
if [[ ${#selected[@]} -eq 0 ]]; then
  selected=( "${VERSIONS[@]}" )
fi

# Bake resolves the paths in docker-bake.hcl from the current directory.
cd "$(dirname "${BASH_SOURCE[0]}")/.."

# Before the build, so that a missing login doesn't show up only after it.
if [[ $push -eq 1 ]]; then
  docker login
fi

if [[ $build -eq 1 ]]; then
  tags=()
  for version in "${selected[@]}"; do
    next="$REPOSITORY:$version-next"
    tags+=( --set "$version.tags=$next" )
    # If this build fails, --no-build must not find images of an earlier one.
    if docker image inspect "$next" > /dev/null 2>&1; then
      docker rmi "$next" > /dev/null
    fi
  done
  docker buildx bake -f dap/docker-bake.hcl --pull --no-cache \
    --jobs "fail-fast,parallel=$PARALLEL_BUILDS" "${tags[@]}" "${selected[@]}"
fi

echo "Testing: ${selected[*]}"
logs="$(mktemp -d)"
trap 'rm -rf "$logs"' EXIT
declare -A tests=()
for version in "${selected[@]}"; do
  bin/test-dap.sh "$version" "$REPOSITORY:$version-next" > "$logs/$version" 2>&1 &
  tests[$version]=$!
done
failed=()
for version in "${selected[@]}"; do
  wait "${tests[$version]}" || failed+=( "$version" )
  cat "$logs/$version"
done
if [[ ${#failed[@]} -gt 0 ]]; then
  echo "Tests failed for: ${failed[*]}. Nothing was pushed." >&2
  exit 1
fi

if [[ $push -eq 0 ]]; then
  echo "Tests passed. To push these images: bin/build-dap.sh --no-build ${selected[*]}"
  exit
fi

release="$(date +%Y%m%d-%H%M)"
for index in "${!selected[@]}"; do
  version="${selected[$index]}"
  next="$REPOSITORY:$version-next"
  dated="$REPOSITORY:$version-$release"
  docker tag "$next" "$dated"
  if ! docker push "$dated" \
    || ! docker tag "$next" "$REPOSITORY:$version" \
    || ! docker push "$REPOSITORY:$version"; then
    docker rmi "$dated" > /dev/null
    echo "Push failed. To push the rest: bin/build-dap.sh --no-build ${selected[*]:$index}" >&2
    exit 1
  fi
  # Only the tags are removed here: the image stays, as VERSION.
  docker rmi "$next" "$dated" > /dev/null
done
echo "Pushed: ${selected[*]}, also tagged as VERSION-$release."
