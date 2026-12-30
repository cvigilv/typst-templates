# typst-templates

Personal collection of Typst templates.

## Quick start (one-time project initialization)

Update [me.json](me.json) once with your current affiliation and contact info. Then inside any project folder, clone this repo and run `make manuscript` to create a prefilled paper (with today's date) and remove the cloned template repo automatically:

```bash
# Default: clone inside your paper folder, initialize into parent (..), and delete typst-templates/
git clone <repo-url> typst-templates
make -C typst-templates manuscript

# Or clone straight into paper/ and initialize in place
git clone <repo-url> paper
make -C paper manuscript OUT=.
```

Optional Make variables: `OUT=..` (default), `TITLE="..."`, `SHORT_TITLE="..."`, `COLUMNS=1|2`, `DATE="..."`, `CLEANUP=0` (keep template repo).

## Templates

- [`manuscript/`](manuscript/): Research manuscript template supporting two-column IEEE + 2010s PLOS Computational Biology layout and single-column modern PLOS layout with left padding, JSON coauthor header ingestion, ruled pseudocode, and single-column, double-column, and full-page floats.
