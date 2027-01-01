# 属性查看器（gsInspector，u013_20261231）

鼠标指向活着的生物按 **V**（默认键），弹出一个独立窗口显示它的属性 / 免疫 / Buff / 熟练度等信息。
纯 EEex Lua API，只读游戏状态；不打原生汇编钩子、不写 dialog.tlk、不用外部美术资源
（纯 `.menu` `fill` 背景 + 原版 `GUISCRP` 滚动条）。免疫 / 附魔展示思路参考
BG2RadarOverlay（MIT, Copyright (c) 2022 Aleksandra Lukianchenko），Lua 实现为独立重写。

## 交互行为

- 鼠标指向**活着的生物**按一下 **V**：在鼠标附近弹出一个独立窗口。
  - 鼠标下没有生物 / 不是生物：不响应。
  - 该生物窗口已开着：不重复开，只把已有窗口提到最前。
- 每个窗口可拖动标题栏移动（`handle` + `actionDrag` 读 `motionX/motionY`，出屏自动夹取），
  点右上角「关闭」按钮关闭。窗口底色 / 标题条 / 分隔线统一用 alpha 128 的半透明 `fill`（约 50% 透出战场）。
- 最多同时开 **8** 个窗口（`GSINSP1`..`GSINSP8` 槽位池）；开满后再按 V 在屏幕提示一句上限提示（1.5 秒冷却）。
- 数据每 **0.5 秒**节流刷新一次（法术名带缓存，不重复读 SPL 资源）。
- **目标死亡或离开当前区域时自动关闭**（死亡走 `EEex_GameObject_IsSpriteID(id, false)`，离场比对当前区域 resref）。
- **读档 / 退出到主菜单时全部关闭**：`EEex_GameState_AddDestroyedListener` 里只清 Lua 槽位状态
  （销毁回调里不碰界面栈，避免原生崩溃），并把原本开着的槽位记进 `orphanedMenus`；回到主菜单后
  这些窗口菜单的 tick 回调（`gsInspTick`）在 `!inWorldScreen()` 时安全 `Infinity_PopMenu` 收掉残留菜单。
  `GameState_AddInitializedListener` 里再统一清扫菜单栈并清空 `orphanedMenus`。F5 重载 UI 后自动重载菜单并恢复仍开着的窗口。
- 不按 V、无窗口打开时**没有任何每帧回调开销**（窗口 tick 挂在各自菜单的 `enabled` label 上，关闭菜单即不再执行）。
- 可选改键：游戏 `Baldur.lua` 写 `SetPrivateProfileString('gsInspector','InspectKey','x')`
  （键名为 `EEex_Key_GetFromName` 识别的名字，默认 `"v"`），重新进存档生效；
  `SetPrivateProfileString('gsInspector','Enable','0')` 可关闭查看器（默认 1）。

## 显示内容

- **标题下方 Buff 列表（B2）**：`list` 控件 `GSINSP_BUFF_<slot>`，每行「图标 + 资源名 + TLK 名称 + 剩余时间」
  （法术 / 药剂显示 resref 与 TLK 名称；TLK strref 为空或返回 `Invalid:` 时忽略名称只显示 resref）。
  扫 `m_timedEffectList`（上限 900 条）：`m_durationType` 1/2/4/9 永久显示 `∞`，6/7 延迟中跳过，
  9 隐藏后台效果，其余 `m_duration` 是绝对到期 tick（15 tick = 1 秒）换算剩余；同显示名合并取最长剩余；
  限时按剩余升序在前、永久排后。来源顺序：SPL（`genericName` + `quickSlotIcon`，无图标跳过、
  跳过 `CDHLYSY2`）→ 药剂 / 物品（仅 `itemType==9` 药剂）→ 无来源的 opcode 142 图标
  （`STATDESC` 名称；`BAM_FILE` 为 `****` 时用 `STATES` + sequence `65 + iconId`）。过期条目在 0.5s 刷新里先丢弃。
- **物理 AC 修正**：`m_nACCrushingMod / Slashing / Piercing / Missile`，非零才显示整节，负值说明「更难被命中」。
- **PFMW 类型**：扫限时与装备效果链表里 opcode 120 的 param2（1..11 映射为防魔法/普通/银/双手…武器）。
- **命中触发效果**：`ds.m_cExtraMeleeEffects` / `m_cExtraRangedEffects` 里每个 EFF resref → 内层
  `m_effectId` → 复用 opcode 名称；近战 / 远程分行，空则整节隐藏。
- **武器熟练**：`ds` 的 27 个 `m_nProficiency*` 与 `m_nExtraProficiency2..20`，非零值列出。
- **Opcode 名称**：`scripts/gsinsp/lang/opcodes.tsv` 收录 354 个（BG2EE 350 个非空 + EEex #400–403），
  英文来自 IESDP `opcodes/bgee` 标题清洗，175 个常见项有中文，其余中文回退英文。
