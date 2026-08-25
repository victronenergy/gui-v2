#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
# Tests for .github/scripts/ui_comparison_summary.py: which differing screens stand out from the
# same-build noise, and the composite images and summary that report them.

import io
import os
import sys
import unittest
from unittest import mock

SCRIPTS_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '.github', 'scripts')

# Do not leave a __pycache__ directory in the source tree.
sys.dont_write_bytecode = True
sys.path.insert(0, SCRIPTS_DIR)
import ui_comparison_summary as summary  # noqa: E402


def result(name, status='failed', mse=0.0, error=''):
    return {'file_name': name, 'status': status, 'mse': mse, 'error': error}


def report(*results):
    return {'results': list(results), 'summary': {}, 'error_tolerance': 0.5}


class NoiseFloorTest(unittest.TestCase):
    def test_worst_includes_differences_within_the_tolerance(self):
        control = report(result('a.png', 'passed', 0.34), result('b.png', 'passed', 0.0))
        self.assertEqual(summary.noise_floor(control), (0, 2, 0.34))

    def test_worst_skips_screens_that_could_not_be_compared(self):
        control = report(result('a.png', 'failed', 2.0),
                         result('b.png', 'no_candidate', 65025.0),
                         result('c.png', 'failed', 65025.0, 'size mismatch'))
        self.assertEqual(summary.noise_floor(control), (3, 3, 2.0))


class SignificantNamesTest(unittest.TestCase):
    def test_without_a_control_every_difference_counts(self):
        real = report(result('a.png', 'failed', 1.0), result('b.png', 'passed', 0.1))
        self.assertEqual(summary.significant_names(real, None), {'a.png'})

    def test_each_screen_is_judged_against_its_own_noise(self):
        # A noisy screen must not hide a change on a screen that did not vary.
        control = report(result('noisy.png', 'failed', 4.3), result('quiet.png', 'passed', 0.0))
        real = report(result('noisy.png', 'failed', 4.3), result('quiet.png', 'failed', 2.1))
        self.assertEqual(summary.significant_names(real, control), {'quiet.png'})

    def test_equal_to_the_noise_is_not_significant_and_greater_is(self):
        control = report(result('a.png', 'failed', 3.0), result('b.png', 'failed', 3.0))
        real = report(result('a.png', 'failed', 3.0), result('b.png', 'failed', 3.01))
        self.assertEqual(summary.significant_names(real, control), {'b.png'})

    def test_variation_within_the_tolerance_in_the_control_still_counts(self):
        control = report(result('a.png', 'passed', 0.4))
        real = report(result('a.png', 'failed', 0.4), result('b.png', 'failed', 0.6))
        self.assertEqual(summary.significant_names(real, control), {'b.png'})

    def test_a_structural_problem_in_the_control_does_not_hide_a_real_change(self):
        control = report(result('a.png', 'no_candidate', 65025.0))
        real = report(result('a.png', 'failed', 2.0))
        self.assertEqual(summary.significant_names(real, control), {'a.png'})

    def test_a_screen_missing_from_the_control_counts(self):
        control = report(result('a.png', 'passed', 0.0))
        real = report(result('new.png', 'failed', 0.6))
        self.assertEqual(summary.significant_names(real, control), {'new.png'})

    def test_a_missing_image_counts_unless_the_control_had_the_same_problem(self):
        control = report(result('gone.png', 'no_candidate', 65025.0))
        real = report(result('gone.png', 'no_candidate', 65025.0),
                      result('added.png', 'no_baseline', 65025.0))
        self.assertEqual(summary.significant_names(real, control), {'added.png'})

    def test_a_different_structural_error_counts(self):
        control = report(result('a.png', 'failed', 65025.0, 'size mismatch'))
        same = report(result('a.png', 'failed', 65025.0, 'size mismatch'))
        other = report(result('a.png', 'failed', 65025.0, 'cannot read image'))
        self.assertEqual(summary.significant_names(same, control), set())
        self.assertEqual(summary.significant_names(other, control), {'a.png'})

    def test_a_different_missing_side_counts(self):
        control = report(result('a.png', 'no_candidate', 65025.0))
        real = report(result('a.png', 'no_baseline', 65025.0))
        self.assertEqual(summary.significant_names(real, control), {'a.png'})

    def test_significant_screens_are_listed_first(self):
        control = report(result('noisy.png', 'failed', 9.0))
        real = report(result('noisy.png', 'failed', 9.0), result('changed.png', 'failed', 1.0))
        names = [r['file_name'] for r in summary.sorted_differences(real, control)]
        self.assertEqual(names, ['changed.png', 'noisy.png'])


