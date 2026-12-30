// Research Manuscript Template
// Combines IEEE simplicity (uncluttered black-and-white layout, ruled algorithms,
// numeric citations) with 2010s PLOS Computational Biology two-column typography
// (left-aligned sans-serif header block, numbered superscript affiliations,
// bold sans-serif section headings and caption lead-ins).

#let _default-serif = ("STIX Two Text", "Libertinus Serif")
#let _default-sans = ("PT Sans",)
#let _default-math = ("STIX Two Math", "New Computer Modern Math")
#let _default-mono = ("DejaVu Sans Mono", "PT Mono")

// Public default font stacks (exported for user scripts and inline figures)
#let serif-font = _default-serif
#let sans-font = _default-sans
#let math-font = _default-math
#let mono-font = _default-mono

// Shared theme state so standalone helpers (like `algorithm`) inherit fonts
// configured in `manuscript(...)`.
#let _theme = state("manuscript-theme", (
  heading-font: _default-sans,
  mono-font: _default-mono,
))

// Internal marker used to route full-page figures and tables through a parent-scoped float.
#let _full-page-tag = metadata("manuscript-full-page")
#let _full-page-rotated-tag = metadata("manuscript-full-page-rotated")

// ---------------------------------------------------------------------------
// Author / affiliation JSON parsing
// ---------------------------------------------------------------------------

#let _author-name(a) = {
  if "name" in a and a.name != none {
    a.name
  } else {
    let parts = ()
    if "given" in a and a.given != none { parts.push(a.given) }
    if "family" in a and a.family != none { parts.push(a.family) }
    parts.join(" ")
  }
}

#let _author-initials(name) = {
  let words = name.split(" ").filter(w => w.len() > 0)
  words.map(w => upper(w.clusters().first())).join("")
}

// Normalizes either a dict `{ authors: [...], affiliations: {...} }` or a plain
// list of author dicts into resolved authors, ordered unique affiliations,
// corresponding contacts, and unique footnotes.
#let _resolve-metadata(data) = {
  let raw-authors = if type(data) == array {
    data
  } else if type(data) == dictionary and "authors" in data {
    data.authors
  } else {
    ()
  }

  let affil-lookup = if (
    type(data) == dictionary
      and "affiliations" in data
      and type(data.affiliations) == dictionary
  ) {
    data.affiliations
  } else {
    (:)
  }

  let affil-list = ()
  let affil-index = (:) // text -> 1-based index
  let note-list = ()
  let note-index = (:) // text -> 0-based symbol index
  let note-symbols = ("†", "‡", "§", "‖", "#")
  let has-equal = false
  let corresponding = ()
  let resolved-authors = ()

  for a in raw-authors {
    let name = _author-name(a)
    let raw-affils = if "affiliations" in a and a.affiliations != none {
      if type(a.affiliations) == array { a.affiliations } else { (a.affiliations,) }
    } else if "affiliation" in a and a.affiliation != none {
      if type(a.affiliation) == array { a.affiliation } else { (a.affiliation,) }
    } else {
      ()
    }

    let nums = ()
    for key in raw-affils {
      let key-str = str(key)
      let text = if key-str in affil-lookup { affil-lookup.at(key-str) } else { key-str }
      if text not in affil-index {
        affil-list.push(text)
        affil-index.insert(text, affil-list.len())
      }
      let idx = affil-index.at(text)
      if idx not in nums {
        nums.push(idx)
      }
    }

    let is-corr = "corresponding" in a and a.corresponding == true
    let is-eq = "equal_contribution" in a and a.equal_contribution == true
    if is-eq { has-equal = true }

    let email = if "email" in a and a.email != none { a.email } else { none }
    if is-corr and email != none {
      corresponding.push((name: name, initials: _author-initials(name), email: email))
    }

    let note-sym = none
    if "note" in a and a.note != none and a.note != "" {
      let note-text = a.note
      if note-text not in note-index {
        note-index.insert(note-text, note-list.len())
        note-list.push(note-text)
      }
      let n-idx = note-index.at(note-text)
      note-sym = if n-idx < note-symbols.len() {
        note-symbols.at(n-idx)
      } else {
        str(n-idx + 1)
      }
    }

    let orcid = if "orcid" in a and a.orcid != none and a.orcid != "" {
      a.orcid
    } else {
      none
    }

    resolved-authors.push((
      name: name,
      affiliations: nums,
      corresponding: is-corr,
      equal: is-eq,
      note-sym: note-sym,
      orcid: orcid,
    ))
  }

  let notes = note-list.enumerate().map(((i, txt)) => (
    sym: if i < note-symbols.len() { note-symbols.at(i) } else { str(i + 1) },
    text: txt,
  ))

  (
    authors: resolved-authors,
    affiliations: affil-list,
    has-equal: has-equal,
    corresponding: corresponding,
    notes: notes,
  )
}

