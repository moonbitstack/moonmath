// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The Bessel functions. Three regimes, and the boundaries are where each stops
// being usable: the power series cancels once `x` is well past the order, the
// asymptotic expansion only becomes accurate once `x` is well past the order
// squared, and the stretch between the two is answered by continued fractions —
// Steed's method for the ordinary kinds, and the Thompson and Barnett fractions
// for the modified ones. Integer order has closed forms with logarithms that the
// real order reaches as a limit, so those are written out rather than
// approached.

///|
/// The Bessel function of the first kind `J_v(x)`, for `x > 0` and `v >= 0`.
///
/// `J_v(x) = Σ (-1)^k (x/2)^(2k+v) / (k! Γ(k + v + 1))`. The series is used
/// while `x` is near the order, where it converges before its alternating terms
/// have grown far past the result; past that the asymptotic expansion takes over,
/// and its terms are summed until they begin to grow.
pub fn[T] bessel_j(v : T, x : T, ops : Ops[T]) -> T {
  // At the origin the series is a single term: `J_0(0) = 1` and every other
  // order vanishes.
  if (ops.is_zero)(x) {
    return if (ops.is_zero)(v) { ops.one } else { ops.zero }
  }
  let pair = bessel_jy(v, x, ops)
  pair.0
}

///|
/// The Bessel function of the second kind `Y_v(x)`, for `x > 0` and `v >= 0`.
///
/// For an integer order this is the limit of `(J_v cos vπ - J_-v) / sin vπ`,
/// written out as the logarithm series `Y_n(x) =
/// -(1/π) Σ_(k<n) (n-k-1)!/k! (x/2)^(2k-n) + (2/π) ln(x/2) J_n(x)
///  - (1/π)(x/2)^n Σ_k (ψ(k+1) + ψ(n+k+1)) / (k! (n+k)!) (-x²/4)^k`,
/// which is finite where the limit form is `0/0`.
pub fn[T] bessel_y(v : T, x : T, ops : Ops[T]) -> T {
  let pair = bessel_jy(v, x, ops)
  pair.1
}

///|
/// The modified Bessel function of the first kind `I_v(x)`, for `x > 0`.
///
/// The series is the same one as `J_v` without the alternating sign, so it never
/// cancels and is used everywhere; the exponential in it is what eventually runs
/// past what the width holds.
pub fn[T] bessel_i(v : T, x : T, ops : Ops[T]) -> T {
  if (ops.is_zero)(x) {
    return if (ops.is_zero)(v) { ops.one } else { ops.zero }
  }
  // A negative order is not the same function: `I_(-ν) = I_ν + (2/π) sin(πν)
  // K_ν`. The sine is taken from the fractional part of the order, because at an
  // order of seventy the full-angle form would lose the digits the reduction
  // had already spent.
  if (ops.lt)(v, ops.zero) {
    let order = (ops.neg)(v)
    let rounded = (ops.to_double)(order).round().to_int()
    let remainder = (ops.sub)(order, (ops.from_int)(rounded))
    let sine = if rounded % 2 == 0 {
      (ops.sin)((ops.mul)(ops.pi, remainder))
    } else {
      (ops.neg)((ops.sin)((ops.mul)(ops.pi, remainder)))
    }
    let base = bessel_i(order, x, ops)
    let correction = (ops.mul)(
      (ops.div)((ops.mul)((ops.from_int)(2), sine), ops.pi),
      bessel_k(order, x, ops),
    )
    return (ops.add)(base, correction)
  }
  // `I`'s series has no alternating sign, so it does not cancel and does not need
  // the argument to be small — only the room for its largest term, which is
  // about `e^x`. It is therefore the better method everywhere the sum fits, and
  // the asymptotic expansion takes over only past that, where the answer is on
  // the edge of overflow anyway.
  let room = if ops.digits <= 30 { 690.0 } else { (ops.digits * 2).to_double() }
  if (ops.to_double)(x) <= room {
    bessel_i_series(v, x, ops)
  } else {
    let pair = bessel_ik_asymptotic(v, x, ops)
    pair.0
  }
}

