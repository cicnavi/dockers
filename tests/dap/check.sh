# Sourced by the scripts that run in the tested container.

failures=0

# check DESCRIPTION COMMAND...: runs the command, shows its output if it fails
check() {
  local description="$1" output
  shift
  if output="$("$@" 2>&1)"; then
    echo "ok    $description"
  else
    echo "FAIL  $description"
    sed 's/^/      /' <<< "$output"
    failures=$((failures + 1))
  fi
}
