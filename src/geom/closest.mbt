///|
fn closest_rec(
  pts : Array[@f64.Vec2],
  l : Int32,
  r : Int32,
) -> (Double, @f64.Vec2, @f64.Vec2) {
  let len = r - l
  if len <= 3 {
    let mut best_d2 = @double.infinity
    let mut best_a = pts[l]
    let mut best_b = pts[l + 1]
    for i in l..<r {
      for j in (i + 1)..<r {
        let d2 = dist_sq(pts[i], pts[j])
        if d2 < best_d2 {
          best_d2 = d2
          best_a = pts[i]
          best_b = pts[j]
        }
      }
    }
    return (best_d2, best_a, best_b)
  }
  let mid = (l + r) / 2
  let mid_x = pts[mid].x
  let (dl, al, bl) = closest_rec(pts, l, mid)
  let (dr, ar, br) = closest_rec(pts, mid, r)
  let mut best_d2 = dl
  let mut best_a = al
  let mut best_b = bl
  if dr < best_d2 {
    best_d2 = dr
    best_a = ar
    best_b = br
  }
  let strip : Array[@f64.Vec2] = []
  for i in l..<r {
    let dx = pts[i].x - mid_x
    if dx * dx < best_d2 {
      strip.push(pts[i])
    }
  }
  strip.sort_by(fn(a, b) { a.y.compare(b.y) })
  for i in 0..<strip.length() {
    for j in (i + 1)..<strip.length() {
      let dy = strip[j].y - strip[i].y
      if dy * dy >= best_d2 {
        break
      }
      let d2 = dist_sq(strip[i], strip[j])
      if d2 < best_d2 {
        best_d2 = d2
        best_a = strip[i]
        best_b = strip[j]
      }
    }
  }
  (best_d2, best_a, best_b)
}

///|
/// Finds the closest pair `(distance, p1, p2)` among `points` in O(n log n), or `None` if `< 2` points.
pub fn closest_pair(
  points : ArrayView[@f64.Vec2],
) -> (Double, @f64.Vec2, @f64.Vec2)? {
  if points.length() < 2 {
    return None
  }
  let pts : Array[@f64.Vec2] = Array::makei(points.length(), i => points[i])
  pts.sort_by(fn(a, b) {
    let c = a.x.compare(b.x)
    if c != 0 {
      c
    } else {
      a.y.compare(b.y)
    }
  })
  let (d2, a, b) = closest_rec(pts, 0, pts.length())
  Some((d2.sqrt(), a, b))
}
