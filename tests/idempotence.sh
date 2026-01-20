#!/usr/bin/env bash
# Second converge must not change anything (molecule's idempotence step).
# Run it right after the normal test, in the same container:
#
#   ansible-playbook -i tests/inventory -c local tests/base.yml
#   tests/idempotence.sh base
#
# Only the converge play runs again (tagged `converge`), prepare and verify don't.
set -euo pipefail

role=${1:?usage: tests/idempotence.sh <role>}
cd "$(dirname "$0")/.."

log=$(mktemp)
trap 'rm -f "$log"' EXIT

ansible-playbook -i tests/inventory -c local --tags converge "tests/$role.yml" | tee "$log"

# testhost : ok=12 changed=0 unreachable=0 failed=0 ...
recap=$(grep -E '^testhost +: ok=' "$log" || true)
ok=$(sed -nE 's/^testhost +: ok=([0-9]+) .*/\1/p' <<<"$recap")

# without the tag nothing but fact gathering runs (or not even that), and
# "changed=0" would be true and useless
if [ "${ok:-0}" -le 1 ]; then
    echo >&2
    echo "$role: the second run didn't do anything, is the converge play tagged 'converge'?" >&2
    exit 1
fi

if ! grep -Eq 'changed=0 +unreachable=0 +failed=0 ' <<<"$recap"; then
    echo >&2
    echo "$role is not idempotent, changed on the second run:" >&2
    awk '/^(TASK|RUNNING HANDLER) \[/ { task = $0; sub(/ \*+$/, "", task) }
         /^changed: / { print "  " task }' "$log" | sort -u >&2
    exit 1
fi
echo "$role: idempotent"
