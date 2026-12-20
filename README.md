# k-archive-cpio

K0294 · 系统归档 · **v0.1.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

SVR4 newc (070701) CPIO 归档记录解析器，解码 110 字节 ASCII-hex 头、4 字节对齐填充、TRAILER!!! 哨兵与路径穿越防护。

## 架构与安装

根门面 [`archive_cpio.k`](archive_cpio.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import archive_cpio;`：

```sh
k add kense-labs/k-archive-cpio --version "^0.1.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](archive_cpio.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：覆盖合法 newc 记录、TRAILER 哨兵、非法魔数、越界路径与截断载荷共 24 组样本。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
