# 属性 / 免疫多窗口查看器（gsInspectorProto 原型暂存区）

本目录是 `gsConfigIA` 仓库里的**临时原型暂存区**，与正式组件完全隔离：

- 不修改 `gsConfigIA.tp2`、`components/upgrade.tpa`、`u013_20261231.tpa`、`M_GSDSP.lua` 等任何已有文件。
- 不写 `dialog.tlk`（Lua 文案走 `tra → 构建期生成语言 Lua`，WeiDU `setup.tra` 只用于安装器组件名）。
- 不打原生汇编钩子、不硬编码游戏版本地址，只调用 EEex Lua API 读属性与免疫列表，零外部美术资源（纯 `.menu` `fill` 背景 + 原版 `GUISCRP` 滚动条）。
- 独立 WeiDU mod 目录 `gsinsp_proto/`，安装/卸载为独立 WeiDU 条目，不触发 gsConfigIA 的 marker / `gs_upgrade_install`。

## 交接状态（多机协作先看这里）

**当前做到哪一步（截至本次交接）：**

- 已实现：**第一版窗口骨架 + D 批次（身份字段与数值口径）**，详见下两节。
- 离线验证状态：D 批次实现后 `build_gsinsp.py --check` 通过、4 个 Lua 文件 `luac52 -p` 通过、Lua 5.2 与 LuaJIT 2.1 单测均 **90 passed / 0 failed**，并在原开发机测试目录跑通 WeiDU 安装/卸载闭环还原。
- **未做代码、只做完了调研**：**B（当前 Buff + 剩余时间）** 和 **E（免疫/防护补充项）**。调研结论与推荐实现路径全部写在下方「B 与 E 实现备忘」，另一台机器接手时不必重新查结构体偏移。
- **用户明确暂不需要**：A（附近敌人总览列表、列表悬停角色描边）和 C（武器面板、武器伤害区间计算等）。
- **B/E 开工前还需用户拍板的点**（不要自作主张全做）：
  1. B 展示形式：**B1 纯文本行进现有正文**（推荐先做）还是 **B2 独立 `list` 控件带图标列**（或 B1→B2 两步走）。
  2. E 的范围：是否按 **E1**（PFMW 精确区分 + 物理类型 AC 修正 + 近战/远程命中效果 + opcode 名称扩充）执行；法术免疫是否加图标（涉及是否再加 `list` 滚动控件）；E2 的暴击免疫、熟练度列表是否纳入；opcode 中文名补多少（全量英文短名兜底 + 常见约 100 个中文是低争议方案）。

**已验证但尚未进游戏目检的点（需人工开游戏时重点看）：**

- THAC0 公式 `ds.m_nTHAC0 - ds.m_nHitBonus - ds.m_THAC0BonusRight` 与游戏面板数值是否吻合。
- 普通加速 / 高等加速 / 带 opcode 1 Type 3 效果时 APR 显示是否符合直觉。
- `KITLIST.2DA` 对 mod Kit 的名字显示、`racetext.2DA` 种族名、非人形怪 `CLASS.IDS` / `RACE.IDS` 英文符号回退是否可接受。
- 新增 3 行基础信息后（职业、种族/阵营、经验）固定 380×520 窗口正文是否仍好读。

**Git 与多机同步注意：**

- D 批次改动是对上一提交（`e1ec9b6 add simple radar proto`）之上的**未提交修改**，全部只落在 `proto/gsinsp/` 内的 8 个文件中（README、`M_GSINSP.lua`、两个生成的 `M_GSINSPZH/EN.lua`、两个 `ui.tra`、`ui_keys.tsv`、`test_gsinsp.lua`）。换机器前请先 `git add proto/gsinsp` 并 commit / push，另一台机器 `git pull` 后先跑 `build_gsinsp.py --check` 确认生成产物同步。
- 原型产物当前在开发机测试游戏目录里处于**未安装**状态；另一台机器若手动装过，先 WeiDU 卸载再测新版。
- **严禁私自启动游戏**（不启动 `Baldur.exe` / `InfinityLoader.exe`）。除非用户当次明确授权，验证只做离线单测和 WeiDU 安装/卸载。

