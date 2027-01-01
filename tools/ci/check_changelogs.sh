#!/bin/bash
set -euo pipefail

echo "b4713aeefbc4cb3dcfca529d30f7f813 *html/changelogs/example.yml" | md5sum -c -
python3 tools/GenerateChangelog/ss13_genchangelog.py html/changelogs