///|
/// The modified Bessel function of the second kind `K_v(x)`, for `x > 0`.
///
/// For an integer order it is the limit of `(π/2)(I_-v - I_v)/sin vπ`, written
/// out as `K_n(x) = (1/2)(x/2)^(-n) Σ_(k<n) (n-k-1)!/k! (-x²/4)^k
///  + (-1)^(n+1) ln(x/2) I_n(x)
///  + (-1)^n (1/2)(x/2)^n Σ_k (ψ(k+1) + ψ(n+k+1)) / (k! (n+k)!) (x²/4)^k`.
pub fn[T] bessel_k(v : T, x : T, ops : Ops[T]) -> T {
  // `K` is even in its order.
  let order = if (ops.lt)(v, ops.zero) { (ops.neg)(v) } else { v }
  // The series and the asymptotic expansion leave a gap between them that no
  // choice of crossover closes: the series cancels a value orders below the
  // terms that form it, and the expansion's first correction is only small once
  // `x` is several times the order squared. The continued fraction below has
  // neither problem, so at double precision it takes over as soon as it is valid
  // — at `x > 2`.
  //
  // At a wider width the series keeps the digits the fraction would spend on its
  // own summation: measured at a hundred digits, `K_2(8)` from the fraction
  // agrees with `mpmath` to thirty-two places and from the series to fifty. The
  // cancellation the fraction avoids is affordable there, so the older rule
  // stands — the series near the order, the expansion past it.
  if ops.digits <= 30 {
    if (ops.le)(x, (ops.from_int)(2)) {
      bessel_k_series(order, x, ops)
    } else {
      bessel_k_fraction(order, x, ops)
    }
  } else if use_series(order, x, ops) {
    bessel_k_series(order, x, ops)
  } else {
    let pair = bessel_ik_asymptotic(order, x, ops)
    pair.1
  }
}

///|
/// `K_v(x)` for `x > 2`, from the continued fraction of Thompson and Barnett.
///
/// The fraction is the ratio of two contiguous confluent hypergeometric
/// functions, `U(v + 3/2, 2v + 1, 2x) / U(v + 1/2, 2v + 1, 2x)`, evaluated by
/// Steed's algorithm, and the sum that runs beside it is what turns the ratio
/// back into `K_v` itself. It converges for every `x > 2` and does not cancel,
/// which is what closes the gap the series and the expansion leave.
///
/// The order is split into an integer and a remainder in `-1/2 .. 1/2`: the
/// fraction answers for the remainder, and the integer part is raised from it by
/// `K_(k+1) = (2k/x) K_k + K_(k-1)`, the stable direction for `K`.
fn[T] bessel_k_fraction(v : T, x : T, ops : Ops[T]) -> T {
  let two = (ops.from_int)(2)
  let half = (ops.from_decimal)("0.5")
  let quarter = (ops.from_decimal)("0.25")
  let rounded = (ops.to_double)(v).round()
  let whole = rounded.to_int()
  let u = (ops.sub)(v, (ops.from_int)(whole))
  let mu = (ops.sub)((ops.mul)(u, u), quarter)
  let tolerance = (ops.from_decimal)("1e-\{ops.digits + 2}")
  let mut a = mu
  let mut b = (ops.mul)(two, (ops.add)(x, ops.one))
  let mut d = (ops.div)(ops.one, b)
  let mut delta = d
  let mut fraction = d
  let mut previous = ops.zero
  let mut current = ops.one
  let mut c = (ops.neg)(mu)
  let mut q_sum = (ops.neg)(mu)
  let mut sum = (ops.add)(ops.one, (ops.mul)(q_sum, delta))
  let mut k : Int32 = 2
  while k < 4000 {
    a = (ops.sub)(a, (ops.mul)(two, (ops.from_int)(k - 1)))
    b = (ops.add)(b, two)
    d = (ops.div)(ops.one, (ops.add)(b, (ops.mul)(a, d)))
    delta = (ops.mul)(delta, (ops.sub)((ops.mul)(b, d), ops.one))
    fraction = (ops.add)(fraction, delta)
    let q = (ops.div)(
      (ops.sub)(previous, (ops.mul)((ops.sub)(b, two), current)),
      a,
    )
    previous = current
    current = q
    c = (ops.mul)(c, (ops.div)((ops.neg)(a), (ops.from_int)(k)))
    q_sum = (ops.add)(q_sum, (ops.mul)(c, q))
    sum = (ops.add)(sum, (ops.mul)(q_sum, delta))
    if (ops.lt)(
        (ops.abs)((ops.mul)(q_sum, delta)),
        (ops.mul)((ops.abs)(sum), tolerance),
      ) {
      break
    }
    k = k + 1
  }
  let pi = ops.pi
  let scale = (ops.mul)(
    (ops.sqrt)((ops.div)(pi, (ops.mul)(two, x))),
    (ops.exp)((ops.neg)(x)),
  )
  let here = (ops.div)(scale, sum)
  let next = (ops.div)(
    (ops.mul)(
      here,
      (ops.add)((ops.add)((ops.add)(half, u), x), (ops.mul)(mu, fraction)),
    ),
    x,
  )
  let mut low = here
  let mut high = next
  let mut step : Int32 = 1
  while step <= whole {
    let factor = (ops.div)(
      (ops.mul)(two, (ops.add)(u, (ops.from_int)(step))),
      x,
    )
    let raised = (ops.add)((ops.mul)(factor, high), low)
    low = high
    high = raised
    step = step + 1
  }
  low
}