## 交互行为（已确认的需求）

- 鼠标指向**活着的生物**按一下 **V**（默认键）：在鼠标附近弹出一个独立窗口。
  - 鼠标下没有生物或不是生物：不响应。
  - 该生物窗口已开着：不重复开，只把已有窗口提到最前。
- 每个窗口可拖动标题栏移动（`.menu` `handle` + `actionDrag` 读 `motionX/motionY`，出屏自动夹取），点右上角「关闭」按钮关闭。
- 最多同时开 **8** 个窗口（`GSINSP1`..`GSINSP8` 槽位池）；开满后再按 V 在屏幕提示一句上限提示（1.5 秒冷却）。
- 数据每 **0.5 秒**节流刷新一次（法术名带缓存，不重复读 SPL 资源）。
- **目标死亡或离开当前区域时自动关闭对应窗口**（死亡判定走 `EEex_GameObject_IsSpriteID(id, false)`，离场判定比对当前区域 resref）。
- **读档 / 退出到主菜单时全部关闭**：沿用 `M_GSQC.lua` 的安全做法——`EEex_GameState_AddDestroyedListener` 里只清 Lua 槽位状态，`GameState_AddInitializedListener` 里再统一 `Infinity_PopMenu` 清扫引擎菜单栈。F5 重载 UI 后自动重载菜单并恢复仍开着的窗口。
- 不按 V、无窗口打开时**没有任何每帧回调开销**（窗口 tick 挂在各自菜单的 `enabled` label 上，关闭菜单即不再执行）。
- 可选改键：在游戏 `Baldur.lua` 里写 `SetPrivateProfileString('gsInspector','InspectKey','x')`，键名为 `EEex_Key_GetFromName` 识别的名字（默认 `"v"`），重新进存档生效。默认不建议动。

## 当前显示内容（原型第二版）

- **基础信息**：名称、编号、等级（按职业槽映射后的等级串，如双职业 `7/12`，忽略 `level3` 填充值）、击杀经验（`m_baseStats.m_xpValue`）。
- **职业与 Kit**：单职业显示 Kit 名（`KITLIST.2DA` 按 `KITIDS` 匹配 `m_nKit`，取 `MIXED`/`LOWER` 的 strref，mod Kit 也能正确显示本地化名字）；无 Kit 时读 `ds` 的职业名覆盖 strref 或内置 11 个基础职业文案；非玩家职业回退 `CLASS.IDS` 符号。兼职（`CLASS` 为 7/8/9/10/13/14/15/16/17/18）按内部职业槽顺序拆成组件职业名拼接，Kit 只替换其所属基础职业那一段（`KITLIST` 的 `CLASS` 列给出 baseClass）。`m_nKit` 为 `0` 或 `0x4000`（TRUECLASS / 通专法师）视为无 Kit。
- **种族与阵营**：种族优先查 `racetext.2DA`（按数值 `ID` 列匹配 `m_typeAI.m_Race` 取 `NAME` strref），查不到回退 `RACE.IDS` 符号；阵营按 `m_typeAI.m_Alignment`（17/18/19/33/34/35/49/50/51）走自带中英表。
- **战斗属性**：
  - HP 当前/最大（`m_baseStats.m_hitPoints` / `ds.m_nMaxHitPoints`）、AC（`ds.m_nArmorClass`）。
  - THAC0 = `ds.m_nTHAC0 - ds.m_nHitBonus - ds.m_THAC0BonusRight`（对齐雷达公式口径）。
  - APR：按 IESDP opcode 1 Key 表换算——Key 0..5 为整数攻击次数，Key ≥ 6 显示 `(2*Key-11)/2`（如 Key 7 → `3/2`）。加速判定用算术 `math.floor(m_generalState / 32768) % 2 == 1` 测 `STATE_HASTED` 位（不用位运算，兼容 Lua 5.1/5.2），若处于普通加速且无 opcode 1 Type 3 常驻效果、且 `m_bImprovedHaste == 0`，则显示翻倍后的整数攻击次数；否则按未加速半次格式显示。（注：雷达源码里该判断写成了 `GeneralState * 0x8000`，这里按位与的正确语义实现，进游戏后建议抽测加速前后对比。）
