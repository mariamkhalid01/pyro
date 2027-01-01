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
json.dump([dict(id=str(uuid.uuid4()).upper(), title=t, text=x) for t, x in [("Email sign-off", "Kind regards,\nAlex"), ("Meeting notes", "Notes, {date}\n\nDecisions:\nNext steps:")]], open(sys.argv[1] + "/snippets.json", "w"))
json.dump(dict(carried=0, worn=["scarf", "glasses", "wizardHat"], seen=["scarf", "sprout", "glasses", "bowTie", "wizardHat", "sunglasses"], treasure=[]), open(sys.argv[1] + "/dragons.json", "w"))
json.dump(sorted(out, key=lambda r: r["endedAt"]), open(sys.argv[1] + "/focus-history.json", "w"))
P
# A few pictures for the rename and image pages.
mkdir -p "$1/files"
i=4021
for art in idle reading sleeping fire; do cp "$(dirname "$0")/../Sources/Pyro/Art/$art.png" "$1/files/IMG_$i.png"; i=$((i + 1)); done
