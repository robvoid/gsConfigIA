# gsConfigIA

当前版本：**v0.8.0**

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

- **基础修改**（组件 1）：**c NPC** 已实装原版 NPC 定制化（已配置 18 名，含阿诺门 / 娜里亚 / 维康妮亚转职、艾德温改术士，
  安装期静态重建 1 级 CRE + 入队脚本兜底；五类豁免按 `save*.2da` 标准值写入、克拉拉开锁 50、明斯克双手剑 2 星 / 双手武器风格 1 星 / 手杖 1 星、姚恩智慧 18，
  细节见 [docs/npc-customization.md](docs/npc-customization.md)）；
  a 游戏系统仍是占位；
  **b 关卡**已实装 b1「任务线解禁」
  （拆掉吉普赛 / 利马克 / 微光 / 善恶丑的职业门槛，含掉落与锻造，见下）；**d 法术物品职业**已实装
  六本属性书重量改 1、SibelNPC 超模物品削弱（15 件改数值 + 22 件剥手写可用性段，没装 SibelNPC 时整段跳过），
  以及 SPWII41 附加 2 条 321 移除 + 3 条 206 法术免疫（q6xds2 / q6xds2b / c4ef001，两个资源都在时才处理）；
  **e 是怪物图鉴数据**——按 `gsConfigIA/data/ia_bestiary.csv`（当前 **370 条**）在安装期读取
  游戏里实际生效的 CRE，往 InfinityUI 的 `override/M_RGBST1.lua` 的 GSIA 块写 `rgBeasts2` 数据。
  表里用 `source` 列分四类：`ia_new`（185 条，IA 自建/补全条目，追加新行，自带分类/描述/图帧）、
  `ia_override`（161 条，IA 改过数据的原版怪，**原地更新原版同名行**的数值，分类/描述/图沿用 InfinityUI 原版）、
  `ia_override_skip`（4 条，与 `ia_new` 撞显示名，跳过不输出）、
  `qin06mc`（20 条，《淬炼：火神宫》的 11 个首领 + 8 个仆从 + 独立出来的 `Q6MC_TE`；没装这个 mod 时逐条静默跳过）。
  其中 22 条带 `name_ref`：20 个 S! 变体拆出后显示名加 `IA` 后缀（费罗·甘与巴洛炎魔各再拆 1 条高阶），
  2 个 qin06mc 条目独立为「火蜥蜴贵族mc」「贵族风巨灵mc」；安装期同时改对应 CRE 的 name strref，原版条目不动。
  数值都跟着实际资源和当前语言走，不写死 strref；改内容只改 CSV 再跑 `scripts/gen_ia_bestiary_tph.py`。
- **增量升级**（组件 2）：按日期批次命名单元（`uNNN_YYYYMMDD.tpa`，同批次多项内容放同一文件）。
  `u002_20261221` 修复 v0.8.0 base 的 `AR0602.BCS` 读档黑屏卡死
  （给 base 挂到顶部的三个块补 `Continue()`，并给原版 `OnCreation` 块加 `TakeImportItems=0` 以兼容
  已产生的旧档，详见 [docs/ar0602-load-freeze.md](docs/ar0602-load-freeze.md)）；
  并修 c4EternalForce 的 `c4efOBV1..6` 观察者鸟无限增殖（每张图都会涨，AR0602 最先暴露的越玩越卡、换图恢复根因：
  生成块补 `!Exists` 守卫 + 旧档按区域清理，详见 [docs/stutter-troubleshooting.md](docs/stutter-troubleshooting.md)）；
  `u003_20261222` 修 c4Monk 的 `c4MonkP1..6` 观察者鸟同源增殖（生成块补 `!Exists` 与 purge 开关，
  旧档按区域清理一次；未装 c4Monk 时跳过）；
  另保留流程占位 `u001_placeholder`。发布后的新内容按日期批次新建升级单元。

