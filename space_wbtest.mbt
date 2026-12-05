///|
fn space_fixture(body : String, prefix~ : String = "") -> Drawing {
  let text = "0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n" +
    prefix +
    "0\nSECTION\n2\nENTITIES\n" +
    body +
    "0\nENDSEC\n0\nEOF\n"
  build_drawing(scan_tags(@utf8.encode(text)))
}

///|
fn space_line(
  x : Int32,
  y : Int32,
  u : Int32,
  v : Int32,
  fields~ : String = "",
) -> String {
  "0\nLINE\n8\nCUT\n\{fields}10\n\{x}\n20\n\{y}\n11\n\{u}\n21\n\{v}\n"
}

///|
fn space_open() -> String {
  space_line(0, 0, 100, 0) +
  space_line(100, 0, 100, 60) +
  space_line(100, 60, 0, 60)
}

///|
fn space_box(fields~ : String = "") -> String {
  space_line(0, 0, 100, 0, fields~) +
  space_line(100, 0, 100, 60, fields~) +
  space_line(100, 60, 0, 60, fields~) +
  space_line(0, 60, 0, 0, fields~)
}

///|
fn space_options() -> CheckOptions {
  { tol: 0.05, min_gap: 0.0, }
}

///|
test "paper line cannot close a model outline through any check entry point" {
  let drawing = space_fixture(
    space_open() + space_line(0, 60, 0, 0, fields="67\n1\n"),
  )
  let opt = space_options()
  let analysis = drawing.analyze(opt)
  let reports = [
    drawing.check(opt),
    drawing.check_with_limits(opt, expansion_limits()),
    drawing.check_with_budget(opt, GeometryBudget::default()),
    drawing.check_with_budgets(
      opt,
      expansion_limits(),
      GeometryBudget::default(),
    ),
    drawing.check_with_tolerances(
      { curve: 0.05, plane: 0.05, comparison: 0.05, },
      0.0,
    ),
    analysis.report,
  ]
  for report in reports {
    assert_false(report.passes_strict())
    assert_true(
      report.findings.any(f => {
        f.check == "轮廓闭合" && f.message.contains("1 处")
      }),
    )
  }
  assert_eq(drawing.space_counts().model, 3)
  assert_eq(drawing.space_counts().paper, 1)
  assert_eq(drawing.expand(0.05).placed.length(), 4)
  assert_eq(drawing.expand_model(0.05).placed.length(), 3)
  assert_false(analysis.svg.contains("points=\"0,60 0,0\""))
  assert_true(
    drawing.to_space_svg(0.05, PaperSpace("")).contains("points=\"0,60 0,0\""),
  )
}

///|
test "model checks are invariant to overlapping crossing and close paper paths" {
  let model = space_box(fields="67\n0\n")
  let opt = { tol: 0.05, min_gap: 3.0, }
  let expected = space_fixture(model).check(opt)
  assert_true(expected.passes_strict())
  let paper = space_box(fields="67\n1\n") +
    space_line(-3, 1, 102, 1, fields="410\nSheet A\n") +
    space_line(30, -1, 30, 100, fields="410\nSheet B\n")
  let actual = space_fixture(paper + model).check(opt)
  assert_eq(actual.to_text(), expected.to_text())
}

///|
test "paper-only drawing never passes strict model check" {
  let drawing = space_fixture(space_box(fields="67\n1\n"))
  let report = drawing.check(space_options())
  assert_false(report.passes_strict())
  assert_true(report.has_incomplete_checks())
  assert_eq(drawing.space_counts().model, 0)
  assert_eq(drawing.space_counts().paper, 4)
}

///|
test "invalid and conflicting ownership cannot supply a missing model edge" {
  for
    fields in [
      "67\n-1\n", "67\n2\n", "67\nbad\n", "67\n0\n67\n1\n", "67\n0\n410\nSheet A\n",
      "67\n1\n410\nModel\n", "410\nSheet A\n410\nSheet B\n",
    ] {
    let drawing = space_fixture(space_open() + space_line(0, 60, 0, 0, fields~))
    assert_eq(drawing.space_counts().unknown, 1)
    let report = drawing.check(space_options())
    assert_true(report.has_incomplete_checks())
    assert_false(report.passes_strict())
    assert_true(
      report.findings.any(f => f.message.contains("空间归属不明确")),
    )
  }
}

