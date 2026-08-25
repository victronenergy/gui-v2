#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
'''
This script builds baseline and candidate versions of gui-v2, and runs each version with the
--ui-test option to generate image captures that can be compared by the UI Compare tool. It
also optionally launches the UI Compare tool to visually show the comparisons.

For example, to compare the gui-v2 UI between the 'main' branch and the current working branch,
using the "maximal" mock configuration and the default "smoke/mock-maximal" UI test:

    python tools/ui_capture_and_compare.py
        --qt-dir=~/Qt/6.8.3/gcc_64
        --ui-test smoke/mock-maximal

Build directories will be created in the system temp location, unless specified otherwise by the
--baseline-dir, --candidate-dir and --uicompare-dir options.

Note: build directories are NOT deleted on exit unless --clean-up is specified.

------------
How it works
------------

The script creates multiple gui-v2 builds in temporary directories and runs gui-v2 in ui-test mode
before collating the generated images.

For example, this compares images between tag v1.3.9 and my-feature-branch, using the "barebones"
mock configuration with the "smoke/generic-capture" UI test:

python tools/ui_capture_and_compare.py
    --qt-dir=~/Qt/6.8.3/gcc_64
    --baseline=v1.3.9
    --candidate=my-feature-branch
    --ui-test smoke/generic-capture
    --mock-conf barebones

The above command triggers a sequence as follows:

1. a) Checks out the 'v1.3.9' tag
   b) Builds gui-v2 in <tmp>/build-gui-v2-baseline
   c) Runs venus-gui-v2 binary from this build to generate a set of baseline images
      (with arguments: --mock-conf barebones --ui-test smoke/generic-capture)
2. a) Checks out the 'my-feature-branch' tag
   b) Builds gui-v2 in <tmp>/build-gui-v2-candidate
   c) Runs venus-gui-v2 binary from this build to generate a set of candidate images
      (with arguments: --mock-conf barebones --ui-test smoke/generic-capture)
3. Checks out the original branch used prior to step 1 (if different from the candidate ref) to
   restore the previous repo state.
4. a) Builds tools/uicompare in <tmp>/build-gui-v2-uicompare
   b) Copies <baseline-build-dir>/image-captures and <candidate-build-dir>/image-captures into
      <uicompare-dir> to provide UI Compare with baseline and candidate image sets.
   c) Launches the UI Compare binary that was built

If step 1) or 2) fails, step 3) is still run to restore the original repo state.

The script exits with the exit code of UI Compare. In headless mode (--headless), UI Compare exits
with 1 if any image differed or was missing from either image set, and with 2 if it could not
compare them at all, so this script does the same.

If a venus-gui-v2 UI test run reports failed test steps, the script stops with exit code 2 by
default, because a failed step skips the screens after it. Pass --allow-failed-steps to warn and
compare the incomplete image set anyway. A finished UI test run that exits with code 1 but reports
no failed steps only warns. If venus-gui-v2 does not finish the UI test run (e.g. it crashes, is
killed or quits early), the script stops with exit code 2 instead of comparing an incomplete image
set. With --headless, a UI test run that has not ended after 40 minutes is taken to have stalled:
it is killed, and the script stops the same way.

For a baseline that never prints "All tests finished", --no-finish-check accepts an exit code of 0
or 1 with only a warning. The failed-step count is then unknown, so such a UI test run may be
incomplete.
'''

import json
import os
import re
import sys
import shutil
import platform
import tempfile
import threading
import subprocess
import argparse

TEMP_DIR = tempfile.gettempdir()
DEFAULT_BASELINE_BUILD_DIR = os.path.join(TEMP_DIR, 'build-gui-v2-baseline')
DEFAULT_CANDIDATE_BUILD_DIR = os.path.join(TEMP_DIR, 'build-gui-v2-candidate')
DEFAULT_UICOMPARE_BUILD_DIR = os.path.join(TEMP_DIR, 'build-gui-v2-uicompare')
DRY_RUN = False

# venus-gui-v2 exits with this code when a UI test finished with failed steps or QML errors.
UI_TEST_FAILED_EXIT_CODE = 1

# This script exits with this code when a venus-gui-v2 UI test run did not finish.
UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE = 2

# An offscreen UI test run still going after this long has stalled; a full run takes a few
# minutes. CI's run_ui_test.sh uses the same limit.
OFFSCREEN_UI_TEST_RUN_TIMEOUT_SECONDS = 40 * 60

# How long to wait for the rest of a UI test run's output after it exits.
OUTPUT_DRAIN_SECONDS = 10

