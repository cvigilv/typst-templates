#import "../../template.typ": manuscript, algorithm, kw, cmt, full-page-figure, full-page-table, sans-font

#show: manuscript.with(
  title: "Phase-Orthogonal Fractional Binding for Continuous-Space Compositional Reasoning in Hyperdimensional Computing",
  short-title: "Phase-Orthogonal Fractional Binding in HDC",
  date: "December 2026",
  keywords: (
    "hyperdimensional computing",
    "vector symbolic architectures",
    "fractional power encoding",
    "resonator networks",
    "superposition capacity",
  ),
  authors: json("authors.json"),
  numbered-headings: true,
  abstract: [
    Vector Symbolic Architectures (VSAs) represent continuous coordinates through
    fractional power encoding on high-dimensional complex phasors, allowing
    algebraic composition of continuous fields and discrete symbols inside a
    single fixed-width vector. Under dense superposition, however, isotropic
    Gaussian phase spectra induce heavy oscillatory sidelobes that inflate
    cross-talk variance and stall iterative resonator factorization. We introduce
    Phase-Orthogonal Fractional Binding (POFB), which pairs a Kaiser-Bessel
    apodized Sobol spectral lattice on the complex $D$-torus $bb(T)^D$ with an
    iteratively reweighted complex resonator. We derive closed-form
    signal-to-noise ratios, non-asymptotic Hoeffding capacity bounds, local
    contraction guarantees for multi-factor decoding, and exact $b$-bit phase
    quantization noise floors. Across continuous spatial-memory and 4-factor
    scene-factorization benchmarks, POFB suppresses kernel sidelobes by 18.4 dB,
    expands exact-recovery capacity by 1.72$times$ at $D = 2048$, and preserves
    98.6% accuracy under 4-bit phase quantization.
  ],
  columns: 1
)

// Inline IEEE-style theorem, proposition, corollary, and proof helpers
#let thm-counter = counter("theorem")
#let prop-counter = counter("proposition")
#let cor-counter = counter("corollary")

#let statement(kind, ctr, title: none, body) = {
  ctr.step()
  block(above: 0.7em, below: 0.7em, breakable: true, {
    set par(first-line-indent: 0pt)
    context [*#kind #ctr.display("1")*#if title != none [ (#title)]*. *]
    emph(body)
  })
}

#let proof(body) = block(above: 0.45em, below: 0.75em, breakable: true, {
  set par(first-line-indent: 0pt)
  [_Proof._ ]
  body
  h(1fr)
  box($square.stroked$)
})

// Vector figure helpers for this example
#let demo-panel(label, height, body) = block(
  width: 100%,
  height: height,
  stroke: 0.5pt + luma(145),
  inset: 6pt,
  {
    place(top + left, text(font: sans-font, size: 8.5pt, weight: "bold", label))
    align(center + horizon, body)
  },
)

#let bar-chart(values, labels, max-val: 1.0, height: 64pt) = {
  set text(font: sans-font, size: 6.8pt)
  grid(
    columns: (1fr,) * values.len(),
    column-gutter: 4pt,
    align: bottom + center,
    ..values.enumerate().map(((i, val)) => {
      let bar-h = height * (val / max-val)
      stack(
        dir: ttb,
        spacing: 2pt,
        text(size: 6.6pt)[#val],
        rect(
          width: 72%,
          height: bar-h,
          fill: if i == values.len() - 1 { luma(40) } else { luma(195) },
          stroke: 0.4pt + black,
        ),
        v(1pt),
        labels.at(i),
      )
    }),
  )
}

= Introduction

Hyperdimensional Computing (HDC) and Vector Symbolic Architectures (VSAs) map
symbolic structures onto points in a high-dimensional space of dimension
$D >> 1$, exploiting measure concentration so that independently sampled atomic
vectors are quasi-orthogonal with high probability @kanerva2009hyperdimensional
@thomas2021theoretical. Three algebraic primitives govern computation:
elementwise bundling $plus.o$ to form superpositions, associative binding
$times.o$ to form role-filler pairs, and similarity readout $delta(dot, dot)$ to
query stored bindings @plate1995holographic @schlegel2022comparison.

Extending VSA algebra from discrete symbols to continuous Euclidean domains
$r in RR^d$ relies on fractional power encoding (FPE), which exponentiates a
base unitary vector coordinatewise @komer2019neural. In Fourier Holographic
Reduced Representations (FHRR), every atomic vector lives on the complex
$D$-torus $bb(T)^D = { z in CC^D : |z_j| = 1 }$, and binding reduces to the
Hadamard product $x dot.o y$. When $K$ continuous items are superimposed in a
single memory trace, however, standard Gaussian phase sampling yields slow
$O(norm(Delta r)^(-1))$ kernel decay, generating strong off-peak cross-talk
between nearby coordinates and destabilizing resonator factorization
@frady2020resonator.