- **六维、五项豁免、特性、11 项抗性、武器/法环防护、Opcode 效果免疫、具体法术免疫**：同前版。

## 目录结构

```
proto/gsinsp/
├── README.md                 # 本说明
├── build_gsinsp.py           # 生成 i18n Lua 和 8 槽 GSINSP.menu（支持 --check 同步校验）
├── test_gsinsp.lua           # 离线单测（Lua 5.2 与 LuaJIT 5.1 双兼容）
├── verify_install.py         # WeiDU 安装→核对→卸载→还原脚本（绝不启动游戏）
├── lang/
│   ├── ui_keys.tsv           # id \t key \t args（args 与 %s/%d 个数一致）
│   ├── schinese/ui.tra       # 中文源文案（@id 只是条目 ID，不进 tlk）
│   └── english/ui.tra        # 英文源文案（未知语言回退英文）
└── gsinsp_proto/             # 自包含 WeiDU mod 目录（拷到游戏根目录即可安装）
    ├── gsinsp_proto.tp2      # 1 个组件，只 COPY 4 个文件到 override/，无 SAY / STRING_SET
    ├── lang/{zh_CN,en_US}/setup.tra
    ├── lua/
    │   ├── M_GSINSP.lua      # 主模块（手写维护）
    │   ├── M_GSINSPZH.lua    # 生成产物（勿手改）
    │   └── M_GSINSPEN.lua    # 生成产物（勿手改）
    └── menu/GSINSP.menu      # 生成产物（勿手改）
```

## 构建与离线测试

`build_gsinsp.py` 只用 Python 标准库且路径全部相对脚本自身（3.9+ 即可），只读仓库内 `lang/` 文件，**不依赖工作区的 `IESDP.md` 或其他外部目录**。`--check` 按换行规范化（`\r\n`/`\r` 统一视为 `\n`）比对，因此在根 `.gitattributes`（`eol=crlf`）检出的 CRLF 工作区里直接执行 `--check` 也能正常通过、不会误报 STALE。

在原开发机（路径按另一台机器实际情况替换；若 PATH 上的 `python` 是商店占位符，用 Python 绝对路径）：

```powershell
$py = 'C:\Users\robov\miniconda3\python.exe'
$proto = 'C:\robovoid\tools\ni_test\gsConfigIA\proto\gsinsp'

& $py "$proto\build_gsinsp.py"
& $py "$proto\build_gsinsp.py" --check

# 语法与双运行时单测
& 'C:\tools\lua-5.2.4_Win64_bin\luac52.exe' -p "$proto\gsinsp_proto\lua\M_GSINSP.lua"
& 'C:\tools\lua-5.2.4_Win64_bin\lua52.exe' "$proto\test_gsinsp.lua"

# 注意：luajit-host 在工作区根目录 scripts/ 下，不在 gsConfigIA 仓库内！
# 另一台机器只 clone 了 gsConfigIA 时没有这个目录；有工作区完整目录时首次需先 dotnet build。
Set-Location 'C:\robovoid\tools\ni_test\scripts\luajit-host'
dotnet build -v q
dotnet run --no-build -- "$proto\test_gsinsp.lua"
```

`test_gsinsp.lua` 通过 `debug.getinfo(1,"S").source` 定位自身目录，不依赖命令行 `arg`（`luajit-host` 不转发 `arg`），两个宿主下控制台输出均为纯 ASCII。若另一台机器没有 `luajit-host` 或 Lua 5.2，至少要保证 Python `--check` 和现有任意一个真实 Lua 运行时单测通过；LuaJIT 与 5.2 双过是原开发机的基线。

## 安装验证（不启动游戏）

```powershell
& $py "$proto\verify_install.py" --game-dir "C:\robovoid\tools\bgt\Baldur's Gate II Enhanced Edition"
```

`verify_install.py` 路径全部相对脚本自身解析，但**对 `--game-dir` 指向的测试游戏目录有 4 个前置要求**（换机器换游戏目录时注意）：

