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

## 内容

- **基础修改**（组件 1）：a 游戏系统 / b 关卡 / c NPC 仍是占位；**d 法术物品职业**已实装
  SibelNPC 超模物品削弱（15 件改数值 + 22 件剥手写可用性段，没装 SibelNPC 时整段跳过）；
  **e 是怪物图鉴数据**——按 `gsConfigIA/data/ia_bestiary.csv`（当前 **339 条**）在安装期读取
  游戏里实际生效的 CRE，往 InfinityUI 的 `override/M_RGBST1.lua` 追加 `rgBeasts2` 行。
  表里用 `source` 列分三类：`ia_new`（156 条，IA 自建怪，自带分类/描述/图帧）、
  `ia_override`（164 条，IA 改过数据的原版怪，只更新数值，分类/描述/图沿用 InfinityUI 原版——
  同名条目后插入覆盖先插入的）、`qin06mc`（19 条，《淬炼：火神宫》的 11 个首领 + 8 个仆从；
  没装这个 mod 时逐条静默跳过）。数值都跟着实际资源和当前语言走，不写死 strref；
  改内容只改 CSV 再跑 `scripts/gen_ia_bestiary_tph.py`。
- **增量升级**（组件 2）：目前只有占位单元 `u001_placeholder`。

**计划中的 b 关卡**：把 IA Rebalance（IATweaks）里「任务线对任意主角开放」的那部分重做进 b，
分两层——b1 拆职业类门槛（吉普赛 / 利马克 / 微光 / 善恶丑，含修掉「放行任务但没收奖励」的遗留），
b2 开 kit 专属大线（死灵法的 The Old Ones、浪人的 The Ancient Secret）。范围、门槛清单与实施纪律见
[docs/iatweaks-port.md](docs/iatweaks-port.md)。

图鉴的描述策略（哪些沿用原版、哪些自写、弱点怎么核）与物品削弱的实现细节见
[docs/architecture.md](docs/architecture.md) 的对应小节。

## 注意

- **gsConfigIA 要排在 mod 列表最后**：更新时 WeiDU 需要能卸载它，它会先回滚上一次的改动、
  清掉标记，再全量重装。之后又装了别的 mod 的话，更新前得先卸掉那些。
- 每次重装所有单元都会重跑一遍，属于预期行为（保证结果总是从干净基线得出，不会重复叠加）。
- 备份在 `_gsmods_external/gsConfigIA_backup/`，不在 mod 目录里，覆盖升级不会丢。