# Only a finished UI test run prints this line, as a log message in older builds and on stdout
# in newer.
UI_TEST_RUN_FINISHED_PATTERN = re.compile(r'All tests finished: [0-9]+ steps passed')
UI_TEST_RUN_FAILED_STEPS_PATTERN = re.compile(r'All tests finished: [0-9]+ steps passed, ([0-9]+) steps failed')

# --- Utility functions ---

def run_command(cmd, cwd=None, check=True, env=None):
    '''Run a command, printing it and streaming output. Returns CompletedProcess.'''
    print(f'\n> {" ".join(cmd)}')
    if DRY_RUN:
        return None
    else:
        if cwd:
            print(f'  (in {cwd})')
        result = subprocess.run(cmd, cwd=cwd, check=check, env=env)
        return result


def start_and_wait(binary, cwd=None, args=None):
    '''Starts a process and blocks until the process is finished. Returns the exit code.'''
    args = args or []
    args.insert(0, binary)
    print(f'\n > {" ".join(args)}')
    if DRY_RUN:
        return 0
    if not os.path.exists(binary):
        sys.exit(f'Error: binary not found at {binary}')
    binary_process = subprocess.Popen(args, cwd=cwd)
    result = binary_process.wait()
    if result:
        print(f'Error: binary {binary} exited with non-zero code: {result}', file=sys.stderr)
    return result


def is_git_tree_dirty():
    '''Return True if there are uncommitted changes in the working tree.'''
    result = subprocess.run(
        ['git', 'status', '--porcelain'],
        capture_output=True, text=True, check=True
    )
    return len(result.stdout.strip()) > 0


def git_repo_root():
    '''Return the absolute path to the git repository root.'''
    result = subprocess.run(
        ['git', 'rev-parse', '--show-toplevel'],
        capture_output=True, text=True, check=True
    )
    return result.stdout.strip()


def git_current_branch_or_sha1():
    '''Return the current branch name, or the HEAD sha1 if detached.'''
    result = subprocess.run(
        ['git', 'rev-parse', '--abbrev-ref', 'HEAD'],
        capture_output=True, text=True, check=True
    )
    branch = result.stdout.strip()
    if branch == 'HEAD':
        # Detached HEAD, return the sha1
        result = subprocess.run(
            ['git', 'rev-parse', 'HEAD'],
            capture_output=True, text=True, check=True
        )
        return result.stdout.strip()
    return branch


def git_ref_exists(ref):
    '''Return True if the given git ref (branch/tag/sha1) exists.'''
    result = subprocess.run(
        ['git', 'rev-parse', '--verify', ref],
        capture_output=True, text=True
    )
    return result.returncode == 0


def git_checkout(ref):
    '''Checkout the specified ref.'''
    run_command(['git', 'checkout', ref])


def find_binary(build_dir, name):
    '''Return the platform-appropriate path to a built binary.'''
    if platform.system() == 'Darwin':
        app_path = os.path.join(build_dir, 'bin', f'{name}.app', 'Contents', 'MacOS', name)
        if os.path.exists(app_path):
            return app_path
    elif platform.system() == 'Windows':
        return os.path.join(build_dir, 'bin', f'{name}.exe')
    return os.path.join(build_dir, 'bin', name)


# --- Build functions ---

def cmake_build(source_dir, build_dir, qt_dir, extra_cmake_args=None, jobs=None):
    '''Configure and build a cmake project.'''
    configure_cmd = [
        'cmake',
        '-S', source_dir,
        '-B', build_dir,
        f'-DCMAKE_PREFIX_PATH={qt_dir}',
    ]
    if extra_cmake_args:
        configure_cmd.extend(extra_cmake_args)

    run_command(configure_cmd)

    build_cmd = ['cmake', '--build', build_dir]
    if jobs:
        build_cmd.extend(['--parallel', str(int(jobs))])

    run_command(build_cmd)


# --- Image generation ---

def check_exits_when_finished(source_dir, ui_test, offscreen):
    '''Stop if an offscreen UI test run would never exit: without "ExitWhenFinished", gui-v2
    keeps running after the last step. With a window, the user can close it, so only warn.'''
    conf = os.path.join(source_dir, 'tests', 'ui', ui_test, os.path.basename(ui_test) + '.json')
    try:
        with open(conf) as f:
            exits = json.load(f).get('ExitWhenFinished') is True
    except (OSError, ValueError) as error:
        sys.exit(f'Error: cannot read the UI test configuration {conf}: {error}')
    if not exits:
        message = f'{conf} does not set "ExitWhenFinished": true, so gui-v2 will not exit after the test'
        if offscreen:
            sys.exit(f'Error: {message}.')
        print(f'Warning: {message}; close its window when it is done.', file=sys.stderr)