// ---------------------------------------------------------------------------
// Public helpers: Pseudocode & Full-Page Floats
// ---------------------------------------------------------------------------

/// Bold pseudocode keyword helper (e.g., `#kw[for]`, `#kw[if]`, `#kw[return]`).
#let kw(body) = strong(body)

/// Inline right-aligned muted comment helper for pseudocode lines.
#let cmt(body) = {
  h(1fr)
  text(fill: luma(105), style: "italic", size: 0.92em)[#sym.slash#sym.slash #body]
}

/// IEEE-style ruled pseudocode block.
/// Defaults to single-column placement with sans-serif text; pass `mono: true`
/// for monospace text or `scope: "parent"` for double-column width.
/// Attach a label (`<alg:name>`) directly after calling `#algorithm(...)` to cross-reference it.
#let algorithm(
  title: none,
  input: none,
  output: none,
  placement: auto,
  scope: "column",
  numbered: true,
  mono: false,
  lines,
) = {
  let body-size = if mono { 7.5pt } else { 8.1pt }
  figure(
    kind: "algorithm",
    supplement: [Algorithm],
    placement: placement,
    scope: scope,
    caption: none,
    context {
      let th = _theme.get()
      let body-font = if mono { th.mono-font } else { th.heading-font }
      set align(left)
      set par(first-line-indent: 0pt, justify: false, leading: 0.45em)
      set text(font: body-font, size: body-size)

      block(width: 100%, breakable: false, {
        // Top rule and IEEE-style numbered algorithm header
        block(
          width: 100%,
          inset: (top: 3.5pt, bottom: 3.5pt),
          stroke: (top: 1pt + black, bottom: 0.5pt + black),
          {
            let num = counter(figure.where(kind: "algorithm")).display("1")
            text(font: th.heading-font, size: 8.5pt)[
              *Algorithm #num.* #if title != none { title }
            ]
          },
        )

        block(
          width: 100%,
          inset: (top: 4pt, bottom: 4.5pt),
          stroke: (bottom: 1pt + black),
          {
            // Optional Input / Output header
            if input != none or output != none {
              block(inset: (bottom: 4pt), {
                if input != none {
                  [*Input:* #input]
                  if output != none { linebreak() }
                }
                if output != none {
                  [*Output:* #output]
                }
              })
            }

            // Pseudocode lines: each entry is either content (indent 0) or `(level, content)`
            let rows = ()
            for (idx, entry) in lines.enumerate() {
              let (level, body) = if (
                type(entry) == array
                  and entry.len() == 2
                  and type(entry.at(0)) == int
              ) {
                (entry.at(0), entry.at(1))
              } else {
                (0, entry)
              }
              if numbered {
                rows.push(
                  align(right, text(font: th.heading-font, size: 7.2pt, fill: luma(90))[#(idx + 1):]),
                )
              }
              rows.push(pad(left: level * 1.15em, body))
            }

            grid(
              columns: if numbered { (1.5em, 1fr) } else { (1fr,) },
              column-gutter: 0.5em,
              row-gutter: 0.48em,
              align: (right + top, left + top),
              ..rows,
            )
          },
        )
      })
    },
  )
}

/// Full-page figure that floats cleanly onto its own dedicated page while
/// two-column text continues uninterrupted around it.
/// Set `rotated: true` for a landscape plate on a portrait document.
#let full-page-figure(body, caption: none, rotated: false) = figure(
  placement: none,
  kind: image,
  supplement: [Figure],
  caption: caption,
  {
    if rotated { _full-page-rotated-tag } else { _full-page-tag }
    body
  },
)

/// Full-page table that floats cleanly onto its own dedicated page while
/// two-column text continues uninterrupted around it.
/// Set `rotated: true` for a wide landscape table on a portrait document.
#let full-page-table(body, caption: none, rotated: false) = figure(
  placement: none,
  kind: table,
  supplement: [Table],
  caption: caption,
  {
    if rotated { _full-page-rotated-tag } else { _full-page-tag }
    body
  },
)

// ---------------------------------------------------------------------------
// Main Manuscript Show Rule
// ---------------------------------------------------------------------------

#let manuscript(
  title: [Untitled Manuscript],
  short-title: none,
  authors: none,
  abstract: none,
  author-summary: none,
  keywords: (),
  date: none,
  paper: "us-letter",
  columns: 2,
  left-padding: 2in,
  font: _default-serif,
  heading-font: _default-sans,
  math-font: _default-math,
  mono-font: _default-mono,
  numbered-headings: false,
  body,
) = {
  let resolved-short-title = if short-title != none { short-title } else { title }
  let parsed = _resolve-metadata(authors)
  let is-single = columns == 1
  let outer-margin = 0.65in
  let left-margin = if is-single { left-padding } else { outer-margin }
  let outdent = if is-single { left-padding - outer-margin } else { 0pt }

  _theme.update((heading-font: heading-font, mono-font: mono-font))

  // Document PDF metadata
  set document(
    title: if type(title) == str { title } else { none },
    author: parsed.authors.map(a => a.name),
  )

  // Page layout: classic 2-column (default) or modern PLOS single-column with left padding
  set page(
    paper: paper,
    columns: columns,
    margin: (top: 0.72in, bottom: 0.72in, left: left-margin, right: outer-margin),
    header-ascent: 28%,
    footer-descent: 28%,
    header: context {
      if counter(page).get().first() > 1 {
        set text(font: heading-font, size: 7.5pt, fill: luma(90))
        pad(
          left: -outdent,
          block(
            width: 100%,
            inset: (bottom: 3pt),
            stroke: (bottom: 0.35pt + luma(180)),
            grid(
              columns: (1fr, auto),
              align: (left, right),
              resolved-short-title,
              if date != none { date } else { [] },
            ),
          ),
        )
      }
    },
    footer: context {
      set text(font: heading-font, size: 8pt, fill: luma(80))
      pad(left: -outdent, align(center, counter(page).display("1")))
    },
  )
  set std.columns(gutter: 0.24in)

  // Base typography
  set text(
    font: font,
    size: if is-single { 10pt } else { 9.5pt },
    fill: black,
    lang: "en",
  )
  set par(
    justify: true,
    leading: if is-single { 0.58em } else { 0.52em },
    spacing: if is-single { 0.58em } else { 0.52em },
    first-line-indent: 1em,
  )
  show raw: set text(font: mono-font, size: 8.2pt)
  show math.equation: set text(font: math-font)
  show math.equation.where(block: true): set text(size: if is-single { 9.8pt } else { 9.2pt })
  show math.equation.where(block: true): set block(above: 0.7em, below: 0.7em)
  set math.equation(numbering: "(1)")
  show link: set text(fill: black)

  // Section headings: PLOS Comp Biol bold sans-serif, optionally IEEE-numbered
  set heading(
    numbering: if numbered-headings { "1.1." } else { none },
  )
  show heading: set block(sticky: true)
  show heading.where(level: 1): it => {
    set text(font: heading-font, size: 11.5pt, weight: "bold")
    set par(justify: false, first-line-indent: 0pt)
    block(above: 1.25em, below: 0.55em, it)
  }
  show heading.where(level: 2): it => {
    set text(font: heading-font, size: 10pt, weight: "bold")
    set par(justify: false, first-line-indent: 0pt)
    block(above: 1.0em, below: 0.45em, it)
  }
  show heading.where(level: 3): it => {
    set text(font: font, size: if is-single { 10pt } else { 9.5pt }, weight: "bold", style: "italic")
    set par(justify: false, first-line-indent: 0pt)
    block(above: 0.8em, below: 0.35em, it)
  }

  // Figures & tables: PLOS bold caption lead-ins + IEEE booktabs tables
  set figure(gap: 0.65em, placement: auto)
  show figure.where(kind: image): set figure(supplement: [Figure])
  show figure.where(kind: table): set figure(supplement: [Table])
  show figure.where(kind: table): set figure.caption(position: top)

  show figure.caption: it => {
    set align(left)
    set par(first-line-indent: 0pt, justify: true, leading: 0.45em)
    set text(font: heading-font, size: 8.2pt)
    strong[#it.supplement #context it.counter.display(it.numbering).]
    [ ]
    it.body
  }

  // Clean booktabs defaults for tables inside table figures
  show figure.where(kind: table): it => {
    set text(font: heading-font, size: 8.2pt)
    set table(
      stroke: (x, y) => if y == 0 { (top: 1pt + black, bottom: 0.5pt + black) } else { none },
      inset: (x: 4pt, y: 3.5pt),
      align: left + horizon,
    )
    show table: tbl => block(stroke: (bottom: 1pt + black), tbl)
    it
  }

  // Full-page figure and table float routing (preserves labels & numbering).
  // In single-column mode, full-page floats extend into the left padding so
  // wide figures and tables use the full printable page width (PLOS style).
  show figure: it => {
    let first-child = if it.body.has("children") and it.body.children.len() > 0 {
      it.body.children.first()
    } else {
      none
    }
    if first-child == _full-page-tag {
      place(
        top + left,
        scope: "parent",
        float: true,
        pad(
          left: -outdent,
          block(width: 100%, height: 100%, align(center + horizon, it)),
        ),
      )
    } else if first-child == _full-page-rotated-tag {
      place(
        top + left,
        scope: "parent",
        float: true,
        pad(
          left: -outdent,
          layout(avail => {
            block(
              width: avail.width,
              height: avail.height,
              align(
                center + horizon,
                rotate(-90deg, reflow: true, block(width: avail.height, it)),
              ),
            )
          }),
        ),
      )
    } else {
      it
    }
  }

  // -------------------------------------------------------------------------
  // Header Block (PLOS Computational Biology left-aligned layout)
  // -------------------------------------------------------------------------
  place(
    top + left,
    scope: "parent",
    float: true,
    clearance: 1.4em,
    block(width: 100%, {
      set align(left)
      set par(first-line-indent: 0pt, justify: false)
      set super(typographic: false, size: 0.68em, baseline: -0.35em)

      // Title
      text(font: heading-font, size: 17pt, weight: "bold", {
        set par(leading: 0.45em)
        title
      })
      v(0.65em)

      // Author list
      if parsed.authors.len() > 0 {
        text(font: heading-font, size: 9.8pt, weight: "semibold", {
          set par(leading: 0.55em)
          parsed.authors.map(a => {
            let markers = ()
            if a.affiliations.len() > 0 {
              markers.push(a.affiliations.map(str).join(","))
            }
            if a.equal { markers.push("¶") }
            if a.note-sym != none { markers.push(a.note-sym) }
            if a.corresponding { markers.push("*") }
            let sup-content = if markers.len() > 0 {
              super(text(weight: "regular", markers.join(",")))
            } else {
              []
            }
            let display-name = if a.orcid != none {
              link("https://orcid.org/" + a.orcid, a.name)
            } else {
              a.name
            }
            box[#display-name#sup-content]
          }).join[, ]
        })
        v(0.55em)
      }

      // Affiliations
      if parsed.affiliations.len() > 0 {
        set text(font: heading-font, size: 8.2pt, fill: luma(35))
        set par(leading: 0.42em, spacing: 0.25em)
        for (idx, affil) in parsed.affiliations.enumerate() {
          [#super[*#(idx + 1)*] #affil]
          if idx < parsed.affiliations.len() - 1 { linebreak() }
        }
        v(0.45em)
      }

      // Author footnotes (equal contribution, current addresses, corresponding email)
      let footer-lines = ()
      if parsed.has-equal {
        footer-lines.push([#super[¶] These authors contributed equally to this work.])
      }
      for n in parsed.notes {
        footer-lines.push([#super[#n.sym] #n.text])
      }
      if parsed.corresponding.len() > 0 {
        let emails = if parsed.corresponding.len() == 1 {
          let c = parsed.corresponding.first()
          link("mailto:" + c.email, c.email)
        } else {
          parsed.corresponding
            .map(c => [#link("mailto:" + c.email, c.email) (#c.initials)])
            .join[; ]
        }
        footer-lines.push([#super[\*] E-mail: #emails])
      }

      if footer-lines.len() > 0 {
        set text(font: heading-font, size: 8pt, fill: luma(45))
        set par(leading: 0.42em)
        footer-lines.join(linebreak())
        v(0.55em)
      }

      line(length: 100%, stroke: 0.5pt + black)

      // Abstract
      if abstract != none {
        v(0.55em)
        text(font: heading-font, size: 10.5pt, weight: "bold")[Abstract]
        v(0.35em)
        {
          set par(justify: true, leading: 0.54em, first-line-indent: 0pt)
          set text(font: font, size: if is-single { 9.5pt } else { 9pt })
          abstract
        }
      }

      // Optional PLOS-style Author Summary
      if author-summary != none {
        v(0.55em)
        text(font: heading-font, size: 10pt, weight: "bold")[Author Summary]
        v(0.3em)
        {
          set par(justify: true, leading: 0.54em, first-line-indent: 0pt)
          set text(font: font, size: if is-single { 9.5pt } else { 9pt })
          author-summary
        }
      }

      // Optional keywords line
      if keywords.len() > 0 {
        v(0.45em)
        text(font: heading-font, size: 8.2pt)[
          *Keywords:* #keywords.join(", ")
        ]
      }

      v(0.55em)
      line(length: 100%, stroke: 0.75pt + black)
    }),
  )

  // Bibliography defaults (call `#bibliography("references.bib")` in main.typ)
  set bibliography(title: [References], style: "ieee")
  show bibliography: it => {
    set text(size: 8.3pt)
    set par(leading: 0.45em, spacing: 0.45em, first-line-indent: 0pt)
    it
  }

  // Main two-column manuscript body
  body
}
