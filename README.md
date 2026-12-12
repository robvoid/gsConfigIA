# gsConfigIA

在 Improved Anvil 环境上叠加的自定义修改，采用「基础 + 增量升级」两层结构：

- **基础修改**：前置 mod（Improved Anvil、gsCombatStats）装好后一次性铺底。
- **增量升级**：后续版本追加内容，按单元（unit）逐个打标记、跳过已完成部分。

升级时只需把新版目录覆盖到游戏目录并重新运行安装器，不必卸载玩家已有的 mod。
状态全部记录在游戏目录下 `_gsmods_external/gsConfigIA_markers/`，细节见 [docs/architecture.md](docs/architecture.md)。

## 安装

1. 装好前置：Improved Anvil、gsCombatStats 及其它 mod。
2. 运行 `Setup-gsConfigIA.exe`，先选「基础修改」，再选「增量升级」。

## 注意

两个组件都是 `NO_LOG_RECORD`：不写入 `weidu.log`，WeiDU 无法单独卸载它们。
这是为了让重跑安装不回滚已应用的改动。要彻底回退请重装前置 mod / 还原备份。