///|
test "named paper layouts are isolated individually in previews" {
  let drawing = space_fixture(
    space_line(0, 10, 10, 10, fields="410\nSheet A\n") +
    space_line(0, 20, 10, 20, fields="410\nSheet B\n") +
    space_box(),
  )
  assert_true(drawing.check(space_options()).passes_strict())
  let sheet = drawing.to_space_svg(0.05, PaperSpace("sheet a"))
  assert_true(sheet.contains("0,10 10,10"))
  assert_false(sheet.contains("0,20 10,20"))
}

///|
test "block-record owners classify model and paper without group 67" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nBLOCK_RECORD\n" +
    "0\nBLOCK_RECORD\n5\n10\n100\nAcDbBlockTableRecord\n2\n*Model_Space\n" +
    "0\nBLOCK_RECORD\n5\n11\n100\nAcDbBlockTableRecord\n2\n*Paper_Space\n" +
    "0\nENDTAB\n0\nTABLE\n2\nLAYER\n0\nLAYER\n2\nCUT\n70\n0\n62\n7\n0\nENDTAB\n0\nENDSEC\n"
  let drawing = space_fixture(
    space_box(fields="102\n{ACAD_REACTORS\n330\n11\n102\n}\n330\n10\n") +
    space_line(-5, 1, 101, 1, fields="330\n11\n"),
    prefix~,
  )
  assert_eq(drawing.space_counts().model, 4)
  assert_eq(drawing.space_counts().paper, 1)
  let report = drawing.check(space_options())
  assert_true(report.passes_strict())
  let conflict = space_fixture(space_box(fields="330\n11\n67\n0\n"), prefix~)
  assert_eq(conflict.space_counts().unknown, 4)
}

///|
test "polyline vertex inherits its parent and explicit conflict is incomplete" {
  let parent = "0\nPOLYLINE\n8\nCUT\n67\n1\n70\n0\n0\nVERTEX\n10\n0\n20\n0\n"
  let child = "0\nVERTEX\n10\n20\n20\n0\n"
  let drawing = space_fixture(space_box() + parent + child + "0\nSEQEND\n")
  assert_eq(drawing.space_counts().paper, 1)
  assert_true(drawing.check(space_options()).passes_strict())
  let invalid = space_fixture(
    space_box() + parent + child + "67\n0\n0\nSEQEND\n",
  )
  assert_eq(invalid.space_counts().unknown, 1)
  assert_false(invalid.check(space_options()).passes_strict())
}

///|
test "paper inserts and massive paper arrays do not consume model expansion budget" {
  let prefix = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPART\n10\n0\n20\n0\n" +
    space_box() +
    "0\nENDBLK\n0\nENDSEC\n"
  let insert = "0\nINSERT\n8\nCUT\n2\nPART\n10\n0\n20\n0\n"
  let drawing = space_fixture(
    insert + insert + "67\n1\n70\n2000\n71\n2000\n",
    prefix~,
  )
  assert_eq(drawing.expand_model(0.05).placed.length(), 4)
  let report = drawing.check_with_limits(space_options(), {
    max_placed: 4,
    max_points: 20,
    max_visits: 15,
  })
  assert_true(report.passes_strict())
  assert_eq(drawing.space_counts().paper, 1)
}

///|
test "a layout block cannot be inserted into model-space checks" {
  let prefix = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\n$PAPER_SPACE\n10\n0\n20\n0\n" +
    space_box() +
    "0\nENDBLK\n0\nENDSEC\n"
  let drawing = space_fixture(
    "0\nINSERT\n8\nCUT\n2\n$PAPER_SPACE\n10\n0\n20\n0\n",
    prefix~,
  )
  let report = drawing.check(space_options())
  assert_true(
    report.findings.any(f => f.message.contains("引用了布局块")),
  )
  assert_false(report.passes_strict())
}