- **基础信息**：等级（按职业槽映射后的等级串，如双职业 `7/12`，忽略 `level3` 填充值）、
  击杀经验（`m_baseStats.m_xpValue`）；对象编号（`m_id`）显示在标题栏右侧，与名称、关闭按钮同排。
- **职业与 Kit**：单职业显示 Kit 名（`KITLIST.2DA` 按 `KITIDS` 匹配 `m_nKit`，取 `MIXED`/`LOWER` 的 strref）；
  无 Kit 时读 `ds` 的职业名覆盖 strref 或内置 11 个基础职业文案；非玩家职业回退 `CLASS.IDS` 符号。
  兼职（`CLASS` 为 7/8/9/10/13/14/15/16/17/18）按内部职业槽顺序拆成组件职业名拼接，Kit 只替换其所属基础职业
  那一段（`KITLIST` 的 `CLASS` 列给出 baseClass）。`m_nKit` 为 `0` 或 `0x4000` 视为无 Kit。
- **种族与阵营**：种族优先查 `racetext.2DA`（按数值 `ID` 列匹配 `m_typeAI.m_Race` 取 `NAME` strref），
  查不到回退 `RACE.IDS` 符号；阵营按 `m_typeAI.m_Alignment`（17/18/19/33/34/35/49/50/51）走自带中英表。
- **战斗属性**：HP 当前/最大（`m_baseStats.m_hitPoints` / `ds.m_nMaxHitPoints`）、AC（`ds.m_nArmorClass`）、
  THAC0 = `ds.m_nTHAC0 - ds.m_nHitBonus - ds.m_THAC0BonusRight`、APR（按 IESDP opcode 1 Key 表换算，
  Key≥6 显示 `(2*Key-11)/2`；`m_generalState` 的 `STATE_HASTED` 位用算术 `math.floor(v/32768)%2==1` 判定）。
- **六维、五项豁免、特性、11 项抗性、武器/法环防护、Opcode 效果免疫、具体法术免疫**。

## 文件与安装

正式版文件（已从 `proto/gsinsp` 并入 u013）：

```
gsConfigIA/gsConfigIA/
├── lua/M_GSINSP.lua        # 主模块（手写维护）
├── lua/M_GSINZH.lua        # 生成产物（勿手改；文件名 ≤8 字符供引擎自动加载）
├── lua/M_GSINEN.lua        # 生成产物（勿手改）
├── menu/GSINSP.menu        # 生成产物（勿手改）
└── scripts/gsinsp/
    ├── build_gsinsp.py     # 生成 i18n Lua 与 8 槽 GSINSP.menu（--check 同步校验）
    ├── test_gsinsp.lua     # 离线单测（Lua 5.2 与 LuaJIT 5.1 双兼容）
    └── lang/
        ├── ui_keys.tsv     # id \t key \t args（args 与 %s/%d 个数一致；不放 op.*）
        ├── opcodes.tsv     # opcode_id \t en_name \t zh_name（'-' 时中文回退英文）
        ├── schinese/ui.tra # 中文源文案（@id 只是条目 ID，不进 tlk）
        └── english/ui.tra  # 英文源文案（未知语言回退英文）
```

安装由 `components/upgrade/u013_20261231.tpa` 的子函数 `u013_20261231_gsinsp` 负责：
有 EEex（override 有 `EEex_Sprite.lua` 或 `M___EEex.lua`）时 COPY 这 4 个文件到 `override/`，否则跳过。
（u013 单元已有 marker 的旧安装需重装组件 12 或手动拷贝这 4 个文件。）

## 构建与离线测试

`build_gsinsp.py` 只用 Python 标准库且路径全部相对脚本自身，读写 `scripts/gsinsp/lang/` 与
`../../lua/`、`../../menu/GSINSP.menu`，不依赖工作区的 `IESDP.md` 或其他外部目录。
`--check` 按换行规范化比对，CRLF 工作区也能直接通过。

```powershell
$py = 'C:\ProgramData\anaconda3\python.exe'
$dir = 'C:\robovoid\bgt\IA_GrilledFish\workspace\gsConfigIA\gsConfigIA\scripts\gsinsp'

& $py -X utf8 "$dir\build_gsinsp.py"
& $py -X utf8 "$dir\build_gsinsp.py" --check

& 'C:\tools\lua-5.2.4_Win64_bin\luac52.exe' -p "$dir\..\..\lua\M_GSINSP.lua"
& 'C:\tools\lua-5.2.4_Win64_bin\lua52.exe' "$dir\test_gsinsp.lua"
# LuaJIT（在工作区根目录）：
C:\ProgramData\anaconda3\python.exe -X utf8 tools\luajit_run.py "$dir\test_gsinsp.lua"
```

`test_gsinsp.lua` 通过 `debug.getinfo(1,"S").source` 定位自身目录，Lua 5.2 与 LuaJIT 2.1 均应输出
`gsinsp offline tests: 141 passed, 0 failed`。

## 文案与映射表扩展

