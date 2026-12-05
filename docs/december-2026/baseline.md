# 12 月整改基线

十一月仓库快照为 `6619d1cb1089510d40b7944b0112bc5bf60fe316`，发布包 0.2.1 来自 `e07ec17`。本轮开发从十一月快照分支，原标签与发布证据继续保留。

用固定的 MoonBit 1.0 RC1 运行下列命令。模型由项目编写，原始字节随仓库保留。

```sh
moon run cli -- check examples/space-validation/models/01-paper-masks-model-gap.dxf --strict
moon run cli -- svg examples/space-validation/models/01-paper-masks-model-gap.dxf
```

| 指标 | 更改前实测 | 更改后实测 |
| --- | --- | --- |
| 文件记录归属 | 模型 3 条 LINE，纸空间 1 条 LINE | 模型 3，排除纸空间 1 |
| 轮廓 | 同层四条线合并，未报告开口 | 模型空间报告 1 处开口 |
| 严格 CLI 退出码 | 0 | 1 |
| SVG | [4 条线](../../examples/space-validation/01-before.svg) | [3 条线](../../examples/space-validation/01-after.svg) |

原始图层均为 `CUT`。纸空间线的端点恰好等于模型开放路径的两个端点，第三方读取及独立端点计数见[模型说明](../../examples/space-validation/README.md)。
