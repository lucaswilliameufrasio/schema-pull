# Source from a pull script after `root` is set.
# Skip a database that load.sh recorded as failed. When no status file exists,
# run every target.

skip_missing() {
  local name="$1"
  if [[ ! -f "$root/engines/status/loaded" ]]; then
    return 1
  fi
  if grep -qx "$name" "$root/engines/status/loaded"; then
    return 1
  fi
  echo "skip $name"
  return 0
}