///|
test "attributes inherit insert ownership and conflicting child flags reject the group" {
  let prefix = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPART\n10\n0\n20\n0\n" +
    space_box() +
    "0\nENDBLK\n0\nENDSEC\n"
  let parent = "0\nINSERT\n8\nCUT\n2\nPART\n10\n0\n20\n0\n66\n1\n67\n1\n"
  let attrib = "0\nATTRIB\n8\nCUT\n10\n0\n20\n0\n1\nHello\n"
  let drawing = space_fixture(
    space_box() + parent + attrib + "0\nSEQEND\n",
    prefix~,
  )
  assert_true(drawing.check(space_options()).passes_strict())
  let conflict = space_fixture(
    space_box() + parent + attrib + "67\n0\n0\nSEQEND\n",
    prefix~,
  )
  assert_eq(conflict.space_counts().unknown, 1)
  assert_false(conflict.check(space_options()).passes_strict())
}

///|
test "composite bow tie and adjacent reversal produce warnings" {
  let crossing = space_fixture(
    space_line(0, 0, 10, 10) +
    space_line(10, 10, 0, 10) +
    space_line(0, 10, 10, 0) +
    space_line(10, 0, 0, 0),
  ).check(space_options())
  assert_true(crossing.findings.any(f => f.check == "轮廓交叉"))
  assert_false(crossing.passes_strict())
  let reverse = space_fixture(
    "0\nLWPOLYLINE\n8\nCUT\n90\n3\n70\n0\n10\n0\n20\n0\n10\n10\n20\n0\n10\n5\n20\n0\n",
  ).check(space_options())
  assert_true(reverse.findings.any(f => f.check == "重复切割"))
}

///|
test "hidden and frozen layers cannot alone satisfy effective model coverage" {
  for values in ["70\n0\n62\n-7\n", "70\n1\n62\n7\n"] {
    let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nLAYER\n0\nLAYER\n2\nCUT\n" +
      values +
      "0\nENDTAB\n0\nENDSEC\n"
    let report = space_fixture(space_box(), prefix~).check(space_options())
    assert_true(report.has_incomplete_checks())
    assert_false(report.passes_strict())
  }
}

///|
test "space diagnostic floods stay bounded and force strict failure" {
  let repeated = space_line(0, 60, 0, 0, fields="67\n2\n")
  let body = StringBuilder()
  body.write_string(space_box())
  for _ in 0..<130 {
    body.write_string(repeated)
  }
  let drawing = space_fixture(body.to_string())
  assert_eq(drawing.space_counts().unknown, 130)
  assert_eq(drawing.expand_model(0.05).warnings.length(), 101)
  assert_false(drawing.check(space_options()).passes_strict())
}

///|
test "curve clearance at discretization boundary is incomplete" {
  let drawing = space_fixture(
    "0\nCIRCLE\n8\nCUT\n10\n0\n20\n0\n40\n10\n" +
    "0\nCIRCLE\n8\nCUT\n10\n25\n20\n0\n40\n10\n",
  )
  let opt = { tol: 0.05, min_gap: 5.0, }
  let report = drawing.check(opt)
  assert_true(report.has_incomplete_checks())
  assert_true(
    report.findings.any(f => f.message.contains("曲线离散误差")),
  )
  assert_false(report.passes_strict())
  assert_true(drawing.check({ ..opt, min_gap: 4.0, }).passes_strict())
  let small = drawing.check({ ..opt, min_gap: 6.0, })
  assert_true(small.findings.any(f => f.check == "最小间隙"))
}

///|
test "normal non-adjacent dimensions and exact endpoints do not cause new crossing reports" {
  let drawing = space_fixture(space_box())
  assert_true(drawing.check({ tol: 0.05, min_gap: 3.0, }).passes_strict())
}

