///|
/// The `J` power series, which converges for every `x` and every order.
fn[T] bessel_j_series(v : T, x : T, ops : Ops[T]) -> T {
  let two = (ops.from_int)(2)
  let four = (ops.from_int)(4)
  let half = (ops.div)(x, two)
  let mut term = (ops.div)(
    (ops.pow)(half, v),
    gamma((ops.add)(v, ops.one), ops),
  )
  let mut sum = term
  let quarter_square = (ops.div)((ops.mul)(x, x), four)
  let mut k : Int32 = 0
  while k < 5000 {
    k = k + 1
    let denominator = (ops.mul)(
      (ops.from_int)(k),
      (ops.add)(v, (ops.from_int)(k)),
    )
    term = (ops.neg)((ops.mul)(term, (ops.div)(quarter_square, denominator)))
    sum = (ops.add)(sum, term)
    if (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(sum), tiny(ops))) {
      break
    }
  }
  sum
}

///|
/// The `I` power series: the same recurrence with no sign change.
fn[T] bessel_i_series(v : T, x : T, ops : Ops[T]) -> T {
  let two = (ops.from_int)(2)
  let four = (ops.from_int)(4)
  let half = (ops.div)(x, two)
  let mut term = (ops.div)(
    (ops.pow)(half, v),
    gamma((ops.add)(v, ops.one), ops),
  )
  let mut sum = term
  let quarter_square = (ops.div)((ops.mul)(x, x), four)
  let mut k : Int32 = 0
  while k < 5000 {
    k = k + 1
    let denominator = (ops.mul)(
      (ops.from_int)(k),
      (ops.add)(v, (ops.from_int)(k)),
    )
    term = (ops.mul)(term, (ops.div)(quarter_square, denominator))
    sum = (ops.add)(sum, term)
    if (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(sum), tiny(ops))) {
      break
    }
  }
  sum
}

///|
/// `Y_n` for a non-negative integer order.
///
/// Orders zero and one come from the logarithmic series directly; the rest are
/// raised from them by `Y_(n+1) = Y_(n-1) + (2n/x) Y_n`. The recurrence is the
/// stable direction for `Y` — it is the dominant solution of the pair, and the
/// forward direction follows it — and it avoids the finite sum in the series,
/// which is the cancellation such a small result would otherwise carry.
fn[T] bessel_y_order(n : Int32, x : T, ops : Ops[T]) -> T {
  if n <= 1 {
    return bessel_y_integer(n, x, ops)
  }
  let two = (ops.from_int)(2)
  let mut previous = bessel_y_integer(0, x, ops)
  let mut current = bessel_y_integer(1, x, ops)
  let mut k : Int32 = 1
  while k < n {
    let step = (ops.mul)(
      (ops.div)((ops.mul)(two, (ops.from_int)(k)), x),
      current,
    )
    let next = (ops.sub)(step, previous)
    previous = current
    current = next
    k = k + 1
  }
  current
}

///|
/// `Y_n` for a non-negative integer order, from the logarithmic series.
fn[T] bessel_y_integer(n : Int32, x : T, ops : Ops[T]) -> T {
  let two = (ops.from_int)(2)
  let pi = ops.pi
  let half = (ops.div)(x, two)
  let j = bessel_j_series((ops.from_int)(n), x, ops)
  // The finite sum: `-(1/π) Σ_(k<n) (n-k-1)!/k! (x/2)^(2k-n)`.
  let mut finite = ops.zero
  let mut k : Int32 = 0
  while k < n {
    let ratio = (ops.div)(factorial(n - k - 1, ops), factorial(k, ops))
    let power = power_of(half, 2 * k - n, ops)
    finite = (ops.add)(finite, (ops.mul)(ratio, power))
    k = k + 1
  }
  let first = (ops.neg)((ops.div)(finite, pi))
  let second = (ops.mul)((ops.div)(two, pi), (ops.mul)((ops.ln)(half), j))
  // The infinite sum: `-(1/π)(x/2)^n Σ_k (ψ(k+1)+ψ(n+k+1))/(k!(n+k)!) (-x²/4)^k`.
  let quarter_square = (ops.neg)((ops.div)((ops.mul)(x, x), (ops.from_int)(4)))
  let mut power = ops.one
  let mut factorial_k = ops.one
  let mut factorial_nk = factorial(n, ops)
  let mut series = ops.zero
  // `ψ(k+1)` and `ψ(n+k+1)` step by `ψ(x+1) = ψ(x) + 1/x`, so the loop calls the
  // digamma twice in all rather than twice per term — and a digamma costs a
  // shifted logarithm.
  let mut psi_k = digamma(ops.one, ops)
  let mut psi_nk = digamma((ops.from_int)(n + 1), ops)
  let mut k : Int32 = 0
  while k < 5000 {
    let coefficient = (ops.div)(
      (ops.add)(psi_k, psi_nk),
      (ops.mul)(factorial_k, factorial_nk),
    )
    let term = (ops.mul)(coefficient, power)
    series = (ops.add)(series, term)
    if (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(series), tiny(ops))) {
      break
    }
    k = k + 1
    power = (ops.mul)(power, quarter_square)
    factorial_k = (ops.mul)(factorial_k, (ops.from_int)(k))
    factorial_nk = (ops.mul)(factorial_nk, (ops.from_int)(n + k))
    psi_k = (ops.add)(psi_k, (ops.div)(ops.one, (ops.from_int)(k)))
    psi_nk = (ops.add)(psi_nk, (ops.div)(ops.one, (ops.from_int)(n + k)))
  }
  let third = (ops.div)(
    (ops.mul)((ops.pow)(half, (ops.from_int)(n)), series),
    pi,
  )
  (ops.sub)((ops.add)(first, second), third)
}