1. 在 `scripts/gsinsp/lang/ui_keys.tsv` 加一行 `id \t key \t args`，在两个 `ui.tra` 里加同名 `@id` 文本
   （ID 只作生成期对齐）；普通 UI 键当前用到 `@121`；`op.*` 不放这里（`build_gsinsp.py` 会报错拦截）。
2. opcode 名称统一在 `lang/opcodes.tsv`（`id \t en \t zh`，`zh` 写 `-` 回退英文）；增删改后重跑
   `build_gsinsp.py`，自动进入 `GSINSP_OPCODE_IDS` 和两套语言表。
3. 没有收录的 opcode 按 `OP#编号` 显示；纯颜色/发光/文字类 opcode 在 `M_GSINSP.lua` 的 `SKIP_OPCODES` 里排除。
4. 名称缓存：`M.spellNameCache`、`M.spellIconCache`、`M.itemInfoCache`、`M.effOpCache`、`M.statDesc`、
   `M.kitById`、`M.raceNameById`、`M.idsCache` 在进程内缓存，读档/重开游戏时由
   `GameState_AddInitializedListener` 统一清空重建（`M.idsLists` 持有 `CAIIdList` 引用防止 GC 提前释放，
   `LoadIDS` 第二参数保持 `false`，不要开 `cacheAsArray=true` 以免大 ID 的 IDS 触发巨额数组分配）。

## 实现备忘

以下字段名和偏移均对照 EEex v1.3.1 实装文档（结构布局附录）与 EEex 自带脚本
（`B3EffMen.lua`、`B3TimeStep.lua`、`EEex_Resource.lua`）核实。Lua 代码保持 5.1/5.2 双兼容：
**不用 `goto`、`//`、位运算符、`table.unpack`**，测 bit 用 `math.floor(v / 2^n) % 2` 算术或 `EEex_BAnd`。

### Buff 列表（B2）

- 链表：`sprite.m_timedEffectList`（`CGameEffectList`，`CPtrList` 子类）直接传
  `EEex_Utility_IterateCPtrList(list, fn)`（fn 返回 `true` 中断）；`sprite.m_equipedEffectList`
  （偏移 `0x49B0`，拼写少一个 p）常驻装备效果，opcode 142 的 `m_dWFlags` 是状态图标编号；
  链表长度上限保护（`list.m_nCount > 900` 跳过）。
- 时钟：`EngineGlobals.g_pBaldurChitin.m_pObjectGame.m_worldTime.m_gameTime`；`effect.m_duration`
  是到期绝对 tick；`m_durationType` 1/2/4/9 永久 `∞`，6/7 延迟中跳过，9 隐藏后台；15 tick = 1 秒。
- 名字与图标三级回退：法术来源（`genericName` + `quickSlotIcon`）→ 药剂（`itemType==9`，`identifiedName`/`genericName` + `itemIcon`）
  → 状态图标（`STATDESC` 的 `DESCRIPTION` / `BAM_FILE`，`****` 走 `STATES` + sequence `65 + iconId`）。
- 红线：`bam lua` 表达式绝不能返回 `nil`（一律 `or ""`）；`.menu` 每次求值直接查行缓存表，不遍历效果链表
  （每次 0.5s tick 才重建 `GSINSP_BUFF_ROWS_<slot>`）。

### 免疫与防护（E1）

- 以 `ds`（`EEex_Sprite_GetActiveStats` 活动派生属性）的聚合字段和链表为准；
  不把 `m_equipedEffectList` 里所有 opcode 101 条目直接并进免疫表（含未生效/条件效果，易误报）。
- PFMW：限时效果链表 opcode 120 的 `m_dWFlags`（param2）：存在 `1` 提示防魔法武器，
  同时有 `2` 提示同时防普通武器。
- 近战 / 远程命中触发效果：`ds.m_cExtraMeleeEffects`（0xB70）/ `m_cExtraRangedEffects`（0xBA8）
  是 `CApplyEffectList`，遍历条目 `m_res:get()` 得 EFF resref，`EEex_Resource_Demand(res, "EFF")`
  读 `m_effectId`，按 resref 缓存。
- 武器熟练：`ds.m_nProficiency*`（0xF8–0x160 区间）与 `m_nExtraProficiency2..20`。

### 进游戏目检待确认

- `STATES` 图标序列 `65 + iconId` 是否对位；普通 SPL/ITM 图标 `sequence` 返回 0 是否正常显示。
- 两个滚动控件并存（Buff `list` 的 `GUISCRP` + 正文 `text` 的 `GUISCRP`）滚轮 / 拖动是否互相抢事件。
- `bam lua` 返回空串是否安全无崩溃；物理 AC 修正正负号与角色面板是否一致；PFMW param2 1..11 映射；
  `m_cExtraMeleeEffects` / `m_cExtraRangedEffects` 条目 `m_res` 是否确实指向 EFF。
- THAC0 / APR 加速前后与角色面板对比；`KITLIST.2DA` mod Kit、`racetext.2DA` 种族名、非人形怪回退是否可接受。
