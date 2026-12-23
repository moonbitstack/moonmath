// Copyright 2026 Leo Cheng
// SPDX-License-Identifier: Apache-2.0

///|
test "math law invariants" {
  assert_eq(@laws.split_midpoint(0, 10), 5)
  assert_eq(@laws.cell_span_count(3, 7), 5)
  assert_eq(@laws.wgsl_align16(0), 0)
  assert_eq(@laws.wgsl_align16(1), 16)
  assert_eq(@laws.wgsl_align16(17), 32)
}
