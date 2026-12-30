#import "template.typ": manuscript, algorithm, kw, cmt, full-page-figure, full-page-table, sans-font

// Paper metadata goes here; coauthors and affiliations are loaded from JSON.
#show: manuscript.with(
  title: "Scalable Spectral Regularization for Inferring Sparse Regulatory Networks from Single-Cell Perturbation Screens",
  short-title: "Scalable Spectral Regularization for Regulatory Networks",
  date: "December 2026",
  keywords: (
    "gene regulatory networks",
    "spectral regularization",
    "single-cell genomics",
    "sparse inference",
  ),
  authors: json("authors.json"),
  abstract: [
    Inferring directed gene regulatory networks from pooled single-cell perturbation
    screens requires separating direct transcriptional interactions from dense
    indirect cascades under high dropout noise. Existing sparse regression estimators
    ignore the low-rank modular geometry of transcriptional programs, whereas
    spectral decompositions lack edge-level interpretability. Here we combine
    $ell_1$ sparsity with a nuclear-norm spectral penalty in a convex objective
    solved by an accelerated proximal-splitting algorithm. Across four genome-scale
    Perturb-seq benchmarks, the method improves area under the precision-recall
    curve by 14% to 29% over lasso and graphical lasso baselines while reducing
    wall-clock runtime by an order of magnitude on 10,000-gene panels.
  ],
  numbered-headings: false,
  columns: 2,
  left-padding: 2in,
  font: "PT Serif",
  heading-font: "PT Sans",
)

// Helper for crisp inline vector figures in this demo manuscript (replace with
// `#image("path/to/fig.pdf", width: 100%)` in real papers).
#let demo-panel(label, height, body) = block(
  width: 100%,
  height: height,
  stroke: 0.5pt + luma(140),
  inset: 6pt,
  {
    place(top + left, text(font: sans-font, size: 8.5pt, weight: "bold", label))
    align(center + horizon, body)
  },
)

#let bar-chart(values, labels, max-val: 1.0, height: 78pt) = {
  set text(font: sans-font, size: 7pt)
  grid(
    columns: (1fr,) * values.len(),
    column-gutter: 5pt,
    align: bottom + center,
    ..values.enumerate().map(((i, val)) => {
      let bar-h = height * (val / max-val)
      stack(
        dir: ttb,
        spacing: 2pt,
        text(size: 6.8pt)[#val],
        rect(
          width: 70%,
          height: bar-h,
          fill: if i == values.len() - 1 { luma(45) } else { luma(190) },
          stroke: 0.4pt + black,
        ),
        v(1pt),
        labels.at(i),
      )
    }),
  )
}

= Introduction

Pooled single-cell CRISPR perturbation screens such as Perturb-seq measure
transcriptome-wide responses across thousands of genetic knockdowns in a single
experiment @dixit2016perturb @replogle2022mapping. Reconstructing causal gene
regulatory networks from these assays remains difficult because transcriptional
responses mix direct cis- and trans-regulatory edges with broad downstream
pathways and technical dropout noise @pratapa2020benchmarking.

Penalized regression methods, including the lasso @tibshirani1996lasso and
graphical lasso @friedman2008glasso, identify sparse predictor sets for each
target gene independently. When perturbations induce correlated shifts across
co-regulated gene modules, purely elementwise $ell_1$ penalties split weight
arbitrarily across collinear regulators. Conversely, low-rank factorizations
capture shared perturbation modules cleanly but yield dense interaction matrices
that are difficult to validate experimentally.

In this work, we formulate regulatory network recovery as a composite convex
optimization problem that couples elementwise sparsity with spectral
regularization on the residual perturbation response. We derive a proximal
splitting procedure (@alg:spectral) whose per-iteration complexity scales linearly
with the number of active perturbations. We evaluate the method on synthetic
linear-Gaussian cascades and four public single-cell perturbation benchmarks
(@tab:single), comparing accuracy, calibration, and runtime against standard
estimators (@fig:single, @fig:double, and @tab:double). Detailed per-pathway
scores and multi-panel diagnostic profiles appear in @tab:fullpage and
@fig:fullpage.