1. 根目录有 `chitin.key`（确认是游戏根目录）。
2. 根目录有 **`Setup-gsConfigIA.exe`**（脚本复制它并改名为 `Setup-gsinsp_proto.exe` 当 WeiDU 二进制用，因此游戏须已装过 gsConfigIA）。
3. `override/` 中尚不存在 `M_GSINSP.lua`、`M_GSINSPZH.lua`、`M_GSINSPEN.lua`、`GSINSP.menu`（若手动装过原型，先卸载再跑脚本，避免覆盖后卸载误删）。
4. 游戏 `Baldur.exe` 未在运行（脚本自己也会检查 `tasklist` 并拒绝执行）。

脚本流程：确认游戏未运行且目标文件名不冲突 → 记录 markers / `WeiDU.log` / 根目录文件清单快照 → 拷贝 `gsinsp_proto` 进游戏目录并安装组件 0 → 核对 4 个文件哈希与 `WeiDU.log` 新增条目、确认 gsConfigIA marker 不变 → 卸载组件 0 → 清理临时安装器与备份目录并还原 `WeiDU.log`/`WeiDU_bak.log` → 断言游戏目录恢复原状。

### 手动安装试玩（留给确认后/需要时）

如需在游戏里看实际效果，把 `gsinsp_proto/` 拷进游戏根目录，连同任意 WeiDU 25100 安装器副本改名为 `Setup-gsinsp_proto.exe` 放游戏根目录，运行 `Setup-gsinsp_proto.exe --language 0 --force-install-list 0`，用 `InfinityLoader.exe` 启动游戏即可。测完用 `Setup-gsinsp_proto.exe --force-uninstall-list 0` 干净卸载。
**注意**：试玩期间 `override/M_GSINSP*.lua` 会被 EEex 自动加载；测完不玩时及时卸载，避免影响后续专门测试 `u013` 其它功能。

## 文案与映射表扩展

1. 在 `lang/ui_keys.tsv` 加一行 `id \t key \t args`，在两个 `ui.tra` 里加同名 `@id` 文本（ID 只作生成期对齐）。普通 UI 键当前用到 `@66`（`@42`–`@66` 是 D 批次加的职业/种族/阵营/经验键），opcode 键从 `1001` 起（规则为 `1000 + opcode`），两段不要撞号。
2. 增加 opcode 中文/英文免疫名：加 `op.<编号>` 行，ID 用 `1000 + 编号`，重跑 `build_gsinsp.py` 即可同时进入 `GSINSP_OPCODE_IDS` 和语言表。
3. 没有收录的免疫 opcode 不会丢失，会按 `OP#编号` 显示；纯颜色/发光/文字类 opcode 在 `M_GSINSP.lua` 的 `SKIP_OPCODES` 里排除。
4. 名称缓存策略：法术名（`M.spellNameCache`）、Kit 表（`M.kitById`）、种族名表（`M.raceNameById`）、IDS 符号（`M.idsCache`）在进程内缓存，读档/重开游戏时由 `GameState_AddInitializedListener` 统一清空重建（`M.idsLists` 持有 `CAIIdList` 引用防止 GC 提前释放，`LoadIDS` 第二参数保持 `false`，不要开 `cacheAsArray=true` 以免大 ID 的 IDS 触发巨额数组分配）。

## B 与 E 实现备忘（已调研未编码）

以下字段名和偏移均已对照 EEex v1.3.1 实装文档（结构布局附录）与 EEex 自带脚本（`B3EffMen.lua`、`B3TimeStep.lua`、`EEex_Resource.lua`）核实。Lua 代码继续保持 5.1/5.2 双兼容：**不用 `goto`、`//`、位运算符、`table.unpack`**，测 bit 用 `math.floor(v / 2^n) % 2` 算术或 `EEex_BAnd`。

### B：当前 Buff + 剩余时间

