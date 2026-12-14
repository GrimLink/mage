MAGE_AUDIT_REASON="Ignored by mage"

# Run composer audit, or with --ignore sync the advisories composer ignores for blocking
# with the ones of the installed packages. Further arguments go to composer.
function mage_cmd_audit() {
  if [[ "$1" == "--ignore" ]]; then
    mage_require_jq "Ignoring security advisories"
    mage_audit_ignore
    return
  fi

  $COMPOSER_CLI audit "$@"
}

# Echo the advisory IDs of the installed packages as a json array, nothing when the audit has no result.
# The audit fails when it finds advisories, so only its output counts.
function mage_audit_ids() {
  local audit
  audit="$($COMPOSER_CLI audit --locked --format=json 2> /dev/null)"

  jq -e -c '[.advisories // {} | .[] | .[] | .advisoryId] | unique' <<< "$audit" 2> /dev/null
}

# Echo the advisory IDs mage ignores in composer.json as a json array
function mage_audit_ignored_ids() {
  jq -c --arg mark "$MAGE_AUDIT_REASON" '
    .config.policy.advisories["ignore-id"] // {}
    | if type == "object" then to_entries | map(select((.value | type) == "object" and ((.value.reason // "") | startswith($mark))) | .key) else [] end
  ' composer.json
}

# Ignore the advisories of the installed packages for blocking only, so installs and updates work,
# every new advisory still blocks, and composer audit still reports them.
# Drops the ones mage ignored before that are gone, and leaves the ones you added yourself.
# A list of your own becomes a map with the same meaning, the legacy audit.ignore has no null in its schema.
# Writes the keys of composer 2.10 and up and the ones of 2.9, as composer ignores the keys it does not know.
function mage_audit_ignore() {
  local ids
  local before
  local after
  local composer

  if ! ids="$(mage_audit_ids)"; then
    mage_error "Could not read the security advisories of the installed packages, run 'composer audit' to see why"
    return 1
  fi

  before="$(mage_audit_ignored_ids)" || return 1

  composer="$(jq --indent 4 --argjson ids "$ids" --arg mark "$MAGE_AUDIT_REASON" --arg reason "${MAGE_AUDIT_REASON} on $(date +%Y-%m-%d)" '
    def as_map(item): if type == "array" then map({ key: ., value: item }) | from_entries else . // {} end;
    def by_mage: (.value | type) == "object" and ((.value.reason // "") | startswith($mark));
    def sync(item; rule):
      as_map(item) as $map
      | ($map | with_entries(select(by_mage | not))) as $own
      | $own + ($ids | map(select(in($own) | not) | { key: ., value: ($map[.] // rule) }) | from_entries);
    def drop_empty(path): if getpath(path) == {} then delpaths([path]) else . end;

    .config.policy.advisories["ignore-id"] |= sync(null; { reason: $reason, "on-audit": false })
    | .config.audit.ignore |= sync({ apply: "all" }; { reason: $reason, apply: "block" })
    | drop_empty(["config", "policy", "advisories", "ignore-id"])
    | drop_empty(["config", "policy", "advisories"])
    | drop_empty(["config", "policy"])
    | drop_empty(["config", "audit", "ignore"])
    | drop_empty(["config", "audit"])
    | drop_empty(["config"])
  ' composer.json)" || return 1
  echo "$composer" > composer.json

  after="$(mage_audit_ignored_ids)" || return 1
  mage_audit_report "$before" "$after"
}

# Echo the advisories composer.json ignores as a json array of { id, reason }, nothing without a composer.json.
# Composer reads the legacy audit.ignore of 2.9 only when policy.advisories is not set, so this does too.
function mage_audit_ignored() {
  jq -c '
    .config // {}
    | if .policy.advisories != null then .policy.advisories["ignore-id"] else .audit.ignore end
    | . // []
    | if type == "array" then map({ key: ., value: null }) else to_entries end
    | map({ id: .key, reason: (.value | if type == "string" then . elif type == "object" then .reason else null end) })
  ' composer.json 2> /dev/null
}

# Report the change between two json arrays of ignored IDs
function mage_audit_report() {
  local total
  local added
  local removed

  total="$(jq length <<< "$2")"
  added="$(jq -n --argjson before "$1" --argjson after "$2" '$after - $before | length')"
  removed="$(jq -n --argjson before "$1" --argjson after "$2" '$before - $after | length')"

  if [[ "$total" == 0 ]] && [[ "$removed" == 0 ]]; then
    mage_check 0 "The installed packages have no security advisories"
    return
  fi

  mage_warn "Composer ignores ${total} security advisories for blocking (${added} added, ${removed} removed), 'composer audit' still reports them"
}
