# Document Page Span Index

Parse a section-to-page index and flag overlaps or pages with no assignment.

![Sample run from Document Page Span Index](docs/demo.webp)

## Run

Install PowerShell 7 or newer. Run these commands from the repository root.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Replace `sample.json` with a JSON file following the same structure. The app prints a JSON report to standard output.

Spans use one-based pages and inclusive ranges, such as 1-4, 9. Repeated numbers inside one section count once. Documents with up to 10,000 pages are supported.

The report includes both individual unassigned pages and compact inclusive ranges. PowerShell 7.5 or newer preserves date-shaped section titles as text.

## Verify

Run `python check.py` with Python 3.11 or newer after the build step when applicable. The check verifies the bundled scenario and confirms that an invalid input returns an error.
