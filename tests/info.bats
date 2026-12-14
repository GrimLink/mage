load helper

function fake_php() {
  echo "Deprecated: some notice"
  printf '%s\n' \
    "INFO:product=Magento Community 2.4.8" \
    "INFO:mode=developer" \
    "INFO:maintenance=0" \
    "INFO:base_url=https://shop.test/" \
    "INFO:admin_url=https://shop.test/shop_admin/" \
    "INFO:database=shop" \
    "INFO:search=opensearch" \
    "INFO:redis=127.0.0.1:6379, cache db 0, page cache db 1, sessions db 2, prefix shop_" \
    "INFO:php=8.3.1" \
    "INFO:modules=${MODULES:-12}" \
    "INFO:hyva=1.3.10"
}

function setup() {
  load_mage
  cd "$BATS_TEST_TMPDIR"
  PHP_CLI="fake_php"
  NODE_CLI="echo v20.11.0"
}

@test "shows the project info from one Magento boot" {
  run mage_cmd_info
  [ "$status" -eq 0 ]
  [ "${lines[0]}" = "Magento Community 2.4.8 (Hyvä 1.3.10)" ]
  [[ "$output" == *"- Mode: Developer"* ]]
  [[ "$output" == *"- Maintenance: OFF"* ]]
  [[ "$output" == *"- Admin url: https://shop.test/shop_admin/"* ]]
  [[ "$output" == *"- Database: shop"* ]]
  [[ "$output" == *"- Redis: 127.0.0.1:6379, cache db 0, page cache db 1, sessions db 2, prefix shop_"* ]]
  [[ "$output" == *"- PHP: 8.3.1"* ]]
  [[ "$output" == *"- Node: 20.11.0"* ]]
  [[ "$output" == *"- Modules: 12"* ]]
  [[ "$output" != *"Deprecated"* ]]
  [[ "$output" != *"Ignored advisories"* ]]
}

@test "lists the ignored security advisories" {
  cat > composer.json <<'JSON'
{
    "config": {
        "policy": { "advisories": { "ignore-id": { "PKSA-aaaa": { "reason": "Ignored by mage on 2026-12-14", "on-audit": false }, "PKSA-mine": null } } },
        "audit": { "ignore": { "PKSA-legacy": "Not read, as policy.advisories is set" } }
    }
}
JSON

  run mage_cmd_info
  [ "$status" -eq 0 ]
  [[ "$output" == *"- Ignored advisories: 2, see 'mage audit'"* ]]
  [[ "$output" == *"  - PKSA-aaaa: Ignored by mage on 2026-12-14"* ]]
  [ "${lines[${#lines[@]}-1]}" = "  - PKSA-mine" ]
  [[ "$output" != *"PKSA-legacy"* ]]
}

@test "lists the legacy ignored security advisories of composer 2.9" {
  echo '{ "config": { "audit": { "ignore": ["PKSA-legacy"] } } }' > composer.json

  run mage_cmd_info
  [[ "$output" == *"- Ignored advisories: 1"* ]]
  [ "${lines[${#lines[@]}-1]}" = "  - PKSA-legacy" ]
}

@test "warns about many modules" {
  MODULES=120

  run mage_cmd_info
  [[ "$output" == *"- Modules: 120 (consider removing some for performance)"* ]]
}

@test "errors when Magento gives nothing" {
  PHP_CLI="true"

  run mage_cmd_info
  [ "$status" -eq 1 ]
}