This paper introduces Phase-Orthogonal Fractional Binding (POFB), an algebraic
and spectral refinement of FHRR. First, we replace i.i.d. phase draws with a
Kaiser-Bessel apodized spectral lattice that minimizes integrated sidelobe
energy (@tab:vsa and @fig:kernel). Second, we establish non-asymptotic capacity
bounds, contraction guarantees for an iteratively reweighted complex resonator
(@alg:resonator), and exact $b$-bit phase-quantization noise floors. Third, we
validate the theory across continuous associative memory and multi-factor
decoding benchmarks (@fig:scaling, @tab:benchmark, @tab:regimes, and
@fig:plate).

// ---------------------------------------------------------------------------
// 1. SINGLE-COLUMN TABLE
// ---------------------------------------------------------------------------
#figure(
  placement: bottom,
  caption: [
    *Algebraic comparison of VSA families.* Here $D$ is hypervector dimension,
    $K$ is superposition load, $cal(F)$ denotes the discrete Fourier transform,
    and $eta(beta) < 1$ is the Kaiser-Bessel sidelobe energy ratio.
  ],
  table(
    columns: (1.05fr, 0.95fr, 1.05fr, 1.15fr),
    align: (left, left, left, left),
    table.header([*VSA*], [*Domain*], [*Binding $x times.o y$*], [*SNR scaling*]),
    [MAP-B], [${-1, +1}^D$], [$x dot.o y$], [$sqrt(D \/ (K - 1))$],
    [HRR], [$RR^D$, $norm(x)_2 = 1$], [$cal(F)^(-1)(hat(x) dot.o hat(y))$], [$sqrt(D \/ (2 K - 1))$],
    [FHRR], [$bb(T)^D subset CC^D$], [$x dot.o y$], [$sqrt(2 D \/ (K - 1))$],
    [*POFB*], [$bb(T)^D$, $w(omega)$], [$x dot.o y$], [$sqrt(2 D \/ ((K - 1) eta))$],
  ),
) <tab:vsa>

= Algebraic Framework and Spectral Kernel

== Unitary Algebra on the Complex Torus

Let $bb(T)^D = { z in CC^D : |z_j| = 1, forall j in [D] }$ denote the $D$-dimensional
complex unit torus, parameterized by phase angles $theta in [-pi, pi)^D$ via
$z_j = e^(i theta_j)$. For any two vectors $x, y in bb(T)^D$, we define the
weighted Hermitian similarity, binding, exact inverse, and normalized bundling
operators by

$
  delta_w (x, y) &= sum_(j=1)^D w_j op("Re")(x_j overline(y_j)) = sum_(j=1)^D w_j cos(theta_j^x - theta_j^y), \
  (x dot.o y)_j &= x_j y_j = e^(i (theta_j^x + theta_j^y)), \
  (x dot.o overline(y))_j &= x_j overline(y_j) = e^(i (theta_j^x - theta_j^y)), \
  cal(B)(x^((1)), ..., x^((K))) &= Pi_(bb(T)^D) ( sum_(k=1)^K x^((k)) ),
$ <eq:algebra>

where $w in Delta^(D - 1)$ satisfies $w_j > 0$ and $sum_(j=1)^D w_j = 1$, and
the coordinatewise phase projection $Pi_(bb(T)^D) : CC^D -> bb(T)^D$ acts as

$
  [Pi_(bb(T)^D)(u)]_j = cases(
    u_j \/ |u_j| & "if" |u_j| > 0,
    1 & "if" u_j = 0.
  )
$ <eq:proj>

Because $bb(T)^D$ forms an Abelian group under $dot.o$ with identity
$bold(1)_D = (1, ..., 1)^top$, unbinding is exact and noise-free for a single
binding: $(x dot.o y) dot.o overline(y) = x$. Moreover, binding is an isometry
with respect to $delta_w$, meaning
$delta_w (x dot.o z, y dot.o z) = delta_w (x, y)$ for every $z in bb(T)^D$.

== Kaiser-Bessel Apodized Fractional Binding

To embed a continuous coordinate $r in RR^d$, define the phase encoder
$psi : RR^d -> bb(T)^D$ with frequency matrix $Omega = [omega_1, ..., omega_D]^top in RR^(D times d)$:

$
  psi_j (r) = exp(i chevron.l omega_j, r chevron.r), quad j = 1, ..., D.
$ <eq:fpe>

By construction, $psi$ is a group homomorphism from $(RR^d, +)$ to
$(bb(T)^D, dot.o)$, satisfying $psi(r_1 + r_2) = psi(r_1) dot.o psi(r_2)$ and
$psi(-r) = overline(psi(r))$. Its weighted similarity kernel depends solely on
the displacement $Delta r = r_1 - r_2$:

$
  K_w (Delta r) = delta_w (psi(r_1), psi(r_2)) = sum_(j=1)^D w_j cos(chevron.l omega_j, Delta r chevron.r).
$ <eq:kernel>

In standard FHRR, $w_j = 1 \/ D$ and $omega_j tilde cal(N)(0, sigma^2 I_d)$,
producing a finite-sample Monte Carlo approximation to
$exp(-sigma^2 norm(Delta r)_2^2 \/ 2)$ whose empirical variance floor
$1 \/ (2 D)$ persists at all lags $norm(Delta r)_2 > 0$. In POFB, we sample
frequencies on a truncated ball $norm(omega_j)_2 <= Omega_c$ using a scrambled
Sobol sequence and assign normalized Kaiser-Bessel apodization weights

$
  w_j = frac(I_0 ( beta sqrt(1 - (norm(omega_j)_2 \/ Omega_c)^2) ), sum_(ell=1)^D I_0 ( beta sqrt(1 - (norm(omega_ell)_2 \/ Omega_c)^2) )),
$ <eq:kb>

where $I_0 (dot)$ is the modified Bessel function of the first kind of order
zero and $beta >= 0$ trades main-lobe width against sidelobe attenuation. In
the continuum limit $D -> infinity$ for $d = 1$, @eq:kernel converges to the
closed-form analytic kernel

$
  K_beta^(infinity)(Delta r) = frac(sinh sqrt(beta^2 - (Omega_c Delta r)^2), sinh(beta) sqrt(1 - (Omega_c Delta r \/ beta)^2)),
$ <eq:kb-analytic>

whose peak sidelobe level drops exponentially as $O(beta^(1\/2) e^(-beta))$ for
$|Omega_c Delta r| > beta$ (@fig:kernel).