// ---------------------------------------------------------------------------
// 1. SINGLE-COLUMN TABLE
// ---------------------------------------------------------------------------
#figure(
  placement: bottom,
  caption: [
    *Summary of single-cell perturbation datasets.* All matrices were filtered to
    genes expressed in at least 1% of control cells and normalized by library size
    prior to log1p transformation.
  ],
  table(
    columns: (1.25fr, auto, auto, auto),
    align: (left, right, right, right),
    table.header([*Dataset*], [*Cells*], [*Genes*], [*Targets*]),
    [K562-Ess], [310,385], [8,563], [2,057],
    [RPE1-Ess], [247,914], [8,749], [2,393],
    [K562-GW], [1,989,578], [8,248], [9,866],
    [DC-LPS], [42,180], [3,412], [24],
  ),
) <tab:single>

= Materials and Methods

== Composite Objective

Let $X in RR^(n times p)$ denote the centered single-cell expression matrix across
$n$ cells and $p$ genes, and let $P in {0, 1}^(n times m)$ encode the assigned
perturbation guides across $m$ targeted regulators. We decompose the regulatory
effect matrix into a sparse direct component $B in RR^(m times p)$ and a low-rank
shared cascade component $L in RR^(m times p)$ by minimizing

$ min_(B, L) 1 / (2 n) norm(X - P (B + L))_F^2 + lambda_1 norm(B)_1 + lambda_* norm(L)_*, $ <eq:obj>

where $norm(dot)_1$ denotes the entrywise $ell_1$ norm and $norm(dot)_*$ denotes
the nuclear norm (sum of singular values). Both penalties are convex, so @eq:obj
admits a global optimum without sensitivity to initialization.

== Proximal Spectral-Lasso Solver

Because the smooth quadratic loss in @eq:obj has Lipschitz gradient constant
$gamma = norm(P^top P)_2 / n$, we solve for $(B, L)$ by alternating Nesterov
accelerated proximal updates on $B$ and $L$ (@alg:spectral). Soft-thresholding
$cal(S)_(tau)(dot)$ updates $B$ in $O(m p)$ operations, while truncated singular
value thresholding $cal(D)_(tau)(dot)$ uses randomized range finding with target
rank $r << min(m, p)$, avoiding dense $O(m^2 p)$ decompositions.

