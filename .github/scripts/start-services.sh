#!/bin/bash
# Start the test services in the background so their images pull in parallel
# while the rest of the job sets up. Run wait-for-services.sh before using them.
# The first argument is the database to start, "postgres" (the default) or "mysql".
set -e

database=${1:-postgres}

localstack=$(jq -r '.localstack' .dockerimages.json)
opensearch=$(jq -r '.opensearch' .dockerimages.json)

mkdir -p /tmp/services
start() {
  local name=$1; shift
  nohup docker run -d --name "$name" "$@" > "/tmp/services/$name.log" 2>&1 &
}

# The data lives in memory and skips durability, as it's thrown away with the job
case "$database" in
  postgres)
    start postgres -p 5432:5432 --tmpfs /var/lib/postgresql \
      -e POSTGRES_USER=exercism -e POSTGRES_PASSWORD=exercism \
      -e POSTGRES_DB=exercism_pg_test \
      postgres:18 \
      -c fsync=off -c synchronous_commit=off -c full_page_writes=off
    ;;
  mysql)
    start mysql -p 3306:3306 --tmpfs /var/lib/mysql \
      -e MYSQL_USER=exercism -e MYSQL_PASSWORD=exercism \
      -e MYSQL_DATABASE=exercism_test -e MYSQL_ROOT_PASSWORD=password \
      mysql:8.0 \
      --default-authentication-plugin=mysql_native_password \
      --innodb-flush-log-at-trx-commit=0 --innodb-doublewrite=0 --sync-binlog=0 \
      --skip-name-resolve --innodb-log-file-size=8M
    ;;
  *)
    echo "Unknown database: $database" >&2
    exit 1
    ;;
esac
start redis -p 6379:6379 redis
start aws -p 4566:4566 "$localstack"
start opensearch -p 9200:9200 -e discovery.type=single-node "$opensearch"