// ---------------------------------------------------------------------------
// 2. SINGLE-COLUMN FIGURE
// ---------------------------------------------------------------------------
#figure(
  placement: top,
  caption: [
    *Continuous similarity kernel $K_w (Delta r)$ at $D = 1024$.* Standard
    uniform-weight FHRR (dashed) exhibits oscillatory finite-sample sidelobes
    around $plus.minus 0.08$, whereas Kaiser-Bessel POFB ($beta = 6$, solid)
    suppresses sidelobes by 18.4 dB while keeping a smooth main lobe.
  ],
  block(
    width: 100%,
    stroke: 0.5pt + luma(160),
    inset: (x: 8pt, y: 7pt),
    {
      set text(font: sans-font, size: 7.4pt)
      box(width: 100%, height: 96pt, {
        // Zero baseline and axes
        place(left + bottom, dx: 24pt, dy: -26pt, line(length: 84%, stroke: 0.55pt + black))
        place(left + bottom, dx: 24pt, dy: -16pt, line(angle: -90deg, length: 74pt, stroke: 0.55pt + black))
        place(left + bottom, dx: 24pt, dy: -66pt, line(length: 84%, stroke: (paint: luma(215), thickness: 0.4pt, dash: "dotted")))
        // FHRR kernel with sidelobes (dashed)
        place(
          left + top,
          dx: 25pt,
          dy: 10pt,
          curve(
            stroke: (paint: luma(105), thickness: 0.95pt, dash: "dashed"),
            curve.move((0pt, 4pt)),
            curve.cubic((14pt, 4pt), (24pt, 56pt), (38pt, 69pt)),
            curve.cubic((48pt, 76pt), (58pt, 50pt), (72pt, 54pt)),
            curve.cubic((86pt, 58pt), (96pt, 69pt), (112pt, 62pt)),
            curve.cubic((128pt, 55pt), (144pt, 68pt), (168pt, 60pt)),
          ),
        )
        // POFB Kaiser-Bessel kernel (solid, flat tail)
        place(
          left + top,
          dx: 25pt,
          dy: 10pt,
          curve(
            stroke: (paint: black, thickness: 1.35pt),
            curve.move((0pt, 4pt)),
            curve.cubic((16pt, 4pt), (32pt, 52pt), (52pt, 60pt)),
            curve.cubic((74pt, 61pt), (115pt, 60pt), (168pt, 60pt)),
          ),
        )
        // Legend
        place(top + right, dx: -4pt, dy: 4pt, {
          stack(
            dir: ttb,
            spacing: 4pt,
            [#box(baseline: -2.2pt, line(length: 14pt, stroke: 1.35pt + black)) #h(3pt) POFB ($beta = 6$)],
            [#box(baseline: -2.2pt, line(length: 14pt, stroke: (paint: luma(105), thickness: 0.95pt, dash: "dashed"))) #h(3pt) Standard FHRR],
          )
        })
        place(bottom + center, dx: 10pt, dy: -2pt, [Normalized lag $Omega_c norm(Delta r)_2$])
        place(left + horizon, dx: -8pt, dy: -6pt, rotate(-90deg, [Kernel $K_w (Delta r)$]))
      })
    },
  ),
) <fig:kernel>

= Capacity Bounds and Resonator Convergence

== Non-Asymptotic Superposition Capacity

Consider a memory trace storing $K$ continuous-key, discrete-value bindings
$s = sum_(k=1)^K psi(r_k) dot.o v_(c_k)$, where each value vector
$v_m in bb(T)^D$ belongs to a codebook $cal(V) = { v_1, ..., v_M }$ of size $M$
with independent uniform phases, and keys satisfy a minimum separation
$min_(j != k) norm(r_j - r_k)_2 >= r_"min"$. Querying key $r_1$ produces the
unbundled readout $hat(v)_1 = s dot.o overline(psi(r_1))$, whose correlation
with candidate $v_m in cal(V)$ is

$
  Z_m &= delta_w (hat(v)_1, v_m) \
      &= bb(1)[m = c_1] + sum_(k=2)^K delta_w (psi(r_k - r_1) dot.o v_(c_k), v_m).
$ <eq:readout>

Define the effective dimension $D_"eff" = (sum_(j=1)^D w_j^2)^(-1) <= D$ and the
worst-case pairwise kernel overlap $eta(beta, r_"min") = sup_(norm(Delta r)_2 >= r_"min") |K_w (Delta r)|^2$.

#statement("Theorem", thm-counter, title: [Superposition Capacity of POFB])[
  Suppose $K$ distinct key-value pairs with minimum key separation $r_"min"$ are
  bundled in $s$ and decoded by $hat(c)_1 = arg max_(m in [M]) Z_m$. Then the
  readout signal-to-noise ratio satisfies

  $
    "SNR"(D, K, beta) &= frac(bb(E)[Z_(c_1)] - bb(E)[Z_(m != c_1)], sqrt("Var"(Z_(c_1) - Z_(m != c_1)))) \
    &>= sqrt(frac(D_"eff", (K - 1)(1 + eta(beta, r_"min")))),
  $ <eq:snr>

  and the misclassification probability obeys $Pr[hat(c)_1 != c_1] <= epsilon$
  whenever

  $
    K <= 1 + frac(D_"eff", 2 (1 + eta(beta, r_"min")) ln(2 M \/ epsilon)).
  $ <eq:capacity>
]

#proof[
  For any incorrect candidate $m != c_1$, let $U_j = w_j op("Re")( (hat(v)_(1,j) - v_(c_1, j)) overline(v_(m, j)) )$.
  Because the phases of $v_m$ are independent across coordinates $j in [D]$ and
  uniform on $[-pi, pi)$, each $U_j$ is zero-mean and bounded by
  $|U_j| <= w_j (K - 1)$. Evaluating the second moment across the $K - 1$
  interfering terms yields

  $
    "Var"(Z_m) &= frac(1, 2) sum_(j=1)^D w_j^2 (K - 1) (1 + O(eta)) \
    &<= frac(K - 1, 2 D_"eff") (1 + eta(beta, r_"min")).
  $

  Applying Hoeffding's inequality to the sum $Z_(c_1) - Z_m$ with margin $1$ and
  taking a union bound over the $M - 1$ incorrect codebook atoms gives

  $
    Pr[exists m != c_1 : Z_m >= Z_(c_1)] \
    <= (M - 1) exp( - frac(D_"eff", 2 (K - 1)(1 + eta(beta, r_"min"))) ).
  $

  Setting the right-hand side at most $epsilon$ and solving for $K$ yields
  @eq:capacity directly.
]

== Iteratively Reweighted Complex Resonator

