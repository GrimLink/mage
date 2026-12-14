load helper

function setup() {
  load_mage
  cd "$BATS_TEST_TMPDIR"
  COMPOSER_CLI="fake_composer"
}

@test "passes everything else to composer audit" {
  COMPOSER_CLI="echo composer"
  run mage_cmd_audit --locked --format=summary
  [ "$status" -eq 0 ]
  [ "$output" = "composer audit --locked --format=summary" ]
}

@test "ignores the advisories of the installed packages for blocking only" {
  echo '{ "name": "acme/project" }' > composer.json
  FAKE_AUDIT='{"advisories": {"magento/framework": [{"advisoryId": "PKSA-aaaa"}, {"advisoryId": "PKSA-bbbb"}], "magento/module-cms": [{"advisoryId": "PKSA-aaaa"}]}}'

  run mage_cmd_audit --ignore
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignores 2 security advisories for blocking (2 added, 0 removed)"* ]]
  jq -e '.config.policy.advisories["ignore-id"] | keys == ["PKSA-aaaa", "PKSA-bbbb"] and all(.[]; .["on-audit"] == false and (.reason | startswith("Ignored by mage on ")))' composer.json
  jq -e '.config.audit.ignore | keys == ["PKSA-aaaa", "PKSA-bbbb"] and all(.[]; .apply == "block")' composer.json
}

@test "drops the advisories mage ignored that are gone, and keeps the rest" {
  cat > composer.json <<'JSON'
{
    "config": {
        "sort-packages": true,
        "policy": {
            "advisories": {
                "ignore-id": {
                    "PKSA-gone": { "reason": "Ignored by mage on 2026-01-01", "on-audit": false },
                    "PKSA-kept": { "reason": "Ignored by mage on 2026-01-01", "on-audit": false },
                    "PKSA-mine": "Judged harmless"
                }
            }
        },
        "audit": {
            "ignore": ["PKSA-legacy"]
        }
    }
}
JSON
  FAKE_AUDIT='{"advisories": {"magento/framework": [{"advisoryId": "PKSA-kept"}, {"advisoryId": "PKSA-mine"}, {"advisoryId": "PKSA-new"}]}}'

  run mage_cmd_audit --ignore
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignores 2 security advisories for blocking (1 added, 1 removed)"* ]]
  jq -e '.config.policy.advisories["ignore-id"] | keys == ["PKSA-kept", "PKSA-mine", "PKSA-new"]' composer.json
  jq -e '.config.policy.advisories["ignore-id"]["PKSA-kept"].reason == "Ignored by mage on 2026-01-01"' composer.json
  jq -e '.config.policy.advisories["ignore-id"]["PKSA-mine"] == "Judged harmless"' composer.json
  jq -e '.config.audit.ignore | keys == ["PKSA-kept", "PKSA-legacy", "PKSA-mine", "PKSA-new"]' composer.json
  jq -e '.config.audit.ignore["PKSA-legacy"] == { "apply": "all" }' composer.json
  jq -e '.config["sort-packages"] == true' composer.json
}

@test "removes the empty config it leaves behind" {
  cat > composer.json <<'JSON'
{
    "config": {
        "sort-packages": true,
        "policy": { "advisories": { "ignore-id": { "PKSA-gone": { "reason": "Ignored by mage on 2026-01-01", "on-audit": false } } } },
        "audit": { "ignore": { "PKSA-gone": { "reason": "Ignored by mage on 2026-01-01", "apply": "block" } } }
    }
}
JSON

  run mage_cmd_audit --ignore
  [ "$status" -eq 0 ]
  [[ "$output" == *"ignores 0 security advisories for blocking (0 added, 1 removed)"* ]]
  jq -e '.config == { "sort-packages": true }' composer.json
}

@test "says so when there is nothing to ignore" {
  echo '{ "name": "acme/project" }' > composer.json

  run mage_cmd_audit --ignore
  [ "$status" -eq 0 ]
  [[ "$output" == *"no security advisories"* ]]
  jq -e 'has("config") | not' composer.json
}

@test "changes nothing when it can not read the advisories" {
  echo '{ "name": "acme/project" }' > composer.json
  local original
  original="$(< composer.json)"
  FAKE_AUDIT="Could not reach the advisory database"

  run mage_cmd_audit --ignore
  [ "$status" -eq 1 ]
  [[ "$output" == *"Could not read the security advisories"* ]]
  [ "$(< composer.json)" = "$original" ]
}

@test "keeps the meaning of a list of your own" {
  echo '{ "config": { "policy": { "advisories": { "ignore-id": ["PKSA-mine"] } } } }' > composer.json
  FAKE_AUDIT='{"advisories": {"magento/framework": [{"advisoryId": "PKSA-new"}]}}'

  run mage_cmd_audit --ignore
  [ "$status" -eq 0 ]
  jq -e '.config.policy.advisories["ignore-id"]["PKSA-mine"] == null and (.config.policy.advisories["ignore-id"] | has("PKSA-mine"))' composer.json
  jq -e '.config.policy.advisories["ignore-id"]["PKSA-new"]["on-audit"] == false' composer.json
}
