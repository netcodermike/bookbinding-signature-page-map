# Bookbinding Signature Page Map

Map a book into saddle-stitch signatures with paired printer pages and explicit padding blanks.

![Sample run from Bookbinding Signature Page Map](docs/demo.webp)

## Run

Install PowerShell 7.4 or newer. Run these commands from the repository root.

```sh
pwsh -NoProfile -File app.ps1 sample.json
```

Replace `sample.json` with a JSON file following the same structure. The app prints a JSON report to standard output.

Provide a content page count and a maximum signature size in multiples of four. The final signature uses only as many sheets as needed. Every sheet lists the left and right page from that side of the sheet. The sheet list begins with the outside sheet and works inward. Null means a deliberate blank. Check printer orientation using an inexpensive fold proof before printing the full run.

## Verify

Run `python check.py` with Python 3.11 or newer after the build step when applicable. The check verifies the bundled scenario and confirms that an invalid input returns an error.