- **要遍历的链表（都在 `sprite` 上，不在 `ds` 上）**：
  - `sprite.m_timedEffectList`（偏移 `0x4A00`，`CGameEffectList` 是 `CPtrList` 子类）：直接传给 `EEex_Utility_IterateCPtrList(list, fn)`（`fn` 返回 `true` 才中断，`return` 无值是继续下一项）。参考 `B3EffMen.lua:99`。
  - `sprite.m_equipedEffectList`（偏移 `0x49B0`，注意单词拼写是 `equiped` 少一个 `p`）：常驻装备效果，opcode **142**（`Graphics_Display_Special_Effect_Icon`）的 `m_dWFlags` 就是状态图标编号。
  - 加链表长度上限保护（如 `list.m_nCount > 900` 本次跳过，雷达用 900）。
- **时钟与剩余时间**：
  - 当前游戏时间读 `EngineGlobals.g_pBaldurChitin.m_pObjectGame.m_worldTime.m_gameTime`（`B3TimeStep.lua:49` 同款写法；访问包 `pcall` 保护）。
  - `effect.m_duration` 是**到期时刻的绝对 tick**，不是持续时长。`m_durationType` 低位 `0` 或 `10` 是限时效果；`m_durationType == 1` 或到期值 `== 0` 视为永久显示 `∞`；否则剩余 tick = `math.max(0, m_duration - gameTime)`，**15 tick = 1 秒，90 tick = 1 轮**，建议文本直接写秒数（如 `45秒`）或 `分:秒`，不照搬雷达图标角标那种 `轮.回合` 写法。
  - 过期判定：`expires ~= 0 and expires < gameTime` 的条目丢弃。
- **过滤与分组**：
  - 跳过 `m_durationType == 9`（`B3EffMen` 用来隐藏后台永久法术的类型）。
  - 跳过纯图形/颜色/文字/音效类 opcode（可复用 `SKIP_OPCODES` 思路，142 若限时允许保留）；`m_sourceRes == "CDHLYSY2"` 雷达特判跳过（可选）。
  - 物品来源（`m_sourceType == 2`）只收限时状态或药剂（`itemType == 9`），非限时动画/音效残留直接跳过（参考雷达 `CGameEffect.ReadBuff` 的规则）。
  - 按显示名（或来源 resref）分组合并，同名取最晚 `expires`（`∞` 视为最大）。
- **名字与图标三级回退（全部加 resref → {name, bam} 缓存）**：
  1. 法术来源（`m_sourceRes` 有效且非 `sourceType==2`）：`EEex_Resource_Demand(res, "SPL")` 读 `genericName` strref；图标用 `spellHeader:getAbilityForLevel(casterLevel)`（`casterLevel` 取 `effect.m_casterLevel`，<=0 当 1；取不到退 `getAbility(0)`）的 `abilityData.quickSlotIcon:get()`（`B3EffMen.lua:125-138` 验证过，是独立 BAM 图标）。注：部分牧师 buff 的实际效果是子法术（如祷言辅助 SPL），雷达会映射回父法术名；第一版直接显示子 SPL 名也能用，不必先做父法术映射。
  2. 药剂来源（`m_sourceType == 2` 且 `itemType == 9`）：Demand ITM 后名字取 `identifiedName`/`genericName` strref（注意回退无效 strref），图标取 `itemIcon`（`Item_Header_st` 0x3A 字段）。
  3. 状态图标（opcode 142 或常见状态回退，如毒=6、病=7、盲=8、定身=13、祝福=17、加速=38/110、缓慢=41、晕=55 等）：用 `EEex_Resource_Load2DA("STATDESC")` 读行——行标签是图标编号字符串，`DESCRIPTION` 列是名称 strref（用 `Infinity_FetchString`），`BAM_FILE` 列是自定义 BAM；为 `****` 时用共用 **`STATES.BAM`** 配 `.menu` 的 `sequence lua` 指定序列。
     - **待实测点**：`STATES.BAM` 是符号字体，雷达按字符码 `iconId + 'A'` 取字形；`.menu` 的 `sequence` 用数字序号时第 `iconId` 个序列是否正好是 `'A'` 开头，需进游戏看一眼图标是否错位，错位就整体加一个偏移常量。
