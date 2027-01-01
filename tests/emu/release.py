"""Run every required Beta 1 CEmu suite in isolated guests."""
from argparse import ArgumentParser
from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
from subprocess import run, STDOUT
from tempfile import TemporaryDirectory

HERE = Path(__file__).resolve().parent
OLD = (1, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12)


def main():
    parser = ArgumentParser()
    for name in ('yuzuce', 'lab', 'report'):
        parser.add_argument(name)
    parser.add_argument('--jobs', type=int, default=2)
    args = parser.parse_args()
    if not all((args.yuzuce, args.lab, args.report)) or args.jobs < 1:
        parser.error('Supply YUZUCE, LAB, a new REPORT directory and positive JOBS')
    yz, lab, report = (Path(v).resolve() for v in (args.yuzuce, args.lab, args.report))
    active, clean, guide, full, panel = (lab / (name + '.state') for name in
                                        ('activeb1', 'boot', 'guideb1', 'fullb1', 'panelb1'))
    base, fullbase = (lab / name for name in ('activebase.state', 'fullbase.state'))
    old = {v: lab / f'active{v}.state' for v in OLD}
    block, entry = lab / 'ONBLOCK.8xp', lab / 'YENTRY.8xp'
    oldbase = lab / "oldbase.state"
    base12 = lab / "base12.state"
    inputs = [oldbase, base12, yz / 'Machine.c', active, clean, guide, full, panel, base, fullbase, block, entry, *old.values()]
    missing = [p.name for p in inputs if not p.is_file()]
    if missing:
        parser.error('Missing required fixtures: ' + ', '.join(missing))
    report.mkdir(parents=True, exist_ok=False)
    cases = {}

    editions = {}

    def add(name, script, *params, edition='Paradox-UI'):
        editions[name] = edition
        cases[name] = ['bash', HERE / (script + '.sh'), yz, *params]

    def standard(name, *args):
        add('base-' + name, *args, edition='Paradox')

    add('idle', 'settings', panel, 'idle')
    standard('faults', 'installer', clean, base, report / 'base-screens')
    standard('tight', 'scenarios', clean, 'tight_seed')
    standard('archive_full', 'scenarios', fullbase, 'toggle_full')
    standard('switch', 'scenarios', active, 'upgrade')
    add('switch', 'scenarios', base, 'from_base')
    add('faults', 'installer', clean, active, report / 'screens')
    add('conflict', 'scenarios', clean, 'conflict')
    add('markers', 'scenarios', guide, 'preferences')
    add('tight', 'scenarios', clean, 'tight_seed')
    add('live', 'live', active, guide)
    add('errors', 'scenarios', active, 'errors')
    add('catalog', 'catalog', active)
    add('basic', 'basic_calls', active, '1')
    for name in ('archive_full', 'gc'):
        add(name, 'scenarios', full, name)
    add('onblock', 'scenarios', active, 'onblock', block, entry)
    add('timing', 'settings', panel)
    for name in ('after_return', 'demo'):
        add(name, 'scenarios', active, name)

    standard('basic', 'basic_calls', base, '1')
    standard('catalog', 'catalog', base)
    standard('onblock', 'scenarios', base, 'onblock', block, entry)
    for name in ('errors', 'after_return', 'demo'):
        standard(name, 'scenarios', base, name)
    for version, state in old.items():
        standard(f'upgrade-{version}', 'scenarios', state, 'upgrade')
        add(f'upgrade-{version}', 'scenarios', state, 'upgrade')

    standard('upgrade-base', 'scenarios', oldbase, 'from_base')
    add('upgrade-base', 'scenarios', oldbase, 'from_base')
    standard('upgrade-base12', 'scenarios', base12, 'from_base')
    add('upgrade-base12', 'scenarios', base12, 'from_base')
    standard('lifecycle', 'installer', clean, base, report / 'base-lifecycle', 'lifecycle')
    add('lifecycle', 'installer', clean, active, report / 'lifecycle', 'lifecycle')

    with TemporaryDirectory() as tmp:
        runner = Path(tmp) / 'scenario'
        run(['bash', HERE / 'build_scenario.sh', yz, runner], check=True)
        env = dict(os.environ, SCENARIO_RUNNER=str(runner), PYTHONDONTWRITEBYTECODE='1')

        def execute(name):
            with (report / (name + '.txt')).open('w') as log:
                result = run(cases[name], env=dict(env, PARADOX_EDITION=editions[name]), stdout=log, stderr=STDOUT)
            line = ('FAIL ' if result.returncode else 'PASS ') + name
            print(line, flush=True)
            return line

        with ThreadPoolExecutor(args.jobs) as pool:
            results = list(pool.map(execute, cases))
    (report / 'summary.txt').write_text(''.join(row + '\n' for row in results))
    if any(row.startswith('FAIL') for row in results):
        raise SystemExit('Review failed suites in the report directory.')


if __name__ == '__main__':
    main()
