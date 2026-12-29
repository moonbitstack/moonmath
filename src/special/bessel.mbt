// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

// The Bessel functions at double precision, from the bodies in
// `special/generic`: the power series where `x` is near the order, the
// asymptotic expansion where it is well past it.

///|
/// The Bessel function of the first kind `J_v(x)`, for `x > 0` and real `v`.
pub fn bessel_j(v : Double, x : Double) -> Double {
  @generic.bessel_j(v, x, @generic.double_algebra)
}

///|
/// The Bessel function of the second kind `Y_v(x)`, for `x > 0` and real `v`.
pub fn bessel_y(v : Double, x : Double) -> Double {
  @generic.bessel_y(v, x, @generic.double_algebra)
}

///|
/// The modified Bessel function of the first kind `I_v(x)`, for `x > 0`.
///
/// It grows like `e^x`, so a large argument runs past the largest finite double.
pub fn bessel_i(v : Double, x : Double) -> Double {
  @generic.bessel_i(v, x, @generic.double_algebra)
}

///|
/// The modified Bessel function of the second kind `K_v(x)`, for `x > 0`.
///
/// It decays like `e^-x`: `bessel_k(0, 40)` is about `8.4e-19`, and the tail
/// keeps falling from there.
pub fn bessel_k(v : Double, x : Double) -> Double {
  @generic.bessel_k(v, x, @generic.double_algebra)
}

///|
/// Bessel function of the first kind of order 0, `J_0(x)`.
pub fn bessel_j0(x : Double) -> Double {
  if x == 0.0 {
    1.0
  } else {
    bessel_j(0.0, x.abs())
  }
}

///|
/// Bessel function of the first kind of order 1, `J_1(x)`.
pub fn bessel_j1(x : Double) -> Double {
  if x == 0.0 {
    0.0
  } else if x < 0.0 {
    -bessel_j(1.0, -x)
  } else {
    bessel_j(1.0, x)
  }
}

///|
/// Bessel function of the first kind of integer order `n`, `J_n(x)`.
pub fn bessel_jn(n : Int32, x : Double) -> Double {
  if x == 0.0 {
    return if n == 0 { 1.0 } else { 0.0 }
  }
  bessel_j(n.to_double(), x.abs())
}

///|
/// Bessel function of the second kind of order 0, `Y_0(x)` for `x > 0`.
pub fn bessel_y0(x : Double) -> Double {
  bessel_y(0.0, x)
}

///|
/// Bessel function of the second kind of order 1, `Y_1(x)` for `x > 0`.
pub fn bessel_y1(x : Double) -> Double {
  bessel_y(1.0, x)
}

///|
/// Bessel function of the second kind of integer order `n`, `Y_n(x)` for `x > 0`.
pub fn bessel_yn(n : Int32, x : Double) -> Double {
  bessel_y(n.to_double(), x)
}

///|
/// Modified Bessel function of the first kind of order 0, `I_0(x)`.
pub fn bessel_i0(x : Double) -> Double {
  if x == 0.0 {
    1.0
  } else {
    bessel_i(0.0, x.abs())
  }
}

///|
/// Modified Bessel function of the first kind of order 1, `I_1(x)`.
pub fn bessel_i1(x : Double) -> Double {
  if x == 0.0 {
    0.0
  } else if x < 0.0 {
    -bessel_i(1.0, -x)
  } else {
    bessel_i(1.0, x)
  }
}

///|
/// Exponentially scaled modified Bessel function `exp(-|x|) * I_0(x)` (overflow-safe).
pub fn bessel_i0e(x : Double) -> Double {
  let a = x.abs()
  if a == 0.0 {
    return 1.0
  }
  if a <= 20.0 {
    return @math.exp(-a) * bessel_i(0.0, a)
  }
  let inv = 1.0 / (8.0 * a)
  let mut sum = 1.0
  let mut term = 1.0
  for k in 1..<25 {
    let f = (2 * k - 1).to_double()
    term = term * f * f * inv / k.to_double()
    sum = sum + term
    if term.abs() <= 1.0e-16 * sum.abs() {
      break
    }
  }
  sum / (2.0 * @math.PI * a).sqrt()
}

///|
/// Exponentially scaled modified Bessel function `exp(-|x|) * I_1(x)` (overflow-safe).
pub fn bessel_i1e(x : Double) -> Double {
  let sign = if x < 0.0 { -1.0 } else { 1.0 }
  let a = x.abs()
  if a == 0.0 {
    return 0.0
  }
  if a <= 20.0 {
    return sign * @math.exp(-a) * bessel_i(1.0, a)
  }
  let inv = 1.0 / (8.0 * a)
  let mut sum = 1.0
  let mut term = 1.0
  for k in 1..<25 {
    let f = (2 * k - 1).to_double()
    term = term * (4.0 - f * f) * inv / k.to_double()
    sum = sum + term
    if term.abs() <= 1.0e-16 * sum.abs() {
      break
    }
  }
  sign * sum / (2.0 * @math.PI * a).sqrt()
}

///|
/// Modified Bessel function of the second kind of order 0, `K_0(x)` for `x > 0`.
pub fn bessel_k0(x : Double) -> Double {
  bessel_k(0.0, x)
}

///|
/// Modified Bessel function of the second kind of order 1, `K_1(x)` for `x > 0`.
pub fn bessel_k1(x : Double) -> Double {
  bessel_k(1.0, x)
}

///|
/// Spherical Bessel function of the first kind `j_n(x) = sqrt(pi/(2x)) * J_{n+0.5}(x)`.
pub fn sph_bessel_j(n : Int32, x : Double) -> Double {
  if x == 0.0 {
    return if n == 0 { 1.0 } else { 0.0 }
  }
  let scale = (0.5 * @math.PI / x).sqrt()
  scale * bessel_j(n.to_double() + 0.5, x)
}
