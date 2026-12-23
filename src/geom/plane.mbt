///|
/// Directed half-plane keeping points to the left of ray `origin + t * dir` (`cross(dir, p - origin) >= 0`).
pub(all) struct HalfPlane {
  /// Point on the boundary line.
  origin : @f64.Vec2
  /// Direction vector along the boundary (interior lies to the left).
  dir : @f64.Vec2
}

///|
/// Constructs the left half-plane of the directed line from `a` to `b`.
pub fn HalfPlane::from_points(a : @f64.Vec2, b : @f64.Vec2) -> HalfPlane {
  { origin: a, dir: @f64.Vec2::new(b.x - a.x, b.y - a.y), }
}

///|
fn HalfPlane::contains(self : HalfPlane, p : @f64.Vec2) -> Bool {
  cross(self.dir, @f64.Vec2::new(p.x - self.origin.x, p.y - self.origin.y)) >=
  -eps
}

///|
fn hp_intersect(a : HalfPlane, b : HalfPlane) -> @f64.Vec2 {
  let denom = cross(a.dir, b.dir)
  if denom.abs() <= eps {
    return a.origin
  }
  let diff = @f64.Vec2::new(b.origin.x - a.origin.x, b.origin.y - a.origin.y)
  let t = cross(diff, b.dir) / denom
  @f64.Vec2::new(a.origin.x + t * a.dir.x, a.origin.y + t * a.dir.y)
}

///|
fn hp_angle(hp : HalfPlane) -> Double {
  @math.atan2(hp.dir.y, hp.dir.x)
}

///|
/// Computes the CCW convex polygon intersection of `planes` in O(n log n) (`[]` if empty or degenerate).
pub fn half_plane_intersection(
  planes : ArrayView[HalfPlane],
) -> Array[@f64.Vec2] {
  let sorted : Array[(Double, HalfPlane)] = []
  for hp in planes {
    if hp.dir.x * hp.dir.x + hp.dir.y * hp.dir.y > eps * eps {
      sorted.push((hp_angle(hp), hp))
    }
  }
  if sorted.length() < 3 {
    return []
  }
  sorted.sort_by(fn(a, b) { a.0.compare(b.0) })
  // Keep only the tightest half-plane per parallel angle.
  let dedup : Array[HalfPlane] = []
  for item in sorted {
    let hp = item.1
    if dedup.is_empty() {
      dedup.push(hp)
    } else {
      let last = dedup[dedup.length() - 1]
      if cross(last.dir, hp.dir).abs() <= eps &&
        last.dir.x * hp.dir.x + last.dir.y * hp.dir.y > 0.0 {
        if last.contains(hp.origin) {
          dedup[dedup.length() - 1] = hp
        }
      } else {
        dedup.push(hp)
      }
    }
  }
  let dq : Array[HalfPlane] = []
  let mut head = 0
  for hp in dedup {
    while dq.length() - head >= 2 &&
          !hp.contains(hp_intersect(dq[dq.length() - 2], dq[dq.length() - 1])) {
      ignore(dq.pop())
    }
    while dq.length() - head >= 2 &&
          !hp.contains(hp_intersect(dq[head], dq[head + 1])) {
      head += 1
    }
    if dq.length() - head >= 1 &&
      cross(dq[dq.length() - 1].dir, hp.dir) <= eps &&
      dq[dq.length() - 1].dir.x * hp.dir.x +
      dq[dq.length() - 1].dir.y * hp.dir.y <
      0.0 {
      if !hp.contains(dq[dq.length() - 1].origin) {
        return []
      }
    }
    dq.push(hp)
  }
  while dq.length() - head >= 3 &&
        !dq[head].contains(
          hp_intersect(dq[dq.length() - 2], dq[dq.length() - 1]),
        ) {
    ignore(dq.pop())
  }
  while dq.length() - head >= 3 &&
        !dq[dq.length() - 1].contains(hp_intersect(dq[head], dq[head + 1])) {
    head += 1
  }
  let len = dq.length() - head
  if len < 3 {
    return []
  }
  let poly : Array[@f64.Vec2] = []
  for i in 0..<len {
    let a = dq[head + i]
    let b = dq[head + (i + 1) % len]
    if cross(a.dir, b.dir).abs() <= eps {
      return []
    }
    poly.push(hp_intersect(a, b))
  }
  poly
}
