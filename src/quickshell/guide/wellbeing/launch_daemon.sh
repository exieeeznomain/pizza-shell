#!/usr/bin/env bash
source "$(dirname "${BASH_SOURCE[0]}")/../../../scripts/caching.sh"
qs_ensure_cache focustime
exec 7>"$QS_RUN_FOCUSTIME/tracker.lock"
flock -n 7 || exit 0
exec "$PIZZA_SRC_DIR/../bin/pizza-core" screentime track
