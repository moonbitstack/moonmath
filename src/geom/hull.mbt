///|
/// Computes the CCW convex hull of `points` using Andrew's monotone chain.
pub fn convex_hull(points : ArrayView[@f64.Vec2]) -> Array[@f64.Vec2] {
  let pts : Array[@f64.Vec2] = Array::makei(points.length(), i => points[i])
  if pts.length() <= 1 {
    return pts
  }
  pts.sort_by(fn(a, b) {
    let cx = a.x.compare(b.x)
    if cx != 0 {
      cx
    } else {
      a.y.compare(b.y)
    }
  })
  // Deduplicate coincident points.
  let uniq : Array[@f64.Vec2] = []
  for p in pts {
    if uniq.is_empty() || dist_sq(uniq[uniq.length() - 1], p) > eps * eps {
      uniq.push(p)
    }
  }
  if uniq.length() <= 2 {
    return uniq
  }
  let lower : Array[@f64.Vec2] = []
  for p in uniq {
    while lower.length() >= 2 &&
          orient(lower[lower.length() - 2], lower[lower.length() - 1], p) <= eps {
      ignore(lower.pop())
    }
    lower.push(p)
  }
  let upper : Array[@f64.Vec2] = []
  for i = uniq.length() - 1; i >= 0; i = i - 1 {
    let p = uniq[i]
    while upper.length() >= 2 &&
          orient(upper[upper.length() - 2], upper[upper.length() - 1], p) <= eps {
      ignore(upper.pop())
    }
    upper.push(p)
  }
  ignore(lower.pop())
  ignore(upper.pop())
  for p in upper {
    lower.push(p)
  }
  lower
}

///|
/// Signed shoelace area of a simple polygon (positive for CCW, negative for CW).
pub fn polygon_signed_area(poly : ArrayView[@f64.Vec2]) -> Double {
  let n = poly.length()
  if n < 3 {
    return 0.0
  }
  let mut sum = 0.0
  for i in 0..<n {
    let a = poly[i]
    let b = poly[(i + 1) % n]
    sum += a.x * b.y - a.y * b.x
  }
  sum * 0.5
}

///|
/// Unsigned area of a simple polygon.
pub fn polygon_area(poly : ArrayView[@f64.Vec2]) -> Double {
  polygon_signed_area(poly).abs()
}

///|
/// Centroid (center of mass) of a non-degenerate simple polygon.
pub fn polygon_centroid(poly : ArrayView[@f64.Vec2]) -> @f64.Vec2? {
  let n = poly.length()
  if n == 0 {
    return None
  }
  if n < 3 {
    let mut sx = 0.0
    let mut sy = 0.0
    for p in poly {
      sx += p.x
      sy += p.y
    }
    let k = n.to_double()
    return Some(@f64.Vec2::new(sx / k, sy / k))
  }
  let area = polygon_signed_area(poly)
  if area.abs() <= eps {
    return Some(poly[0])
  }
  let mut cx = 0.0
  let mut cy = 0.0
  for i in 0..<n {
    let a = poly[i]
    let b = poly[(i + 1) % n]
    let cr = a.x * b.y - a.y * b.x
    cx += (a.x + b.x) * cr
    cy += (a.y + b.y) * cr
  }
  let denom = 6.0 * area
  Some(@f64.Vec2::new(cx / denom, cy / denom))
}

///|
/// O(log n) point-in-convex-polygon test (inclusive of boundary) for CCW convex `poly`.
pub fn point_in_convex(poly : ArrayView[@f64.Vec2], p : @f64.Vec2) -> Bool {
  let n = poly.length()
  if n == 0 {
    return false
  }
  if n == 1 {
    return dist_sq(poly[0], p) <= eps * eps
  }
  if n == 2 {
    return orient(poly[0], poly[1], p).abs() <= eps &&
      on_segment(p, poly[0], poly[1])
  }
  if orient(poly[0], poly[1], p) < -eps || orient(poly[0], poly[n - 1], p) > eps {
    return false
  }
  let mut lo = 1
  let mut hi = n - 1
  while hi - lo > 1 {
    let mid = (lo + hi) / 2
    if orient(poly[0], poly[mid], p) >= 0.0 {
      lo = mid
    } else {
      hi = mid
    }
  }
  orient(poly[lo], poly[lo + 1], p) >= -eps
}

///|
/// Winding/ray-casting point-in-polygon test for an arbitrary simple polygon.
pub fn point_in_polygon(poly : ArrayView[@f64.Vec2], p : @f64.Vec2) -> Bool {
  let n = poly.length()
  if n < 3 {
    return false
  }
  let mut inside = false
  for i in 0..<n {
    let a = poly[i]
    let b = poly[(i + 1) % n]
    if orient(a, b, p).abs() <= eps && on_segment(p, a, b) {
      return true
    }
    let cond = (a.y > p.y) != (b.y > p.y)
    if cond {
      let x_int = a.x + (p.y - a.y) * (b.x - a.x) / (b.y - a.y)
      if p.x < x_int {
        inside = !inside
      }
    }
  }
  inside
}

///|
/// Sutherland–Hodgman clipping of `subject` polygon against a CCW convex `clip` polygon.
pub fn clip_polygon(
  subject : ArrayView[@f64.Vec2],
  clip : ArrayView[@f64.Vec2],
) -> Array[@f64.Vec2] {
  let mut out : Array[@f64.Vec2] = Array::makei(subject.length(), i => {
    subject[i]
  })
  let m = clip.length()
  if m < 3 || out.is_empty() {
    return []
  }
  for i in 0..<m {
    let a = clip[i]
    let b = clip[(i + 1) % m]
    let input = out
    out = []
    if input.is_empty() {
      break
    }
    let mut s = input[input.length() - 1]
    for e in input {
      let e_in = orient(a, b, e) >= -eps
      let s_in = orient(a, b, s) >= -eps
      if e_in {
        if !s_in {
          out.push(line_intersect(s, e, a, b))
        }
        out.push(e)
      } else if s_in {
        out.push(line_intersect(s, e, a, b))
      }
      s = e
    }
  }
  out
}

///|
fn line_intersect(
  p1 : @f64.Vec2,
  p2 : @f64.Vec2,
  p3 : @f64.Vec2,
  p4 : @f64.Vec2,
) -> @f64.Vec2 {
  let d1x = p2.x - p1.x
  let d1y = p2.y - p1.y
  let d2x = p4.x - p3.x
  let d2y = p4.y - p3.y
  let denom = d1x * d2y - d1y * d2x
  if denom.abs() <= eps {
    return p1
  }
  let t = ((p3.x - p1.x) * d2y - (p3.y - p1.y) * d2x) / denom
  @f64.Vec2::new(p1.x + t * d1x, p1.y + t * d1y)
}