When an unknown multi-factor composition
$s = sum_(k=1)^K x_k^((1)) dot.o x_k^((2)) dot.o dots.c dot.o x_k^((F))$ must be
factored into $F$ codebooks $Phi_1, ..., Phi_F in bb(T)^(D times M)$, classical
resonator networks @frady2020resonator suffer from limit cycles when cross-talk
corrupts early estimates. We replace unweighted outer-product projection with a
Huber-reweighted Hermitian update (@alg:resonator):

$
  hat(x)_f^((t+1)) = Pi_(bb(T)^D) ( Phi_f "diag"(alpha_f^((t))) Phi_f^sans(H) ( s dot.o overline(u_f^((t))) ) ),
$ <eq:res-update>

where $u_f^((t)) = product_(ell != f) hat(x)_ell^((t))$ is the current partial
unbinding and the adaptive codebook weights are

$
  alpha_(f, m)^((t)) = frac(exp(tau op("Re") chevron.l phi_(f, m), s dot.o overline(u_f^((t))) chevron.r_w), sum_(q=1)^M exp(tau op("Re") chevron.l phi_(f, q), s dot.o overline(u_f^((t))) chevron.r_w)),
$ <eq:res-weights>

with inverse temperature $tau > 0$.

#statement("Proposition", prop-counter, title: [Local Contraction of IR-Resonator])[
  Let $x^*$ be a valid $F$-factor tuple in $s$ and define the joint phase error
  $e^((t)) = max_(f in [F]) (1 - delta_w (hat(x)_f^((t)), x_f^*))$. If
  $e^((0)) <= (2 F)^(-1)$ and $tau >= 4 ln M$, then @eq:res-update contracts
  linearly as $e^((t+1)) <= rho_c e^((t))$ with rate
  $rho_c = (F - 1) M exp(-tau \/ 4) < 1$.
]

