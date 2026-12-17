#!/bin/sh
# Generates the confs (once) and starts the six gadgets. Add --origin X,Y to make-gadgets.py for a secondary monitor.
D="$(cd "$(dirname "$0")" && pwd)"
[ -f "$D/cpu.conf" ] || python3 "$D/make-gadgets.py" "$@"
pkill -x conky 2>/dev/null; sleep 1
for p in drives weather network clock gpu cpu; do
  conky -c "$D/$p.conf" -d >/dev/null 2>&1
done
