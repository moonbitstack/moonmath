// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct OtItem3[T] {
  id : Int32
  item : T
  bounds : @moonmath.Aabb3
}

///|
/// Internal octree node.
struct OtNode3[T] {
  bounds : @moonmath.Aabb3
  depth : Int32
  items : Array[OtItem3[T]]
  mut children : Array[Int32]?
}

///|
/// Loose 3D octree for dynamic broad-phase region queries.
pub struct Octree[T] {
  /// Maximum subdivision depth.
  max_depth : Int32
  /// Maximum items per leaf before splitting.
  leaf_cap : Int32
  /// Backing node storage.
  nodes : Array[OtNode3[T]]
  mut count : Int32
}

///|
/// Creates an empty `Octree` covering `bounds`.
pub fn[T] Octree::new(
  bounds : @moonmath.Aabb3,
  max_depth~ : Int32 = 6,
  leaf_cap~ : Int32 = 8,
) -> Octree[T] {
  {
    max_depth,
    leaf_cap,
    nodes: [{ bounds, depth: 0, items: [], children: None, }],
    count: 0,
  }
}

///|
/// Number of inserted items.
pub fn[T] Octree::len(self : Octree[T]) -> Int32 {
  self.count
}

///|
/// Removes all items while preserving the root bounds.
pub fn[T] Octree::clear(self : Octree[T]) -> Unit {
  let root_bounds = self.nodes[0].bounds
  self.nodes.clear()
  self.nodes.push({ bounds: root_bounds, depth: 0, items: [], children: None, })
  self.count = 0
}

///|
fn[T] Octree::subdivide(self : Octree[T], idx : Int32) -> Unit {
  let b = self.nodes[idx].bounds
  let c = b.center()
  let d = self.nodes[idx].depth + 1
  let base = self.nodes.length()
  let kids : Array[Int32] = []
  for oct in 0..<8 {
    let min_x = if (oct & 1) == 0 { b.min.x } else { c.x }
    let max_x = if (oct & 1) == 0 { c.x } else { b.max.x }
    let min_y = if (oct & 2) == 0 { b.min.y } else { c.y }
    let max_y = if (oct & 2) == 0 { c.y } else { b.max.y }
    let min_z = if (oct & 4) == 0 { b.min.z } else { c.z }
    let max_z = if (oct & 4) == 0 { c.z } else { b.max.z }
    let child_bounds = @moonmath.Aabb3::new(
      @moonmath.Vec3::new(min_x, min_y, min_z),
      @moonmath.Vec3::new(max_x, max_y, max_z),
    )
    self.nodes.push({
      bounds: child_bounds,
      depth: d,
      items: [],
      children: None,
    })
    kids.push(base + oct)
  }
  self.nodes[idx].children = Some(kids)
}

///|
fn[T] Octree::insert_at(
  self : Octree[T],
  idx : Int32,
  entry : OtItem3[T],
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
      for k in 0..<8 {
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
pub fn[T] Octree::insert(
  self : Octree[T],
  item : T,
  bounds : @moonmath.Aabb3,
) -> Int32 {
  let id = self.count
  self.count = self.count + 1
  self.insert_at(0, { id, item, bounds, })
  id
}

///|
fn[T] Octree::query_at(
  self : Octree[T],
  idx : Int32,
  query : @moonmath.Aabb3,
  out : Array[T],
) -> Unit {
  if !aabb3_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  for i in 0..<self.nodes[idx].items.length() {
    let e = self.nodes[idx].items[i]
    if aabb3_overlaps(e.bounds, query) {
      out.push(e.item)
    }
  }
  if self.nodes[idx].children is Some(kids) {
    for k in 0..<8 {
      self.query_at(kids[k], query, out)
    }
  }
}

///|
/// Returns all items overlapping `query`.
pub fn[T] Octree::query_aabb(
  self : Octree[T],
  query : @moonmath.Aabb3,
) -> Array[T] {
  let out : Array[T] = []
  self.query_at(0, query, out)
  out
}

///|
fn[T] Octree::query_ids_at(
  self : Octree[T],
  idx : Int32,
  query : @moonmath.Aabb3,
  out : Array[Int32],
) -> Unit {
  if !aabb3_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  for i in 0..<self.nodes[idx].items.length() {
    let e = self.nodes[idx].items[i]
    if aabb3_overlaps(e.bounds, query) {
      out.push(e.id)
    }
  }
  if self.nodes[idx].children is Some(kids) {
    for k in 0..<8 {
      self.query_ids_at(kids[k], query, out)
    }
  }
}

///|
pub impl[T] SpatialIndex3 for Octree[T] with fn item_count(self) {
  self.count
}

///|
pub impl[T] SpatialIndex3 for Octree[T] with fn query_box3(self, query) {
  let out : Array[Int32] = []
  self.query_ids_at(0, query, out)
  out
}
