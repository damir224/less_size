#!/bin/sh
set -eu
cd "$(dirname "$0")"
work=$(mktemp -d "${TMPDIR:-/tmp}/LessSizeChecks.XXXXXXXX")
export HOME="$work" CFFIXED_USER_HOME="$work" TMPDIR="$work"
swiftc -swift-version 5 -warnings-as-errors -module-cache-path "$work/modules" \
    Status.swift Reader.swift Session.swift Checks/*.swift -o "$work/check"
cd "$work"
./check