///|
test "a named layout object resolves a paper owner without group 410" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nBLOCK_RECORD\n" +
    "0\nBLOCK_RECORD\n5\n11\n100\nAcDbBlockTableRecord\n2\n*Paper_Space0\n" +
    "0\nENDTAB\n0\nENDSEC\n0\nSECTION\n2\nOBJECTS\n" +
    "0\nLAYOUT\n5\nA1\n330\nAA\n100\nAcDbPlotSettings\n100\nAcDbLayout\n1\nSheet X\n330\n11\n" +
    "0\nENDSEC\n"
  let drawing = space_fixture(
    space_line(0, 30, 20, 30, fields="330\n11\n"),
    prefix~,
  )
  assert_eq(drawing.space_counts().paper, 1)
  assert_true(
    drawing.to_space_svg(0.05, PaperSpace("Sheet X")).contains("0,30 20,30"),
  )
  assert_eq(drawing.expand_model(0.05).placed.length(), 0)
}

///|
test "nested shared blocks preserve model array cells and isolate paper arrays" {
  let blocks = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPART\n10\n0\n20\n0\n" +
    space_box() +
    "0\nENDBLK\n0\nBLOCK\n2\nNESTED\n10\n0\n20\n0\n" +
    "0\nINSERT\n2\nPART\n8\n0\n10\n0\n20\n0\n0\nENDBLK\n0\nENDSEC\n"
  let model = "0\nINSERT\n2\nNESTED\n8\nCUT\n10\n0\n20\n0\n70\n2\n71\n2\n44\n200\n45\n120\n"
  let paper = "0\nINSERT\n2\nNESTED\n8\nCUT\n67\n1\n10\n0\n20\n0\n70\n2\n71\n2\n44\n200\n45\n120\n"
  let drawing = space_fixture(model + paper, prefix=blocks)
  let only_model = drawing.expand_model(0.05)
  assert_eq(only_model.placed.length(), 16)
  assert_eq(drawing.expand_world(0.05).placed.length(), 32)
  assert_true(drawing.check(space_options()).passes_strict())
  assert_true(
    only_model.placed.any(p => {
      match p.flat {
        Outline(points~, ..) =>
          points.any(point => point.distance(Vec2::new(300, 180)) < 1.0e-9)
        _ => false
      }
    }),
  )
}

///|
test "nested blocks cannot add paper-owned geometry to a model-space instance" {
  let blocks = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPART\n10\n0\n20\n0\n" +
    space_open() +
    space_line(0, 60, 0, 0, fields="67\n1\n") +
    "0\nENDBLK\n0\nENDSEC\n"
  let drawing = space_fixture(
    "0\nINSERT\n2\nPART\n10\n0\n20\n0\n",
    prefix=blocks,
  )
  assert_eq(drawing.expand_model(0.05).placed.length(), 3)
  let report = drawing.check(space_options())
  assert_true(
    report.findings.any(f => f.message.contains("空间标志与实例冲突")),
  )
  assert_false(report.passes_strict())
}

///|
test "signed transforms and non-default insert OCS keep the scoped model result" {
  let blocks = "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n2\nPART\n10\n0\n20\n0\n" +
    space_box() +
    "0\nENDBLK\n0\nBLOCK\n2\nOUTER\n10\n0\n20\n0\n" +
    "0\nINSERT\n2\nPART\n8\n0\n10\n0\n20\n0\n0\nENDBLK\n0\nENDSEC\n"
  let model = "0\nINSERT\n2\nOUTER\n8\nCUT\n10\n10\n20\n20\n41\n-1\n50\n90\n210\n0\n220\n0\n230\n-1\n"
  let paper = "0\nINSERT\n2\nPART\n8\nCUT\n67\n1\n10\n0\n20\n0\n"
  let drawing = space_fixture(model + paper, prefix=blocks)
  let expansion = drawing.expand_model(0.05)
  assert_eq(expansion.placed.length(), 4)
  guard expansion.placed[0].flat is Outline(points~, ..) else {
    fail("missing outline")
  }
  assert_true(points[0].distance(Vec2::new(-10, 20)) < 1.0e-9)
  assert_true(points[1].distance(Vec2::new(-10, -80)) < 1.0e-9)
}

///|
test "known owner table with dangling owner keeps entity scope unknown" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nBLOCK_RECORD\n" +
    "0\nBLOCK_RECORD\n5\n11\n100\nAcDbBlockTableRecord\n2\n*Paper_Space\n" +
    "0\nENDTAB\n0\nENDSEC\n"
  let drawing = space_fixture(space_box(fields="330\nFF\n"), prefix~)
  assert_eq(drawing.space_counts().unknown, 4)
  assert_false(drawing.check(space_options()).passes_strict())
}

