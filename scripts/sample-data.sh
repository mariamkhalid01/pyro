#!/bin/bash
# Writes two weeks of made-up focus sessions into a folder, for screenshots only.
set -euo pipefail
mkdir -p "$1"
python3 - "$1" <<'P'
import json, sys, time, uuid, random
random.seed(7); now = time.time(); out = []
for day in range(13, -1, -1):
    for n in range([2,3,0,4,3,5,2,3,4,1,3,5,4,3][day]):
        end = now - day * 86400 - n * 2400 - 300
        out.append(dict(id=str(uuid.uuid4()).upper(), phase="focus", label=random.choice(["Thesis chapter 2", "Reading", "", "Inbox"]), startedAt=end - 1500, endedAt=end, activeSeconds=1500, completed=True))
json.dump(sorted(out, key=lambda r: r["endedAt"]), open(sys.argv[1] + "/focus-history.json", "w"))
P
