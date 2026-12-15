#!/usr/bin/env bash
set -euo pipefail
umask 022
base=$PWD
fetch() {
  git init -q "$1"
  git -C "$1" remote add origin "https://github.com/$2.git"
  git -C "$1" fetch --depth=1 origin "$3"
  git -C "$1" checkout -q --detach FETCH_HEAD
}
fetch owrt LiBwrt/LibWrt 6c363ced06ee6dc0c49092a8da087e1dc45f17c9
cd owrt
grep -Fx 'LINUX_VERSION-6.12 = .116' target/linux/generic/kernel-6.12
fetch package/luci-theme-aurora eamonxg/luci-theme-aurora 1e0488f3e521e965a18e6ee7735085f01dd07019
cp ../feeds.conf .
./scripts/feeds update -a
./scripts/feeds install -a
sed -i -e 's/192\.168\.1\.1/192.168.2.1/g' -e "s/hostname='LibWrt'/hostname='Roc'/" package/base-files/files/bin/config_generate
grep -F "hostname='Roc'" package/base-files/files/bin/config_generate
grep -F '192.168.2.1' package/base-files/files/bin/config_generate
grep '^root::' package/base-files/files/etc/shadow
mkdir -p files/etc/sysctl.d
printf '%s\n' 'net.core.default_qdisc=fq_codel' 'net.ipv4.tcp_congestion_control=bbr' > files/etc/sysctl.d/99-roc.conf
cp ../roc.config .config
make defconfig
bash ../check.sh
make download -j8
make -j"$(nproc)" || make -j1 V=s
root=$(find build_dir/target-* -maxdepth 1 -name root-qualcommax -type d | head -1)
test -n "$root"
grep -aFq 'variant=QNAP-301w' "$root/lib/firmware/IPQ8074/board-2.bin"
grep -F 'WLAN.HK.2.12' "$root/lib/firmware/IPQ8074/fw_version.txt"
test ! -s "$root/etc/openclash/core/clash_meta"
mkdir -p "$base/out"
cp .config "$base/out/config.full"
cd bin/targets/qualcommax/ipq807x
images=(*qnap_301w*sysupgrade.bin)
test -s "${images[0]}"
manifest=(*.manifest)
test "${#manifest[@]}" -eq 1
while read -r p; do
  grep -Eq "^$p([[:space:]]|-[0-9])" "${manifest[0]}" || { echo "Missing $p"; exit 1; }
done < <(sed -n 's/^CONFIG_PACKAGE_\([^=_]*\)=y$/\1/p' "$base/roc.config")
wc -l *.manifest
grep -c '^luci-app-' *.manifest
cp *qnap_301w*.bin *.manifest *.buildinfo profiles.json "$base/out/"
for f in *qnap_301w*.itb; do if test -f "$f"; then cp "$f" "$base/out/"; fi; done
cd "$base/out"
sha256sum *.bin > SHA256SUMS