///|
test "an inactive paper layout stored in BLOCKS previews separately" {
  let prefix = "0\nSECTION\n2\nTABLES\n0\nTABLE\n2\nBLOCK_RECORD\n" +
    "0\nBLOCK_RECORD\n5\n22\n100\nAcDbBlockTableRecord\n2\n*Paper_Space0\n" +
    "0\nENDTAB\n0\nENDSEC\n0\nSECTION\n2\nOBJECTS\n" +
    "0\nLAYOUT\n5\nA2\n100\nAcDbLayout\n1\nSheet Y\n330\n22\n0\nENDSEC\n" +
    "0\nSECTION\n2\nBLOCKS\n0\nBLOCK\n330\n22\n2\n*Paper_Space0\n10\n0\n20\n0\n" +
    space_line(0, 80, 20, 80) +
    "0\nENDBLK\n0\nENDSEC\n"
  let drawing = space_fixture(space_box(), prefix~)
  assert_eq(drawing.expand_model(0.05).placed.length(), 4)
  let other_sheet = drawing.to_space_svg(0.05, PaperSpace("Sheet Y"))
  assert_true(other_sheet.contains("0,80 20,80"))
  assert_false(drawing.to_space_svg(0.05, ModelSpace).contains("0,80 20,80"))
}

///|
test "paper geometry remains irrelevant across deterministic perturbations" {
  let model = space_box()
  let opt = { tol: 0.05, min_gap: 3.0, }
  let expected = space_fixture(model).check(opt).to_text()
  for n in 0..<48 {
    let a = n * 17 % 107
    let b = n * 31 % 67
    let paper = space_line(a, b, 107 - a, 67 - b, fields="67\n1\n")
    let body = if n % 2 == 0 { model + paper } else { paper + model }
    assert_eq(space_fixture(body).check(opt).to_text(), expected)
  }
}

///|
test "model geometry candidate budget exhaustion cannot be hidden by a paper outline" {
  let d = space_fixture(space_box() + space_box(fields="67\n1\n"))
  let r = d.check_with_budget(space_options(), { max_candidates: 1, })
  assert_true(
    r.findings.any(f => f.message.contains("几何候选对达到资源上限")),
  )
  assert_false(r.passes_strict())
}

///|
test "transitive tolerance grouping with multi-endpoint ambiguity does not pass" {
  let d = space_fixture(
    "0\nLINE\n8\nCUT\n10\n0\n20\n0\n11\n10\n21\n0\n" +
    "0\nLINE\n8\nCUT\n10\n10.04\n20\n0\n11\n10\n21\n10\n" +
    "0\nLINE\n8\nCUT\n10\n10.08\n20\n0\n11\n0\n21\n10\n" +
    space_line(0, 10, 0, 0),
  )
  let r = d.check(space_options())
  assert_true(r.findings.any(f => f.check == "轮廓连接"))
  assert_false(r.passes_strict())
}

///|
test "a T-junction at shared endpoints remains a strict failure" {
  let body = space_line(0, 0, 10, 0) +
    space_line(10, 0, 20, 0) +
    space_line(10, 0, 10, 10)
  let report = space_fixture(body).check(space_options())
  assert_true(report.findings.any(f => f.check == "轮廓连接"))
  assert_false(report.passes_strict())
}

///|
test "a nonfinite model coordinate cannot hide behind a valid contour in another space" {
  for bad in ["NaN", "Infinity", "-Infinity"] {
    let model = "0\nLINE\n8\nCUT\n10\n0\n20\n0\n11\n" + bad + "\n21\n1\n"
    let drawing = space_fixture(model + space_box(fields="67\n1\n"))
    assert_false(
      drawing.expand_model(0.05).placed.any(p => p.flat is Outline(..)),
    )
    assert_true(drawing.check(space_options()).has_incomplete_checks())
    assert_false(drawing.check(space_options()).passes_strict())
  }
}
