#!/usr/bin/env bash
# Runs in the tested container: cli.sh VERSION
# Checks PHP, its extensions and the command line tools.

set -uo pipefail
source /tests/check.sh
version="$1"

php_version() {
  php -v
  # 08 is the latest PHP 8, whichever that is.
  [[ "$version" == "08" || "$(php -r 'echo PHP_MAJOR_VERSION, PHP_MINOR_VERSION;')" == "$version" ]]
}

# PHP reports an extension it can't load as a warning, and goes on.
clean_startup() {
  local output
  output="$(php -r '' 2>&1)"
  echo "$output"
  [[ -z "$output" ]]
}

# coverage DRIVER PCOV_ENABLED XDEBUG_MODE
coverage() {
  local output
  output="$(cd /tmp/sample && XDEBUG_MODE="$3" php -d pcov.enabled="$2" \
    /composer/vendor/bin/phpunit --coverage-text 2>&1)" || { echo "$output"; return 1; }
  echo "$output"
  grep -q "with $1 " <<< "$output" && grep -Eq '^ *Lines: .*\(2/3\)' <<< "$output"
}

cp -r /tests/sample /tmp/sample

check "PHP version" php_version
check "PHP starts without warnings" clean_startup
check "PHP extensions" php -d apc.enable_cli=1 /tests/extensions.php "$version"
check "coverage with PCOV" coverage PCOV 1 off
check "coverage with Xdebug" coverage Xdebug 0 coverage
check "phpstan" phpstan analyse --level 8 --no-progress /tmp/sample/src
check "phpcs" phpcs --standard=PSR12 /tmp/sample/src
check "phpcs security standard" bash -c 'phpcs -i | grep -q Security'
# It refuses to run on the PHP versions it doesn't support yet without the option.
check "php-cs-fixer" php-cs-fixer fix --dry-run --allow-unsupported-php-version=yes \
  --rules=@PSR12 --using-cache=no /tmp/sample/src
check "phpmd" phpmd analyze /tmp/sample/src --ruleset=cleancode
check "psalm" psalm --version
check "composer" composer --version
for tool in "git --version" "mysql --version" "ssh -V" "unzip -v" "wget --version" "zip -v"; do
  # shellcheck disable=SC2086
  check "${tool%% *}" $tool
done

exit $((failures > 0))