// ---------------------------------------------------------------------------
// 2. SINGLE-COLUMN PSEUDOCODE
// ---------------------------------------------------------------------------
#algorithm(
  title: [Accelerated Proximal Spectral-Lasso],
  input: [Expression $X in RR^(n times p)$, design $P in {0,1}^(n times m)$, weights $lambda_1, lambda_* > 0$, rank cap $r$],
  output: [Direct network $B$ and cascade component $L$],
  (
    [Compute Gram matrix $G <- P^top P \/ n$ and $C <- P^top X \/ n$],
    [Set step size $eta <- 1 \/ (2 norm(G)_2)$ and $B^(0), L^(0) <- 0$],
    [Initialize momentum states $tilde(B)^(0) <- 0$, $tilde(L)^(0) <- 0$, $t_0 <- 1$],
    [#kw[for] $k = 0, 1, ..., K - 1$ #kw[do]],
    (1, [$R^(k) <- G (tilde(B)^(k) + tilde(L)^(k)) - C$ #cmt[shared gradient]]),
    (1, [$B^(k+1) <- cal(S)_(eta lambda_1)(tilde(B)^(k) - eta R^(k))$ #cmt[soft-threshold]]),
    (1, [$L^(k+1) <- cal(D)_(eta lambda_*)^(r)(tilde(L)^(k) - eta R^(k))$ #cmt[rank-$r$ SVT]]),
    (1, [$t_(k+1) <- (1 + sqrt(1 + 4 t_k^2)) \/ 2$]),
    (1, [$beta_k <- (t_k - 1) \/ t_(k+1)$]),
    (1, [$tilde(B)^(k+1) <- B^(k+1) + beta_k (B^(k+1) - B^(k))$]),
    (1, [$tilde(L)^(k+1) <- L^(k+1) + beta_k (L^(k+1) - L^(k))$]),
    (1, [#kw[if] $norm(B^(k+1) - B^(k))_F <= epsilon norm(B^(k))_F$ #kw[then]]),
    (2, [#kw[break]]),
    (1, [#kw[end if]]),
    [#kw[end for]],
    [#kw[return] $(B^(k+1), L^(k+1))$],
  ),
) <alg:spectral>

// ---------------------------------------------------------------------------
// 3. SINGLE-COLUMN FIGURE
// ---------------------------------------------------------------------------
#figure(
  placement: top,
  caption: [
    *Convergence of the composite objective on K562-Ess.* Accelerated proximal
    splitting (@alg:spectral, solid curve) reaches a relative duality gap below
    $10^(-4)$ in 42 iterations, compared with 165 iterations for unaccelerated
    proximal gradient descent (dashed curve).
  ],
  block(
    width: 100%,
    stroke: 0.5pt + luma(160),
    inset: (x: 10pt, y: 8pt),
    {
      set text(font: sans-font, size: 7.5pt)
      // Minimal clean vector line plot scaling cleanly across 1-col or 2-col width
      layout(sz => {
        let plot-w = sz.width - 34pt
        box(width: 100%, height: 96pt, {
          // Axes
          place(left + bottom, dx: 24pt, dy: -16pt, line(length: plot-w, stroke: 0.6pt + black))
          place(left + bottom, dx: 24pt, dy: -16pt, line(angle: -90deg, length: 74pt, stroke: 0.6pt + black))
          // Gridlines
          for y-off in (36pt, 56pt, 76pt) {
            place(left + bottom, dx: 24pt, dy: -y-off, line(length: plot-w, stroke: (paint: luma(215), thickness: 0.4pt, dash: "dotted")))
          }
          // Unaccelerated curve (dashed)
          place(
            left + top,
            dx: 26pt,
            dy: 8pt,
            curve(
              stroke: (paint: luma(100), thickness: 1pt, dash: "dashed"),
              curve.move((0pt, 4pt)),
              curve.cubic((plot-w * 0.22, 18pt), (plot-w * 0.46, 36pt), (plot-w * 0.96, 52pt)),
            ),
          )
          // Accelerated curve (solid)
          place(
            left + top,
            dx: 26pt,
            dy: 8pt,
            curve(
              stroke: (paint: black, thickness: 1.3pt),
              curve.move((0pt, 4pt)),
              curve.cubic((plot-w * 0.10, 42pt), (plot-w * 0.25, 62pt), (plot-w * 0.96, 67pt)),
            ),
          )
          // Legend
          place(top + right, dx: -6pt, dy: 4pt, {
            set par(leading: 0.4em)
            stack(
              dir: ttb,
              spacing: 4pt,
              [#box(baseline: -2.2pt, line(length: 14pt, stroke: 1.3pt + black)) #h(3pt) Accelerated (FISTA)],
              [#box(baseline: -2.2pt, line(length: 14pt, stroke: (paint: luma(100), thickness: 1pt, dash: "dashed"))) #h(3pt) Unaccelerated (ISTA)],
            )
          })
          // Axis labels
          place(bottom + center, dx: 10pt, dy: -2pt, [Iteration ($k$)])
          place(left + horizon, dx: -10pt, dy: -6pt, rotate(-90deg, [Log duality gap]))
        })
      })
    },
  ),
) <fig:single>

=== Hyperparameter Selection

We select $(lambda_1, lambda_*)$ by five-fold cell-level cross-validation across a
logarithmic $6 times 6$ grid. Warm-starting each grid point from the adjacent
solution cuts total tuning time to less than 2.4 times the cost of a single fit.

// ---------------------------------------------------------------------------
// 4. DOUBLE-COLUMN FIGURE
// ---------------------------------------------------------------------------
#figure(
  placement: top,
  scope: "parent",
  caption: [
    *Benchmark performance across four Perturb-seq screens.*
    *(A)* Area under the precision-recall curve (AUPRC) against curated
    ChIP-seq and ENCODE regulatory gold standards.
    *(B)* Early precision at top 500 predicted directed edges (EP\@500).
    *(C)* Wall-clock runtime (minutes, log scale) on an 8-core CPU node for an
    8,500-gene matrix; Spectral-Lasso finishes within 4.1 minutes while retaining
    the highest recovery accuracy.
  ],
  grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8pt,
    demo-panel("A", 118pt, {
      v(10pt)
      bar-chart(
        (0.24, 0.29, 0.33, 0.41),
        ([Corr], [Lasso], [GLasso], [Ours]),
        max-val: 0.48,
        height: 62pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[Mean AUPRC]
    }),
    demo-panel("B", 118pt, {
      v(10pt)
      bar-chart(
        (0.31, 0.38, 0.42, 0.54),
        ([Corr], [Lasso], [GLasso], [Ours]),
        max-val: 0.62,
        height: 62pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[Early Precision (EP\@500)]
    }),
    demo-panel("C", 118pt, {
      v(10pt)
      bar-chart(
        (0.8, 12.4, 48.2, 4.1),
        ([Corr], [Lasso], [GLasso], [Ours]),
        max-val: 55.0,
        height: 62pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[Runtime (min, lower is better)]
    }),
  ),
) <fig:double>

= Results

== Direct Edge Recovery Improves Under Shared Cascades

Across all four datasets in @tab:single, separating the low-rank cascade term $L$
from the direct network $B$ substantially reduces false-positive edges among
co-regulated downstream targets (@fig:double A). On K562-Ess, Spectral-Lasso
achieves an AUPRC of 0.412 compared with 0.331 for graphical lasso and 0.289 for
nodewise lasso (@tab:double). Gains are largest for transcription factors whose
knockdown triggers cell-cycle arrest or unfolded-protein stress, where global
expression shifts otherwise dominate entrywise correlation rankings.

Early precision among the top 500 predicted directed interactions increases from
0.421 to 0.538 (@fig:double B), demonstrating that high-confidence predictions
concentrate on direct binding targets rather than generic stress-response
markers. Because the Gram matrix $G = P^top P / n$ is computed once before the
outer loop in @alg:spectral, optimization runtime depends primarily on the
perturbation count $m$ and gene count $p$ rather than cell count $n$.

// ---------------------------------------------------------------------------
// 5. DOUBLE-COLUMN TABLE
// ---------------------------------------------------------------------------
#figure(
  placement: bottom,
  scope: "parent",
  caption: [
    *Quantitative comparison across network inference methods.* Values report mean
    $plus.minus$ standard deviation over five stratified cell splits. Best result
    per column is shown in bold.
  ],
  table(
    columns: (1.5fr, 1fr, 1fr, 1fr, 1fr, 0.9fr),
    align: (left, right, right, right, right, right),
    table.header(
      [*Method*],
      [*K562-Ess AUPRC*],
      [*RPE1-Ess AUPRC*],
      [*K562-GW AUPRC*],
      [*DC-LPS EP\@500*],
      [*Time (min)*],
    ),
    [Pearson correlation], [0.238 $plus.minus$ 0.006], [0.214 $plus.minus$ 0.008], [0.182 $plus.minus$ 0.005], [0.312 $plus.minus$ 0.015], [*0.8*],
    [Nodewise Lasso @tibshirani1996lasso], [0.289 $plus.minus$ 0.009], [0.267 $plus.minus$ 0.010], [0.234 $plus.minus$ 0.007], [0.381 $plus.minus$ 0.014], [12.4],
    [Graphical Lasso @friedman2008glasso], [0.331 $plus.minus$ 0.008], [0.305 $plus.minus$ 0.009], [0.269 $plus.minus$ 0.008], [0.421 $plus.minus$ 0.012], [48.2],
    [Low-Rank SVD only], [0.251 $plus.minus$ 0.007], [0.229 $plus.minus$ 0.007], [0.201 $plus.minus$ 0.006], [0.340 $plus.minus$ 0.013], [1.9],
    [Spectral-Lasso (unaccel.)], [0.410 $plus.minus$ 0.007], [0.377 $plus.minus$ 0.008], [0.344 $plus.minus$ 0.006], [0.535 $plus.minus$ 0.011], [15.6],
    [*Spectral-Lasso (ours)*], [*0.412 $plus.minus$ 0.006*], [*0.380 $plus.minus$ 0.007*], [*0.347 $plus.minus$ 0.006*], [*0.538 $plus.minus$ 0.010*], [4.1],
  ),
) <tab:double>

== Pathway-Level Breakdown and Diagnostics

To examine where spectral regularization contributes most strongly, we stratified
held-out prediction accuracy across 24 hallmark biological pathways
(@tab:fullpage). Pathways with tight transcriptional co-regulation, including
ribosome biogenesis, oxidative phosphorylation, and G2/M checkpoint control, show
the largest reduction in false-discovery rate once global cascades are absorbed
into the low-rank component $L$. Conversely, sparse signaling modules with few
overlapping downstream genes show comparable precision across lasso and
Spectral-Lasso, confirming that the nuclear-norm term does not over-shrink
isolated direct edges.

// ---------------------------------------------------------------------------
// 6. FULL-PAGE TABLE (occupies its own dedicated page; pass `rotated: true`
//    if you ever want a landscape full-page table)
// ---------------------------------------------------------------------------
#full-page-table(
  caption: [
    *Per-pathway regulatory edge recovery on K562-Ess across 24 curated gene sets.*
    Each row reports the number of perturbed regulators ($m_g$), target genes
    ($p_g$), AUPRC for nodewise Lasso, Graphical Lasso (GLasso), and Spectral-Lasso
    (Ours), relative gain ($Delta$AUPRC), false-discovery rate at 20% recall
    (FDR\@20), and effective rank of the estimated cascade component $L$.
  ],
  table(
    columns: (2.1fr, 0.55fr, 0.55fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.75fr, 0.6fr),
    align: (left, right, right, right, right, right, right, right, right),
    table.header(
      [*Hallmark Pathway*],
      [*$m_g$*],
      [*$p_g$*],
      [*Lasso*],
      [*GLasso*],
      [*Ours*],
      [*$Delta$ (%)*],
      [*FDR\@20*],
      [*Rank*],
    ),
    [Ribosome biogenesis], [84], [312], [0.264], [0.318], [*0.461*], [+45.0], [0.14], [4],
    [Oxidative phosphorylation], [62], [204], [0.271], [0.322], [*0.448*], [+39.1], [0.16], [5],
    [G2/M checkpoint], [71], [198], [0.295], [0.341], [*0.459*], [+34.6], [0.15], [3],
    [MYC targets v1], [93], [215], [0.302], [0.354], [*0.472*], [+33.3], [0.13], [4],
    [Unfolded protein response], [48], [142], [0.258], [0.304], [*0.402*], [+32.2], [0.18], [3],
    [E2F targets], [66], [201], [0.311], [0.362], [*0.469*], [+29.6], [0.14], [4],
    [mTORC1 signaling], [59], [188], [0.280], [0.329], [*0.421*], [+28.0], [0.17], [5],
    [DNA repair], [74], [176], [0.287], [0.335], [*0.425*], [+26.9], [0.17], [4],
    [Spliceosome assembly], [81], [195], [0.308], [0.349], [*0.441*], [+26.4], [0.15], [3],
    [Protein secretion], [43], [118], [0.244], [0.286], [*0.360*], [+25.9], [0.21], [4],
    [Mitotic spindle], [55], [189], [0.279], [0.321], [*0.401*], [+24.9], [0.18], [4],
    [Interferon alpha response], [39], [112], [0.334], [0.371], [*0.458*], [+23.5], [0.14], [2],
    [Glycolysis], [52], [164], [0.261], [0.302], [*0.371*], [+22.8], [0.20], [5],
    [p53 pathway], [68], [191], [0.319], [0.358], [*0.436*], [+21.8], [0.15], [3],
    [Cholesterol homeostasis], [31], [94], [0.298], [0.334], [*0.402*], [+20.4], [0.18], [2],
    [Hypoxia response], [49], [172], [0.267], [0.308], [*0.369*], [+19.8], [0.20], [4],
    [TNF-$alpha$ via NF-$kappa$B], [61], [184], [0.325], [0.364], [*0.432*], [+18.7], [0.16], [3],
    [Apoptosis], [54], [156], [0.274], [0.312], [*0.368*], [+17.9], [0.19], [4],
    [Fatty acid metabolism], [38], [134], [0.252], [0.288], [*0.336*], [+16.7], [0.22], [4],
    [Heme metabolism], [44], [148], [0.249], [0.281], [*0.325*], [+15.7], [0.23], [5],
    [Peroxisome biogenesis], [27], [88], [0.283], [0.314], [*0.361*], [+15.0], [0.21], [2],
    [Wnt/$beta$-catenin signaling], [29], [76], [0.291], [0.320], [*0.362*], [+13.1], [0.20], [2],
    [Notch signaling], [22], [64], [0.304], [0.329], [*0.364*], [+10.6], [0.19], [2],
    [Hedgehog signaling], [19], [58], [0.297], [0.318], [*0.347*], [+9.1], [0.21], [2],
    table.hline(stroke: 0.5pt + black),
    [*Macro average (24 pathways)*], [*52.1*], [*155.8*], [*0.286*], [*0.328*], [*0.408*], [*+24.4*], [*0.18*], [*3.5*],
  ),
) <tab:fullpage>

Diagnostic decomposition of the estimated matrices (@fig:fullpage) confirms that
singular values of $L$ decay rapidly after the first six components, matching the
major perturbation response clusters observed in genome-scale Perturb-seq
@replogle2022mapping. Meanwhile, the degree distribution of $B$ follows a heavy
right tail consistent with master regulatory transcription factors driving
compact regulons.

// ---------------------------------------------------------------------------
// 7. FULL-PAGE FIGURE (occupies its own dedicated page; pass `rotated: true`
//    for a landscape plate)
// ---------------------------------------------------------------------------
#full-page-figure(
  caption: [
    *Full-page diagnostic decomposition of the K562-Ess regulatory model.*
    *(A)* Schematic pipeline decomposing centered perturbation responses into a
    sparse direct regulatory graph $B$ and a low-rank cascade matrix $L$.
    *(B)* Singular value spectrum of the cascade component $L$ showing rapid
    spectral decay beyond rank 6.
    *(C)* Entrywise sparsity profile of $B$ across regularization strengths
    $lambda_1$, illustrating stable hub recovery.
    *(D)* Reconstructed direct regulatory subnetwork surrounding core cell-cycle
    regulators (solid edges: activation; dashed edges: repression).
  ],
  grid(
    columns: (1fr, 1fr),
    rows: (auto, auto, auto),
    column-gutter: 10pt,
    row-gutter: 10pt,
    grid.cell(colspan: 2, demo-panel("A", 145pt, {
      set text(font: sans-font, size: 8.5pt)
      grid(
        columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr),
        column-gutter: 6pt,
        align: center + horizon,
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *Perturb-seq Matrix*\
          $X in RR^(n times p)$\
          #text(size: 7.2pt, fill: luma(80))[Centered expression]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *Gram Projection*\
          $G = P^top P \/ n$\
          #text(size: 7.2pt, fill: luma(80))[Sufficient stats]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(236))[
          *Proximal Split*\
          $cal(S)_(eta lambda_1)(dot)$ + $cal(D)_(eta lambda_*)(dot)$\
          #text(size: 7.2pt, fill: luma(80))[Convex decomposition]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *Outputs*\
          Sparse $B$ + Low-rank $L$\
          #text(size: 7.2pt, fill: luma(80))[Direct vs. cascade]
        ],
      )
    })),
    demo-panel("B", 185pt, {
      v(14pt)
      bar-chart(
        (1.00, 0.72, 0.51, 0.34, 0.21, 0.12, 0.05, 0.02),
        ([1], [2], [3], [4], [5], [6], [7], [8]),
        max-val: 1.1,
        height: 115pt,
      )
      v(4pt)
      text(font: sans-font, size: 7.5pt)[Normalized singular values ($sigma_k \/ sigma_1$)]
    }),
    demo-panel("C", 185pt, {
      set text(font: sans-font, size: 7.5pt)
      v(14pt)
      // Stylized heatmap matrix illustrating sparse direct regulatory blocks
      let rows = 8
      let cols = 12
      grid(
        columns: (14pt,) * cols,
        rows: (14pt,) * rows,
        gutter: 1.5pt,
        ..range(rows * cols).map(idx => {
          let r = calc.floor(idx / cols)
          let c = calc.rem(idx, cols)
          let active = (r == c) or (r + 1 == c and calc.rem(r, 2) == 0) or (r == 2 and c == 9) or (r == 5 and c == 10) or (r == 0 and c == 7)
          let shade = if r == c { luma(35) } else if active { luma(115) } else { luma(242) }
          rect(width: 100%, height: 100%, fill: shade, stroke: 0.25pt + luma(200))
        }),
      )
      v(6pt)
      [Support structure of direct matrix $B$ (dark = nonzero edge)]
    }),
    grid.cell(colspan: 2, demo-panel("D", 195pt, {
      set text(font: sans-font, size: 8pt)
      box(width: 450pt, height: 155pt, {
        // Nodes
        let node(x, y, name, hub: false) = place(
          left + top,
          dx: x,
          dy: y,
          rect(
            width: 56pt,
            height: 22pt,
            radius: 3pt,
            fill: if hub { luma(40) } else { white },
            stroke: 0.8pt + black,
            align(center + horizon, text(fill: if hub { white } else { black }, weight: "bold", name)),
          ),
        )
        // Connecting edges
        place(left + top, line(start: (66pt, 30pt), end: (152pt, 62pt), stroke: 1pt + black))
        place(left + top, line(start: (66pt, 122pt), end: (152pt, 74pt), stroke: 1pt + black))
        place(left + top, line(start: (208pt, 66pt), end: (286pt, 30pt), stroke: 1pt + black))
        place(left + top, line(start: (208pt, 72pt), end: (286pt, 72pt), stroke: (paint: black, thickness: 1pt, dash: "dashed")))
        place(left + top, line(start: (208pt, 78pt), end: (286pt, 122pt), stroke: 1pt + black))
        place(left + top, line(start: (342pt, 30pt), end: (384pt, 54pt), stroke: 0.8pt + luma(90)))
        place(left + top, line(start: (342pt, 122pt), end: (384pt, 98pt), stroke: (paint: luma(90), thickness: 0.8pt, dash: "dashed")))

        node(10pt, 19pt, "MYC", hub: true)
        node(10pt, 111pt, "E2F1", hub: true)
        node(152pt, 58pt, "CDK1", hub: true)
        node(286pt, 19pt, "CCNB1")
        node(286pt, 61pt, "CDKN1A")
        node(286pt, 111pt, "BIRC5")
        node(384pt, 43pt, "MKI67")
        node(384pt, 87pt, "TP53BP1")
      })
    })),
  ),
) <fig:fullpage>

= Discussion

Separating direct transcriptional effects from shared cellular response programs
addresses a persistent failure mode of sparse network inference in single-cell
perturbation assays. Because our formulation remains jointly convex in $(B, L)$,
solutions are reproducible across runs and scale smoothly to genome-wide screens
exceeding one million cells without stochastic mini-batch variance.

Several extensions warrant further work. First, replacing the quadratic loss with
a negative-binomial deviance would model raw unique molecular identifier counts
directly, removing reliance on log-normalization. Second, incorporating prior
chromatin accessibility profiles as edge-specific weights in $lambda_1$ is
straightforward within the same proximal operator and may further sharpen
distinctions between direct transcription factor targets and rapid secondary
cascades.

#bibliography("references.bib")
