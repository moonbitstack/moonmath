// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
priv struct RtEntry2[T] {
  id : Int32
  item : T
  bounds : @moonmath.Aabb2
}

///|
/// Internal R-tree node.
struct RtNode2[T] {
  mut bounds : @moonmath.Aabb2
  is_leaf : Bool
  entries : Array[RtEntry2[T]]
  children : Array[Int32]
}

///|
/// 2D R-Tree with minimum-area-enlargement insertion and STR bulk loading.
pub struct RTree2[T] {
  /// Maximum entries per node before splitting.
  max_entries : Int32
  /// Backing node storage.
  nodes : Array[RtNode2[T]]
  mut root : Int32
  mut count : Int32
}

///|
/// Creates an empty `RTree2`.
pub fn[T] RTree2::new(max_entries~ : Int32 = 8) -> RTree2[T] {
  let cap = if max_entries < 4 { 4 } else { max_entries }
  { max_entries: cap, nodes: [], root: -1, count: 0, }
}

///|
/// Number of inserted items.
pub fn[T] RTree2::len(self : RTree2[T]) -> Int32 {
  self.count
}

///|
fn[T] RTree2::recompute_bounds(self : RTree2[T], idx : Int32) -> Unit {
  let n = self.nodes[idx]
  if n.is_leaf {
    if n.entries.length() == 0 {
      return
    }
    let mut b = n.entries[0].bounds
    for i in 1..<n.entries.length() {
      b = b.union(n.entries[i].bounds)
    }
    n.bounds = b
  } else {
    if n.children.length() == 0 {
      return
    }
    let mut b = self.nodes[n.children[0]].bounds
    for i in 1..<n.children.length() {
      b = b.union(self.nodes[n.children[i]].bounds)
    }
    n.bounds = b
  }
}

///|
fn[T] RTree2::choose_child(
  self : RTree2[T],
  idx : Int32,
  bounds : @moonmath.Aabb2,
) -> Int32 {
  let kids = self.nodes[idx].children
  let mut best = kids[0]
  let mut best_inc = self.nodes[best].bounds.union(bounds).area() -
    self.nodes[best].bounds.area()
  let mut best_area = self.nodes[best].bounds.area()
  for i in 1..<kids.length() {
    let k = kids[i]
    let ka = self.nodes[k].bounds.area()
    let inc = self.nodes[k].bounds.union(bounds).area() - ka
    if inc < best_inc || (inc == best_inc && ka < best_area) {
      best = k
      best_inc = inc
      best_area = ka
    }
  }
  best
}

///|
fn[T] RTree2::split_leaf(self : RTree2[T], idx : Int32) -> Int32 {
  let entries = self.nodes[idx].entries
  let b = self.nodes[idx].bounds
  let sz = b.size()
  if sz.x >= sz.y {
    entries.sort_by(fn(a, c) {
      a.bounds.center().x.compare(c.bounds.center().x)
    })
  } else {
    entries.sort_by(fn(a, c) {
      a.bounds.center().y.compare(c.bounds.center().y)
    })
  }
  let mid = entries.length() / 2
  let right_entries : Array[RtEntry2[T]] = []
  while entries.length() > mid {
    right_entries.push(entries.unsafe_pop())
  }
  let r_idx = self.nodes.length()
  self.nodes.push({
    bounds: right_entries[0].bounds,
    is_leaf: true,
    entries: right_entries,
    children: [],
  })
  self.recompute_bounds(idx)
  self.recompute_bounds(r_idx)
  r_idx
}

///|
fn[T] RTree2::split_internal(self : RTree2[T], idx : Int32) -> Int32 {
  let kids = self.nodes[idx].children
  let b = self.nodes[idx].bounds
  let sz = b.size()
  let nodes = self.nodes
  if sz.x >= sz.y {
    kids.sort_by(fn(a, c) {
      nodes[a].bounds.center().x.compare(nodes[c].bounds.center().x)
    })
  } else {
    kids.sort_by(fn(a, c) {
      nodes[a].bounds.center().y.compare(nodes[c].bounds.center().y)
    })
  }
  let mid = kids.length() / 2
  let right_kids : Array[Int32] = []
  while kids.length() > mid {
    right_kids.push(kids.unsafe_pop())
  }
  let r_idx = self.nodes.length()
  self.nodes.push({
    bounds: self.nodes[right_kids[0]].bounds,
    is_leaf: false,
    entries: [],
    children: right_kids,
  })
  self.recompute_bounds(idx)
  self.recompute_bounds(r_idx)
  r_idx
}

