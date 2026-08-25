#!/usr/bin/env python3
#
# Copyright (C) 2026 Victron Energy B.V.
# See LICENSE.txt for license information.
#
'''
Summarize the JSON results written by "uicompare --headless --output <file>".

A raw difference count means nothing on its own, because two UI test runs of the *same* build do
not produce identical images. Pass --control-results with the comparison of two same-build UI test
runs and the summary reports that noise floor next to the result, and marks any screen whose
difference is within the noise as not distinguishable from it.

A Markdown summary is written to stdout, which the UI test workflow appends to the GitHub job
summary. If --differences-dir is given, the baseline and candidate images of the screens that
differ are also copied into that directory (the worst --max-differences of them), so that a CI job
only has to upload the screens that actually changed instead of the whole image set. Any screens
left out are reported in the summary.
'''

import os
import json
import shutil
import sys
import argparse

try:
    from PIL import Image, ImageChops, ImageDraw
except ImportError:
    # Pillow is optional, but its absence must be visible: without it the artifacts contain the
    # baseline and candidate images and no composite, which is easy to mistake for "nothing
    # changed" rather than "the composite step did not run". markdown_summary() says so.
    Image = None

# The maximum number of screens to list individually in the summary table.
MAX_LISTED_DIFFERENCES = 50

# The maximum number of screens whose images are copied by --differences-dir, so that the size of
# an uploaded artifact stays bounded when a change affects every screen.
DEFAULT_MAX_COPIED_DIFFERENCES = 200

# UI Compare's status values, and how they are reported here. "failed" is deliberately not
# reported as a failure: this job does not fail on image differences, so calling a screen "failed"
# reads as a broken screen when it only means the two images are not the same.
STATUS_DESCRIPTIONS = [
    ('passed', 'Identical (within the error tolerance)'),
    ('failed', 'Differs'),
    ('no_baseline', 'Only in the candidate'),
    ('no_candidate', 'Only in the baseline'),
]

STATUS_LABELS = {
    'passed': 'identical',
    'failed': 'differs',
    'no_baseline': 'only in candidate',
    'no_candidate': 'only in baseline',
}


def noise_floor(control):
    '''Return (differing screen count, total, worst MSE) for a same-build control comparison.'''
    results = control.get('results', [])
    differing = [r for r in results if r.get('status') != 'passed']
    # Take the worst over every comparable screen, including ones within the tolerance, so that
    # variation below it still shows. A missing image or a size mismatch carries UI Compare's
    # maximum error, which would make every real difference look like noise, so skip those.
    worst = max((r.get('mse', 0) for r in results if not is_structural(r)), default=0.0)
    return len(differing), len(results), worst


def is_structural(result):
    '''Return True if the screen could not be compared pixel by pixel: an image is missing, or
    UI Compare reported an error such as a size mismatch.'''
    return result.get('status') in ('no_baseline', 'no_candidate') or bool(result.get('error'))


def significant_names(report, control):
    '''Return the names of the differing screens that stand out from the same-build noise.

    A screen is reviewed first if it differs by more than two UI test runs of one unchanged build
    do. A screen that could not be compared (see is_structural()) counts unless the control had the
    same problem with it, which would make that structural too.

    With no control comparison there is nothing to calibrate against, so every difference counts.
    '''
    differing = [r for r in report.get('results', []) if r.get('status') != 'passed']
    if control is None:
        return {r['file_name'] for r in differing}

    # Each screen is judged against its own run-to-run variation, not the worst of any screen.
    control_mse = {r['file_name']: r.get('mse', 0) for r in control.get('results', [])
                   if not is_structural(r)}
    # Match on the status and error too, so that a different problem with the same screen is not
    # excused.
    control_structural = {
        (r['file_name'], r.get('status'), r.get('error', ''))
        for r in control.get('results', []) if is_structural(r)
    }
    names = set()
    for r in differing:
        if is_structural(r):
            if (r['file_name'], r.get('status'), r.get('error', '')) not in control_structural:
                names.add(r['file_name'])
        elif r.get('mse', 0) > control_mse.get(r['file_name'], 0.0):
            names.add(r['file_name'])
    return names


