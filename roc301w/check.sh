#!/usr/bin/env bash
set -eu
seed=$(dirname "$0")/roc.config
while read -r item; do
  [[ $item == CONFIG_*=y ]] || continue
  grep -Fxq "$item" .config || { echo "Missing $item"; exit 1; }
done < "$seed"
test "$(grep -cE '^CONFIG_TARGET_.*_DEVICE_.*=y$' .config)" = 1
test "$(grep -cE '^CONFIG_NSS_FIRMWARE_VERSION_.*=y$' .config)" = 1
! grep -qx CONFIG_PACKAGE_dnsmasq=y .config || exit 1
