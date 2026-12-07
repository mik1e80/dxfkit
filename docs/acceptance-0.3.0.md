# dxfkit 0.3.0 十二月整改验收

发布源码以 [GitHub 标签 v0.3.0](https://github.com/mik1e80/dxfkit/tree/v0.3.0) 为准。[Mooncakes 0.3.0](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.0) 与 [演示版本记录](https://mik1e80.github.io/dxfkit/dist/release.json) 提供包和部署身份。[演示所用 CI 记录](https://mik1e80.github.io/dxfkit/verification.json) 记录实际提交、工具链和检查命令。

## 复现模型与预期

在仓库根目录执行以下命令。BricsCAD V20 原生导出的 AC1009 图含三条模型空间边和一条同层纸空间闭合辅助线。统计显示模型 3 条、纸空间 1 条，严格检查报告一处模型轮廓开口并退出 1。

```sh
moon run cli -- stats examples/space-validation/models/03-bricscad-v20-r12-mixed-spaces.dxf --by-space
moon run cli -- check examples/space-validation/models/03-bricscad-v20-r12-mixed-spaces.dxf --strict
```

[54 项场景矩阵](https://github.com/mik1e80/dxfkit/blob/v0.3.0/docs/december-2026/cases.md)与[原件来源及许可](https://github.com/mik1e80/dxfkit/tree/v0.3.0/examples/space-validation)说明逐项验证边界。本版本提供模型空间 WCS XY 二维辅助检查及分布局预览。完整视口重建及加工认证超出项目范围。
