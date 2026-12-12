# gsConfigIA

在 Improved Anvil 环境上叠加的自定义修改，采用「基础 + 增量升级」两层结构：

- **基础修改**：前置 mod（Improved Anvil、gsCombatStats）装好后一次性铺底。
- **增量升级**：后续版本追加内容，按单元（unit）逐个打标记。

升级时只需把新版目录覆盖到游戏目录并重新运行安装器，不必手动卸载玩家已有的 mod——
WeiDU 只会卸载 gsConfigIA 自己再重装。状态记录在游戏目录下
`_gsmods_external/gsConfigIA_markers/`，设计细节见 [docs/architecture.md](docs/architecture.md)。

## 安装

1. 把仓库里的 **`gsConfigIA/` 目录**（mod 本体，不是仓库根）拷进游戏目录。
2. 装好前置：Improved Anvil、gsCombatStats 及其它 mod。
3. 运行 `Setup-gsConfigIA.exe`，先选「基础修改」，再选「增量升级」。

仓库根只放 `README.md`、`LICENSE`、`docs/` 与 git 配置；`gsConfigIA/` 之外的东西都不用装进游戏。

## 注意

- **gsConfigIA 要排在 mod 列表最后**：更新时 WeiDU 需要能卸载它，它会先回滚上一次的改动、
  清掉标记，再全量重装。之后又装了别的 mod 的话，更新前得先卸掉那些。
- 每次重装所有单元都会重跑一遍，属于预期行为（保证结果总是从干净基线得出，不会重复叠加）。
- 备份在 `_gsmods_external/gsConfigIA_backup/`，不在 mod 目录里，覆盖升级不会丢。