- **UI 呈现选项与红线**：
  - B1（纯文本行加进 `buildBody`）：最简单，不碰布局与滚动控件，优先推荐。
  - B2（独立 `list` 控件）：模板照抄 `eeex-v1.3.1/EEex/copy/override/B3EffMen.menu:26-59`（`column` → `label` 里 `bam lua` + `scaleToClip`、文本列 `text lua`，外层 `table "GSINSP_BUFF_ROWS_1"`、`var`、`scrollbar 'GUISCRP'`、`rowheight`、`hidehighlight`）。8 个窗口槽位各用一个全局表 `GSINSP_BUFF_ROWS_1..8`，刷新时整体重建 Lua 表即可。图标列配 `bam lua` + `sequence lua`（若用 `STATES`），文字列直接写「名字 + 剩余时间」省去 tooltip。
  - **红线 1**：`bam lua` 表达式**绝不能返回 `nil`**（本仓库 `docs/ui-mods.md:101` 记录过 `uiVariantAsString` 返回 NULL 传入 `CResRef` 崩溃的真实 dump），一律 `or ""`；`.menu` 每次求值都调 Lua，函数里直接查预先算好的行缓存表，不要每次访问都遍历效果。
  - **红线 2**：多个滚动控件（Buff `list` 滚动条 + 正文 `text` 滚动条）并存需进游戏试滚轮/拖动是否互相抢事件；固定窗口高 520 下若放 B2，给 Buff 区固定约 110px 高度（3~4 行）并调小正文 `area` 高度（在 `build_gsinsp.py` 里统一改模板）。
- 性能：只在现有 0.5s tick 里跑、窗口开着才跑；SPL/ITM/2DA 全缓存后每窗口每次刷新只剩一次链表遍历和字符串拼接，开销极小。

### E：免疫与防护补充项

总原则：**继续以 `ds`（`EEex_Sprite_GetActiveStats` 活动派生属性）的聚合字段和链表为准**，不建议照搬雷达去扫 CRE 静态效果列表（`Reader.Effects`）或把 `m_equipedEffectList` 里所有 opcode 101 条目直接并进免疫表——那些包含未生效/条件性效果，容易误报。

**E1（低风险、纯 `ds` / 缓存读取，推荐）：**
- **PFMW 普通 vs 魔法武器精确区分**：限时效果链表里 opcode **120**（`Protection from Weapons`）的 `m_dWFlags`（即 param2）：雷达逻辑为存在 `dWFlags == 1` 时提示防魔法武器（若同时有 `dWFlags == 2` 则提示同时防普通武器），否则走现有附魔门槛计算。若做了 B，与 B 共用同一次 `m_timedEffectList` 遍历即可。
- **物理伤害类型 AC 修正**：直接读 `ds.m_nACCrushingMod`、`m_nACMissileMod`、`m_nACPiercingMod`、`m_nACSlashingMod`（`CDerivedStatsTemplate` 偏移 0x8/0xA/0xC/0xE），非零才显示。注意 IE 的 AC 是**越负越好**，文案标清修正正负号，避免玩家把 `-2` 误读成变差。
- **近战 / 远程命中触发效果（On-Hit）**：`ds.m_cExtraMeleeEffects`（`0xB70`）和 `ds.m_cExtraRangedEffects`（`0xBA8`）都是 `CApplyEffectList`（56 字节 `CPtrList` 子类，元素为 `CGameEffect`）。用 `EEex_Utility_IterateCPtrList` 遍历，条目 `m_res:get()` 是 EFF resref，用 `EEex_Resource_Demand(res, "EFF")`（`EEex_Resource.lua:138` 已确认返回 `CGameEffectBase`）读其内部真正施加的 `m_effectId`，复用 `op.<id>` 文案映射（未收录退 `OP#id`），按近战/远程分组去重显示。EFF 解析结果按 resref 加缓存。
- **法术免疫带图标**：`collectSpellImmunities` 已 Demand SPL 查 `genericName`，可同时读头部 `itemIcon`（`Spell_Header_st` 0x3A 字段名已确认）或 ability 0 的 `quickSlotIcon` 作为 BAM resref。若不想加第二个 `list` 控件，保持纯文本也可（图标本身不是刚需）。
- **Opcode 名称覆盖扩充**：当前只有 45 个 `op.<id>`（zh/en）。可把英文短名铺满全部约 330 个 opcode——若新机器有完整工作区，可从工作区 `IESDP.md` 的 opcode 页标题批量提取清洗（如 `Stat: Attacks Per Round Modifier` → `Attacks Per Round`），写进一份构建期输入文件或 `lang/` 内生成的 tsv（建议生成后落盘成文件提交，不要让 `build_gsinsp.py` 依赖仓库外的 `IESDP.md`）。中文采用「常见约 100 个给中文名，冷门回退英文短名」，比满屏 `OP#xxx` 可读得多。

