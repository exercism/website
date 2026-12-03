#!/bin/bash
# Start the test services in the background so their images pull in parallel
# while the rest of the job sets up. Run wait-for-services.sh before using them.
set -e

localstack=$(jq -r '.localstack' .dockerimages.json)
opensearch=$(jq -r '.opensearch' .dockerimages.json)

mkdir -p /tmp/services
start() {
  local name=$1; shift
  nohup docker run -d --name "$name" "$@" > "/tmp/services/$name.log" 2>&1 &
}

# The data lives in memory and skips durability, as it's thrown away with the job
start postgres -p 5432:5432 --tmpfs /var/lib/postgresql/data \
  -e POSTGRES_USER=exercism -e POSTGRES_PASSWORD=exercism \
  -e POSTGRES_DB=exercism_pg_test \
  postgres:17 \
  -c fsync=off -c synchronous_commit=off -c full_page_writes=off
start redis -p 6379:6379 redis
start aws -p 4566:4566 "$localstack"
start opensearch -p 9200:9200 -e discovery.type=single-node "$opensearch"