def generate_images(build_dir, ui_test, mock_conf=None, offscreen=False, check_finished=True,
                    allow_failed_steps=False, timeout=OFFSCREEN_UI_TEST_RUN_TIMEOUT_SECONDS):
    '''Run venus-gui-v2 with the specified UI test to generate image captures.
    An offscreen UI test run is killed after timeout seconds; one with a window can be closed by
    hand.'''
    binary = find_binary(build_dir, 'venus-gui-v2')
    if not DRY_RUN and not os.path.exists(binary):
        sys.exit(f'Error: binary not found at {binary}')

    cmd = [binary, f'--ui-test={ui_test}']
    if mock_conf:
        cmd.append('--mock')
        cmd.append(f'--mock-conf={mock_conf}')
    env = {**os.environ, 'QT_QPA_PLATFORM': 'offscreen'} if offscreen else None

    print(f'\n> {" ".join(cmd)}\n  (in {build_dir})')
    if DRY_RUN:
        return

    # Echo the output while keeping it, to look for the line only a finished UI test run prints.
    # Read it on a thread, so that a stalled UI test run cannot block the deadline below.
    # The summary is replaced as a whole, so the two values always come from the same line.
    seen = {'summary': (False, 0), 'error': None}
    def read_output(stream):
        try:
            for line in stream:
                if UI_TEST_RUN_FINISHED_PATTERN.search(line):
                    match = UI_TEST_RUN_FAILED_STEPS_PATTERN.search(line)
                    seen['summary'] = (True, int(match.group(1)) if match else 0)
                print(line, end='')
        except Exception as error:
            seen['error'] = error
    process = subprocess.Popen(cmd, cwd=build_dir, env=env, text=True, errors='replace',
                               stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    reader = threading.Thread(target=read_output, args=(process.stdout,), daemon=True)
    reader.start()

    # Kill a stalled offscreen UI test run, as nobody can close it. One with a window is closed
    # by hand.
    try:
        returncode = process.wait(timeout=timeout if offscreen else None)
    except subprocess.TimeoutExpired:
        process.kill()
        process.wait()
        print(f'Error: {binary} was still running after {timeout} seconds and was killed, so its '
              'image set is incomplete.', file=sys.stderr)
        sys.exit(UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE)

    # Let the reader take the last lines. A child process left holding the output open must not
    # block this, so wait only briefly, and stop if the output could not all be read.
    reader.join(OUTPUT_DRAIN_SECONDS)
    if reader.is_alive() or seen['error']:
        reason = seen['error'] or f'it was still open {OUTPUT_DRAIN_SECONDS} seconds after the exit'
        print(f'Error: could not read all of the output of {binary} ({reason}), so the UI test '
              'run\'s result is unknown.', file=sys.stderr)
        sys.exit(UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE)
    finished, failed_steps = seen['summary']
    result = subprocess.CompletedProcess(cmd, returncode)

    # Exit code 0 or 1 alone does not prove the UI test run finished: an early quit also exits 0.
    if result.returncode in (0, UI_TEST_FAILED_EXIT_CODE) and not finished:
        if not check_finished:
            print(f'Warning: {binary} did not print "All tests finished", so the UI test run '
                  'may be incomplete (--no-finish-check)', file=sys.stderr)
        else:
            print(f'Error: {binary} exited without finishing the UI test (exit code {result.returncode}), '
                  'so its image set is incomplete. Revisions before 4a36e445 never print '
                  '"All tests finished", and older ones print it only at the "info" logging level; '
                  'use --no-finish-check for such a baseline.', file=sys.stderr)
            sys.exit(UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE)

    # A failed step abandons the rest of a recursive page capture, so later screens are missing.
    # Check the count whatever the exit code, as a UI test run closed by hand exits 0 even after
    # failures.
    if result.returncode in (0, UI_TEST_FAILED_EXIT_CODE) and failed_steps:
        if not allow_failed_steps:
            print(f'Error: {failed_steps} steps failed, so screens after them were not captured. '
                  'Use --allow-failed-steps to compare the incomplete image set anyway.',
                  file=sys.stderr)
            sys.exit(UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE)
        print(f'Warning: {failed_steps} steps failed; comparing the incomplete image set '
              '(--allow-failed-steps)', file=sys.stderr)
        return
    if result.returncode == 0:
        return

    # Exit code 1 with no failed steps: the UI test run finished, so its image set is complete.
    # Runtime QML errors would explain it, but they are counted only in target-page mode, which this
    # script never runs. Without the finish line (--no-finish-check) the cause and failed-step count
    # are unknown.
    if result.returncode == UI_TEST_FAILED_EXIT_CODE:
        if finished:
            detail = 'but reported no failed steps'
        else:
            detail = 'without a summary, so the cause and failed-step count are unknown'
        print(f'Warning: {binary} exited with code {result.returncode} {detail}', file=sys.stderr)
        return

    # Any other code means the UI test run died part way, e.g. a crash or a kill. Stop, because
    # comparing its truncated image set would report every missing screen as a difference.
    if result.returncode < 0:
        reason = f'killed by signal {-result.returncode}'
    else:
        reason = f'exit code {result.returncode}'
    print(f'Error: {binary} did not finish the UI test ({reason}), so its image set is incomplete.',
          file=sys.stderr)
    sys.exit(UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE)


def copy_images_to_uicompare(baseline_dir, candidate_dir, uicompare_dir):
    '''Copy image captures into the uicompare working directory.'''
    baseline_images = os.path.join(baseline_dir, 'image-captures')
    candidate_images = os.path.join(candidate_dir, 'image-captures')

    dest_baseline = os.path.join(uicompare_dir, 'image-captures-baseline')
    dest_candidate = os.path.join(uicompare_dir, 'image-captures-candidate')

    print(f'Copying baseline images from {baseline_images} to {dest_baseline}...')
    if not DRY_RUN:
        if os.path.exists(dest_baseline):
            shutil.rmtree(dest_baseline)
        if os.path.isdir(baseline_images):
            shutil.copytree(baseline_images, dest_baseline)
        else:
            sys.exit(f'Error: baseline images not found at {baseline_images}')

    print(f'Copying candidate images from {candidate_images} to {dest_candidate}...')
    if not DRY_RUN:
        if os.path.exists(dest_candidate):
            shutil.rmtree(dest_candidate)
        if os.path.isdir(candidate_images):
            shutil.copytree(candidate_images, dest_candidate)
        else:
            sys.exit(f'Error: candidate images not found at {candidate_images}')


# --- Main ---

if __name__ == '__main__':
    parser = argparse.ArgumentParser(
        prog='ui_capture_and_compare',
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )

    parser.add_argument('--qt-dir', required=True, help='The Qt build to use for building gui-v2 (e.g. ~/Qt/6.8.3/gcc_64)')
    parser.add_argument('--baseline-dir', default=DEFAULT_BASELINE_BUILD_DIR, help=f'The directory to use when building the gui-v2 baseline. Default: {DEFAULT_BASELINE_BUILD_DIR}')
    parser.add_argument('--candidate-dir', default=DEFAULT_CANDIDATE_BUILD_DIR, help=f'The directory to use when building the gui-v2 candidate. Default: {DEFAULT_CANDIDATE_BUILD_DIR}')
    parser.add_argument('--uicompare-dir', default=DEFAULT_UICOMPARE_BUILD_DIR, help=f'The directory to use when building tools/uicompare. Default: {DEFAULT_UICOMPARE_BUILD_DIR}')
    parser.add_argument('--baseline', default='main', help='The gui-v2 baseline branch/sha1/tag. Default: "main"')
    parser.add_argument('--candidate', default='', help='The gui-v2 candidate branch/sha1/tag. Default: current branch or sha1')
    parser.add_argument('--ui-test', required=True, help=f'gui-v2 argument: The UI test configuration to run')
    parser.add_argument('--mock-conf', help=f'gui-v2 argument: the mock configuration to use, if mock mode is desired')
    parser.add_argument('--headless', action='store_true', default=False, help='Run image generation and comparison without showing the UI')
    parser.add_argument('--clean-up', action='store_true', default=False, help='Delete all build directories on exit')
    parser.add_argument('--skip-baseline', action='store_true', default=False, help='Skip baseline build and image generation')
    parser.add_argument('--skip-candidate', action='store_true', default=False, help='Skip candidate build and image generation')
    parser.add_argument('-e', '--error-tolerance', help='UI Compare argument: MSE error tolerance threshold for image comparisons')
    parser.add_argument('-o', '--output', help='UI Compare argument: output file for JSON comparison results (only in headless mode)')
    parser.add_argument('-j', '--jobs', type=int, default=(os.cpu_count() or 16)/2, help='Number of parallel build jobs')
    parser.add_argument('--no-finish-check', action='store_true', default=False,
                        help='Accept a baseline UI test run that exits 0 or 1 without printing "All tests finished", for a baseline revision that does not print it. The candidate is always checked')
    parser.add_argument('--allow-failed-steps', action='store_true', default=False,
                        help='Compare a UI test run whose steps failed. A failed step skips the rest of a recursive page capture, so those screens are reported as missing')
    parser.add_argument('-n', '--dry-run', action='store_true', help='Run the script without actually triggering any actions')
    args = parser.parse_args()

    DRY_RUN = args.dry_run
    source_dir = git_repo_root()
    original_ref = git_current_branch_or_sha1()
    baseline_ref = args.baseline
    candidate_ref = args.candidate or git_current_branch_or_sha1()

    # Validate environment
    if not args.dry_run and is_git_tree_dirty():
        sys.exit(
            'Error: working tree has uncommitted changes.\n'
            'Please commit or stash your changes before running this script.'
        )
    if not git_ref_exists(baseline_ref):
        sys.exit(f'Error: baseline ref "{baseline_ref}" does not exist.')
    if not git_ref_exists(candidate_ref):
        sys.exit(f'Error: candidate ref "{candidate_ref}" does not exist.')

    qt_dir = os.path.expanduser(args.qt_dir)
    if not os.path.isdir(qt_dir):
        sys.exit(f'Error: Qt directory not found: {qt_dir}')

    print(f'In repo {source_dir}, with current ref "{original_ref}"...')
    print(f'Will compare baseline "{baseline_ref}" against candidate "{candidate_ref}"...')
    print(f'Located Qt build in {qt_dir}...')

    try:
        if args.skip_baseline:
            print('Skipping baseline build and image generation...')
        else:
            print(f'\n=== Generate images for baseline "{baseline_ref}" in {args.baseline_dir} ===')
            git_checkout(baseline_ref)
            cmake_build(source_dir, args.baseline_dir, qt_dir, jobs=args.jobs)
            check_exits_when_finished(source_dir, args.ui_test, args.headless)
            generate_images(args.baseline_dir, args.ui_test, mock_conf=args.mock_conf, offscreen=args.headless,
                            check_finished=not args.no_finish_check,
                            allow_failed_steps=args.allow_failed_steps)

        if args.skip_candidate:
            print('Skipping candidate build and image generation...')
        else:
            print(f'\n=== Generate images for candidate "{candidate_ref}" in {args.candidate_dir} ===')
            git_checkout(candidate_ref)
            cmake_build(source_dir, args.candidate_dir, qt_dir, jobs=args.jobs)
            check_exits_when_finished(source_dir, args.ui_test, args.headless)
            generate_images(args.candidate_dir, args.ui_test, mock_conf=args.mock_conf, offscreen=args.headless,
                            allow_failed_steps=args.allow_failed_steps)

        if git_current_branch_or_sha1() != original_ref:
            print('\n=== Restore original branch ===')
            git_checkout(original_ref)

        print('\n=== Build and launch UI Compare ===')
        uicompare_source = os.path.join(source_dir, 'tools', 'uicompare')
        cmake_build(uicompare_source, args.uicompare_dir, qt_dir, jobs=args.jobs)
        uicompare_binary = find_binary(args.uicompare_dir, 'uicompare')
        copy_images_to_uicompare(args.baseline_dir, args.candidate_dir, args.uicompare_dir)
        uicompare_args = []
        if args.headless:
            uicompare_args.append('--headless')
        if args.output:
            uicompare_args.append(f'--output={args.output}')
        if args.error_tolerance is not None:
            uicompare_args.append(f'--error-tolerance={args.error_tolerance}')
        uicompare_result = start_and_wait(uicompare_binary, cwd=args.uicompare_dir, args=uicompare_args)

        print('\nDone!')

        # In headless mode, UI Compare exits with a non-zero code if the two image sets are not
        # equivalent. Pass that on to the caller (e.g. a CI job).
        sys.exit(uicompare_result)

    except subprocess.CalledProcessError as e:
        print(f'\nError: command failed with exit code {e.returncode}', file=sys.stderr)
        sys.exit(-1)

    finally:
        try:
            if git_current_branch_or_sha1() != original_ref:
                git_checkout(original_ref)
        except Exception:
            print(f'Warning: could not restore branch "{original_ref}"', file=sys.stderr)

        if args.clean_up:
            print('\n=== Clean up ===')
            for dir_path in [args.baseline_dir, args.candidate_dir, args.uicompare_dir]:
                print(f'Deleting {dir_path}...')
                if not DRY_RUN and os.path.exists(dir_path):
                    shutil.rmtree(dir_path)