def sorted_differences(report, control=None):
    '''Return the screens that are not identical, most interesting first.

    Screens that stand out from the noise come first — those are the ones worth looking at. Within
    each group, screens that could not be compared come before rendering differences, and the rest
    are ordered by decreasing error.
    '''
    significant = significant_names(report, control)
    return sorted(
        (r for r in report.get('results', []) if r.get('status') != 'passed'),
        key=lambda r: (r['file_name'] not in significant,
                       not is_structural(r),
                       -r.get('mse', 0)),
    )


# Panel labels for the side-by-side composite, in order.
COMPOSITE_LABELS = ('baseline', 'candidate', 'difference')
LABEL_HEIGHT = 18
PANEL_GAP = 6


def placeholder_panel(size, text):
    '''Return a grey panel of the given size with text on it, for a panel that cannot be drawn.'''
    panel = Image.new('RGB', size, (200, 200, 200))
    ImageDraw.Draw(panel).text((8, 8), text, fill=(0, 0, 0))
    return panel


def load_image(source):
    '''Return (image, None), (None, None) if the file does not exist, or (None, reason) if it
    cannot be decoded. The source is a path or a file object.'''
    if isinstance(source, str) and not os.path.isfile(source):
        return None, None
    try:
        # Close the file once decoded; a UI test run can have hundreds of differing screens.
        with Image.open(source) as image:
            # Keep alpha: UI Compare counts it in the error.
            return image.convert('RGBA'), None
    except (OSError, ValueError) as error:
        return None, str(error)[:60]


def write_composite(baseline_path, candidate_path, destination):
    '''Write the composite_image() of two capture files. Returns True if it was written.'''
    if Image is None:
        return False
    composite = composite_image(load_image(baseline_path), load_image(candidate_path))
    if composite is None:
        return False
    composite.save(destination)
    return True


