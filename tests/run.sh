#!/usr/bin/env bash
# Smoke test entrypoint for cloche-xe. See tests/README.md for scope, the
# multi-recipe usage pattern, and unverified paths to confirm before
# trusting this in CI.

set -uo pipefail

UTILS_DIR="${CLOCHE_UTILS_DIR:-../cloche-utils}"
# shellcheck source=../../cloche-utils/testing/test-lib.sh
source "$UTILS_DIR/testing/test-lib.sh"

IMAGE="${1:-cloche-xe-test}"
BUILD_METHOD="bluebuild"
RECIPE="${2:-./recipes/cloche-xe.yml}"

EXPECTED_BASE_IMAGE="ghcr.io/cloche-project/cloche"

test_base_image() {
    exec_in_image "cat /usr/lib/os-release" | grep -q "$EXPECTED_BASE_IMAGE" \
        || exec_in_image "rpm-ostree status" | grep -q "$EXPECTED_BASE_IMAGE"
}

# uxplay must start only inside the graphical session: from default.target it grabbed the GPU
# before KWin and hung the login (found on cloche-standard, 2026-12-07; same uxplay.just here).
JUST_DIRS="/usr/share/bluebuild/justfiles /usr/share/ublue-os/just"
test_uxplay_session_bound() { exec_in_image "grep -rqs --include='*uxplay*' 'WantedBy=graphical-session.target' $JUST_DIRS"; }

main() {
    build_image || { echo "Build failed, aborting tests."; exit 1; }

    echo ""
    echo "=== Smoke tests ($RECIPE) ==="
    run_check "recipe builds"        true
    run_check "expected base image"  test_base_image
    run_check "uxplay bound to the graphical session" test_uxplay_session_bound

    print_summary
}

main
