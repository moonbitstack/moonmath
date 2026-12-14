// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
fn aabb2_overlaps(a : @moonmath.Aabb2, b : @moonmath.Aabb2) -> Bool {
  a.min.x <= b.max.x &&
  b.min.x <= a.max.x &&
  a.min.y <= b.max.y &&
  b.min.y <= a.max.y
}

///|
fn aabb3_overlaps(a : @moonmath.Aabb3, b : @moonmath.Aabb3) -> Bool {
  a.min.x <= b.max.x &&
  b.min.x <= a.max.x &&
  a.min.y <= b.max.y &&
  b.min.y <= a.max.y &&
  a.min.z <= b.max.z &&
  b.min.z <= a.max.z
}

///|
fn aabb2_dist_sq(b : @moonmath.Aabb2, p : @moonmath.Vec2) -> Float {
  let dx = if p.x < b.min.x {
    b.min.x - p.x
  } else if p.x > b.max.x {
    p.x - b.max.x
  } else {
    0.0
  }
  let dy = if p.y < b.min.y {
    b.min.y - p.y
  } else if p.y > b.max.y {
    p.y - b.max.y
  } else {
    0.0
  }
  dx * dx + dy * dy
}

///|
fn aabb3_dist_sq(b : @moonmath.Aabb3, p : @moonmath.Vec3) -> Float {
  let dx = if p.x < b.min.x {
    b.min.x - p.x
  } else if p.x > b.max.x {
    p.x - b.max.x
  } else {
    0.0
  }
  let dy = if p.y < b.min.y {
    b.min.y - p.y
  } else if p.y > b.max.y {
    p.y - b.max.y
  } else {
    0.0
  }
  let dz = if p.z < b.min.z {
    b.min.z - p.z
  } else if p.z > b.max.z {
    p.z - b.max.z
  } else {
    0.0
  }
  dx * dx + dy * dy + dz * dz
}

///|
priv struct Bvh2Node {
  bounds : @moonmath.Aabb2
  left : Int32
  right : Int32
  start : Int32
  count : Int32
}

///|
/// A 2D bounding volume hierarchy over axis-aligned boxes (`Aabb2`), supporting
/// box overlap, point containment, sorted ray picking, and nearest-box lookup.
pub struct Bvh2[T] {
  priv nodes : Array[Bvh2Node]
  priv items : Array[(@moonmath.Aabb2, T)]
}

///|
fn[T] build_bvh2_node(
  nodes : Array[Bvh2Node],
  items : Array[(@moonmath.Aabb2, T)],
  start : Int32,
  stop : Int32,
) -> Int32 {
  let mut bounds = items[start].0
  let mut cmin = bounds.center()
  let mut cmax = cmin
  for i = start + 1; i < stop; i = i + 1 {
    let b = items[i].0
    bounds = bounds.union(b)
    let c = b.center()
    cmin = cmin.min(c)
    cmax = cmax.max(c)
  }
  let count = stop - start
  if count <= 4 {
    let idx = nodes.length()
    nodes.push({ bounds, left: -1, right: -1, start, count, })
    return idx
  }
  let ext = cmax - cmin
  let axis = if ext.x >= ext.y { 0 } else { 1 }
  let slice : Array[(@moonmath.Aabb2, T)] = []
  for i = start; i < stop; i = i + 1 {
    slice.push(items[i])
  }
  slice.sort_by(fn(a, b) {
    let ca = a.0.center()
    let cb = b.0.center()
    if axis == 0 {
      ca.x.compare(cb.x)
    } else {
      ca.y.compare(cb.y)
    }
  })
  for i = 0; i < slice.length(); i = i + 1 {
    items[start + i] = slice[i]
  }
  let mid = start + count / 2
  let idx = nodes.length()
  nodes.push({ bounds, left: -1, right: -1, start: 0, count: 0, })
  let left = build_bvh2_node(nodes, items, start, mid)
  let right = build_bvh2_node(nodes, items, mid, stop)
  nodes[idx] = { bounds, left, right, start: 0, count: 0, }
  idx
}

///|
/// Build a 2D BVH from `(bounds, payload)` entries.
pub fn[T] Bvh2::build(entries : Array[(@moonmath.Aabb2, T)]) -> Bvh2[T] {
  let items = entries.copy()
  let nodes : Array[Bvh2Node] = []
  if !items.is_empty() {
    let _ = build_bvh2_node(nodes, items, 0, items.length())
  }
  { nodes, items, }
}

///|
/// Number of items indexed by this 2D BVH.
pub fn[T] Bvh2::length(self : Bvh2[T]) -> Int32 {
  self.items.length()
}

///|
/// Whether the 2D BVH contains no items.
pub fn[T] Bvh2::is_empty(self : Bvh2[T]) -> Bool {
  self.items.is_empty()
}

