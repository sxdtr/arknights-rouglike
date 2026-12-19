#!/bin/sh
set -eu
cd "$(dirname "$0")"
if [ -f ./joint-relay.pyz ]; then exec python3 -u ./joint-relay.pyz "$@"; fi
exec python3 -u ./relay.py "$@"