///|
/// `K_v` from the logarithmic series for an integer order, and from the limit
/// `(π/2)(I_-v - I_v)/sin vπ` otherwise.
fn[T] bessel_k_series(v : T, x : T, ops : Ops[T]) -> T {
  let order = bessel_integer_order(v, ops)
  if order < 0 {
    let pi = ops.pi
    let angle = (ops.mul)(pi, v)
    let numerator = (ops.sub)(
      bessel_i_series((ops.neg)(v), x, ops),
      bessel_i_series(v, x, ops),
    )
    return (ops.div)(
      (ops.mul)((ops.div)(pi, (ops.from_int)(2)), numerator),
      (ops.sin)(angle),
    )
  }
  let n = order
  if n >= 2 {
    // `K` is the dominant solution of its recurrence and the modified functions
    // carry the opposite sign to the ordinary ones, so the step adds:
    // `K_(n+1) = K_(n-1) + (2n/x) K_n`. Raised this way it skips the finite sum
    // in the series, which is where the cancellation would come from.
    let two = (ops.from_int)(2)
    let mut previous = bessel_k_direct(0, x, ops)
    let mut current = bessel_k_direct(1, x, ops)
    let mut k : Int32 = 1
    while k < n {
      let step = (ops.mul)(
        (ops.div)((ops.mul)(two, (ops.from_int)(k)), x),
        current,
      )
      let next = (ops.add)(previous, step)
      previous = current
      current = next
      k = k + 1
    }
    return current
  }
  bessel_k_direct(n, x, ops)
}

///|
/// `K_n` for order zero or one, straight from the logarithmic series.
fn[T] bessel_k_direct(n : Int32, x : T, ops : Ops[T]) -> T {
  let two = (ops.from_int)(2)
  let half = (ops.div)(x, two)
  let i_n = bessel_i_series((ops.from_int)(n), x, ops)
  // `(1/2)(x/2)^(-n) Σ_(k<n) (n-k-1)!/k! (-x²/4)^k`
  let mut finite = ops.zero
  let mut k : Int32 = 0
  while k < n {
    let ratio = (ops.div)(factorial(n - k - 1, ops), factorial(k, ops))
    let power = power_of(
      (ops.neg)((ops.div)((ops.mul)(x, x), (ops.from_int)(4))),
      k,
      ops,
    )
    finite = (ops.add)(finite, (ops.mul)(ratio, power))
    k = k + 1
  }
  let leading = (ops.mul)(
    (ops.div)(ops.one, two),
    (ops.mul)(power_of(half, 0 - n, ops), finite),
  )
  // `(-1)^(n+1) ln(x/2) I_n(x)`
  let log_term = (ops.mul)((ops.ln)(half), i_n)
  let log_term = if n % 2 == 0 { (ops.neg)(log_term) } else { log_term }
  // `(-1)^n (1/2)(x/2)^n Σ_k (ψ(k+1)+ψ(n+k+1))/(k!(n+k)!) (x²/4)^k`
  let quarter_square = (ops.div)((ops.mul)(x, x), (ops.from_int)(4))
  let mut power = ops.one
  let mut factorial_k = ops.one
  let mut factorial_nk = factorial(n, ops)
  let mut series = ops.zero
  // `ψ(k+1)` and `ψ(n+k+1)` step by `ψ(x+1) = ψ(x) + 1/x`, so the loop calls the
  // digamma twice in all rather than twice per term — and a digamma costs a
  // shifted logarithm.
  let mut psi_k = digamma(ops.one, ops)
  let mut psi_nk = digamma((ops.from_int)(n + 1), ops)
  let mut k : Int32 = 0
  while k < 5000 {
    let coefficient = (ops.div)(
      (ops.add)(psi_k, psi_nk),
      (ops.mul)(factorial_k, factorial_nk),
    )
    let term = (ops.mul)(coefficient, power)
    series = (ops.add)(series, term)
    if (ops.lt)((ops.abs)(term), (ops.mul)((ops.abs)(series), tiny(ops))) {
      break
    }
    k = k + 1
    power = (ops.mul)(power, quarter_square)
    factorial_k = (ops.mul)(factorial_k, (ops.from_int)(k))
    factorial_nk = (ops.mul)(factorial_nk, (ops.from_int)(n + k))
    psi_k = (ops.add)(psi_k, (ops.div)(ops.one, (ops.from_int)(k)))
    psi_nk = (ops.add)(psi_nk, (ops.div)(ops.one, (ops.from_int)(n + k)))
  }
  let tail = (ops.mul)(
    (ops.div)(ops.one, two),
    (ops.mul)(power_of(half, n, ops), series),
  )
  let tail = if n % 2 == 0 { tail } else { (ops.neg)(tail) }
  (ops.add)((ops.add)(leading, log_term), tail)
}