///|
fn[T] RTree2::insert_rec(
  self : RTree2[T],
  idx : Int32,
  entry : RtEntry2[T],
) -> Int32? {
  if self.nodes[idx].is_leaf {
    self.nodes[idx].entries.push(entry)
    self.nodes[idx].bounds = self.nodes[idx].bounds.union(entry.bounds)
    if self.nodes[idx].entries.length() > self.max_entries {
      return Some(self.split_leaf(idx))
    }
    return None
  }
  let child = self.choose_child(idx, entry.bounds)
  match self.insert_rec(child, entry) {
    Some(split_child) => {
      self.nodes[idx].children.push(split_child)
      self.recompute_bounds(idx)
      if self.nodes[idx].children.length() > self.max_entries {
        Some(self.split_internal(idx))
      } else {
        None
      }
    }
    None => {
      self.nodes[idx].bounds = self.nodes[idx].bounds.union(entry.bounds)
      None
    }
  }
}

///|
/// Inserts an item with bounding box `bounds`.
pub fn[T] RTree2::insert(
  self : RTree2[T],
  item : T,
  bounds : @moonmath.Aabb2,
) -> Int32 {
  let id = self.count
  self.count = self.count + 1
  let entry : RtEntry2[T] = { id, item, bounds, }
  if self.root < 0 {
    self.root = 0
    self.nodes.push({ bounds, is_leaf: true, entries: [entry], children: [], })
    return id
  }
  match self.insert_rec(self.root, entry) {
    Some(right) => {
      let left = self.root
      let new_root = self.nodes.length()
      let b = self.nodes[left].bounds.union(self.nodes[right].bounds)
      self.nodes.push({
        bounds: b,
        is_leaf: false,
        entries: [],
        children: [left, right],
      })
      self.root = new_root
    }
    None => ()
  }
  id
}

///|
fn[T] RTree2::query_rec(
  self : RTree2[T],
  idx : Int32,
  query : @moonmath.Aabb2,
  out : Array[T],
) -> Unit {
  if !aabb2_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  if self.nodes[idx].is_leaf {
    for i in 0..<self.nodes[idx].entries.length() {
      let e = self.nodes[idx].entries[i]
      if aabb2_overlaps(e.bounds, query) {
        out.push(e.item)
      }
    }
  } else {
    for i in 0..<self.nodes[idx].children.length() {
      self.query_rec(self.nodes[idx].children[i], query, out)
    }
  }
}

///|
/// Returns all items whose bounds overlap `query`.
pub fn[T] RTree2::query_aabb(
  self : RTree2[T],
  query : @moonmath.Aabb2,
) -> Array[T] {
  let out : Array[T] = []
  if self.root >= 0 {
    self.query_rec(self.root, query, out)
  }
  out
}

///|
/// Returns all items whose bounds contain `point`.
pub fn[T] RTree2::query_point(
  self : RTree2[T],
  point : @moonmath.Vec2,
) -> Array[T] {
  self.query_aabb(@moonmath.Aabb2::new(point, point))
}

///|
fn[T] RTree2::query_ids_rec(
  self : RTree2[T],
  idx : Int32,
  query : @moonmath.Aabb2,
  out : Array[Int32],
) -> Unit {
  if !aabb2_overlaps(self.nodes[idx].bounds, query) {
    return
  }
  if self.nodes[idx].is_leaf {
    for i in 0..<self.nodes[idx].entries.length() {
      let e = self.nodes[idx].entries[i]
      if aabb2_overlaps(e.bounds, query) {
        out.push(e.id)
      }
    }
  } else {
    for i in 0..<self.nodes[idx].children.length() {
      self.query_ids_rec(self.nodes[idx].children[i], query, out)
    }
  }
}

///|
pub impl[T] SpatialIndex2 for RTree2[T] with fn item_count(self) {
  self.count
}

///|
pub impl[T] SpatialIndex2 for RTree2[T] with fn query_box2(self, query) {
  let out : Array[Int32] = []
  if self.root >= 0 {
    self.query_ids_rec(self.root, query, out)
  }
  out
}
