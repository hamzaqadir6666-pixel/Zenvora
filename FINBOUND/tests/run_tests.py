"""Run the real engine suites. Fail fast on script/engine errors, timeouts,
assertion failures, stale reports and shutdown leaks. QA saves are isolated
from the player's normal campaign on every platform.
Usage: python FINBOUND/tests/run_tests.py /path/to/godot
Import the project with that engine first (see README).
"""
from pathlib import Path
import json
import os
import subprocess
import sys
import threading

ROOT = Path(__file__).resolve().parents[1]
ENGINE = sys.argv[1] if len(sys.argv) > 1 else 'godot'
ENV = os.environ.copy()
ENV['FINBOUND_TEST_PROFILE'] = 'automated-regression-v1'
MARKERS = ('SCRIPT ERROR:', 'ERROR:', 'FAIL ', 'were leaked at exit')
SUITES = [
    ('smoke.gd', 'runtime_smoke.log', 'automated_results.json', []),
    ('quit_smoke.gd', 'quit_smoke.log', None, []),
    ('traversal.gd', 'traversal_smoke.log', 'traversal_results.json', ['--fixed-fps', '60']),
]

for script, log_name, report_name, options in SUITES:
    report_path = ROOT / 'documentation' / report_name if report_name else None
    if report_path:
        report_path.unlink(missing_ok=True)
    command = [ENGINE, '--headless', '--path', str(ROOT), *options,
               '--script', 'res://tests/' + script]
    failure = None
    with (ROOT / 'documentation' / log_name).open('w', encoding='utf-8') as log:
        process = subprocess.Popen(command, stdout=subprocess.PIPE,
                                   stderr=subprocess.STDOUT, text=True,
                                   encoding='utf-8', errors='replace', env=ENV)
        timer = threading.Timer(180, process.kill)
        timer.start()
        try:
            for line in process.stdout:
                print(line, end='', flush=True)
                log.write(line)
                if any(marker in line for marker in MARKERS):
                    failure = 'error output: ' + line.strip()
                    process.kill()
                    break
            code = process.wait(timeout=5)
            if code:
                failure = failure or f'engine exit {code} (timeout is also a failure)'
        finally:
            timer.cancel()
            if process.poll() is None:
                process.kill()
                process.wait()
    if failure:
        raise SystemExit(f'{script}: {failure}')
    if report_path:
        if not report_path.exists():
            raise SystemExit(f'{script}: did not write a fresh report')
        report = json.loads(report_path.read_text())
        if report['failed']:
            raise SystemExit(f'{script}: report has failures')
        if script == 'traversal.gd':
            rows = report['results']
            if len(rows) != 20 or {r['chapter'] for r in rows} != set(range(1, 21)):
                raise SystemExit('Traversal suite did not test every chapter')
            if any(r['player_repositioned'] or not r['checkpoint_visited'] for r in rows):
                raise SystemExit('Traversal suite bypassed a route/checkpoint')

subprocess.run([sys.executable, str(ROOT / 'tests/verify_assets.py')], check=True)
print('All runtime, shutdown, 20-route traversal and source-asset checks passed.')
