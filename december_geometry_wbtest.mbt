///|
test "R12 layer fields and case variants use the same check policy" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n70\n99\n" +
    "0\nLAYER\n2\ncut\n70\n5\n62\n-7\n0\nENDTAB\n0\nENDSEC\n"
  let drawing = space_fixture(space_box(), prefix~)
  let tables = parse_tables(drawing.section("TABLES").unwrap())
  let layer = tables.layer("CUT").unwrap()
  assert_true(layer.is_off())
  assert_true(layer.frozen)
  assert_true(layer.locked)
  assert_false(drawing.check(space_options()).passes_strict())
}

///|
test "layer names group checks irrespective of case and duplicate definitions warn" {
  let alternate = space_box().replace(
    old="8\nCUT\n10\n0\n20\n60",
    new="8\ncut\n10\n0\n20\n60",
  )
  assert_true(space_fixture(alternate).check(space_options()).passes_strict())
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n2\nCUT\n70\n0\n62\n7\n0\nLAYER\n2\ncut\n70\n1\n62\n-7\n" +
    "0\nENDTAB\n0\nENDSEC\n"
  let report = space_fixture(alternate, prefix~).check(space_options())
  assert_false(report.passes_strict())
  assert_true(report.findings.any(f => f.message.contains("重复定义")))
}

///|
test "duplicate ENTITIES sections retain records and prevent strict success" {
  let drawing = space_fixture(
    space_box() + "0\nENDSEC\n0\nSECTION\n2\nENTITIES\n" + space_open(),
  )
  let sections = drawing.sections.filter(s => s.name == "ENTITIES")
  assert_eq(sections.length(), 2)
  assert_eq(sections[1].records.length(), 3)
  let report = drawing.check(space_options())
  assert_false(report.passes_strict())
  assert_true(report.findings.any(f => f.message.contains("重复 ENTITIES")))
}

///|
test "conflicting R12 layer flags are reported before strict checking" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n" +
    "0\nLAYER\n2\nCUT\n70\n0\n70\n1\n62\n7\n0\nENDTAB\n0\nENDSEC\n"
  let report = space_fixture(space_box(), prefix~).check(space_options())
  assert_false(report.passes_strict())
  assert_true(
    report.findings.any(f => f.message.contains("标志字段无效或冲突")),
  )
}

///|
fn december_closed_polyline(bulge : Int32, x : Int32) -> Drawing {
  space_fixture(
    "0\nLWPOLYLINE\n8\nCUT\n90\n2\n70\n1\n10\n0\n20\n0\n42\n\{bulge}\n10\n\{x}\n20\n0\n42\n\{bulge}\n",
  )
}

///|
test "closed linear foldback has zero area but two semicircles form a circle" {
  let linear = december_closed_polyline(0, 10).check(space_options())
  assert_false(linear.passes_strict())
  assert_true(linear.findings.any(f => f.message.contains("非零面积")))
  let round = december_closed_polyline(1, 10)
  assert_true(round.check(space_options()).passes_strict())
  guard round.expand_model(0.05).placed[0].flat is Outline(points~, closed=true) else {
    fail("expected a discretized closed circle")
  }
  assert_true(points.any(p => p.y > 4.9))
  assert_true(points.any(p => p.y < -4.9))
}

///|
test "checked flattening diagnoses zero-chord bulge" {
  let report = december_closed_polyline(1, 0).check(space_options())
  assert_false(report.passes_strict())
  assert_true(report.findings.any(f => f.message.contains("弦长为零")))
}

///|
test "collinear closed polyline reports degenerate area" {
  let drawing = space_fixture(
    "0\nLWPOLYLINE\n8\nCUT\n90\n3\n70\n1\n10\n0\n20\n0\n10\n5\n20\n0\n10\n10\n20\n0\n",
  )
  let report = drawing.check(space_options())
  assert_false(report.passes_strict())
  assert_true(report.findings.any(f => f.message.contains("非零面积")))
}

///|
test "decimal collinearity survives floating-point rounding without masking small angles" {
  let prefix = "0\nPOLYLINE\n8\nCUT\n66\n1\n70\n1\n" +
    "0\nVERTEX\n8\nCUT\n10\n0\n20\n0\n" +
    "0\nVERTEX\n8\nCUT\n10\n0.1\n20\n0.7\n" +
    "0\nVERTEX\n8\nCUT\n10\n0.3\n20\n"
  let collinear = space_fixture(prefix + "2.1\n0\nSEQEND\n").check(
    space_options(),
  )
  assert_true(collinear.findings.any(f => f.message.contains("非零面积")))
  let thin = space_fixture(prefix + "2.100001\n0\nSEQEND\n").check(
    space_options(),
  )
  assert_false(thin.findings.any(f => f.message.contains("非零面积")))
}

///|
test "segment degeneracy distinguishes roundoff from a small edge near the origin" {
  let near = space_fixture(
    "0\nLINE\n8\nCUT\n10\n1\n20\n1\n11\n1.0000000000000002\n21\n1\n",
  ).check(space_options())
  assert_true(near.findings.any(f => f.message.contains("零长度线段")))
  let small = space_fixture(
    "0\nLINE\n8\nCUT\n10\n0\n20\n0\n11\n0.000000000001\n21\n0\n",
  ).check(space_options())
  assert_false(small.findings.any(f => f.message.contains("零长度线段")))
}

///|
test "curved polyline expansion observes the remaining point budget" {
  let drawing = december_closed_polyline(1, 10)
  let opt = space_options()
  let exp = drawing.expand_model(opt.tol)
  guard exp.placed[0].flat is Outline(points~, ..) else {
    fail("expected a discretized polyline")
  }
  let limits : ExpandLimits = {
    max_points: points.length(),
    max_placed: 4,
    max_visits: 4,
  }
  assert_true(drawing.check_with_limits(opt, limits).passes_strict())
  let report = drawing.check_with_limits(opt, {
    ..limits,
    max_points: points.length() - 1,
  })
  assert_false(report.passes_strict())
  assert_true(report.findings.any(f => f.message.contains("离散点总数")))
}

///|
test "near-endpoint internal crossing is distinct from endpoint contact" {
  let a = Vec2::new(0.0, 0.0)
  let b = Vec2::new(10.0, 0.0)
  let d = Vec2::new(5.0, 3.0)
  assert_true(proper_cross(a, b, Vec2::new(5.0, -0.01), d, 0.05))
  assert_false(proper_cross(a, b, Vec2::new(5.0, 0.0), d, 0.05))
}