class MarkdownSummaryTest(unittest.TestCase):
    def test_start_here_only_when_a_screen_stands_out(self):
        control = report(result('a.png', 'failed', 5.0))
        within = summary.markdown_summary(report(result('a.png', 'failed', 5.0)), 'b', 'c',
                                          control=control)
        above = summary.markdown_summary(report(result('a.png', 'failed', 6.0)), 'b', 'c',
                                         control=control)
        self.assertNotIn('Start here', within)
        self.assertIn('No screen stands out from the noise', within)
        self.assertIn('Start here', above)

    def test_no_promise_of_two_artifacts_when_one_is_skipped(self):
        control = report(result('a.png', 'failed', 5.0))
        within = summary.markdown_summary(report(result('a.png', 'failed', 5.0)), 'b', 'c',
                                          control=control)
        self.assertNotIn('Two artifacts', within)
        self.assertNotIn('`ui-image-differences-above-noise`', within)
        self.assertIn('`ui-image-differences`', within)

    def test_no_noise_claims_without_a_control_ui_test_run(self):
        text = summary.markdown_summary(report(result('a.png', 'failed', 6.0)), 'b', 'c')
        self.assertNotIn('above-noise', text)
        self.assertNotIn('Start here', text)
        self.assertIn('There was no control UI test run', text)

    def test_no_composites_promised_without_pillow(self):
        with mock.patch.object(summary, 'Image', None):
            text = summary.markdown_summary(report(result('a.png', 'failed', 6.0)), 'b', 'c')
        self.assertNotIn('-compare.png` showing', text)
        self.assertIn('Pillow is not installed', text)


@unittest.skipIf(summary.Image is None, 'Pillow is not installed')
class CompositeTest(unittest.TestCase):
    # Images are built and decoded in memory: unit tests do not write files
    # (.github/unit-tests.md, "Filesystem access").
    MISSING = (None, None)

    def image(self, size=(20, 10), color=(30, 30, 30)):
        return summary.Image.new('RGB', size, color), None

    def test_one_level_red_and_blue_changes_are_marked(self):
        candidate = summary.Image.new('RGB', (20, 10), (30, 30, 30))
        candidate.putpixel((1, 1), (31, 30, 30))
        candidate.putpixel((2, 2), (30, 30, 31))
        composite = summary.composite_image(self.image(), (candidate, None))
        difference_x = 2 * (20 + summary.PANEL_GAP)
        top = summary.LABEL_HEIGHT
        self.assertEqual(composite.getpixel((difference_x + 1, top + 1)), (255, 0, 0))
        self.assertEqual(composite.getpixel((difference_x + 2, top + 2)), (255, 0, 0))
        self.assertNotEqual(composite.getpixel((difference_x + 3, top + 3)), (255, 0, 0))

    def test_alpha_only_changes_are_marked(self):
        baseline = summary.Image.new('RGBA', (20, 10), (30, 30, 30, 255))
        candidate = baseline.copy()
        candidate.putpixel((1, 1), (30, 30, 30, 254))
        composite = summary.composite_image((baseline, None), (candidate, None))
        difference_x = 2 * (20 + summary.PANEL_GAP)
        top = summary.LABEL_HEIGHT
        self.assertEqual(composite.mode, 'RGB')
        self.assertEqual(composite.getpixel((difference_x + 1, top + 1)), (255, 0, 0))
        self.assertNotEqual(composite.getpixel((difference_x + 2, top + 2)), (255, 0, 0))

    def test_missing_resized_and_unreadable_images_still_get_a_composite(self):
        grey = (200, 200, 200)
        candidate_x = 20 + summary.PANEL_GAP
        top = summary.LABEL_HEIGHT

        missing = summary.composite_image(self.image(), self.MISSING)
        self.assertEqual(missing.size, (3 * 20 + 2 * summary.PANEL_GAP, 10 + top))
        self.assertEqual(missing.getpixel((candidate_x + 19, top + 9)), grey)
        self.assertIsNotNone(summary.composite_image(self.MISSING, self.image()))

        resized = summary.composite_image(self.image(), self.image((30, 15)))
        self.assertEqual(resized.size, (20 + 30 + 30 + 2 * summary.PANEL_GAP, 15 + top))

        broken = summary.load_image(io.BytesIO(b'not an image'))
        self.assertIsNone(broken[0])
        self.assertTrue(broken[1])
        self.assertIsNotNone(summary.composite_image(self.image(), broken))
        self.assertIsNotNone(summary.composite_image(broken, broken))

    def test_load_image_decodes_a_png(self):
        data = io.BytesIO()
        summary.Image.new('RGBA', (4, 3), (1, 2, 3, 255)).save(data, 'PNG')
        data.seek(0)
        image, error = summary.load_image(data)
        self.assertIsNone(error)
        self.assertEqual((image.mode, image.size, image.getpixel((0, 0))), ('RGBA', (4, 3), (1, 2, 3, 255)))

    def test_no_composite_when_neither_image_exists(self):
        self.assertIsNone(summary.composite_image(self.MISSING, self.MISSING))


if __name__ == '__main__':
    unittest.main()
