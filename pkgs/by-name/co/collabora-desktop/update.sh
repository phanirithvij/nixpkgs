#! /usr/bin/env nix-shell
#! nix-shell -i bash -p common-updater-scripts
#shellcheck shell=bash

set -xeu -o pipefail

PACKAGE_DIR="$(realpath "$(dirname "$0")")"
cd "$PACKAGE_DIR/.."
while ! test -f default.nix; do cd ..; done
NIXPKGS_DIR="$PWD"

new_version="$(
  list-git-tags --url=https://github.com/CollaboraOnline/online.mirror.git |
    grep --perl-regex --only-matching '^coda-\K[0-9.-]+$' |
    sort --version-sort |
    tail -n1
)"

cd "$NIXPKGS_DIR"
update-source-version collabora-desktop "$new_version"
