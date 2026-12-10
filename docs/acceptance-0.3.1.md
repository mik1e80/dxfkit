# dxfkit 0.3.1 发布验证

[GitHub 固定源码](https://github.com/mik1e80/dxfkit/tree/v0.3.1) · [Mooncakes 0.3.1](https://mooncakes.io/docs/mik1e80/dxfkit%400.3.1) · [线上演示](https://mik1e80.github.io/dxfkit/)

本版修复浮点舍入导致的退化漏报。以 `(0,0)`、`(0.1,0.7)`、`(0.3,2.1)` 为顶点的闭合 POLYLINE 会报告退化。回归测试还核对具有可分辨夹角的闭环和原点附近的真实短边。

```sh
moon test december_geometry_wbtest.mbt check_wbtest.mbt checker_accuracy_wbtest.mbt checker_array_contacts_wbtest.mbt --target wasm --deny-warn
moon test december_geometry_wbtest.mbt checker_array_contacts_wbtest.mbt --target js --deny-warn
```

本次补丁采用定向验证，部署提交及实际步骤见[在线版本记录](https://mik1e80.github.io/dxfkit/dist/release.json)与[在线验证记录](https://mik1e80.github.io/dxfkit/verification.json)。十二月空间隔离的四后端完整验收见[0.3.0 记录](acceptance-0.3.0.md)。
