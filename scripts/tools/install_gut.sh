#!/usr/bin/env bash
set -euo pipefail

GUT_VERSION="v9.7.1"
GUT_DIR="addons/gut"

if [[ -f "${GUT_DIR}/gut_cmdln.gd" ]]; then
  exit 0
fi

echo "Installing GUT ${GUT_VERSION} into ${GUT_DIR}..."
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

curl -fsSL "https://github.com/bitwes/Gut/archive/refs/tags/${GUT_VERSION}.tar.gz" \
  | tar -xz -C "$TMP_DIR"

mkdir -p addons
rm -rf "$GUT_DIR"
cp -r "${TMP_DIR}/Gut-${GUT_VERSION#v}/addons/gut" "$GUT_DIR"
echo "Installed GUT ${GUT_VERSION}."
