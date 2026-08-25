#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for tools/ui_capture_and_compare.py: which venus-gui-v2 UI test run results it accepts
# before comparing their image sets. The UI test run is a fake process, so nothing is built, run or
# written.

import contextlib
import io
import os
import sys
import threading
import time
import unittest
from unittest import mock

TOOLS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'tools')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
sys.path.insert(0, TOOLS_DIR)
import ui_capture_and_compare as capture  # noqa: E402

FINISHED_OK = 'All tests finished: 10 steps passed, 0 steps failed, 0 runtime QML errors, in 1s\n'
FINISHED_FAILED = 'All tests finished: 8 steps passed, 2 steps failed, 0 runtime QML errors, in 1s\n'
FINISHED_QML_ERRORS = 'All tests finished: 10 steps passed, 0 steps failed, 3 runtime QML errors, in 1s\n'


class FakeProcess:
    def __init__(self, output, returncode):
        self.stdout = io.StringIO(output)
        self.returncode = returncode

    def wait(self, timeout=None):
        return self.returncode

    def kill(self):
        pass


class StalledProcess:
    '''A UI test run that never exits, and keeps its output open, until it is killed.'''
    def __init__(self):
        self.killed = threading.Event()
        self.stdout = self

    def __iter__(self):
        return self

    def __next__(self):
        # The stream stays open even after the kill, as when a child process holds it.
        threading.Event().wait(5)
        raise StopIteration

    def wait(self, timeout=None):
        if self.killed.is_set():
            return -9
        if timeout is None:
            raise AssertionError('waited for a stalled UI test run with no deadline')
        if not self.killed.wait(timeout):
            raise capture.subprocess.TimeoutExpired('venus-gui-v2', timeout)
        return -9

    def kill(self):
        self.killed.set()


class OutputLeftOpenProcess(FakeProcess):
    '''A UI test run that exits, but whose output stays open, as when a child process holds it.'''
    def __init__(self, returncode):
        super().__init__('', returncode)
        self.stdout = self

    def __iter__(self):
        yield FINISHED_OK
        threading.Event().wait(5)


def run_ui_test(output, returncode, process=None, **kwargs):
    '''Run generate_images() on a fake UI test run. Returns the exit code it stopped with, or None.'''
    process = process or FakeProcess(output, returncode)
    with mock.patch.object(capture.subprocess, 'Popen', return_value=process), \
            mock.patch.object(capture.os.path, 'exists', return_value=True), \
            contextlib.redirect_stdout(io.StringIO()), contextlib.redirect_stderr(io.StringIO()):
        try:
            capture.generate_images('build', 'smoke/test', **kwargs)
        except SystemExit as stop:
            return stop.code
    return None


STOPPED = capture.UI_TEST_RUN_DID_NOT_FINISH_EXIT_CODE


class GenerateImagesTest(unittest.TestCase):
    def test_a_finished_ui_test_run_is_accepted(self):
        self.assertIsNone(run_ui_test(FINISHED_OK, 0))

    def test_failed_steps_stop_it_whatever_the_exit_code(self):
        # A UI test run with a window, closed by hand, exits 0 even after failed steps.
        self.assertEqual(run_ui_test(FINISHED_FAILED, 0), STOPPED)
        self.assertEqual(run_ui_test(FINISHED_FAILED, 1), STOPPED)

    def test_allow_failed_steps_accepts_them(self):
        self.assertIsNone(run_ui_test(FINISHED_FAILED, 0, allow_failed_steps=True))
        self.assertIsNone(run_ui_test(FINISHED_FAILED, 1, allow_failed_steps=True))

    def test_exit_1_with_no_failed_steps_is_accepted(self):
        self.assertIsNone(run_ui_test(FINISHED_QML_ERRORS, 1))

    def test_a_ui_test_run_that_did_not_finish_is_stopped(self):
        self.assertEqual(run_ui_test('', 0), STOPPED)
        self.assertEqual(run_ui_test('', 1), STOPPED)

    def test_no_finish_check_accepts_a_missing_finish_line(self):
        self.assertIsNone(run_ui_test('', 0, check_finished=False))
        self.assertIsNone(run_ui_test('', 1, check_finished=False))

    def test_a_stalled_offscreen_ui_test_run_is_killed_and_stopped(self):
        process = StalledProcess()
        started = time.monotonic()
        self.assertEqual(run_ui_test(None, None, process=process, offscreen=True, timeout=0.05), STOPPED)
        self.assertTrue(process.killed.is_set())
        # Its output still being open must not hold up the deadline.
        self.assertLess(time.monotonic() - started, 2)

    def test_output_left_open_after_the_exit_is_stopped(self):
        with mock.patch.object(capture, 'OUTPUT_DRAIN_SECONDS', 0.05):
            self.assertEqual(run_ui_test(None, None, process=OutputLeftOpenProcess(0)), STOPPED)

    def test_a_crash_is_stopped_even_without_the_finish_check(self):
        self.assertEqual(run_ui_test(FINISHED_OK, 139), STOPPED)
        self.assertEqual(run_ui_test('', -11, check_finished=False), STOPPED)


if __name__ == '__main__':
    unittest.main()
