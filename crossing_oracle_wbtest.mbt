// Independent integer-coordinate rectangle oracle, exercising the R12 parser,
// transformed world XY outlines and public strict report (not proper_cross).
// In hundredths of a unit the two squares share a corner exactly for delta=0,
// have positive clearance for delta<0, and intersect at exactly two points
// (1000-delta, 1000) and (1000, 1000-delta) for 0<delta<1000.

///|
fn oracle_r12_square(
  x : Int32,
  y : Int32,
  shift : Int32,
  reverse : Bool,
) -> String {
  let vertices = [(x, y), (x + 1000, y), (x + 1000, y + 1000), (x, y + 1000)]
  let sb = StringBuilder()
  sb.write_string("0\nPOLYLINE\n8\nCUT\n66\n1\n70\n1\n")
  for i in 0..<vertices.length() {
    let (vx, vy) = vertices[if reverse { vertices.length() - 1 - i } else { i }]
    let xx = (vx + shift).to_double() / 100.0
    let yy = (vy + shift).to_double() / 100.0
    sb.write_string("0\nVERTEX\n8\nCUT\n10\n\{xx}\n20\n\{yy}\n30\n0\n")
  }
  sb.write_string("0\nSEQEND\n8\nCUT\n")
  sb.to_string()
}

///|
fn oracle_r12_report(body : String, tol : Double) -> Report {
  drawing_utf8(
    "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n" +
    "0\nSECTION\n2\nENTITIES\n" +
    body +
    "0\nENDSEC\n0\nEOF\n",
  ).check({ tol, min_gap: 0.0, })
}

///|
test "R12 analytic square oracle: overlap below join tolerance is a strict failure" {
  for delta in [1, 10] {
    for tol in [0.001, 0.05] {
      for shift in [0, -20000] {
        for reverse in [false, true] {
          let a = oracle_r12_square(0, 0, shift, reverse)
          let b = oracle_r12_square(1000 - delta, 1000 - delta, shift, !reverse)
          // Both entity orders must reach the same conclusion.
          for body in [a + b, b + a] {
            let report = oracle_r12_report(body, tol)
            accuracy_expected(report, "轮廓交叉", Warn, "2 对")
            accuracy_absent(report, "自相交")
            assert_false(report.passes_strict())
          }
        }
      }
    }
  }
}

///|
test "R12 analytic square oracle: exact shared corner or near miss is not a crossing" {
  for delta in [0, -1, -10] {
    for tol in [0.001, 0.05] {
      for reverse in [false, true] {
        let a = oracle_r12_square(0, 0, 0, reverse)
        let b = oracle_r12_square(1000 - delta, 1000 - delta, 0, !reverse)
        for body in [a + b, b + a] {
          let report = oracle_r12_report(body, tol)
          accuracy_absent(report, "轮廓交叉")
          accuracy_absent(report, "自相交")
          assert_true(report.passes_strict(), msg=report.to_text())
        }
      }
    }
  }
}

///|
test "independent proper crossing near distinct endpoints is not a path join" {
  // Horizontal edge (0,0)-(10,0) and vertical edge (0.01,-0.01)-(0.01,10)
  // meet at (0.01,0), strictly inside each edge. Closing the path adds only
  // adjacent edges at that location, not an actual shared endpoint.
  let path = accuracy_polyline(
    [(0.0, 0.0), (10.0, 0.0), (0.01, -0.01), (0.01, 10.0)],
    true,
    "CUT",
  )
  let report = accuracy_report(path, 0.05, 0.0)
  accuracy_expected(report, "自相交", Warn, "CUT")
  assert_false(report.passes_strict())
}

///|
test "translated R12 axis-aligned crossing near representable precision is not lost" {
  for origin in [0.0, 1.0e12, -1.0e12] {
    for gap in [-0.001, 0.0, 0.001] {
      let b = origin + 10.0 - gap
      let square = (x : Double, y : Double) => {
        let sb = StringBuilder()
        sb.write_string("0\nPOLYLINE\n8\nCUT\n66\n1\n70\n1\n")
        for
          (vx, vy) in [
            (x, y),
            (x + 10.0, y),
            (x + 10.0, y + 10.0),
            (x, y + 10.0),
          ] {
          sb.write_string("0\nVERTEX\n8\nCUT\n10\n\{vx}\n20\n\{vy}\n30\n0\n")
        }
        sb.write_string("0\nSEQEND\n8\nCUT\n")
        sb.to_string()
      }
      let a_body = square(origin, origin)
      let b_body = square(b, b)
      for body in [a_body + b_body, b_body + a_body] {
        for tol in [0.00001, 0.05] {
          let report = oracle_r12_report(body, tol)
          if gap > 0.0 {
            accuracy_expected(report, "轮廓交叉", Warn, "2 对")
            assert_false(report.passes_strict())
          } else {
            accuracy_absent(report, "轮廓交叉")
            assert_true(report.passes_strict(), msg=report.to_text())
          }
        }
      }
    }
  }
}

///|
test "oblique near-endpoint crossing inside numeric roundoff is uncertain" {
  let o = 1.0e12
  let a = Vec2::new(o, o)
  let b = Vec2::new(o + 10.0, o + 10.0)
  let c = Vec2::new(o + 9.999, o + 10.0)
  let d = Vec2::new(o + 20.0, o - 1.0)
  assert_eq(crossing_status(a, b, c, d), (false, true))
  assert_eq(crossing_status(b, a, d, c), (false, true))
  let lines = accuracy_line(a.x, a.y, b.x, b.y, "CUT") +
    accuracy_line(c.x, c.y, d.x, d.y, "CUT")
  for tol in [0.00001, 0.05] {
    let report = oracle_r12_report(lines, tol)
    accuracy_expected(report, "检查覆盖", Warn, "数值舍入范围")
    assert_true(report.has_incomplete_checks())
    assert_false(report.passes_strict())
  }
}
