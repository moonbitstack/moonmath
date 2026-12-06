///|
let eps : Double = 1.0e-9

///|
/// 2D cross product of vectors `a` and `b`.
pub fn cross(a : @f64.Vec2, b : @f64.Vec2) -> Double {
  a.x * b.y - a.y * b.x
}

///|
/// Signed twice-area orientation of `(a, b, c)`: positive for CCW, negative for CW, zero for collinear.
pub fn orient(a : @f64.Vec2, b : @f64.Vec2, c : @f64.Vec2) -> Double {
  (b.x - a.x) * (c.y - a.y) - (b.y - a.y) * (c.x - a.x)
}

///|
/// Squared Euclidean distance between `a` and `b`.
pub fn dist_sq(a : @f64.Vec2, b : @f64.Vec2) -> Double {
  let dx = a.x - b.x
  let dy = a.y - b.y
  dx * dx + dy * dy
}

///|
/// Positive if `d` lies strictly inside the circumcircle of CCW triangle `(a, b, c)`.
pub fn incircle(
  a : @f64.Vec2,
  b : @f64.Vec2,
  c : @f64.Vec2,
  d : @f64.Vec2,
) -> Double {
  let ax = a.x - d.x
  let ay = a.y - d.y
  let bx = b.x - d.x
  let by = b.y - d.y
  let cx = c.x - d.x
  let cy = c.y - d.y
  let a2 = ax * ax + ay * ay
  let b2 = bx * bx + by * by
  let c2 = cx * cx + cy * cy
  let det = ax * (by * c2 - cy * b2) -
    ay * (bx * c2 - cx * b2) +
    a2 * (bx * cy - cx * by)
  if orient(a, b, c) >= 0.0 {
    det
  } else {
    -det
  }
}

///|
fn on_segment(p : @f64.Vec2, a : @f64.Vec2, b : @f64.Vec2) -> Bool {
  p.x >= @cmp.minimum(a.x, b.x) - eps &&
  p.x <= @cmp.maximum(a.x, b.x) + eps &&
  p.y >= @cmp.minimum(a.y, b.y) - eps &&
  p.y <= @cmp.maximum(a.y, b.y) + eps
}

///|
/// Returns `true` if closed segments `ab` and `cd` intersect.
pub fn segments_intersect(
  a : @f64.Vec2,
  b : @f64.Vec2,
  c : @f64.Vec2,
  d : @f64.Vec2,
) -> Bool {
  let o1 = orient(a, b, c)
  let o2 = orient(a, b, d)
  let o3 = orient(c, d, a)
  let o4 = orient(c, d, b)
  if ((o1 > eps && o2 < -eps) || (o1 < -eps && o2 > eps)) &&
    ((o3 > eps && o4 < -eps) || (o3 < -eps && o4 > eps)) {
    return true
  }
  if o1.abs() <= eps && on_segment(c, a, b) {
    return true
  }
  if o2.abs() <= eps && on_segment(d, a, b) {
    return true
  }
  if o3.abs() <= eps && on_segment(a, c, d) {
    return true
  }
  if o4.abs() <= eps && on_segment(b, c, d) {
    return true
  }
  false
}

///|
/// Computes the intersection point of segments `ab` and `cd`, or `None` if disjoint/collinear-overlapping.
pub fn segment_intersection(
  a : @f64.Vec2,
  b : @f64.Vec2,
  c : @f64.Vec2,
  d : @f64.Vec2,
) -> @f64.Vec2? {
  let r = @f64.Vec2::new(b.x - a.x, b.y - a.y)
  let s = @f64.Vec2::new(d.x - c.x, d.y - c.y)
  let denom = cross(r, s)
  if denom.abs() <= eps {
    return None
  }
  let qp = @f64.Vec2::new(c.x - a.x, c.y - a.y)
  let t = cross(qp, s) / denom
  let u = cross(qp, r) / denom
  if t >= -eps && t <= 1.0 + eps && u >= -eps && u <= 1.0 + eps {
    Some(@f64.Vec2::new(a.x + t * r.x, a.y + t * r.y))
  } else {
    None
  }
}
