// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
/// Error-free sum `(hi, lo)` such that `a + b == hi + lo` exactly in IEEE-754 double.
fn two_sum(a : Double, b : Double) -> (Double, Double) {
  let x = a + b
  let bv = x - a
  let av = x - bv
  let br = b - bv
  let ar = a - av
  (x, ar + br)
}

///|
/// Veltkamp split of a double into high and low 26-bit parts.
fn split_f64(a : Double) -> (Double, Double) {
  let c = 134217729.0 * a
  let abig = c - a
  let hi = c - abig
  (hi, a - hi)
}

///|
/// Error-free product `(hi, lo)` such that `a * b == hi + lo` exactly.
fn two_prod(a : Double, b : Double) -> (Double, Double) {
  let x = a * b
  let (ahi, alo) = split_f64(a)
  let (bhi, blo) = split_f64(b)
  let err1 = x - ahi * bhi
  let err2 = err1 - alo * bhi
  let err3 = err2 - ahi * blo
  (x, alo * blo - err3)
}

///|
/// Double-double pair addition `(ah, al) + (bh, bl)`.
fn dd_add(a : (Double, Double), b : (Double, Double)) -> (Double, Double) {
  let (s1, s2) = two_sum(a.0, b.0)
  let (t1, t2) = two_sum(a.1, b.1)
  let c = s2 + t1
  let (v1, v2) = two_sum(s1, c)
  two_sum(v1, v2 + t2)
}

///|
/// Double-double subtraction `(ah, al) - (bh, bl)`.
fn dd_sub(a : (Double, Double), b : (Double, Double)) -> (Double, Double) {
  dd_add(a, (-b.0, -b.1))
}

///|
/// Double-double product `(ah, al) * (bh, bl)`.
fn dd_mul(a : (Double, Double), b : (Double, Double)) -> (Double, Double) {
  let (p1, p2) = two_prod(a.0, b.0)
  two_sum(p1, p2 + a.0 * b.1 + a.1 * b.0)
}

///|
/// Adaptive exact 2D orientation predicate using a fast floating-point filter
/// falling back to double-double compensated arithmetic on near-collinear inputs.
pub fn orient2d_exact(a : @f64.Vec2, b : @f64.Vec2, c : @f64.Vec2) -> Double {
  let detleft = (a.x - c.x) * (b.y - c.y)
  let detright = (a.y - c.y) * (b.x - c.x)
  let det = detleft - detright
  let detsum = if detleft > 0.0 {
    if detright <= 0.0 {
      return det
    } else {
      detleft + detright
    }
  } else if detleft < 0.0 {
    if detright >= 0.0 {
      return det
    } else {
      -detleft - detright
    }
  } else {
    return det
  }
  // Shewchuk error bound for IEEE-754 double (`3.3306690738754716e-16`).
  if det.abs() >= 3.3306690738754716e-16 * detsum {
    return det
  }
  let acx = two_sum(a.x, -c.x)
  let bcy = two_sum(b.y, -c.y)
  let acy = two_sum(a.y, -c.y)
  let bcx = two_sum(b.x, -c.x)
  let exact = dd_sub(dd_mul(acx, bcy), dd_mul(acy, bcx))
  exact.0 + exact.1
}

///|
/// Adaptive exact 2D incircle predicate using double-double fallback when
/// the floating-point determinant falls inside Shewchuk's uncertainty zone.
pub fn incircle_exact(
  a : @f64.Vec2,
  b : @f64.Vec2,
  c : @f64.Vec2,
  d : @f64.Vec2,
) -> Double {
  let adx = a.x - d.x
  let ady = a.y - d.y
  let bdx = b.x - d.x
  let bdy = b.y - d.y
  let cdx = c.x - d.x
  let cdy = c.y - d.y
  let bdxcdy = bdx * cdy
  let cdxbdy = cdx * bdy
  let alift = adx * adx + ady * ady
  let cdxady = cdx * ady
  let adxcdy = adx * cdy
  let blift = bdx * bdx + bdy * bdy
  let adxbdy = adx * bdy
  let bdxady = bdx * ady
  let clift = cdx * cdx + cdy * cdy
  let det = alift * (bdxcdy - cdxbdy) +
    blift * (cdxady - adxcdy) +
    clift * (adxbdy - bdxady)
  let permanent = (bdxcdy.abs() + cdxbdy.abs()) * alift +
    (cdxady.abs() + adxcdy.abs()) * blift +
    (adxbdy.abs() + bdxady.abs()) * clift
  let raw = if det.abs() > 1.1102230246251565e-14 * permanent {
    det
  } else {
    let ax = two_sum(a.x, -d.x)
    let ay = two_sum(a.y, -d.y)
    let bx = two_sum(b.x, -d.x)
    let by = two_sum(b.y, -d.y)
    let cx = two_sum(c.x, -d.x)
    let cy = two_sum(c.y, -d.y)
    let a2 = dd_add(dd_mul(ax, ax), dd_mul(ay, ay))
    let b2 = dd_add(dd_mul(bx, bx), dd_mul(by, by))
    let c2 = dd_add(dd_mul(cx, cx), dd_mul(cy, cy))
    let t1 = dd_mul(a2, dd_sub(dd_mul(bx, cy), dd_mul(cx, by)))
    let t2 = dd_mul(b2, dd_sub(dd_mul(cx, ay), dd_mul(ax, cy)))
    let t3 = dd_mul(c2, dd_sub(dd_mul(ax, by), dd_mul(bx, ay)))
    let sum = dd_add(dd_add(t1, t2), t3)
    sum.0 + sum.1
  }
  if orient2d_exact(a, b, c) >= 0.0 {
    raw
  } else {
    -raw
  }
}
