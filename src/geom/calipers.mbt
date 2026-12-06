///|
/// Minimum-area oriented bounding rectangle returned by rotating calipers.
pub(all) struct BoundingRect {
  /// Four corners in CCW order.
  corners : Array[@f64.Vec2]
  /// Area of the rectangle.
  area : Double
}

///|
/// Circle defined by center and radius.
pub(all) struct Circle {
  /// Center of the circle.
  center : @f64.Vec2
  /// Non-negative radius.
  radius : Double
}

///|
/// Furthest pair `(distance, p1, p2)` of `points` via rotating calipers in O(n log n).
pub fn diameter_calipers(
  points : ArrayView[@f64.Vec2],
) -> (Double, @f64.Vec2, @f64.Vec2)? {
  let hull = convex_hull(points)
  let n = hull.length()
  if n == 0 {
    return None
  }
  if n == 1 {
    return Some((0.0, hull[0], hull[0]))
  }
  if n == 2 {
    return Some((dist_sq(hull[0], hull[1]).sqrt(), hull[0], hull[1]))
  }
  let mut best_d2 = 0.0
  let mut best_a = hull[0]
  let mut best_b = hull[1]
  let mut j = 1
  for i in 0..<n {
    let ni = (i + 1) % n
    while orient(hull[i], hull[ni], hull[(j + 1) % n]).abs() >
          orient(hull[i], hull[ni], hull[j]).abs() {
      j = (j + 1) % n
    }
    let d1 = dist_sq(hull[i], hull[j])
    if d1 > best_d2 {
      best_d2 = d1
      best_a = hull[i]
      best_b = hull[j]
    }
    let d2 = dist_sq(hull[ni], hull[j])
    if d2 > best_d2 {
      best_d2 = d2
      best_a = hull[ni]
      best_b = hull[j]
    }
  }
  Some((best_d2.sqrt(), best_a, best_b))
}

///|
/// Minimum width between parallel supporting lines of `points` via rotating calipers.
pub fn width_calipers(points : ArrayView[@f64.Vec2]) -> Double {
  let hull = convex_hull(points)
  let n = hull.length()
  if n <= 2 {
    return 0.0
  }
  let mut best = @double.infinity
  let mut j = 1
  for i in 0..<n {
    let ni = (i + 1) % n
    while orient(hull[i], hull[ni], hull[(j + 1) % n]) >
          orient(hull[i], hull[ni], hull[j]) {
      j = (j + 1) % n
    }
    let base = dist_sq(hull[i], hull[ni]).sqrt()
    if base > eps {
      let h = orient(hull[i], hull[ni], hull[j]).abs() / base
      if h < best {
        best = h
      }
    }
  }
  if best == @double.infinity {
    0.0
  } else {
    best
  }
}

///|
/// Minimum-area enclosing rectangle of `points` via rotating calipers.
pub fn min_bounding_rect(points : ArrayView[@f64.Vec2]) -> BoundingRect? {
  let hull = convex_hull(points)
  let n = hull.length()
  if n == 0 {
    return None
  }
  if n == 1 {
    return Some({ corners: [hull[0], hull[0], hull[0], hull[0]], area: 0.0, })
  }
  if n == 2 {
    return Some({ corners: [hull[0], hull[1], hull[1], hull[0]], area: 0.0, })
  }
  let mut best_area = @double.infinity
  let mut best_corners : Array[@f64.Vec2] = []
  for i in 0..<n {
    let ni = (i + 1) % n
    let dx = hull[ni].x - hull[i].x
    let dy = hull[ni].y - hull[i].y
    let len = (dx * dx + dy * dy).sqrt()
    if len <= eps {
      continue
    }
    let ux = dx / len
    let uy = dy / len
    let vx = -uy
    let vy = ux
    let mut min_u = @double.infinity
    let mut max_u = -@double.infinity
    let mut min_v = @double.infinity
    let mut max_v = -@double.infinity
    for p in hull {
      let rx = p.x - hull[i].x
      let ry = p.y - hull[i].y
      let u = rx * ux + ry * uy
      let v = rx * vx + ry * vy
      if u < min_u {
        min_u = u
      }
      if u > max_u {
        max_u = u
      }
      if v < min_v {
        min_v = v
      }
      if v > max_v {
        max_v = v
      }
    }
    let area = (max_u - min_u) * (max_v - min_v)
    if area < best_area {
      best_area = area
      let origin = hull[i]
      best_corners = [
        @f64.Vec2::new(
          origin.x + min_u * ux + min_v * vx,
          origin.y + min_u * uy + min_v * vy,
        ),
        @f64.Vec2::new(
          origin.x + max_u * ux + min_v * vx,
          origin.y + max_u * uy + min_v * vy,
        ),
        @f64.Vec2::new(
          origin.x + max_u * ux + max_v * vx,
          origin.y + max_u * uy + max_v * vy,
        ),
        @f64.Vec2::new(
          origin.x + min_u * ux + max_v * vx,
          origin.y + min_u * uy + max_v * vy,
        ),
      ]
    }
  }
  Some({ corners: best_corners, area: best_area, })
}

