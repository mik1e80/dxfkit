///|
test "near-collinearity preserves a resolved height across scales and vertex order" {
  for scale in [1.0e-90, 1.0e-45, 1.0, 1.0e45, 1.0e90] {
    let a = Vec2::zero()
    let b = Vec2::new(scale, scale)
    for sign in [-1.0, 1.0] {
      // det((s,s),(2s,2s+d)) = s*d. Compare one rounding step
      // against a height well separated from the rounding envelope.
      for delta in [0.0, 4.440892098500626e-16, 1.0e-10] {
        let c = Vec2::new(2.0 * scale, (2.0 + sign * delta) * scale)
        for
          points in [
            [a, b, c],
            [a, c, b],
            [b, c, a],
            [b, a, c],
            [c, a, b],
            [c, b, a],
          ] {
          assert_eq(has_noncollinear_points(points), delta == 1.0e-10)
        }
      }
    }
  }
}

///|
test "translated edges distinguish one ulp from a resolvable step on either axis" {
  // At 2^40 the next larger representable value is 2^-12 away.
  let base = 1099511627776.0
  let ulp = 0.000244140625
  for sign in [-1.0, 1.0] {
    let start = Vec2::new(sign * base, sign * base)
    for steps in [1.0, 64.0] {
      let x = sign * (base + steps * ulp)
      for end in [Vec2::new(x, start.y), Vec2::new(start.x, x)] {
        assert_eq(same_point_at_roundoff(start, end), steps == 1.0)
        assert_eq(same_point_at_roundoff(end, start), steps == 1.0)
      }
    }
  }
}

///|
test "shallow crossings remain distinct from endpoint touches and near misses" {
  for s in [1.0e-70, 1.0, 1.0e70] {
    let a = Vec2::new(-s, 0.0)
    let b = Vec2::new(s, 0.0)
    let h = s * 1.0e-10
    let c = Vec2::new(-0.5 * s, h)
    for y in [-h, 0.0, h] {
      let d = Vec2::new(0.5 * s, y)
      let tol = s * 1.0e-8
      assert_eq(proper_cross(a, b, c, d, tol), y < 0.0)
      assert_eq(proper_cross(d, c, b, a, tol), y < 0.0)
    }
  }
}

///|
test "strict crossing survives translation and cancellation" {
  let base = 1099511627776.0
  let a = Vec2::new(base, base)
  let b = Vec2::new(base + 8.0, base + 8.0)
  let c = Vec2::new(base + 4.0, base + 4.000244140625)
  let d = Vec2::new(base + 4.0, base + 2.0)
  assert_true(proper_cross(a, b, c, d, 0.00001))
  assert_false(proper_cross(a, b, Vec2::new(c.x, c.x), d, 0.00001))
  let n = 134217728.0
  // n*n - (n-1)*(n+1) = 1, lost in a binary64 product.
  assert_true(
    proper_cross(
      Vec2::zero(),
      Vec2::new(n, n - 1.0),
      Vec2::new(n - 1.0, n - 2.0),
      Vec2::new(0.0, 1.0),
      0.00001,
    ),
  )
}