**b 关卡 = b1 任务线解禁（已实装，2026-12-15）**：把 IA Rebalance（IATweaks）里「任务线对任意主角开放」
的那部分重做进 b——任何主角都能推进吉普赛、微光的秘密、善恶丑三条线，并拿到对应掉落与锻造
（含修掉「放行任务但没收奖励」的遗留）。码头·利马克只拆了显性职业门，实际要等「扩展法师据点」：
他的入口还要求持有「学徒的记忆」（`S!robe01`）且法袍已锻造，这两样只能从球体的学徒链拿到。
**306（审判日）与 307（德鲁伊《埋藏的野心》）已在基础里落地（2026-12-16，`b_areas.tpa` 的
`b_iatweaks_jd_druid`）**：
观察者堡垒的恶魔领主遭遇、古龙/Torgal 的 JD 精元、两处 JD 锻造，以及大德鲁伊挑战的 XP 门槛、
三张狼人笔记、狼人窝、德鲁伊林地与 EDE 圣林精魂。大德鲁伊头衔本身仍留给德鲁伊。
**扩展法师据点 / 学徒法袍已进基础修改 b（2026-12-16，`b_areas.tpa` 的 `b_mage_stronghold` + `baf/b_mage_stronghold.baf`）**：
在保留 IA 原块的前提下，把 `AR0411` 学徒链的失败出口改成 1，并加 4 个无职业镜像块和 1 个旧档迁移块，
任何主角都能拿 `clck29` 并置 `Iaclck29made=1`，从而锻造 `S!robe01`、触发利马克。球体据点本身的认领不在
本文件内，需搭配「全职业据点」类 mod（改 `LAVOK.DLG` 那处职业门）。
**图书馆管理员加书（2026-12-16，`b_areas.tpa` 的 `b_libmag_books` + `d_spells_items_kits.tpa` 的
`d_tome_weight`）**：给 IA 的图书馆管理员 `s!libmag` 背包加 8 本属性书（BOOK03..BOOK07 各 1 本、
BOOK08 3 本；只给 IDENTIFIED、可掉落，用 `INV` + `NOMOVE` 不覆盖原有装备），并把六本属性书
重量 25 改成 1（描述里的重量同步改），避免它超重无法移动。
**SoD 导入标记（2026-12-16，`b_areas.tpa` 的 `b_sod_import_flags` + `baf/b_sod_import.baf`）**：
往初始地图 `AR0602.BCS` 开头挂独立块，在 `BD_HAVE_SOD=0`（非 SoD 导入的新档）时把
`BD_HAVE_SOD` 与 `BD_SOD_IMPORT_01..11` 都置 1，相当于导入了全部 11 件 SoD 物品；
后续各区域按标记把对应 SoD 版物品放进容器/商店或替换 NPC 装备。实际从 SoD 导入的档
`BD_HAVE_SOD=1`，本块不触发，仍走原版 `BDSODIMP.bcs` 逐件检测。
**黄金泡裤（2026-12-16，`b_areas.tpa` 的 `b_bg1_pantaloons`）**：把 `AR0602.BCS` 里
`Global("BG1Pantaloons","GLOBAL",0)` + `PartyHasItem("MISC47")` 那段的物品判定换成 `True()`
（保留 Global 0 守卫，仍每档只触发一次），任何新档都会在初始地图由 `Picture1` 取得
`MISC47` 黄金泡裤。
**博德安之盔（2026-12-16，`b_areas.tpa` 的 `b_baldur_helm` + `baf/b_baldur_helm.baf`）**：
原版只在导入存档携带 `HELM07` 时由 `AR0602` 的 `TakeImportItems` 把它挪进图书馆书架 `Shelf1`；
现在在 AR0602 开头挂独立判断块，无论怎么开局（新档或导入档），`Shelf1` 都保证恰有一顶博德安之盔，
导入档自带时仍交给原块挪入、不重复生成。
还没做的是 b2（死灵法的 The Old Ones、浪人的 The Ancient Secret）。
范围、门槛清单与实施纪律见 [docs/iatweaks-port.md](docs/iatweaks-port.md)。

图鉴的描述策略（哪些沿用原版、哪些自写、弱点怎么核）与物品削弱的实现细节见
[docs/architecture.md](docs/architecture.md) 的对应小节。

卡顿 / 帧率问题（EEex AI Speed 与 Uncap FPS、InfinityUI 每帧热点、AR0602.BCS 与全局变量哈希表）
的排查记录见 [docs/stutter-troubleshooting.md](docs/stutter-troubleshooting.md)。

## 注意

- **gsConfigIA 要排在 mod 列表最后**：更新时 WeiDU 需要能卸载它，它会先回滚上一次的改动、
  清掉标记，再全量重装。之后又装了别的 mod 的话，更新前得先卸掉那些。
- 每次重装所有单元都会重跑一遍，属于预期行为（保证结果总是从干净基线得出，不会重复叠加）。
- 备份在 `_gsmods_external/gsConfigIA_backup/`，不在 mod 目录里，覆盖升级不会丢。
