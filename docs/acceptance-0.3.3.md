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
