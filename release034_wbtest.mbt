///|
test "extended review is opt-in and respects layer distances and budgets" {
  let opt : CheckOptions = { tol: 0.001, min_gap: 0.2, }
  for y in ["0.1", "0.3"] {
    let d = space_fixture(
      "0\nLINE\n8\nA\n10\n0\n20\n0\n11\n5\n21\n0\n0\nLINE\n8\nB\n10\n0\n20\n" +
      y +
      "\n11\n5\n21\n" +
      y +
      "\n",
    )
    assert_false(d.check(opt).findings.any(f => f.check == "跨图层净距"))
    assert_eq(
      d.check_extended(opt).findings.any(f => f.check == "跨图层净距"),
      y == "0.1",
    )
    assert_true(
      d
      .check_extended(opt, budget={ max_candidates: 0, })
      .has_incomplete_checks(),
    )
  }
}

///|
test "opposed edges and uncertain curved contact" {
  let d = space_fixture(
    "0\nLWPOLYLINE\n90\n4\n70\n1\n10\n0\n20\n0\n10\n5\n20\n0\n10\n5\n20\n0.1\n10\n0\n20\n0.1\n",
  )
  for gap in [0.05, 0.2] {
    assert_eq(
      d.check_extended({ tol: 0.001, min_gap: gap, }).findings.any(f => {
        f.check == "窄颈候选"
      }),
      gap == 0.2,
    )
  }
  for x in ["2.001", "2.5"] {
    let c = space_fixture(
      "0\nCIRCLE\n10\n0\n20\n0\n40\n1\n0\nCIRCLE\n10\n" + x + "\n20\n0\n40\n1\n",
    )
    assert_eq(
      c.check_extended({ tol: 0.05, min_gap: 0.0, }).has_incomplete_checks(),
      x == "2.001",
    )
  }
}

///|
test "extended R12 audit handles missing corner, bad text and unresolved dimension" {
  let doc = read_document(
    b"0\nSECTION\n2\nHEADER\n9\n$ACADVER\n1\nAC1009\n0\nENDSEC\n0\nSECTION\n2\nENTITIES\n0\nTEXT\n1\nA\n40\n0\n10\n1\n20\n2\n0\nSOLID\n10\n0\n20\n0\n11\n1\n21\n0\n12\n1\n22\n1\n13\n0\n0\nDIMENSION\n2\n*D1\n10\n0\n20\n0\n11\n1\n21\n1\n0\nENDSEC\n0\nEOF\n",
  )
  let f = doc.audit_r12_fields().findings
  assert_eq(f.length(), 3)
  assert_true(f[0].group == 40 && f[0].issue is InvalidField)
  assert_true(f[1].group == 23 && f[1].issue is MissingField)
  assert_true(f[2].issue is MissingBlock)
}
