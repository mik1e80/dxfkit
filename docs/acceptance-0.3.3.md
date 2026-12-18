# dxfkit 0.3.3 定向验证

[源码标签](https://github.com/mik1e80/dxfkit/tree/v0.3.3) · [Mooncakes](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.3) · [部署记录](https://mik1e80.github.io/dxfkit/dist/release.json)

同层两个半径 10 的圆，最小净距设为 0.2。实际间距 0.01 时严格检查应失败，0.30 时应通过。间距 0.10、容差 0.05 时允许报告误差范围内无法判定，严格检查仍应失败。空间统计只计算 ENTITIES 顶层记录。

```sh
moon test check_wbtest.mbt --filter '*clearance*' --target wasm
moon update
node scripts/verify-consumer.cjs --registry --r12
node scripts/verify-consumer.cjs --registry --r12 --target native
```

后两条命令使用独立工程，核对版本 0.3.3 和 registry 来源。每个后端应通过九项。部署身份由 source_commit 与标签解引用后的提交比对，验证范围见[在线记录](https://mik1e80.github.io/dxfkit/verification.json)。

## 针对 0.3.2 质量报告的复核

固定交付为 [f25b1cd](https://github.com/mik1e80/dxfkit/commit/f25b1cde2e9fbcc4c1bc6ae1a37478a6146ab2ae)，见[同提交定向 CI 与部署](https://github.com/mik1e80/dxfkit/actions/runs/49799271334)。以下复核使用 main 中增强的[独立消费工程](../examples/consumer/README.md)，测试对象为 Mooncakes 的 0.3.3 包。使用上面的两条 registry 命令复现。

| 检查项 | 验证方法和预期 |
| --- | --- |
| 闭环净距 | R12 双圆圆心方向从 0° 到 90° 逐度变化，每个方向分别检查间距 0.01、0.10、0.30 和容差 0.05、0.005。每后端 273 份输入、546 次判定。 |
| 严格模式 | 两个小间距都须拒绝通过，且有明确净距告警或默认容差下的净距不确定提示。仅出现其他错误不能通过回归。间距 0.30 须无告警通过。 |
| 版本来源 | 独立工程不带 moon.work，依赖树必须同时匹配 mik1e80/dxfkit、0.3.3 和 registry。 |
| 双布局 | [02 号 AC1027 辅助案例](../examples/space-validation/README.md)的 ENTITIES 顶层为模型 1、纸空间 1、未知 0，合计 2。分别预览 Model、Layout1、Sheet B，折线数为 16、4、4。仅存于 BLOCKS 的布局不计入 ENTITIES。 |

实测 Wasm 和 Native 均从 registry 解析到 `mik1e80/dxfkit@0.3.3`，各通过 9/9 项。每个后端的 546 次净距判定中，364 次小间距均阻止严格通过，182 次0.30 间距对照均无告警。开放路径共用端点的对照见[库测试](../check_wbtest.mbt)。

本次每个后端使用三个间距和两种容差。原报告的角度扫描使用六个间距，两组样本构成不同。双布局案例仅验证空间归属和预览，不覆盖完整视口投影。
