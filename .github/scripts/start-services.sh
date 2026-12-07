#!/bin/bash
# Start the test services in the background so their images pull in parallel
# while the rest of the job sets up. Run wait-for-services.sh before using them.
set -e

localstack=$(jq -r '.localstack' .dockerimages.json)

mkdir -p /tmp/services

# Registry timeouts are transient, so retry the pull a few times with a growing
# pause (5s, 10s, 15s) before giving up. Without the pull, `docker run` would
# fail on the first timeout.
pull_with_retry() {
  local image=$1
  for attempt in 1 2 3 4; do
    docker pull --quiet "$image" && return 0
    echo "Pulling $image failed (attempt $attempt of 4)"
    [ "$attempt" -lt 4 ] && sleep $((attempt * 5))
  done
  return 1
}

# Usage: start NAME IMAGE [docker flags...] [-- image args...]
start() {
  local name=$1 image=$2; shift 2
  local flags=()
  while [ $# -gt 0 ] && [ "$1" != "--" ]; do flags+=("$1"); shift; done
  [ "$1" = "--" ] && shift
  (
    pull_with_retry "$image" &&
      docker run -d --name "$name" "${flags[@]}" "$image" "$@"
  ) > "/tmp/services/$name.log" 2>&1 &
}

# The data lives in memory and skips durability, as it's thrown away with the job
start postgres postgres:18 -p 5432:5432 --tmpfs /var/lib/postgresql \
  -e POSTGRES_USER=exercism -e POSTGRES_PASSWORD=exercism \
  -e POSTGRES_DB=exercism_pg_test \
  -- -c fsync=off -c synchronous_commit=off -c full_page_writes=off
start redis redis -p 6379:6379
start aws "$localstack" -p 4566:4566
