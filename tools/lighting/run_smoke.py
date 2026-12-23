"""Compile and run isolated lighting boundary tests without starting game services."""
from pathlib import Path
import argparse
import subprocess
import sys

root = Path(__file__).resolve().parents[2]
parser = argparse.ArgumentParser()
parser.add_argument('--byond-bin', type=Path, default=Path(r'C:\Program Files (x86)\BYOND\bin'))
parser.add_argument('--execute', action='store_true', help='Launch BYOND; requires an already configured BYOND data directory.')
args = parser.parse_args()
project = root / 'lighting-smoke.test.dme'
result = root / 'lighting-smoke.test.result'
project.write_text('#include "aurorastation.dme"\n#include "tools/lighting/smoke.dm"\n', encoding='utf-8')
if not args.execute:
    print(f'Prepared {project.name}. BYOND was not launched. Use --execute only in a configured BYOND environment.')
    sys.exit(0)
result.unlink(missing_ok=True)
try:
    subprocess.run([str(args.byond_bin / 'dm.exe'), '-DCBT', project.name], cwd=root, check=True, timeout=600)
    run = subprocess.run([str(args.byond_bin / 'dd.exe'), project.with_suffix('.dmb').name, '-invisible', '-trusted', '-close'], cwd=root, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True, timeout=120)
    print(run.stdout)
    if run.returncode or not result.exists() or 'failures=0' not in result.read_text() or 'runtime error:' in run.stdout.lower():
        sys.exit(1)
finally:
    for suffix in ('.dme', '.dmb', '.rsc', '.result'):
        (root / ('lighting-smoke.test' + suffix)).unlink(missing_ok=True)