///|
fn circle_2(a : @f64.Vec2, b : @f64.Vec2) -> Circle {
  let center = @f64.Vec2::new((a.x + b.x) * 0.5, (a.y + b.y) * 0.5)
  { center, radius: dist_sq(center, a).sqrt(), }
}

///|
fn circle_3(a : @f64.Vec2, b : @f64.Vec2, c : @f64.Vec2) -> Circle {
  let d = 2.0 * (a.x * (b.y - c.y) + b.x * (c.y - a.y) + c.x * (a.y - b.y))
  if d.abs() <= eps {
    let c1 = circle_2(a, b)
    let c2 = circle_2(b, c)
    let c3 = circle_2(a, c)
    let mut best = c1
    if c2.radius > best.radius {
      best = c2
    }
    if c3.radius > best.radius {
      best = c3
    }
    return best
  }
  let a2 = a.x * a.x + a.y * a.y
  let b2 = b.x * b.x + b.y * b.y
  let c2 = c.x * c.x + c.y * c.y
  let ux = (a2 * (b.y - c.y) + b2 * (c.y - a.y) + c2 * (a.y - b.y)) / d
  let uy = (a2 * (c.x - b.x) + b2 * (a.x - c.x) + c2 * (b.x - a.x)) / d
  let center = @f64.Vec2::new(ux, uy)
  { center, radius: dist_sq(center, a).sqrt(), }
}

///|
fn in_circle(c : Circle, p : @f64.Vec2) -> Bool {
  dist_sq(c.center, p).sqrt() <= c.radius + 1.0e-7
}

///|
/// Minimum enclosing circle of `points` in expected O(n) using Welzl's incremental algorithm.
pub fn min_enclosing_circle(points : ArrayView[@f64.Vec2]) -> Circle? {
  let n = points.length()
  if n == 0 {
    return None
  }
  let pts : Array[@f64.Vec2] = Array::makei(n, i => points[i])
  // Deterministic Fisher–Yates shuffle via SplitMix64.
  let mut state = 0x9E3779B97F4A7C15UL
  for i = n - 1; i > 0; i = i - 1 {
    state += 0x9E3779B97F4A7C15UL
    let mut z = state
    z = (z ^ (z >> 30)) * 0xBF58476D1CE4E5B9UL
    z = (z ^ (z >> 27)) * 0x94D049BB133111EBUL
    z = z ^ (z >> 31)
    let j = (z % (i + 1).to_uint64()).to_int()
    let tmp = pts[i]
    pts[i] = pts[j]
    pts[j] = tmp
  }
  let mut c : Circle = { center: pts[0], radius: 0.0, }
  for i in 1..<n {
    if !in_circle(c, pts[i]) {
      c = { center: pts[i], radius: 0.0, }
      for j in 0..<i {
        if !in_circle(c, pts[j]) {
          c = circle_2(pts[i], pts[j])
          for k in 0..<j {
            if !in_circle(c, pts[k]) {
              c = circle_3(pts[i], pts[j], pts[k])
            }
          }
        }
      }
    }
  }
  Some(c)
}