**E2（能做但需进游戏核对）：**
- **暴击免疫**：`ds` 没有现成布尔字段。雷达按装备栏物品 `itemFlags` 的 `0x2000000` 位判断（`BGEntity.cs:1014-1035`：遍历槽位 `i=0..9` 及当前武器，其中槽位 `i == 6` 是 `flags & 0x2000000 == 0` 时计入、其余槽位和当前武器是 `flags & 0x2000000 ~= 0` 时计入——该正反向规则来自雷达代码，实现后必须拿已知免疫暴击的怪/普通怪实测一次）。
  - 在 EEex 里的访问路径：`sprite.m_equipment`（`CGameSpriteEquipment`，`0xFC0`）→ `m_items`（`Array<CItem, 39>`，定长结构体数组，访问写法需实测是 `m_items:get(i)` 还是其他）→ `CItem` 经 `item.pRes.pHeader`（`EEex_Resource.lua:171` 同款路径）拿 `Item_Header_st` → `itemFlags`（0x18，`uint`）与 `itemType`（0x1C）。
- **熟练度列表**：`CDerivedStatsTemplate` 自带 23 个原版熟练度字段 `m_nProficiency*`（偏移区间 `0xF8`–`0x160`）及 mod 扩展 `m_nExtraProficiency2..20`。在 Lua 里按字段名用 `gnum(ds, "m_nProficiency...", 0)` 读即可（无需手写偏移；字段清单见 `EEex.md` 的 `CDerivedStatsTemplate` 表，装备栏字段映射也可以对照游戏内 `weapprof.2da` 的名称 strref），非零值配一份中英武器熟练度名称表显示即可，安全无风险。

## 合并进正式版的路径（待 u013 其它功能测完确认后）

1. 若游戏里曾手动装过原型，先 WeiDU 卸载 `gsinsp_proto`，保证 `override/` 文件归属干净移交。
2. 把 `M_GSINSP.lua`、`M_GSINSPZH.lua`、`M_GSINSPEN.lua` 移到 `gsConfigIA/lua/`（或沿用 `gscs` 子目录模式），`GSINSP.menu` 一并放入。
3. 新建 `components/upgrade/u014_YYYYMMDD.tpa`（不要改已发布/已测的 `u013`）：内含 EEex 检测（注意本整合包 EEex 脚本在根目录 `EEex_scripts/`，门条件宜查 `EEex.dll` 或 `InfinityLoader.ini` 而非仅 `override/EEex_Sprite.lua`）并 `COPY` 这 4 个文件。
4. 在 `components/upgrade.tpa` 的 `INCLUDE` 和 `ACTION_FOR_EACH` 清单注册 `u014_YYYYMMDD`，并在 `gsConfigIA.tp2` 末尾追加一个新的 `BEGIN` 调 `gs_upgrade_install`。
5. 更新 `README.md`、`docs/update-notes.md` 和新建 `docs/` 说明页；安装新组件做正式进游戏验收；删除本 `proto/gsinsp/` 暂存区。

## 参考与许可

- 武器附魔门槛、THAC0 公式口径与多职业等级槽映射参考了 BG2RadarOverlay 的思路（项目为 MIT License，`Copyright (c) 2022 Aleksandra Lukianchenko`），Lua 实现为独立重写；未使用雷达任何图片、字体或二进制资源。
- 拖动 handle、`fill` 背景、销毁/初始化两阶段清栈、i18n 构建期生成等模式分别来自 EEex 自带 `B3EffMen`、本仓库 `GSQC`/`M_GSQC.lua`、buffbot 与 gsCombatStats 的现有实现。
