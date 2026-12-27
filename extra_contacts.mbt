///|
// Retain the layer index instead of comparing arbitrary layer strings per pair.
fn check_extra_contacts(
  layers : Array[(String, Array[CutSeg])],
  opt : CheckOptions,
  findings : Array[Finding],
  work : CheckWork,
) -> Unit {
  let all : Array[(Int32, CutSeg)] = []
  let mut max_error = 0.0
  for layer, entry in layers {
    for seg in entry.1 {
      all.push((layer, seg))
      max_error = max_error.max(seg.curve_error)
    }
  }
  all.sort_by((a, b) => a.1.min_x.compare(b.1.min_x))
  let mut cross_layer = false
  let mut neck = false
  let mut uncertain = false
  for i, item in all {
    let s = item.1
    let mut j = i + 1
    while j < all.length() &&
          all[j].1.min_x <= s.max_x + opt.min_gap + s.curve_error + max_error {
      if !work.spend() {
        break
      }
      let (layer, t) = all[j]
      j += 1
      let same = s.owner == t.owner
      let error = s.curve_error + t.curve_error
      let limit = opt.min_gap + error
      if t.min_y > s.max_y + limit ||
        s.min_y > t.max_y + limit ||
        (same && adjacent_segs(s, t)) {
        continue
      }
      let gap = segment_gap(s.a, s.b, t.a, t.b)
      if gap > limit {
        continue
      }
      if same {
        // Avoid treating neighboring samples on a smooth arc as a neck.
        if !s.closed || error > 0.0 || opt.min_gap <= gap || gap == 0.0 {
          continue
        }
        let u = s.b.sub(s.a)
        let v = t.b.sub(t.a)
        if u.dot(v) < 0.0 &&
          u.cross(v).abs() <= geometry_roundoff * u.length() * v.length() {
          let lo = t.a.sub(s.a).dot(u)
          let hi = t.b.sub(s.a).dot(u)
          if lo.max(hi).min(u.dot(u)) > lo.min(hi).max(0.0) {
            neck = true
          }
        }
      } else if item.0 != layer && gap + error < opt.min_gap {
        cross_layer = true
      } else if error > 0.0 &&
        !joined_open_ends(s, t) &&
        (gap <= error || (item.0 != layer && gap < limit)) {
        uncertain = true
      }
    }
    if work.stopped {
      break
    }
  }
  if cross_layer {
    findings.push({
      check: "跨图层净距",
      severity: Warn,
      message: "不同图层轮廓的距离低于指定净距，请确认图层是否需要一起比较",
    })
  }
  if neck {
    findings.push({
      check: "窄颈候选",
      severity: Warn,
      message: "闭合直边轮廓内存在相向平行边，间距低于阈值，请核对窄颈或槽口",
    })
  }
  if uncertain {
    findings.push({
      check: "检查覆盖",
      severity: Warn,
      message: "曲线近接或跨层净距落入离散误差范围，请减小容差复核",
    })
  }
}