///|
/// Overall bounding box enclosing all items, or `None` when empty.
pub fn[T] Bvh2::bounds(self : Bvh2[T]) -> @moonmath.Aabb2? {
  if self.nodes.is_empty() {
    None
  } else {
    Some(self.nodes[0].bounds)
  }
}

///|
/// Return all payloads whose bounding box overlaps `region`.
pub fn[T] Bvh2::query_aabb(
  self : Bvh2[T],
  region : @moonmath.Aabb2,
) -> Array[T] {
  let out : Array[T] = []
  if self.nodes.is_empty() {
    return out
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if !aabb2_overlaps(node.bounds, region) {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        if aabb2_overlaps(b, region) {
          out.push(item)
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  out
}

///|
/// Return all payloads whose bounding box contains `point`.
pub fn[T] Bvh2::query_point(self : Bvh2[T], point : @moonmath.Vec2) -> Array[T] {
  let out : Array[T] = []
  if self.nodes.is_empty() {
    return out
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if !node.bounds.contains_point(point) {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        if b.contains_point(point) {
          out.push(item)
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  out
}

///|
/// Return all `(t, payload)` hits along `ray` within `[0, max_t]`, sorted by ascending `t`.
pub fn[T] Bvh2::query_ray(
  self : Bvh2[T],
  ray : @moonmath.Ray2,
  max_t~ : Float = 3.4028234663852886e38,
) -> Array[(Float, T)] {
  let hits : Array[(Float, T)] = []
  if self.nodes.is_empty() || max_t < 0.0 {
    return hits
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    match ray.intersect_aabb(node.bounds) {
      Some(t) if t <= max_t => ()
      _ => continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        match ray.intersect_aabb(b) {
          Some(t) if t <= max_t => hits.push((t, item))
          _ => ()
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  hits.sort_by(fn(a, b) { a.0.compare(b.0) })
  hits
}

///|
/// Return the closest `(distance, payload)` to `point`, or `None` when empty.
pub fn[T] Bvh2::nearest(self : Bvh2[T], point : @moonmath.Vec2) -> (Float, T)? {
  if self.nodes.is_empty() {
    return None
  }
  let mut best_sq : Float = 3.4028234663852886e38
  let mut best : T? = None
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if aabb2_dist_sq(node.bounds, point) > best_sq {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        let d2 = aabb2_dist_sq(b, point)
        if best is None || d2 < best_sq {
          best_sq = d2
          best = Some(item)
        }
      }
    } else {
      let dl = aabb2_dist_sq(self.nodes[node.left].bounds, point)
      let dr = aabb2_dist_sq(self.nodes[node.right].bounds, point)
      if dl < dr {
        if dr <= best_sq {
          stack.push(node.right)
        }
        if dl <= best_sq {
          stack.push(node.left)
        }
      } else {
        if dl <= best_sq {
          stack.push(node.left)
        }
        if dr <= best_sq {
          stack.push(node.right)
        }
      }
    }
  }
  match best {
    Some(item) => Some((best_sq.sqrt(), item))
    None => None
  }
}

///|
priv struct Bvh3Node {
  bounds : @moonmath.Aabb3
  left : Int32
  right : Int32
  start : Int32
  count : Int32
}

///|
/// A 3D bounding volume hierarchy over axis-aligned boxes (`Aabb3`), supporting
/// box overlap, point containment, sorted ray picking, and nearest-box lookup.
pub struct Bvh3[T] {
  priv nodes : Array[Bvh3Node]
  priv items : Array[(@moonmath.Aabb3, T)]
}

///|
fn[T] build_bvh3_node(
  nodes : Array[Bvh3Node],
  items : Array[(@moonmath.Aabb3, T)],
  start : Int32,
  stop : Int32,
) -> Int32 {
  let mut bounds = items[start].0
  let mut cmin = bounds.center()
  let mut cmax = cmin
  for i = start + 1; i < stop; i = i + 1 {
    let b = items[i].0
    bounds = bounds.union(b)
    let c = b.center()
    cmin = cmin.min(c)
    cmax = cmax.max(c)
  }
  let count = stop - start
  if count <= 4 {
    let idx = nodes.length()
    nodes.push({ bounds, left: -1, right: -1, start, count, })
    return idx
  }
  let ext = cmax - cmin
  let axis = if ext.x >= ext.y && ext.x >= ext.z {
    0
  } else if ext.y >= ext.z {
    1
  } else {
    2
  }
  let slice : Array[(@moonmath.Aabb3, T)] = []
  for i = start; i < stop; i = i + 1 {
    slice.push(items[i])
  }
  slice.sort_by(fn(a, b) {
    let ca = a.0.center()
    let cb = b.0.center()
    if axis == 0 {
      ca.x.compare(cb.x)
    } else if axis == 1 {
      ca.y.compare(cb.y)
    } else {
      ca.z.compare(cb.z)
    }
  })
  for i = 0; i < slice.length(); i = i + 1 {
    items[start + i] = slice[i]
  }
  let mid = start + count / 2
  let idx = nodes.length()
  nodes.push({ bounds, left: -1, right: -1, start: 0, count: 0, })
  let left = build_bvh3_node(nodes, items, start, mid)
  let right = build_bvh3_node(nodes, items, mid, stop)
  nodes[idx] = { bounds, left, right, start: 0, count: 0, }
  idx
}

///|
/// Build a 3D BVH from `(bounds, payload)` entries.
pub fn[T] Bvh3::build(entries : Array[(@moonmath.Aabb3, T)]) -> Bvh3[T] {
  let items = entries.copy()
  let nodes : Array[Bvh3Node] = []
  if !items.is_empty() {
    let _ = build_bvh3_node(nodes, items, 0, items.length())
  }
  { nodes, items, }
}

///|
/// Number of items indexed by this 3D BVH.
pub fn[T] Bvh3::length(self : Bvh3[T]) -> Int32 {
  self.items.length()
}

///|
/// Whether the 3D BVH contains no items.
pub fn[T] Bvh3::is_empty(self : Bvh3[T]) -> Bool {
  self.items.is_empty()
}

///|
/// Overall bounding box enclosing all items, or `None` when empty.
pub fn[T] Bvh3::bounds(self : Bvh3[T]) -> @moonmath.Aabb3? {
  if self.nodes.is_empty() {
    None
  } else {
    Some(self.nodes[0].bounds)
  }
}

///|
/// Return all payloads whose bounding box overlaps `region`.
pub fn[T] Bvh3::query_aabb(
  self : Bvh3[T],
  region : @moonmath.Aabb3,
) -> Array[T] {
  let out : Array[T] = []
  if self.nodes.is_empty() {
    return out
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if !aabb3_overlaps(node.bounds, region) {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        if aabb3_overlaps(b, region) {
          out.push(item)
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  out
}

///|
/// Return all payloads whose bounding box contains `point`.
pub fn[T] Bvh3::query_point(self : Bvh3[T], point : @moonmath.Vec3) -> Array[T] {
  let out : Array[T] = []
  if self.nodes.is_empty() {
    return out
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if !node.bounds.contains_point(point) {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        if b.contains_point(point) {
          out.push(item)
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  out
}

///|
/// Return all `(t, payload)` hits along `ray` within `[0, max_t]`, sorted by ascending `t`.
pub fn[T] Bvh3::query_ray(
  self : Bvh3[T],
  ray : @moonmath.Ray3,
  max_t~ : Float = 3.4028234663852886e38,
) -> Array[(Float, T)] {
  let hits : Array[(Float, T)] = []
  if self.nodes.is_empty() || max_t < 0.0 {
    return hits
  }
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    match ray.intersect_aabb(node.bounds) {
      Some(t) if t <= max_t => ()
      _ => continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        match ray.intersect_aabb(b) {
          Some(t) if t <= max_t => hits.push((t, item))
          _ => ()
        }
      }
    } else {
      stack.push(node.left)
      stack.push(node.right)
    }
  }
  hits.sort_by(fn(a, b) { a.0.compare(b.0) })
  hits
}

///|
/// Return the closest `(distance, payload)` to `point`, or `None` when empty.
pub fn[T] Bvh3::nearest(self : Bvh3[T], point : @moonmath.Vec3) -> (Float, T)? {
  if self.nodes.is_empty() {
    return None
  }
  let mut best_sq : Float = 3.4028234663852886e38
  let mut best : T? = None
  let stack : Array[Int32] = [0]
  while !stack.is_empty() {
    let idx = stack.pop().unwrap()
    let node = self.nodes[idx]
    if aabb3_dist_sq(node.bounds, point) > best_sq {
      continue
    }
    if node.count > 0 {
      for i = node.start; i < node.start + node.count; i = i + 1 {
        let (b, item) = self.items[i]
        let d2 = aabb3_dist_sq(b, point)
        if best is None || d2 < best_sq {
          best_sq = d2
          best = Some(item)
        }
      }
    } else {
      let dl = aabb3_dist_sq(self.nodes[node.left].bounds, point)
      let dr = aabb3_dist_sq(self.nodes[node.right].bounds, point)
      if dl < dr {
        if dr <= best_sq {
          stack.push(node.right)
        }
        if dl <= best_sq {
          stack.push(node.left)
        }
      } else {
        if dl <= best_sq {
          stack.push(node.left)
        }
        if dr <= best_sq {
          stack.push(node.right)
        }
      }
    }
  }
  match best {
    Some(item) => Some((best_sq.sqrt(), item))
    None => None
  }
}