///|
/// Whether the power series is the better of the two regimes here. The series
/// loses about `x/ln 10` digits to cancellation, and the asymptotic needs `x`
/// several times the order before its first terms dominate, so the crossover is
/// where both are still worth their rounding.
fn[T] use_series(v : T, x : T, ops : Ops[T]) -> Bool {
  let limit = (ops.add)((ops.from_int)(12), (ops.mul)((ops.from_int)(2), v))
  (ops.le)(x, limit)
}

///|
/// The order as an integer, or `-1` when it is not a non-negative integer.
fn[T] bessel_integer_order(v : T, ops : Ops[T]) -> Int32 {
  let value = (ops.to_double)(v)
  let rounded = value.round()
  if (value - rounded).abs() < 1.0e-9 && rounded >= 0.0 && rounded < 200.0 {
    rounded.to_int()
  } else {
    -1
  }
}

///|
/// `J_v` and `Y_v` together: the asymptotic expansion answers both from one
/// pair of auxiliary sums, and the series answers each on its own.
fn[T] bessel_jy(v : T, x : T, ops : Ops[T]) -> (T, T) {
  if (ops.le)(x, ops.zero) {
    abort("bessel_j: x must be positive")
  }
  let order = bessel_integer_order(v, ops)
  // Three regimes. The series holds up to `x = 1`; past that the asymptotic
  // expansion takes over once its first correction stops being negligible —
  // it falls like `(v²)² / x`, so `x` has to be several times the order
  // squared — and Steed's method fills the stretch in between.
  if (ops.lt)(ops.one, x) {
    let reach = (ops.add)(
      (ops.mul)((ops.from_int)(8), (ops.mul)(v, v)),
      (ops.from_int)(40),
    )
    if (ops.lt)(reach, x) {
      return bessel_jy_asymptotic(v, x, ops)
    }
    // At a width where the series cannot yet afford the cancellation the stretch
    // costs, Steed's method is the better tool: a continued fraction answers the
    // ratio where the series would need to run long.
    if ops.digits <= 30 {
      return bessel_jy_steed(v, x, ops)
    }
    // At a width that can afford the cancellation, the series is the better
    // tool while `x` is still near the order, and the expansion takes over once
    // it is not.
    if !use_series(v, x, ops) {
      return bessel_jy_asymptotic(v, x, ops)
    }
  }
  let j = bessel_j_series(v, x, ops)
  let y = if order >= 0 {
    bessel_y_order(order, x, ops)
  } else {
    let pi = ops.pi
    let angle = (ops.mul)(pi, v)
    let numerator = (ops.sub)(
      (ops.mul)(j, (ops.cos)(angle)),
      bessel_j_series((ops.neg)(v), x, ops),
    )
    (ops.div)(numerator, (ops.sin)(angle))
  }
  (j, y)
}
