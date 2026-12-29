"""Run the addon specs with Fengari, then check the order of the files and the release ZIPs."""

import argparse
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
import os
import re
import shutil
import subprocess
import sys
import time


ROOT = Path(__file__).resolve().parents[1]
RUNNER = ROOT / 'node_modules/fengari-node-cli/src/lua-cli.js'
TIMEOUT = 300
parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--shard', metavar='K/N', default='1/1',
                    help='run only part K of N; the other checks run in part 1')
args = parser.parse_args()
match = re.fullmatch(r'([1-9]\d*)/([1-9]\d*)', args.shard)
if not match or int(match[1]) > int(match[2]):
    parser.error('--shard must be K/N with 1 <= K <= N')
part, parts = int(match[1]), int(match[2])
node = shutil.which('node')
if not node or not RUNNER.is_file():
    sys.exit('Node.js and Fengari are required. Run npm ci first.')

# The room specs are tiny files but the slowest: first, so that the parts share them.
specs = sorted((ROOT / 'tests').glob('*_spec.lua'),
               key=lambda p: (not p.name.startswith('room_'), -p.stat().st_size, p.name))[part - 1::parts]
if not specs:
    sys.exit('No spec found')


def run(spec):
    """Run one spec; return (passed, output, seconds)."""
    start = time.monotonic()
    # Where the clock changes twice a year: some days have 23 or 25 hours.
    try:
        result = subprocess.run([node, str(RUNNER), str(spec)], cwd=ROOT, capture_output=True,
                                env={**os.environ, 'TZ': 'Europe/Paris'},
                                encoding='utf-8', errors='replace', timeout=TIMEOUT)
    except subprocess.TimeoutExpired:
        return False, f'no end after {TIMEOUT} s', TIMEOUT
    # A spec prints "ok" as its last line, only when it reached its end.
    passed = not (result.returncode or result.stderr.strip() or result.stdout.splitlines()[-1:] != ['ok'])
    return passed, result.stdout + result.stderr, time.monotonic() - start


sys.stdout.reconfigure(errors='backslashreplace')  # a Windows pipe does not take every letter
failed = []
with ThreadPoolExecutor(os.cpu_count()) as pool:
    for spec, (passed, output, seconds) in zip(specs, pool.map(run, specs)):
        print(f'{spec.name}: ok ({seconds:.1f} s)' if passed else f'{spec.name} failed\n{output}', flush=True)
        if not passed:
            failed.append(spec.name)
if failed:
    sys.exit(f'{len(failed)} failed: ' + ', '.join(failed))

if part == 1:
    for check in ('layout_test.py', 'package_test.py'):
        subprocess.run([sys.executable, str(ROOT / 'tests' / check)], check=True)