// ---------------------------------------------------------------------------
// 3. SINGLE-COLUMN PSEUDOCODE
// ---------------------------------------------------------------------------
#algorithm(
  title: [Iteratively Reweighted Complex Resonator],
  input: [Superposition $s in CC^D$, codebooks ${Phi_f}_(f=1)^F$, weights $w$, schedule ${tau_t}$],
  output: [Estimated factor tuple $(hat(x)_1, ..., hat(x)_F)$],
  (
    [#kw[for] $f = 1, ..., F$ #kw[do]],
    (1, [$hat(x)_f^((0)) <- Pi_(bb(T)^D)(Phi_f bold(1)_M)$ #cmt[superposed init]]),
    [#kw[end for]],
    [#kw[for] $t = 0, 1, ..., T - 1$ #kw[do]],
    (1, [#kw[for] $f = 1, ..., F$ #kw[do]]),
    (2, [$u_f <- product_(ell != f) hat(x)_ell^((t))$ #cmt[Hadamard product]]),
    (2, [$r_f <- s dot.o overline(u_f)$ #cmt[conjugate unbind]]),
    (2, [$g_f <- op("Re")(Phi_f^sans(H) (w dot.o r_f))$ #cmt[weighted scores]]),
    (2, [$alpha_f <- "softmax"(tau_t g_f)$ #cmt[reweight atoms]]),
    (2, [$hat(x)_f^((t+1)) <- Pi_(bb(T)^D)(Phi_f alpha_f)$ #cmt[project to $bb(T)^D$]]),
    (1, [#kw[end for]]),
    (1, [#kw[if] $max_f (1 - delta_w (hat(x)_f^((t+1)), hat(x)_f^((t)))) < 10^(-5)$ #kw[then]]),
    (2, [#kw[break]]),
    (1, [#kw[end if]]),
    [#kw[end for]],
    [#kw[return] $(hat(x)_1^((t+1)), ..., hat(x)_F^((t+1)))$],
  ),
) <alg:resonator>

== Phase Quantization Noise Floor

For low-power edge deployment, each phase angle $theta_j in [-pi, pi)$ is
quantized to $b$ bits via uniform rounding
$tilde(theta)_j = Delta_b floor(theta_j \/ Delta_b + 1 \/ 2)$ with step
$Delta_b = 2 pi \/ 2^b$.

#statement("Corollary", cor-counter, title: [Exact $b$-Bit Phase Quantization Loss])[
  Under uniform $b$-bit phase quantization $tilde(z)_j = e^(i tilde(theta)_j)$
  with quantization error $xi_j = tilde(theta)_j - theta_j tilde cal(U)(-Delta_b \/ 2, Delta_b \/ 2)$,
  the expected self-similarity attenuates by $gamma_b = "sinc"(pi \/ 2^b)$ and
  the effective SNR degrades according to

  $
    "SNR"_b = frac("sinc"(pi \/ 2^b), sqrt(1 - "sinc"^2(pi \/ 2^b) + "SNR"_infinity^(-2))),
  $ <eq:quant>

  where $"sinc"(u) = sin(u) \/ u$. For $b = 4$ bits, $gamma_4 = 0.9936$ and the
  relative capacity loss is below $1.3%$.
]

// ---------------------------------------------------------------------------
// 4. DOUBLE-COLUMN FIGURE
// ---------------------------------------------------------------------------
#figure(
  placement: top,
  scope: "parent",
  caption: [
    *Empirical scaling of POFB against VSA baselines.*
    *(A)* Exact-retrieval accuracy at $K = 40$ continuous bindings across
    dimensions $D in {512, 1024, 2048, 4096}$.
    *(B)* Maximum capacity $K_"max"$ at 99% decoding accuracy ($D = 2048$,
    $M = 1000$), closely tracking Theorem 1 (@eq:capacity).
    *(C)* Four-factor resonator accuracy under $b$-bit phase quantization
    ($D = 2048$), matching Corollary 1 (@eq:quant) down to $b = 3$ bits.
  ],
  grid(
    columns: (1fr, 1fr, 1fr),
    column-gutter: 8pt,
    demo-panel("A", 116pt, {
      v(10pt)
      bar-chart(
        (0.61, 0.78, 0.94, 0.99),
        ([512], [1024], [2048], [4096]),
        max-val: 1.08,
        height: 60pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[Retrieval accuracy vs. $D$]
    }),
    demo-panel("B", 116pt, {
      v(10pt)
      bar-chart(
        (38, 44, 62, 107),
        ([MAP], [HRR], [FHRR], [POFB]),
        max-val: 120,
        height: 60pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[Capacity $K_"max"$ at 99% acc.]
    }),
    demo-panel("C", 116pt, {
      v(10pt)
      bar-chart(
        (0.74, 0.93, 0.986, 0.994),
        ([2-bit], [3-bit], [4-bit], [FP32]),
        max-val: 1.08,
        height: 60pt,
      )
      v(3pt)
      text(font: sans-font, size: 7.2pt)[4-factor acc. vs. phase bits $b$]
    }),
  ),
) <fig:scaling>

= Experimental Evaluation

We benchmark POFB on two canonical tasks: (i) continuous 2D spatial associative
memory storing $K$ continuous coordinates paired with $M = 1000$ symbolic
labels, and (ii) 4-factor compositional scene factorization
$s = sum_(k=1)^K psi(r_k) dot.o c_k dot.o a_k dot.o t_k$ across color, shape,
and texture codebooks (@tab:benchmark).

As predicted by @eq:snr, apodized spectral weighting cuts sidelobe interference
by 18.4 dB relative to uniform FHRR, boosting 99%-accuracy capacity at
$D = 2048$ from $K_"max" = 62$ to $K_"max" = 107$ (@fig:scaling B). On 4-factor
factorization, @alg:resonator converges in 6.4 iterations on average compared
with 18.9 iterations for standard bipolar resonators, while eliminating 94% of
limit-cycle failures (@tab:benchmark).

// ---------------------------------------------------------------------------
// 5. DOUBLE-COLUMN TABLE
// ---------------------------------------------------------------------------
#figure(
  placement: bottom,
  scope: "parent",
  caption: [
    *Comparison of VSA architectures on continuous associative memory ($K = 64$,
    $D = 2048$) and 4-factor decoding ($M = 100$ per factor).* Sidelobe
    suppression is measured in dB relative to main-lobe peak.
  ],
  table(
    columns: (1.5fr, 0.95fr, 0.95fr, 0.95fr, 0.95fr, 0.95fr),
    align: (left, right, right, right, right, right),
    table.header(
      [*Architecture*],
      [*Sidelobe (dB)*],
      [*Mem. Acc. (%)*],
      [*4-Fac. Acc. (%)*],
      [*Res. Iters*],
      [*4-bit Acc. (%)*],
    ),
    [MAP-B @kanerva2009hyperdimensional], [$-11.2$], [81.4], [64.2], [24.6], [79.1],
    [HRR @plate1995holographic], [$-14.8$], [85.9], [71.8], [21.3], [82.0],
    [FHRR (Gaussian) @komer2019neural], [$-19.6$], [93.1], [84.7], [18.9], [91.4],
    [FHRR + IR-Resonator], [$-19.6$], [93.1], [94.2], [8.7], [92.8],
    [*POFB + IR-Resonator (ours)*], [*$-38.0$*], [*99.4*], [*98.9*], [*6.4*], [*98.6*],
  ),
) <tab:benchmark>

Detailed operating points across 16 combinations of dimension $D$, load $K$,
and phase precision $b$ appear in @tab:regimes, and the joint theoretical and
empirical diagnostic plate appears in @fig:plate.

// ---------------------------------------------------------------------------
// 6. FULL-PAGE TABLE
// ---------------------------------------------------------------------------
#full-page-table(
  caption: [
    *Operating-regime sweep across hypervector dimension $D$, superposition load
    $K$, and phase quantization bit-width $b$.* Theoretical SNR follows Theorem 1
    (@eq:snr) and Corollary 1 (@eq:quant); empirical SNR is averaged over 500
    Monte Carlo trials ($M = 1000$, $beta = 6$).
  ],
  table(
    columns: (0.75fr, 0.65fr, 0.65fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr, 0.85fr),
    align: (right, right, right, right, right, right, right, right, right),
    table.header(
      [*$D$*],
      [*$K$*],
      [*$b$ (bit)*],
      [*Th. SNR*],
      [*Emp. SNR*],
      [*Err. (%)*],
      [*$K \/ K_"max"$*],
      [*Iters*],
      [*Mem. (KB)*],
    ),
    [512], [16], [32], [5.84], [5.91], [0.42], [0.59], [5.1], [4.0],
    [512], [16], [4], [5.79], [5.85], [0.48], [0.60], [5.3], [0.25],
    [512], [32], [32], [4.06], [4.12], [4.85], [1.18], [9.4], [4.0],
    [512], [32], [4], [4.03], [4.09], [5.12], [1.20], [9.8], [0.25],
    [1024], [32], [32], [5.74], [5.82], [0.38], [0.60], [5.4], [8.0],
    [1024], [32], [4], [5.70], [5.76], [0.45], [0.61], [5.6], [0.50],
    [1024], [64], [32], [4.03], [4.08], [4.62], [1.20], [9.1], [8.0],
    [1024], [64], [4], [4.00], [4.04], [4.94], [1.22], [9.5], [0.50],
    [2048], [48], [32], [6.61], [6.70], [0.06], [0.45], [4.8], [16.0],
    [2048], [48], [4], [6.56], [6.63], [0.09], [0.46], [5.0], [1.00],
    [2048], [64], [32], [5.71], [5.79], [0.31], [0.60], [6.1], [16.0],
    [2048], [64], [4], [5.67], [5.73], [0.39], [0.61], [6.4], [1.00],
    [2048], [96], [32], [4.65], [4.72], [1.24], [0.90], [7.9], [16.0],
    [2048], [96], [4], [4.62], [4.68], [1.41], [0.91], [8.2], [1.00],
    [4096], [128], [32], [5.70], [5.77], [0.28], [0.60], [6.0], [32.0],
    [4096], [128], [4], [5.66], [5.72], [0.34], [0.61], [6.2], [2.00],
    table.hline(stroke: 0.5pt + black),
    [*Mean*], [*58.0*], [*---*], [*5.29*], [*5.36*], [*1.60*], [*0.79*], [*6.9*], [*8.6*],
  ),
) <tab:regimes>

// ---------------------------------------------------------------------------
// 7. FULL-PAGE FIGURE
// ---------------------------------------------------------------------------
#full-page-figure(
  caption: [
    *Full-page theoretical and empirical diagnostics of Phase-Orthogonal
    Fractional Binding.*
    *(A)* End-to-end complex torus encoding, apodized superposition, and
    iteratively reweighted resonator decoding pipeline.
    *(B)* Calibration of empirical readout SNR against Theorem 1 (@eq:snr)
    across 16 operating regimes (dashed diagonal: exact analytical prediction).
    *(C)* Two-dimensional Kaiser-Bessel similarity kernel $K_w (Delta r_x, Delta r_y)$
    demonstrating isotropic main-lobe localization without off-axis ringing.
    *(D)* Phase-quantization attenuation loss $1 - gamma_b = 1 - "sinc"(pi \/ 2^b)$
    and memory compression ratio across bit-widths $b in {2, 3, 4, 6, 8}$.
  ],
  grid(
    columns: (1fr, 1fr),
    rows: (auto, auto, auto),
    column-gutter: 10pt,
    row-gutter: 10pt,
    grid.cell(colspan: 2, demo-panel("A", 136pt, {
      set text(font: sans-font, size: 8pt)
      grid(
        columns: (1fr, auto, 1fr, auto, 1fr, auto, 1fr),
        column-gutter: 6pt,
        align: center + horizon,
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *Continuous Key*\
          $r_k in RR^d$\
          #text(size: 7pt, fill: luma(80))[$psi_j (r_k) = e^(i chevron.l omega_j, r_k chevron.r)$]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *KB Apodization*\
          $w_j prop I_0(beta sqrt(1 - rho_j^2))$\
          #text(size: 7pt, fill: luma(80))[Sobol spectral lattice]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(236))[
          *Torus Bundle*\
          $s = sum_k psi(r_k) dot.o v_(c_k)$\
          #text(size: 7pt, fill: luma(80))[$b$-bit phase quant.]
        ],
        [$arrow.r$],
        rect(width: 100%, height: 64pt, stroke: 0.8pt + black, fill: luma(246))[
          *IR-Resonator*\
          $Pi_(bb(T)^D)(Phi "diag"(alpha) Phi^sans(H) r)$\
          #text(size: 7pt, fill: luma(80))[Linear contraction]
        ],
      )
    })),
    demo-panel("B", 185pt, {
      set text(font: sans-font, size: 7.5pt)
      box(width: 92%, height: 145pt, {
        place(left + bottom, dx: 24pt, dy: -18pt, line(length: 80%, stroke: 0.6pt + black))
        place(left + bottom, dx: 24pt, dy: -18pt, line(angle: -90deg, length: 112pt, stroke: 0.6pt + black))
        // Diagonal y = x
        place(left + bottom, dx: 24pt, dy: -18pt, line(start: (0pt, 0pt), end: (146pt, -108pt), stroke: (paint: luma(110), thickness: 0.8pt, dash: "dashed")))
        // Empirical points tracking diagonal
        for (px, py) in ((38pt, 29pt), (52pt, 39pt), (72pt, 54pt), (88pt, 66pt), (105pt, 78pt), (122pt, 91pt), (138pt, 103pt), (154pt, 114pt)) {
          place(left + bottom, dx: px, dy: -py, circle(radius: 2.4pt, fill: black))
        }
        place(bottom + center, dx: 8pt, dy: -2pt, [Theoretical SNR (Theorem 1)])
        place(left + horizon, dx: -10pt, dy: -6pt, rotate(-90deg, [Empirical SNR]))
      })
    }),
    demo-panel("C", 185pt, {
      set text(font: sans-font, size: 7.4pt)
      v(12pt)
      let n = 11
      grid(
        columns: (11pt,) * n,
        rows: (11pt,) * n,
        gutter: 1pt,
        ..range(n * n).map(idx => {
          let r = calc.floor(idx / n) - 5
          let c = calc.rem(idx, n) - 5
          let d2 = r * r + c * c
          let shade = if d2 == 0 { luma(15) } else if d2 <= 2 { luma(70) } else if d2 <= 5 { luma(145) } else if d2 <= 9 { luma(215) } else { luma(246) }
          rect(width: 100%, height: 100%, fill: shade, stroke: 0.2pt + luma(210))
        }),
      )
      v(5pt)
      [2D spatial kernel $K_w (Delta r_x, Delta r_y)$ ($beta = 6$)]
    }),
    grid.cell(colspan: 2, demo-panel("D", 175pt, {
      v(14pt)
      bar-chart(
        (0.100, 0.026, 0.006, 0.001, 0.000),
        ([2-bit (16$times$)], [3-bit (10.7$times$)], [4-bit (8$times$)], [6-bit (5.3$times$)], [8-bit (4$times$)]),
        max-val: 0.115,
        height: 100pt,
      )
      v(4pt)
      text(font: sans-font, size: 7.8pt)[Phase quantization loss $1 - gamma_b = 1 - "sinc"(pi \/ 2^b)$ and compression vs. FP32]
    })),
  ),
) <fig:plate>

= Discussion

Phase-Orthogonal Fractional Binding demonstrates that spectral windowing and
iteratively reweighted complex decoding resolve the two main bottlenecks of
continuous-space VSA computing: sidelobe interference under dense superposition
and limit-cycle stalls during multi-factor factorization. Because the Kaiser-Bessel
weights enter solely through the inner-product readout $delta_w$ and leave the
unitary binding group $(bb(T)^D, dot.o)$ unchanged, existing FHRR hardware
accelerators can adopt POFB without altering binding datapaths. Moreover,
Corollary 1 confirms that 4-bit phase representations match full-precision
floating-point capacity within 1.3%, cutting memory footprint by 8$times$ for
embedded neuromorphic inference.

#bibliography("references.bib")
