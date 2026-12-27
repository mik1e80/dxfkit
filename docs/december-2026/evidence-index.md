# 12 月证据索引

| 版本 | 证据与适用范围 |
| --- | --- |
| [v0.3.4](../acceptance-0.3.4.md) | [扩展检查](../../release034_wbtest.mbt)、[独立坐标对照](../../examples/r12-validation/external/reference.mbt)和[线上验证清单](https://mik1e80.github.io/dxfkit/verification.json) |
| [v0.3.3](../acceptance-0.3.3.md) | [净距回归](../../check_wbtest.mbt)和[网页验证](../../web/smoke.cjs)覆盖独立闭环。线上提交以[演示版本](https://mik1e80.github.io/dxfkit/dist/release.json)与[定向验证](https://mik1e80.github.io/dxfkit/verification.json)为准。 |
| [v0.3.2](../acceptance-0.3.2.md) | [结构读取回归](../../r12_read_test.mbt)覆盖截断、意外换段、正常嵌套、诊断上限以及重复字段保留。见[历史部署](https://github.com/mik1e80/dxfkit/actions/runs/49119439332)。 |
| [v0.3.1](../acceptance-0.3.1.md) · `6832e43` | [Mooncakes](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.1)。包含空间整改和小数共线退化修复，采用[定向验证](https://github.com/mik1e80/dxfkit/actions/runs/48575439478)。 |
| [v0.3.0](../acceptance-0.3.0.md) · `b474da7` | [完整验收](https://github.com/mik1e80/dxfkit/actions/runs/47737414118)，含空间隔离、严格检查及 CAD 验证。 |
| 十二月整改基线 · `4506777` | [完整验收任务](https://github.com/mik1e80/dxfkit/actions/runs/47495110797/job/145596356068)，[40 项场景](https://github.com/mik1e80/dxfkit/blob/4506777/docs/december-2026/cases.md)、[26 项专项测试](https://github.com/mik1e80/dxfkit/blob/4506777/space_wbtest.mbt)及[5 个独立核对输入](https://github.com/mik1e80/dxfkit/blob/4506777/examples/space-validation/oracle.py)。 |

- [十二月项目说明原稿](submission.md)保留整改分支阶段的版本描述，0.2.1 为当时的历史基线。
- [失败基线与修复前后 SVG](baseline.md)
- [空间范围、独立对照及模型许可](../../examples/space-validation/README.md)
- [54 项验收场景矩阵](cases.md)
- [专项测试源码](../../space_wbtest.mbt)
- [图层、重复段和曲线离散回归](../../december_geometry_wbtest.mbt)
- [验收条件](acceptance-criteria.md)
- [CI 与下载验证](https://github.com/mik1e80/dxfkit/actions)
- [原始版本 0.2.1 验收](../acceptance-0.2.1.md)

发布前各项证据记录对应的提交和工具链。四后端结果、真实 CAD 的 OCS／阵列重放以及限额内性能检查随 GitHub Actions 归档。
