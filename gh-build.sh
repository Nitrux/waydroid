#!/usr/bin/env bash

# SPDX-License-Identifier: BSD-3-Clause
# Copyright 2026 <Nitrux Latinoamericana S.C. <hello@nxos.org>>

set -euo pipefail

debian_url="https://salsa.debian.org/debian/waydroid.git"

repo_dir="$(pwd)"
build_dir="$(mktemp -d)"
trap 'rm -rf "$build_dir"' EXIT

git clone --branch master --depth=1 "$debian_url" "$build_dir/src"
cd "$build_dir/src"

sed -i 's/^[[:space:]]*dh_auto_install .*/\tdh_auto_install -- USE_SYSTEMD=0 USE_DBUS_ACTIVATION=0 USE_NFTABLES=1/' debian/rules
sed -i '/^ nftables,$/a\ dnsmasq-base,' debian/control
grep -Fq 'dh_auto_install -- USE_SYSTEMD=0 USE_DBUS_ACTIVATION=0 USE_NFTABLES=1' debian/rules
grep -Fxq ' dnsmasq-base,' debian/control

cp -a "$repo_dir/debian/firewalld" debian/
echo 'debian/firewalld usr/lib/' >> debian/waydroid.install

debian_version="$(dpkg-parsechangelog --show-field Version)"
nitrux_version="${debian_version}+nitrux2"
echo "Building Waydroid $nitrux_version"
dch --newversion "$nitrux_version" --distribution nitrux \
    --force-distribution --maintmaint \
    "Leave container startup to waydroid-openrc and depend on dnsmasq-base for networking."
dch --append --distribution nitrux --force-distribution --maintmaint \
    "Install a firewalld zone for Waydroid DHCP and DNS and allow outbound IPv4 forwarding."

mk-build-deps -i -t "apt-get --yes" -r
debuild -b -uc -us

cp "$build_dir"/waydroid_*.deb "$repo_dir"/
