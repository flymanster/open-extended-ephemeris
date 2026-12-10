#!/usr/bin/env bash
# Should a new prediction replace the published one?
#   publish-gate.sh NEW.json PUBLISHED.json [HOURS]   prints "yes: why" or "no: why"
#
# A prediction without Galileo is what a run makes when BKG's broadcasts were away (the spare
# sources give GPS only for most of the day) or CODE's orbit was (the IGS orbit is GPS only). It
# replaces a published prediction with Galileo only when that one is older than HOURS (48). The
# recorder uses a prediction for 6 days and the longest BKG outage seen was 19 h, so waiting keeps
# Galileo and still leaves 4 days; a prediction with Galileo is always published.
# NOW (Unix seconds) stands in for the clock in the test in ci.yml.
set -u
new=$1; old=$2; hours=${3:-48}
galileo() { jq '[.satellites[]? | select(startswith("E"))] | length' "$1" 2>/dev/null || echo 0; }
new_gal=$(galileo "$new")
old_gal=$(galileo "$old")
starts=$(jq -r '.prediction_starts // empty' "$old" 2>/dev/null) || starts=""
t=$(date -u -d "$starts" +%s 2>/dev/null) || t=""
if [ "$new_gal" -gt 0 ]; then
  echo "yes: the new prediction has Galileo ($new_gal satellites)"
elif [ -z "$starts" ] || [ -z "$t" ] || [ "$old_gal" -eq 0 ]; then
  echo "yes: the new prediction is without Galileo, and so is the published one (or none is published)"
else
  age=$(( (${NOW:-$(date +%s)} - t) / 3600 ))
  if [ "$age" -ge "$hours" ]; then
    echo "yes: the new prediction is without Galileo, but the published one is $age h old (limit $hours h)"
  else
    echo "no: the new prediction is without Galileo; the published one has it and is $age h old (limit $hours h)"
  fi
fi
