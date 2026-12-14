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
