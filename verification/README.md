# 有限域契约验证

- 实现提交 `98da87753f6d2f0d8ad78dcefff1cec4ea5e5692`，工具 `k v0.8.5 (runtime 05df1a2ae2ee)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为SVR4 newc (070701) CPIO 归档记录解析器，解码 110 字节 ASCII-hex 头、4 字节对齐填充、TRAILER!!! 哨兵与路径穿越防护。
- [独立判据及枚举](model.k) 生成 32 个观察值，期望为真的有 5 个，为假的有 27 个。
- 输入边界为覆盖合法 newc 记录、TRAILER 哨兵、非法魔数、越界路径与截断载荷共 24 组样本。
- 契约文件 SHA-256 为 `90120a16b357d08abb1110b2753f1ab50305023a0e30ce01072bff849dfd2750`。

## 结果

```text
states: 63 generated, 32 distinct, 0 left on queue, depth 2
actions (times enabled): Done=31 Evaluate=31
VERDICT: PASS
states: 65 generated, 33 distinct, 0 left on queue, depth 2
actions (times enabled): Done=32 Evaluate=32
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `if find(name, "..") >= 0 || name[0] == 47 {` 改为 `if find(name, "..") >= 0 && name[0] == 47 {` 后，第 25 号观察值出现反例。预期 0，实际 1，后置条件 0。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
