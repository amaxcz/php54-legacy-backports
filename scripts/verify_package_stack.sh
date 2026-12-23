#!/usr/bin/env bash
# Verifies that all built PHP 5.4 .deb packages share the exact UTC build stamp
# and that all required runtime/SAPI packages are present without duplicates.
set -euo pipefail

if [ "$#" -ne 2 ]; then
  echo "usage: $0 DIST_DIR STAMP" >&2
  exit 2
fi
DIST_DIR=$1
STAMP=$2
if [[ ! "$STAMP" =~ ^[0-9]{8}\.[0-9]{4}$ ]]; then
  echo "invalid UTC package stamp: $STAMP" >&2
  exit 2
fi

declare -A packages=()
count=0
for deb in "$DIST_DIR"/*.deb; do
  [ -f "$deb" ] || continue
  package=$(dpkg-deb -f "$deb" Package)
  version=$(dpkg-deb -f "$deb" Version)
  case "$version" in
    *"+amaxcz.$STAMP") ;;
    *) echo "Package $package has unexpected version $version (expected stamp $STAMP)" >&2; exit 1 ;;
  esac
  if [[ ${packages[$package]+present} ]]; then
    echo "Multiple package artifacts for $package: ${packages[$package]} and $deb" >&2
    exit 1
  fi
  packages[$package]=$deb
  ((count += 1))
done

if [ "$count" -eq 0 ]; then
  echo "No Debian packages found under $DIST_DIR" >&2
  exit 1
fi

for package in php5 php5-common php5-cli php5-cgi php5-fpm libapache2-mod-php5 \
               php5-curl php5-dev php5-gd php5-mysql; do
  if [[ ! ${packages[$package]+present} ]]; then
    echo "Required package artifact is missing: $package" >&2
    exit 1
  fi
done

echo "Verified $count PHP 5.4 package artifacts share the UTC stamp $STAMP."
