# Research manuscript template

Two-column Typst manuscript template combining IEEE black-and-white restraint (plain rules, numeric citations, ruled algorithms) with 2010s PLOS Computational Biology layout (left-aligned sans-serif header, numbered superscript affiliations, bold sans-serif headings and captions).

## Quick start

Compile the example manuscript from this directory:

```bash
typst compile main.typ
```

To start a new paper, copy `template.typ`, `authors.json`, `references.bib`, and `main.typ` into your project directory (or import `template.typ` directly from this repository).

A formula-heavy Hyperdimensional Computing example lives in `examples/hdc/` and demonstrates theorem/proof blocks, multi-line derivations, and importing `template.typ` from a subdirectory:

```bash
typst compile --root . manuscript/examples/hdc/main.typ
```

## Paper metadata and coauthor JSON

Pass paper-level metadata (`title`, `short-title`, `date`, `keywords`, `abstract`, `author-summary`) directly to `manuscript.with(...)`, and load coauthors and affiliations from `authors.json`:

```typst
#show: manuscript.with(
  title: "Your Paper Title",
  short-title: "Running Header Title",
  date: "December 2026",
  keywords: ("keyword one", "keyword two"),
  authors: json("authors.json"),
  columns: 2,              // set to 1 for modern PLOS single-column with left padding
  left-padding: 2in,       // left margin used when columns: 1
  font: "STIX Two Text",   // body font (e.g. "PT Serif", "Libertinus Serif", "EB Garamond")
  heading-font: "PT Sans", // title, authors, headings, captions, tables, pseudocode
  abstract: [...],
)
```

`authors.json` holds only `affiliations` and `authors` (or a plain array of author objects):

```json
{
  "affiliations": {
    "mit-csb": "Department of Computational and Systems Biology, MIT, Cambridge, MA, USA",
    "broad": "Broad Institute of MIT and Harvard, Cambridge, MA, USA"
  },
  "authors": [
    {
      "name": "Elena M. Vasquez",
      "affiliations": ["mit-csb", "broad"],
      "equal_contribution": true,
      "corresponding": true,
      "email": "evasquez@mit.edu",
      "orcid": "0000-0002-1825-0097"
    }
  ]
}
```

How author resolution works:

- Affiliations are deduplicated and numbered in order of first appearance in `authors`. Reordering authors renumbers affiliations automatically.
- Unused keys in `affiliations` are omitted, so you can keep a shared collaborator lookup table.
- Inline affiliation strings inside an author's `affiliations` list work without an entry in the top-level `affiliations` map.
- Author names accept either `name` or separate `given` and `family` fields.
- Supported optional author fields: `corresponding` (`*` + E-mail line), `email`, `equal_contribution` (`¶` footnote), `note` (deduplicated symbol footnote such as current address), and `orcid` (links the author name to `orcid.org`).

## Supported floats and blocks

| Element | Usage |
| --- | --- |
| Single-column figure | `#figure(placement: auto, caption: [...], image("fig.pdf", width: 100%)) <fig:id>` |
| Single-column table | `#figure(placement: auto, caption: [...], table(columns: ..., table.header(...), ...)) <tab:id>` |
| Single-column pseudocode | `#algorithm(title: [...], input: [...], output: [...], (lines...)) <alg:id>` |
| Double-column figure | `#figure(placement: top, scope: "parent", caption: [...], ...) <fig:id>` |
| Double-column table | `#figure(placement: top, scope: "parent", caption: [...], table(...)) <tab:id>` |
| Full-page figure | `#full-page-figure(caption: [...], ...) <fig:id>` |
| Full-page table | `#full-page-table(caption: [...], table(...)) <tab:id>` |

Notes:

- Pass `rotated: true` to `full-page-figure` or `full-page-table` for a landscape plate on a portrait document.
- Full-page floats take their own dedicated page while two-column prose flows continuously around them, and preserve native `@fig:...` and `@tab:...` cross-references.
- Pass `scope: "parent"` to `#algorithm(...)` for double-column width, or `mono: true` to switch from the default sans-serif pseudocode font to monospace. Indent lines with `(level, [content])`, bold keywords with `#kw[for]`, and add right-aligned comments with `#cmt[note]`.
- Pass `columns: 1` for modern PLOS Computational Biology single-column layout with wide left padding (`left-padding: 2in` by default). Body text and standard floats sit in the indented column, while running headers and full-page floats expand across the full page width.
- Change typography directly in `manuscript.with(...)` via `font`, `heading-font`, `math-font`, and `mono-font`. Standalone `#algorithm(...)` blocks inherit `heading-font` and `mono-font` automatically.
- Pass `numbered-headings: true` to switch from PLOS-style unnumbered headings to IEEE-style numbered headings, or `author-summary: [...]` to include a PLOS Author Summary block.
