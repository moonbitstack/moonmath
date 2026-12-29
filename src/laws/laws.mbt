///|
/// Bisects an index span `[lo, hi)` safely into two non-empty halves.
pub fn split_midpoint(
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: lo >= 0 && lo + 1 < hi && hi <= 1073741823,
  proof_ensure: mid => mid > lo && mid < hi,
} {
  lo + (hi - lo) / 2
}

///|
/// Counts the inclusive number of grid cells along `[lo, hi]`.
pub fn cell_span_count(
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: lo <= hi && hi - lo <= 1000000,
  proof_ensure: r => r >= 1 && r == hi - lo + 1,
} {
  hi - lo + 1
}

///|
/// Rounds an unsigned byte offset up to the WGSL 16-byte uniform/vec4 alignment.
pub fn wgsl_align16(
  offset : Int32,
) -> Int32 where {
  proof_require: offset >= 0 && offset <= 2147483631,
  proof_ensure: r => r >= offset && r < offset + 16 && r % 16 == 0,
} {
  let rem = offset % 16
  if rem == 0 {
    offset
  } else {
    offset + (16 - rem)
  }
}

///|
/// Proves 16-byte WGSL alignment is idempotent on already-aligned offsets.
pub fn wgsl_align16_idempotent(
  offset : Int32,
) -> Int32 where {
  proof_require: offset >= 0 && offset <= 2147483600 && offset % 16 == 0,
  proof_ensure: r => r == offset && r % 16 == 0,
} {
  let rem = offset % 16
  if rem == 0 {
    offset
  } else {
    offset + (16 - rem)
  }
}

///|
/// Rounds an unsigned byte offset up to 4-byte WGSL scalar alignment.
pub fn wgsl_align4(
  offset : Int32,
) -> Int32 where {
  proof_require: offset >= 0 && offset <= 2147483640,
  proof_ensure: r => r >= offset && r < offset + 4 && r % 4 == 0,
} {
  let rem = offset % 4
  if rem == 0 {
    offset
  } else {
    offset + (4 - rem)
  }
}

///|
/// Proves the left child index of a flat binary BVH node stays strictly in bounds.
pub fn bvh_left_child(
  i : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: n >= 2 && n <= 1000000 && i >= 0 && i < n - 1,
  proof_ensure: c => c > i && c < 2 * n - 1,
} {
  2 * i + 1
}

///|
/// Proves the right child index of a flat binary BVH node stays strictly in bounds.
pub fn bvh_right_child(
  i : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: n >= 2 && n <= 1000000 && i >= 0 && i < n - 1,
  proof_ensure: c => c > i && c < 2 * n - 1,
} {
  2 * i + 2
}

///|
/// Proves the parent index of any non-root flat BVH node strictly decreases.
pub fn bvh_parent(
  c : Int32,
) -> Int32 where {
  proof_require: c >= 1 && c <= 1000000,
  proof_ensure: p => p >= 0 && p < c,
} {
  (c - 1) / 2
}

///|
/// Proves quadtree child indexing remains within `[0, 4 * n)`.
pub fn quadtree_child(
  i : Int32,
  k : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: n >= 1 && n <= 100000 && i >= 0 && i < n && k >= 0 && k < 4,
  proof_ensure: c => c >= 0 && c < 4 * n,
} {
  4 * i + k
}

///|
/// Proves octree child indexing remains within `[0, 8 * n)`.
pub fn octree_child(
  i : Int32,
  k : Int32,
  n : Int32,
) -> Int32 where {
  proof_require: n >= 1 && n <= 100000 && i >= 0 && i < n && k >= 0 && k < 8,
  proof_ensure: c => c >= 0 && c < 8 * n,
} {
  8 * i + k
}

///|
/// Proves integer clamping preserves the interval invariant `[lo, hi]`.
pub fn clamp_in_bounds(
  x : Int32,
  lo : Int32,
  hi : Int32,
) -> Int32 where {
  proof_require: lo <= hi,
  proof_ensure: r => r >= lo && r <= hi,
} {
  if x < lo {
    lo
  } else if x > hi {
    hi
  } else {
    x
  }
}

///|
/// Proves the minimum of two coordinates is a lower bound for both (AABB union lower corner).
pub fn aabb_union_min(
  a : Int32,
  b : Int32,
) -> Int32 where {
  proof_ensure: r => r <= a && r <= b,
} {
  if a <= b {
    a
  } else {
    b
  }
}

///|
/// Proves the maximum of two coordinates is an upper bound for both (AABB union upper corner).
pub fn aabb_union_max(
  a : Int32,
  b : Int32,
) -> Int32 where {
  proof_ensure: r => r >= a && r >= b,
} {
  if a >= b {
    a
  } else {
    b
  }
}

///|
/// Proves a 2D Morton quadrant index constructed from two sign bits lies in `[0, 4)`.
pub fn morton_quadrant(
  qx : Int32,
  qy : Int32,
) -> Int32 where {
  proof_require: qx >= 0 && qx <= 1 && qy >= 0 && qy <= 1,
  proof_ensure: q => q >= 0 && q < 4,
} {
  qx + 2 * qy
}
