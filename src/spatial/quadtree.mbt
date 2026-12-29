// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct QtItem2[T] {
  id : Int32
  item : T
  bounds : @moonmath.Aabb2
}

///|
/// Internal quadtree node.
struct QtNode2[T] {
  bounds : @moonmath.Aabb2
  depth : Int32
  items : Array[QtItem2[T]]
  mut children : Array[Int32]?
}

///|
/// Loose 2D quadtree for dynamic broad-phase region queries.
pub struct Quadtree[T] {
  /// Maximum subdivision depth.
  max_depth : Int32
  /// Maximum items per leaf before splitting.
  leaf_cap : Int32
  /// Backing node storage.
  nodes : Array[QtNode2[T]]
  mut count : Int32
}

///|
/// Creates an empty `Quadtree` covering `bounds`.
pub fn[T] Quadtree::new(
  bounds : @moonmath.Aabb2,
  max_depth~ : Int32 = 6,
  leaf_cap~ : Int32 = 8,
) -> Quadtree[T] {
  {
    max_depth,
    leaf_cap,
    nodes: [{ bounds, depth: 0, items: [], children: None, }],
    count: 0,
  }
}

///|
/// Number of inserted items.
pub fn[T] Quadtree::len(self : Quadtree[T]) -> Int32 {
  self.count
}

///|
/// Removes all items while preserving the root bounds.
pub fn[T] Quadtree::clear(self : Quadtree[T]) -> Unit {
  let root_bounds = self.nodes[0].bounds
  self.nodes.clear()
  self.nodes.push({ bounds: root_bounds, depth: 0, items: [], children: None, })
  self.count = 0
}

///|
fn[T] Quadtree::subdivide(self : Quadtree[T], idx : Int32) -> Unit {
  let b = self.nodes[idx].bounds
  let c = b.center()
  let d = self.nodes[idx].depth + 1
  let base = self.nodes.length()
  let q0 = @moonmath.Aabb2::new(b.min, c)
  let q1 = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(c.x, b.min.y),
    @moonmath.Vec2::new(b.max.x, c.y),
  )
  let q2 = @moonmath.Aabb2::new(
    @moonmath.Vec2::new(b.min.x, c.y),
    @moonmath.Vec2::new(c.x, b.max.y),
  )
  let q3 = @moonmath.Aabb2::new(c, b.max)
  self.nodes.push({ bounds: q0, depth: d, items: [], children: None, })
  self.nodes.push({ bounds: q1, depth: d, items: [], children: None, })
  self.nodes.push({ bounds: q2, depth: d, items: [], children: None, })
  self.nodes.push({ bounds: q3, depth: d, items: [], children: None, })
  self.nodes[idx].children = Some([base, base + 1, base + 2, base + 3])
}

///|
fn[T] Quadtree::insert_at(
  self : Quadtree[T],
  idx : Int32,
  entry : QtItem2[T],
) -> Unit {
  if self.nodes[idx].children is None &&
    (
      self.nodes[idx].items.length() < self.leaf_cap ||
      self.nodes[idx].depth >= self.max_depth
    ) {
    self.nodes[idx].items.push(entry)
    return
  }
  if self.nodes[idx].children is None {
    self.subdivide(idx)
    let old = self.nodes[idx].items.copy()
    self.nodes[idx].items.clear()
    for i in 0..<old.length() {
      self.insert_at(idx, old[i])
    }
  }
  match self.nodes[idx].children {
    Some(kids) => {
      let mut fit = -1
      for k in 0..<4 {
        if self.nodes[kids[k]].bounds.contains(entry.bounds) {
          fit = kids[k]
          break
        }
      }
      if fit >= 0 {
        self.insert_at(fit, entry)
      } else {
        self.nodes[idx].items.push(entry)
      }
    }
    None => self.nodes[idx].items.push(entry)
  }
}

///|
/// Inserts an item with bounding box `bounds`.
pub fn[T] Quadtree::insert(
  self : Quadtree[T],
  item : T,
  bounds : @moonmath.Aabb2,
) -> Int32 {
  let id = self.count
  self.count = self.count + 1
  self.insert_at(0, { id, item, bounds, })
  id
}

///|
fn[T] Quadtree::query_at(
  self : Quadtree[T],
  idx : Int32,
  query : @moonmath.Aabb2,
  out : Array[T],
) -> Unit {
  if !aabb2_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  for i in 0..<self.nodes[idx].items.length() {
    let e = self.nodes[idx].items[i]
    if aabb2_overlaps(e.bounds, query) {
      out.push(e.item)
    }
  }
  if self.nodes[idx].children is Some(kids) {
    for k in 0..<4 {
      self.query_at(kids[k], query, out)
    }
  }
}

///|
/// Returns all items overlapping `query`.
pub fn[T] Quadtree::query_aabb(
  self : Quadtree[T],
  query : @moonmath.Aabb2,
) -> Array[T] {
  let out : Array[T] = []
  self.query_at(0, query, out)
  out
}

///|
fn[T] Quadtree::query_ids_at(
  self : Quadtree[T],
  idx : Int32,
  query : @moonmath.Aabb2,
  out : Array[Int32],
) -> Unit {
  if !aabb2_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  for i in 0..<self.nodes[idx].items.length() {
    let e = self.nodes[idx].items[i]
    if aabb2_overlaps(e.bounds, query) {
      out.push(e.id)
    }
  }
  if self.nodes[idx].children is Some(kids) {
    for k in 0..<4 {
      self.query_ids_at(kids[k], query, out)
    }
  }
}

///|
pub impl[T] SpatialIndex2 for Quadtree[T] with fn item_count(self) {
  self.count
}

///|
pub impl[T] SpatialIndex2 for Quadtree[T] with fn query_box2(self, query) {
  let out : Array[Int32] = []
  self.query_ids_at(0, query, out)
  out
}