def composite_image(baseline_result, candidate_result):
    '''Return a single "baseline | candidate | difference" image, so that a reviewer can see what
    changed without opening and flicking between two files. Each argument is a load_image() result.

    The difference panel shows the candidate dimmed, with every differing pixel painted red. A
    screen that is missing on one side, or whose two images differ in size, gets a grey panel
    saying so in place of what cannot be drawn.
    Returns None if neither image exists.
    '''
    baseline, baseline_error = baseline_result
    candidate, candidate_error = candidate_result
    if baseline is None and candidate is None and not (baseline_error or candidate_error):
        return None

    # Size the placeholders like the image that could be read, or a fixed size if neither could.
    size = (baseline or candidate).size if (baseline or candidate) else (480, 272)
    if baseline_error or candidate_error:
        # Show what could be read; a broken image must not stop the other screens' composites.
        if baseline is None:
            baseline = placeholder_panel(size, f'unreadable:\n{baseline_error or "missing"}')
        if candidate is None:
            candidate = placeholder_panel(size, f'unreadable:\n{candidate_error or "missing"}')
        difference = placeholder_panel(size, 'no difference:\nan image could not be read')
    elif baseline is None:
        baseline = placeholder_panel(size, 'missing:\nonly in the candidate')
        difference = placeholder_panel(size, 'no difference:\nonly in the candidate')
    elif candidate is None:
        candidate = placeholder_panel(size, 'missing:\nonly in the baseline')
        difference = placeholder_panel(size, 'no difference:\nonly in the baseline')
    elif baseline.size != candidate.size:
        difference = placeholder_panel(
            candidate.size,
            f'no difference:\nsize changed from\n{baseline.width}x{baseline.height} '
            f'to {candidate.width}x{candidate.height}')
    else:
        # Paint the differing pixels red over a dimmed copy of the candidate.
        difference = Image.eval(candidate.convert('RGB'), lambda v: 60 + v // 4)
        # Mark a pixel if any channel differs, alpha included, as UI Compare does. Converting to
        # luminance first would round small red or blue differences down to zero.
        bands = ImageChops.difference(baseline.convert('RGBA'), candidate.convert('RGBA')).split()
        mask = bands[0]
        for band in bands[1:]:
            mask = ImageChops.lighter(mask, band)
        mask = mask.point(lambda v: 255 if v else 0)
        difference.paste(Image.new('RGB', candidate.size, (255, 0, 0)), (0, 0), mask)

    # The panels are shown without alpha.
    panels = tuple(panel.convert('RGB') for panel in (baseline, candidate, difference))
    width = sum(p.width for p in panels) + PANEL_GAP * (len(panels) - 1)
    height = max(p.height for p in panels)
    composite = Image.new('RGB', (width, height + LABEL_HEIGHT), (255, 255, 255))
    draw = ImageDraw.Draw(composite)
    x = 0
    for panel, label in zip(panels, COMPOSITE_LABELS):
        composite.paste(panel, (x, LABEL_HEIGHT))
        draw.text((x + 4, 4), label, fill=(0, 0, 0))
        x += panel.width + PANEL_GAP
    return composite


def copy_difference_images(results, baseline_dir, candidate_dir, differences_dir):
    '''Copy the baseline and candidate image of each differing screen into differences_dir, and
    write a side-by-side composite of the two with the difference highlighted.'''
    for result in results:
        file_name = result['file_name']
        name, extension = os.path.splitext(file_name)
        os.makedirs(differences_dir, exist_ok=True)
        for source_dir, suffix in ((baseline_dir, 'baseline'), (candidate_dir, 'candidate')):
            source = os.path.join(source_dir, file_name)
            if not os.path.isfile(source):
                continue
            destination = os.path.join(differences_dir, f'{name}-{suffix}{extension}')
            shutil.copyfile(source, destination)
        write_composite(os.path.join(baseline_dir, file_name),
                        os.path.join(candidate_dir, file_name),
                        os.path.join(differences_dir, f'{name}-compare{extension}'))


def markdown_summary(report, baseline_label, candidate_label, copied_count=None, control=None):
    '''Return a Markdown report of the comparison results.'''
    summary = report.get('summary', {})
    differences = sorted_differences(report, control)
    significant = significant_names(report, control)

    lines = ['## UI image comparison', '']
    lines.append(
        f'Compared {summary.get("total", 0)} screens of `{candidate_label}` (candidate) against '
        f'`{baseline_label}` (baseline), with an MSE error tolerance of '
        f'{report.get("error_tolerance", "?")}.'
    )
    lines.append('')

    if control is not None:
        control_count, control_total, control_worst = noise_floor(control)
        lines.append(
            f'**Noise floor:** two UI test runs of the baseline build, with no code change between '
            f'them, differed on **{control_count} of {control_total}** screens '
            f'(worst MSE {control_worst:.2f}). Each screen below is compared with its own '
            'difference in those two UI test runs; a screen that did not vary there counts as changed.'
        )
        lines.append('')
    lines.append('| Result | Screens |')
    lines.append('| --- | ---: |')
    for key, description in STATUS_DESCRIPTIONS:
        lines.append(f'| {description} | {summary.get(key, 0)} |')
    lines.append('')

    if not differences:
        lines.append('No differences were found.')
        return '\n'.join(lines) + '\n'

    lines.append(
        'The screens below are not identical. This is expected if the pull request intentionally '
        'changes the UI; review the uploaded images to confirm that only the intended screens '
        'changed.'
    )
    lines.append('')
    if control is not None:
        lines.append(
            f'**{len(significant)} of {len(differences)}** differing screens are larger than the '
            'noise floor. Review those first; the rest are no larger than the variation one control '
            'UI test run showed, which is a guide rather than a bound.'
        )
        lines.append('')
    # Promise composites only when Pillow could build them.
    if Image is not None:
        lines.append(
            'The images are in the artifacts listed below, each screen as a `<screen>-compare.png` '
            'showing **baseline | candidate | difference** side by side with the changed pixels in '
            'red, plus the originals. A screen that is missing on one side, or changed size, shows a '
            'grey panel saying so where an image or the difference cannot be drawn:'
        )
    else:
        lines.append('The images are in the artifacts listed below, as the baseline and candidate '
                     'originals of each screen:')
    lines.append('')
    # Name the above-noise artifact only when it holds something; the workflow skips it otherwise.
    # Without a control UI test run there is no noise floor, so every differing screen counts.
    if control is None:
        lines.append('* `ui-image-differences` - every differing screen. There was no control UI '
                     'test run, so there is no noise floor to filter them by.')
    else:
        if significant:
            lines.append(
                '* `ui-image-differences-above-noise` - only the screens that stand out from the '
                'noise. Start here.'
            )
        else:
            lines.append('* No screen stands out from the noise, so there is no above-noise artifact.')
        lines.append('* `ui-image-differences` - every differing screen, including the ones within '
                     'the noise.')
    lines.append('')
    lines.append(
        'GitHub does not render images embedded in a job summary, so they cannot be shown inline '
        'here.'
    )
    lines.append('')
    if Image is None:
        lines.append(
            '> [!WARNING]'
        )
        lines.append(
            '> Pillow is not installed, so the `-compare.png` composites were **not** generated. '
            'The artifacts hold the baseline and candidate images only.'
        )
        lines.append('')
    lines.append('| Screen | Status | Mean squared error |')
    lines.append('| --- | --- | ---: |')
    for result in differences[:MAX_LISTED_DIFFERENCES]:
        # The MSE is only meaningful if both images were present and could be compared.
        status = result.get('status', '?')
        mse = result.get('mse', 0)
        if is_structural(result):
            error = result.get('error') or '-'
        else:
            error = f'{mse:.2f}'
        # A difference no larger than this screen's own same-build difference cannot be told apart
        # from the noise, so say so rather than presenting it as a change.
        if control is not None and result['file_name'] not in significant:
            error += ' (within noise)'
        lines.append(f'| {result["file_name"]} | {STATUS_LABELS.get(status, status)} | {error} |')
    if len(differences) > MAX_LISTED_DIFFERENCES:
        lines.append('')
        lines.append(f'...and {len(differences) - MAX_LISTED_DIFFERENCES} more.')
    if copied_count is not None and copied_count < len(differences):
        remaining = len(differences) - copied_count
        lines.append('')
        lines.append(
            f'Note: only the first {copied_count} of these screens were collected for review; '
            f'the images of the other {remaining} were not collected.'
        )
    return '\n'.join(lines) + '\n'


if __name__ == '__main__':
    parser = argparse.ArgumentParser(
        prog='ui_comparison_summary',
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
    )
    parser.add_argument('results', help='The JSON file written by "uicompare --output"')
    parser.add_argument('--baseline-label', default='baseline', help='Name of the baseline revision')
    parser.add_argument('--candidate-label', default='candidate', help='Name of the candidate revision')
    parser.add_argument('--baseline-dir', default='image-captures-baseline', help='The baseline image directory')
    parser.add_argument('--candidate-dir', default='image-captures-candidate', help='The candidate image directory')
    parser.add_argument('--differences-dir', help='If set, copy the images of each differing screen into this directory')
    parser.add_argument('--above-noise-dir',
                        help='If set, copy the images of only the screens that exceed the noise floor into this directory')
    parser.add_argument('--control-results',
                        help='The JSON results of comparing two same-build UI test runs, used to report the noise floor')
    parser.add_argument('--max-differences', type=int, default=DEFAULT_MAX_COPIED_DIFFERENCES,
                        help=f'The maximum number of screens to copy into --differences-dir. Default: {DEFAULT_MAX_COPIED_DIFFERENCES}')
    args = parser.parse_args()

    with open(args.results, encoding='utf-8') as results_file:
        report = json.load(results_file)

    control = None
    if args.control_results and not os.path.isfile(args.control_results):
        sys.exit(f'Error: the control results file {args.control_results} does not exist')
    if args.control_results:
        with open(args.control_results, encoding='utf-8') as control_file:
            control = json.load(control_file)

    copied_count = None
    if args.differences_dir:
        # Copy in the same order as they are listed, so that a truncated set is the most useful one.
        differences = sorted_differences(report, control)[:max(args.max_differences, 0)]
        copied_count = len(differences)
        copy_difference_images(
            differences, args.baseline_dir, args.candidate_dir, args.differences_dir)

    if args.above_noise_dir:
        significant = significant_names(report, control)
        worth_reviewing = [r for r in sorted_differences(report, control)
                           if r['file_name'] in significant][:max(args.max_differences, 0)]
        copy_difference_images(
            worth_reviewing, args.baseline_dir, args.candidate_dir, args.above_noise_dir)

    print(markdown_summary(report, args.baseline_label, args.candidate_label, copied_count, control),
          end='')
