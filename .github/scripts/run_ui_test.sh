#!/bin/bash
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Runs the UI test once for the image comparison, from a gui-v2 build directory.
#
# Usage: run_ui_test.sh <label> <log file> <source dir>
# The UI test comes from $UI_TEST, and its configuration from the source dir of this build.
#
# Fails unless the UI test run ran to the end with no failed step, so that a short image set is
# never compared.

set -u

label="$1"
log="$2"
source_dir="$3"
: "${UI_TEST:?UI_TEST must name the UI test to run}"

# Without "ExitWhenFinished", gui-v2 keeps running after the last step. Check this build's own copy
# of the test, as the baseline's can differ from the candidate's.
conf="$source_dir/tests/ui/$UI_TEST/$(basename "$UI_TEST").json"
if [ ! -f "$conf" ]; then
  echo "::error::The $label checkout has no UI test configuration at $conf."
  exit 1
fi
if ! jq -e '.ExitWhenFinished == true' "$conf" > /dev/null; then
  echo "::error::$conf does not set \"ExitWhenFinished\": true, so the $label UI test run would not exit."
  exit 1
fi

# Run the UI test, keeping its output for the end-of-run check below.
# The timeout is a backstop for a UI test run that hangs; a full run takes a few minutes.
QT_QPA_PLATFORM=offscreen timeout --kill-after=30s 40m ./bin/venus-gui-v2 --mock --ui-test "$UI_TEST" 2>&1 | tee "$log"
statuses=("${PIPESTATUS[@]}")
status=${statuses[0]}
if [ "${statuses[1]}" -ne 0 ]; then
  echo "::error::Could not write the $label UI test log to $log, so it cannot be checked."
  exit 1
fi

case "$status" in
  0) ;;
  # Exit code 1 means test steps failed (runtime QML errors count only in target-page mode, not in
  # a full UI test run). The step count is checked below.
  1) echo "::warning::The $label UI test reported failed steps." ;;
  # Anything else means it died part way, e.g. a segfault gives 139 and the timeout 124.
  *) echo "::error::The $label UI test run terminated abnormally (exit $status); its image set is incomplete."
     exit "$status" ;;
esac

# Exit code 0 or 1 alone does not prove the UI test run finished: anything that quits the app early
# also exits 0. Only a finished UI test run prints this line. Older builds, such as the baseline,
# print it only as a log message, so match the text both forms share.
if ! grep -Eq "All tests finished: [0-9]+ steps passed" "$log"; then
  echo "::error::The $label UI test run exited without finishing (exit $status); its image set is incomplete."
  exit 1
fi

# A failed step abandons the rest of a recursive page capture, so later screens are not captured.
failed=$(grep -Eo "All tests finished: [0-9]+ steps passed, [0-9]+ steps failed" "$log" | tail -n 1 \
  | grep -Eo "[0-9]+ steps failed" | grep -Eo "^[0-9]+")
if [ "${failed:-0}" -gt 0 ]; then
  echo "::error::$failed steps failed in the $label UI test run, so screens after them were not captured. See $log."
  exit 1
fi
