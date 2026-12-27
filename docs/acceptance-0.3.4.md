# dxfkit 0.3.4 验收与复现

[源码标签](https://github.com/mik1e80/dxfkit/tree/v0.3.4) · [Mooncakes](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.4) · [站点构建清单](https://mik1e80.github.io/dxfkit/dist/release.json) · [验收记录](https://mik1e80.github.io/dxfkit/verification.json)

使用 `git rev-parse v0.3.4^{commit}` 对比站点和验收记录的 source_commit。完整验收应同时满足 passed、full_suite_run 为真，source_dirty 为假。注册表使用独立工程核实来源，版本号本身不能证明源码一致。

```sh
moon test release034_wbtest.mbt --target wasm --deny-warn
moon run examples/r12-validation/external --deny-warn
moon run examples/r12-semantics/runner --deny-warn -- b8
node scripts/verify-consumer.cjs --registry --r12
node scripts/verify-consumer.cjs --registry --r12 --target native
```

## 使用扩展检查

对已有 Drawing 调用 `drawing.check_extended({ tol: 0.01, min_gap: 0.2 })`。距离沿用原图单位。该入口在模型空间的常规检查后复用离散线段和剩余候选预算。耗尽时报告覆盖不完整。CLI 和网页仍默认运行常规检查。

- 正净距时比较不同启用图层间的轮廓，包括跨层接触。相互独立的工艺层应使用默认检查。
- 单实体只筛查闭合直边轮廓中投影有重叠、方向相反的非相邻平行边。低于阈值时提示候选，槽口和实体薄壁需人工区分。
- 不同实体的折线接近到曲线离散误差内时提示覆盖不足，开放路径的连接端点除外。应降低容差再核对，不据此断言曲线真实相交。

## 证据范围

`audit_r12_fields()` 新增面四角、文字及属性、SHAPE、VIEWPORT、DIMENSION 部分字段、标注图块引用、LAYER 名称及显式线型引用检查。该审计按需调用，未涵盖所有 R12 必填字段和应用语义。

[47 份外部图纸](corpus-validation.md)中五份有部分独立几何证据。G2 断言使用原始文件组码取得直线端点、矩形顶点、圆心和半径。圆弧按圆心加半径乘起止角的余弦、正弦计算端点。hatches_2 的 21A 按原始三次 B 样条控制点和节点向量，以独立 de Boor 递推计算第 3、5、7、9、11 号节点（从零起）的坐标，并要求有序出现。离散容差 0.01，参考点误差限 1e-9。没有将抽样计为整图认证。

发布前复核 [依赖公告](../SECURITY.md) 和 [兼容边界](compatibility.md)。跨平台压力测量与[字体原始对照](../examples/r12-semantics/b8/README.md)各自保留环境说明。
