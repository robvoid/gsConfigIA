# UI 类 mod 修改记录

> 记录 gsConfigIA 对 UI 类 mod 的修改 / 优化。按 mod 分节，每条注明来源升级单元。
> 未安装对应 mod 时相关安装步骤自动跳过。

## 索引

| mod | 修改概要 | 来源单元 | 详情 |
|---|---|---|---|
| **Bubb's Spell Menu Extended（BSME）** | 法术格 F1–F11 快捷键与游戏内绑定、快捷键标签点击修复、文本宽度计算缓存、选项齿轮按钮定位、法术列表按队员缓存 | `u003_20261222`、`u004_20261223`、`u005_20261223` | 本文件 §1 |
| **InfinityUI** | 雷达 / PC 效果组件每帧回调节流（每 5 帧一次）；角色脚本页「高级人工智能」完成按钮修复；「高级人工智能」脚本映射修复（partyai.2da）；物品描述窗 `descPicture` 空值保护；物品栏加速缓存命中修正（去掉战斗日志行数门槛）；物品栏每帧优化（ITM 元数据缓存 / 纸娃娃快路径 / 灰显 strRef 集合 / 负重直读）；物品栏缓存安全化（每次打开重建全队 `characters[]`）；消息记录按人员筛选（全部 / 队员 / 其它）；物品栏打开三层提速（去强制全量 GC + 原生直刷桥 + 内容指纹缓存）与 `onOpen` 计时钩子 | `u003_20261222`、`u005_20261223`、`u006_20261224`、`u007_20261225`、`u008_20261227`、`u010_20261228`、`u013_20261231` | [stutter-troubleshooting.md](stutter-troubleshooting.md) §7、本文件 §2 |
| **原版 UI / InfinityUI（毁灭魔剑）** | 装备毁灭魔剑期间锁定角色记录页的升级 / 转职按钮（`GSBBOICO` 状态图标检测；与 EE Fixpack 的 `m_cdprof.lua` 兼容） | `u011_20261230` | 本文件 §3 |

---

## 1. Bubb's Spell Menu Extended（BSME）

**涉及文件**：覆盖 `override/M_B3Spel.lua` 与 `override/B3SpelEx.lua`；安装期补丁修改 `B3SplWei.lua` 与 `B3Spell.menu`（`B3SpelEx.lua` 存在才处理）。

### 1.1 法术格快捷键（`u003_20261222_bsme_slot_hotkeys`）

- 法术菜单前 **11 个可见法术格**可绑定快捷键（默认 **F1–F11**）：按行优先计数，跳过等级表头 / 箭头 / Abilities 行；次数为 0 的禁用格仍占位。
- 按下快捷键走 BSME 已有的 `B3Spell_KeyPressedListener`，经 `B3Spell_CastSpellData` 施放。
- Options 面板新增：
  - **Slot Hotkeys** 总开关；
  - **Show Slot Hotkeys** 标签显示开关；
  - **设置格子快捷键** 按钮：进入绑定模式（鼠标悬停在法术格上按新键绑定、右键格子清除、`Esc` 退出），顶部显示提示。
- 键位保存在 `Baldur.lua` 的 `[Bubbs Spell Menu Extended]` 段：`Slot Hotkey 1..11`（默认 `F1`..`F11`，`None` = 未绑）。
- 安装补丁：
  - 覆盖上面两个 Lua 文件；
  - 给 `B3SplWei.lua` 插入 4 个提示字符串常量（`B3Spell_Tooltip_Slot_Hotkeys` 等，已有则跳过）；
  - 给 `B3Spell.menu` 追加 `B3Spell_Menu_TEMPLATE_Hint` 模板（中文提示用 `normal` 样式、不用 `MODESTOM`；已有则跳过）；
  - 自检：`B3SplWei.lua` 提示字符串计数 1、`B3Spell.menu` Hint 模板计数 3（`name` 行 + 文本/颜色函数名）。

### 1.2 鼠标点击修复与标签性能优化（`u004_20261223_bsme_click_fix`）

**问题**：u003 新增的快捷键标签压在法术按钮上时，鼠标点击没有反应——`B3Spell.menu` 的 Text / Hint 标签模板缺少 `ignoreEvents`，标签接管了鼠标事件。

**修复**：

- `B3Spell.menu` 的 `B3Spell_Menu_TEMPLATE_Text` 与 `B3Spell_Menu_TEMPLATE_Hint` 两个 label 模板补 `ignoreEvents`（只匹配 `text useFontZoom 0` 后紧跟 `}` 的旧写法；已有 `ignoreEvents` 时不重复插入，幂等；LF / CRLF 均支持；自检计数 2）。
- `M_B3Spel.lua` 里格子快捷键标签改在 Action 按钮**之前**创建（原先是先建按钮再在按钮实例上挂标签）。
- 原版快捷键绑定名（`data.spellKeyBindingName`）为非空时才创建标签，避免空串也走一遍排版。

**性能优化（`M_B3Spel.lua`）**：

- `B3Spell_GetTextWidthHeight()` 增加按 `font / pointSize / screenHeight / text` 的缓存，同一文本不再每次都逐宽度调引擎 `Infinity_GetContentHeight()` 试换行。
- 新增 `B3Spell_GetSlotLabelMetrics()`（按 `slot size / screenHeight / text` 缓存），快捷键标签与格子标签共用，不再每次创建标签都重复二分试字号（`MODESTOM` 循环）。

**安装**：已装过 `u003_20261222` 的机器无需删 marker——新追加组件内部会跳过 u003、只跑 u004，覆盖 `M_B3Spel.lua` 并给 `B3Spell.menu` 补 `ignoreEvents`。

### 1.3 选项齿轮按钮定位（`u005_20261223_bsme_gear_cache`）

- **问题**：InfinityUI 环境下（`RgUISkin`）且 `Always Open = 1` 时，原版 BSME 不在 `B3Spell_Menu` 里创建自己的选项齿轮，而是依赖 InfinityUI `UI.MENU` 提供的按钮；该按钮可能不显示或被常驻的 `B3Spell_Menu` 遮挡，齿轮就消失了。
- **修法（方案 A）**：
  - `Always Open = 1` 时也由 BSME 自己在 `B3Spell_Menu` 里创建齿轮按钮，不再依赖 InfinityUI 的 UI.MENU 按钮。
  - 所有模式下的齿轮位置统一贴近 BSME 实际绘制的法术格：**Y = `slotsRenderYOffset`**（法术格首行顶部，含垂直对齐与 `GetMinY()` 偏移），**X = `slotsRenderXOffset + slotsRenderWidth + 4`**（`slotsRenderWidth = longestSlotCount * (SlotSize + SlotsGapX) - SlotsGapX`），并限制在槽位区右边界内（`slotsAreaRight - buttonWidth`），不会靠到屏幕最右侧与队员 / 侧栏重叠。
- **涉及文件**：`M_B3Spel.lua`。

### 1.4 法术列表缓存（阶段一，`u005_20261223_bsme_gear_cache`）

- **背景**：每次打开 / 切模式 / 刷新都会走 `B3Spell_FillFromMemorized`，对每个法术调用 `Infinity_FetchString` 取名字，并 `EEex_Resource_Demand(resref, "SPL")` 取法术头。
- **缓存键**：`sprite.m_id + B3Spell_Mode + CheatMode`，按队员、按模式隔离；来回切换队员时各自直接命中，不重建缓存。
- **缓存内容**：`B3Spell_SpellListInfo`、`B3Spell_SpellResrefToData`、`B3Spell_KeyToSpellData`。
- **命中条件**：
  - 快捷栏指纹一致：逐项比较 `quickButtonType、actualModeType、resref、abilityNum、count、disabled、name、icon` 及顺序；Innate / Monolithic 额外包含职业与 `B3Spell_IsThievingDisabled()`；
  - 距上次构建未超过 TTL **60 秒**（兜底按键绑定名等未进指纹的变化）。
- **容量与清理**：最多保存 **64** 条缓存，超出按最久未用淘汰；`B3Spell_OnGameDestroyed()` 时清空全部缓存。
- 命中时恢复缓存的表并清掉旧的 `iconData` 引用，跳过逐法术引擎读取。
- **未做（阶段二）**：`B3Spell_InitializeSlots()` 的槽位模板实例销毁 / 重建缓存暂未实现。

---

## 2. InfinityUI

**涉及文件**：安装期补丁修改 `override/UI.MENU`（`my__RDR.lua` 存在才处理）。

### 2.1 角色脚本页「高级人工智能」完成按钮修复（`u005_20261223_infinityui_script_done_sync`）

- **问题**：角色记录 → 自定义 → 脚本，若列表第 2 行「高级人工智能」已经高亮（当前脚本就是它，或引擎在找不到当前脚本时默认回退到第 2 行），玩家直接改 11 个智能选项再点「完成」，改动不保存、脚本也不生效。
- **原因**：
  - 引擎 `CScreenCharacter::OnScriptButtonClick` 打开脚本页前把 `m_nSelectedScript`（`this+0x6B8`）置为 -1；只有列表行 action 调用 `Infinity_OnScriptItemSelect(scriptList_idx - 1)` 才会同步该字段。
  - `UI.MENU` 的 `CHARACTER_SCRIPT.onOpen` 先按旧的 `currentPanelID`（`CUSTOMIZE_ID`）算 `doneEnabled`（恒 true），然后才设 `SCRIPT_ID`（11）；引擎 `OnDoneButtonClick` 入口再查一次 `IsDoneButtonClickable`，`SCRIPT_ID` 面板要求 `m_nSelectedScript >= 0`，不满足就静默返回，跳过 11 个选项与脚本的保存（Lua 仍 `Infinity_PopMenu()` 关闭界面）。
- **修法（方案 A）**：`onOpen` 里先把 `currentPanelID = const.SCRIPT_ID`，若当前高亮行非空则调用 `Infinity_OnScriptItemSelect(scriptList_idx - 1)` 同步引擎索引，再计算 `doneEnabled`。
- **附带**：`scriptDescription = getUiString(scriptOptions[scriptList_idx][2])` 加 `scriptOptions[scriptList_idx]` 存在判断，避免脚本行号 > 11 时索引 nil 报错中断 `onOpen`。
- **标记与自检**：`gs_u005_script_done_sync`；替换计数 `sync=1`、`guard=1`、`Infinity_OnScriptItemSelect=2`；已含标记时跳过；`UI.MENU` 不匹配时打印警告不替换。
- **验证**：WeiDU 25100 沙箱（放 InfinityUI 原始 `UI.MENU` + 空 `my__RDR.lua`）安装两次均无警告、结果一致；与原版 `UI.MENU` 的 diff 只有上述两处 Lua 改动。

### 2.2 「高级人工智能」脚本映射修复（`u006_20261224_partyai_default_ai`）

- **现象**：脚本页选「高级人工智能」并点完成后，角色脚本仍是默认脚本（DPLAYER3.BCS）；导出的角色文件里 Default script 不变。
- **原因**：IA 的 `lib/core/2da.tph` 为「禁用队伍自动获得 Beamdog AI 脚本」把 `override/partyai.2da` 里所有 `BD[a-zA-Z]*` 替换成 `DEFAULT`，连 2DA 第 2 行的默认单元格 `BDDEFAI` 也变成 `DEFAULT`。引擎 `CScreenCharacter::OnDoneButtonClick`（panel 11）处理「高级人工智能」行时用 `C2DArray::GetAt(partyai.2da, column="AI_SCRIPT", row=角色脚本名)` 解析真实脚本；玩家自建角色查不到行（脚本名为空/非 NPC 名）时取默认单元格，拿到 `DEFAULT`（不是有效 resref），脚本设置失败。u005 修好 `m_nSelectedScript` 同步后，卡住的就是这一层。
- **修法**：只把 `partyai.2da` 的默认单元格恢复为 `BDDEFAI`（`BDDEFAI.bcs` 存在时），保留 IA 改过的各 NPC 行 `DEFAULT` 不动（不恢复队友入队自动 AI 脚本）；默认单元格已是 `BDDEFAI` 时跳过，不是 `DEFAULT`/`BDDEFAI` 时警告不改。
- **标记与自检**：`upgrade.u006_20261224.mrk`；`PATCH_WARN` 条件 `new != 1`。
- **验证**：WeiDU 25100 沙箱（`override/partyai.2da` 为 IA 版本，base + u001–u005 标记齐全）跑组件 5：`u006_20261224` 执行后第 2 行由 `DEFAULT` 变为 `BDDEFAI`，24 个 NPC 行仍为 `DEFAULT`，无 `PATCH_WARN`，生成 `upgrade.u006_20261224.mrk`。
- **待后续处理（2026-12-24 暂缓）**：IA 为什么改成 `DEFAULT`、全量恢复回原版的后果、引擎 4 个 `GetDefaultScript` 调用点，以及一个未决风险（2DA 里单元格写 `DEFAULT` 是否会被第 2 行默认值替换——若会，u006 实际等价于撤回 IA 改动）都记在 [partyai-default-ai.md](partyai-default-ai.md)。
- **u007 补齐（2026-12-25 `u007_20261225_partyai_npc_ai_restore`）**：按用户要求把 24 个原版 NPC 行也解除限制——`^NAME[空格/Tab]+DEFAULT` 逐行替换回原版各自的 `BD*` 脚本（`AERIE → BDAERIEC` … `YOSHIMO → BDYOSHIC`，与干净基线 `partyai.2da` 逐字节一致）；`DEFAULT` 残留必须 0、`BD*` 行数必须 24，不符 `PATCH_WARN`；已无 `DEFAULT` 行（已是原版/未装 IA）时跳过。效果等于完全撤销 IA 对 `partyai.2da` 的改动：24 名队友入队自动获得高级 AI，表外角色走 `BDDEFAI`。

### 2.3 物品描述窗 `descPicture` 空值保护（`u007_20261225_infinityui_identify_descpic_guard`）

- **问题**：鉴定时（尤其是队伍总览模式下打开描述/鉴定弹窗后切换了活动角色）`itemDesc.item` 可能被赋成空槽伪表（`CGameSprite::UpdateLuaEquipment` 对空槽只写 `icon`，没有 `descPicture`）。`ITEM_DESCRIPTION` 的 `bam lua "itemDesc.item.descPicture"` 求值得 `nil`，引擎 `uiVariantAsString` 返回 NULL 后未判空就传给 `CResRef::CResRef`，读空地址崩溃（`InfinityLoader_Crash_1_*.dmp` 已确认：`0x1403ff7d0` 读地址 0）。
- **修法（先只做防护，不动流程）**：把该表情改为 `bam lua "((itemDesc and itemDesc.item and itemDesc.item.descPicture) or '')"`；空槽/null 时返回空串，避免 NULL 进引擎。不改 `ITEM_IDENTIFY`、`selectedSlot`/角色切换逻辑，后续观察再决定是否修根因。
- **标记与自检**：标记注释 `gs_u007_identify_descpic_guard`；`UI.MENU` 已含标记时跳过；`REPLACE_TEXTUALLY EXACT_MATCH` 后计数 `guard=1`、`expr=1`，不符时 `PATCH_WARN`；未装 InfinityUI 或找不到目标行时跳过。
- **验证**：WeiDU 25100 沙箱（复制 bgt 实际 `override/UI.MENU` + 空 `my__RDR.lua`，base 与 u001–u006 marker 齐全）安装组件 7：`SUCCESSFULLY INSTALLED`，无 u007 相关警告；与 bgt `UI.MENU` 的 diff 只有 `descPicture` 的注释行和表达式行 2 处改动，标记计数 1。

### 2.4 物品栏加速缓存命中修正（`u007_20261225_infinityui_fastload_cache`）

- **问题**：`RgInvPartyFastLoad` 的缓存本应在队员名单/顺序未变时复用 `rgCharTable`，但 `rgGetPcNames()`（挂在 `WORLD_ACTIONBAR` 零面积按钮上，每帧执行）在 `#combatLog < 7` 时反复执行 `rgEmptyLog = 0`；`INVENTORY.onOpen` 的条件 `rgCharNames ~= rgCharInvNames or rgEmptyLog == 0` 于是几乎总为真，非战斗、刚读档、进新区域后每次打开物品栏都会重跑 `rgUpdateSlots()`（对 0..5 每个队员调 `Infinity_OnPortraitLClick(i)` + `Infinity_UpdateLuaStats()`，全量重建 `characters` 的装备/法术表）。
- **修法**：去掉日志长度门槛——删除 `rgGetPcNames()` 里的 `if #combatLog < 7 then rgEmptyLog = 0 end`，并把 `INVENTORY.onOpen` 的条件改为仅比较 `rgCharNames ~= rgCharInvNames`。队员换位 / 入队离队 / 改名仍由按位名字串签名触发重建；`rgEmptyLog` 保留原变量但不再参与命中判断。
- **不改变**：`rgUpdateSlots()` 算法、`RgInvPartyFastLoad == 0` 分支、`rgInvGetSelectedCharacterData()` 等每帧求值；首次打开（缓存为空/读档后）仍会重建，之后只要队员名单/顺序不变就命中。
- **已知边界**：缓存不校验装备/物品/法术/等级变化（命中时跳过 `UpdateLuaStats`），也不在进新区域/读档时主动失效；若 `characters` 表未由引擎及时刷新可能显示旧数据，后续需要时再补失效条件或刷新当前角色。
- **标记与自检**：标记注释 `gs_u007_fastload_cache`；`UI.MENU` 已含标记时跳过；两次替换后计数 `guard=2`、`gate=0`、`log=0`，不符时 `PATCH_WARN`；未装 InfinityUI 或找不到目标代码时跳过。
- **验证**：WeiDU 25100 沙箱（bgt 实际 `override/UI.MENU` + 空 `my__RDR.lua`，base 与 u001–u006 marker 齐全）安装组件 7：`SUCCESSFULLY INSTALLED`，u007 无警告；与 bgt `UI.MENU` 的 diff 为 `descPicture` 2 处 + fastload 2 处（onOpen 条件行、`rgGetPcNames()` 日志门槛块），标记计数 descpic=1 / fastload=2；重装一遍结果一致（其他单元因沙箱缺依赖文件有既定警告，u007 无警告）。

### 2.5 物品栏每帧渲染优化（`u007_20261225_infinityui_inv_frame_perf`）

- **背景**：`INVENTORY` 打开后，零面积 label、槽位 `slotinfo` / `enabled` 表达式逐帧求值。其中 `rgInvGetSelectedCharacterData()` 每帧重复读 ITM、建纸娃娃数据；`rgIsCharacterOrderable()` 每帧对 `statusEffects` 做多次 `Infinity_FetchString` 字符串比较；`rgGetMaxEncumberance()` 每帧新建表。
- **改动（不改行为，只降开销）**：
  1. **ITM 元数据缓存 + 纸娃娃快路径**：新增 `rgInvGetItemMeta(res)` 按 resref 缓存 `weight`（0x4C）、`itemType`（0x1C）、`appearance`（0x22）、`twoHanded`（0x18 bit 1，`EEex_BAnd`）；`rgInvGetItemType` / `rgInvGetItemWeight` / `rgInvGetItemEquippedAppearance` / `rgInvIsItemTwoHanded` 改用缓存；`rgInvGetAnimationSymbol` 按 animationID 缓存 IDS 符号。`rgInvGetSelectedCharacterData()` 仅在 `RgInvPaperdolls == 1` 时做完整纸娃娃计算并调用 `rgGetInvPaperdollOffhandOffset()` / `rgGetInvPaperdollHelmetOffset()`；否则只更新负重、动画符号/序列等轻量字段（其余字段填安全默认值），并去掉 `pairs + table.sort` 计算 `availableTopLevelKeys`。`RgInvPaperdolls == 0` 时每帧不再逐个 `EEex_Resource_Demand` 物品、不再调用 `Infinity_SetArea`。
  2. **灰显状态判断**：覆盖 `rgIsCharacterOrderable(charid)`，首次调用时用 `rgGetGameEngineStringRef` 建立禁控状态（Berserk / Charmed / Confused / Dominated / Held / Panic / Stunned / Unconscious / Webbed / Chaos / Maze / Sleep）strRef 集合，之后只做 `v.strRef` 表查询；`INVENTORY` 里 8 处 `enabled` 改为模式条件在前（`rgInventoryMode == N and ...`），单人模式下跳过 `rgShouldGreyOutInventory` 调用。
  3. **负重上限直读**：`rgGetMaxEncumberance()` 改为直接取 `characters[rgInvId].proficiencies.ability[4].current` 后 `string.match`，不再每帧建 `outList` 表 / 遍历 `ipairs`。
- **实现方式**：在 `UI.MENU` 顶层 Lua 块末尾（`rgEEexPlayerData = {}` 之后）覆盖同名函数（Lua 后定义覆盖先定义），并改写 `INVENTORY` 的 `enabled` 表达式；不替换原函数文本，降低对上游版本差异的依赖。
- **标记与自检**：`gs_u007_inv_frame_perf`；`UI.MENU` 已含标记时跳过；计数 `guard=1`、`rgInvGetItemMeta=5`、`stage=0`、`g0=1`、`g1=1`、`gn=6`，不符时 `PATCH_WARN`；未装 InfinityUI 或找不到目标函数时跳过。
- **验证**：WeiDU 25100 沙箱（bgt 实际 `override/UI.MENU` + 空 `my__RDR.lua`，base 与 u001–u006 marker 齐全）安装组件 7：`SUCCESSFULLY INSTALLED`，u007 无警告；与 bgt diff 为 `descPicture` / fastload 2 处 / 顶层 Lua 覆盖块 252 行 / 8 处 `enabled` 条件改写；`luac52 -p` 顶层块语法通过；离线 Lua stub 测试（Lua 5.2.4 与 LuaJIT 5.1）验证重量/类型/外观/双手缓存只 Demand 一次、快路径不调 `SetArea`、strRef 集合灰显与负重直读；重装一遍 `UI.MENU` 哈希一致（u007 无警告）。
- **待实机确认**：`RgInvPaperdolls == 0` 时被禁用的纸娃娃 label 是否确实不求值其 `frame/sequence/bam lua`（快路径已填安全默认值，仍需进游戏确认无报错/显示正常）；状态 strRef 与当前引擎/语言一致；负重与纸娃娃显示与改动前一致。

### 2.6 物品栏缓存安全化（`u008_20261227_infinityui_fastload_always_rebuild`）

- **问题**：u007 把 `INVENTORY.onOpen` 的缓存命中改为只看 `rgCharNames ~= rgCharInvNames`（去掉 `rgEmptyLog` 门槛）；整合包预设 `RgInvPartyFastLoad=1`。缓存只按队员名单/顺序签名判断，读档、拿取物品、换装、切人后 `characters[]` 仍是旧快照，名单没变就命中缓存、跳过 `rgUpdateSlots()`（不再对 0..5 号队员逐个 `Infinity_OnPortraitLClick` + `Infinity_UpdateLuaStats`），于是出现幽灵图标、点不中、图标与实物错配（“幻影”物品）；属 UI 假象，不是存档数据丢失。
- **修法**：把 `INVENTORY.onOpen` 的缓存门（u007 的名单签名条件，兼容旧版 u008 的名单签名 + `gsInvPartyCacheDirty` 条件）替换成 `if true then`，每次打开物品栏都执行 `rgUpdateSlots()` 重建全队 `characters[]`，不再复用跨次打开的 `rgCharTable` 缓存（等价于 `RgInvPartyFastLoad=0` 的刷新行为，不再靠读档回调/名单签名猜测数据是否变化）。旧版 u008 若已留下 `EEex_GameState_AddDestroyedListener` 注册代码，不影响行为。
- **标记与自检**：标记注释 `gs_u008_fastload_always_rebuild`；已含标记时跳过；需 `UI.MENU` 已含 u007 的 `gs_u007_fastload_cache` 才处理；替换后计数 `guard=1`、`oldcond=0`（旧签名条件已消失），不符 `PATCH_WARN`；未装 InfinityUI 跳过。
- **验证**：沙箱（u007 后的 `UI.MENU` 与旧版 u008 `UI.MENU` 两种起点）安装成功，替换计数 `guard=1`/`oldcond=0` 通过；Lua 5.2.4 与 LuaJIT 2.1 桩函数测试通过——每次打开物品栏都执行 `rgUpdateSlots()`（读档/拿取/换装/切人后不再命中旧缓存）；未进游戏实测。
- **当前取舍（2026-12-27）**：`RgInvPartyFastLoad=1` 暂时失去跨次打开的提速，刷新行为等同于 `RgInvPartyFastLoad=0`。原因：缓存命中时跳过的 `rgUpdateSlots()` 实质是把 0..5 号队员的 `characters[]` 快照从引擎同步到 Lua；而拿取、换装、使用物品、交给队友、商店购买等操作在 UI 层没有可靠且轻量的变化通知，只比较「队员名单/顺序」无法判断内容是否已变。u007 的每帧渲染优化（ITM 元数据缓存、纸娃娃快路径、灰显 strRef 集合、负重直读）仍保留，不受影响。
- **后续可考虑的提速方向（暂不做，等有可靠信号再评估）**：
  1. 挂接引擎的库存 / 装备变更事件或函数钩子，发生变化时才置脏，而不是仅靠名单签名或读档回调；
  2. 只在「单角色模式」复用缓存（当前角色在 `INVENTORY.onOpen` 已由 `Infinity_ActivateInventory()` 刷新，但需先确认队伍面板 / 切人 / 换装等路径不会读到旧表）；
  3. 每次关闭物品栏时强制置脏（只能减少同一次打开期间外的刷新，实际收益接近每次重建，且仍需靠引擎/操作通知区分变化）。

### 2.7 消息记录按人员筛选 + 二级分类（`u010_20261228_combatlog_filter_ui`）

- **目标**：游戏消息记录（InfinityUI 的 `combatLog`）按「队员（最多 6 人）/ 其它」过滤；队员的主动（造成伤害、施法）与被动（挨打）行都包含。选中具体队员后，下方第二行再按「全部 / 施法 / 无效 / 伤害 / 效果移除」做二级过滤（默认 `全部`＝全显示），与人员筛选 AND 组合。不按每个敌人/任意名字过滤，避免无限选项。
- **数据源**：`UI.MENU` 的 `combatLog` 是引擎维护的格式化行数组（行前缀 `名字: 正文`，颜色为 `^0xFFxxxxxx名字^-`），三个消息框菜单（`WORLD_MESSAGES` / `RGWORLD_MESSAGES` / `RGWORLD_MESSAGES_UNLOCKED`）通过 `table "combatLog"` + `text lua "combatLog[rowNumber]"` 渲染，各自带 `enabled` 模式条件；`rgBestiaryTick()` 每帧在 `WORLD_ACTIONBAR` 的 `enabled` 表达式里运行。**`combatLog` 只有格式化文字，没有事件类型字段**，二级分类只能按文字模板判定。
- **安装期改动**（仅当存在 `my__RDR.lua` + `UI.MENU`）：
  - 4 处 `text lua "combatLog[rowNumber]"` 改 `gsLogView[rowNumber]`；3 处 `table "combatLog"` 改 `gsLogView`；
  - 三条列表 `area` 缩小顶部留两行按钮位（第一行人员、第二行二级）：`area 12 12 640 176 → 12 50 640 138`（经典）、`10 8 474 102 → 10 50 474 60`（现代）、`39 50 453 165 → 39 88 453 127`（解锁）；
  - `enabled "rgBestiaryTick()"` 改 `enabled "gsLogFilterTick() or rgBestiaryTick()"`，给过滤刷新挂逐帧入口（两函数都返回 false，行为和原来一致）；
  - 复制 `lua/M_GSLOG.lua → override/M_GSLOG.lua`、`lua/gslogui.menu → override/gslogui.menu`。
- **运行时**（`M_GSLOG.lua`）：顶层纯 Lua；`gsLogView` 原地清空重建（不换表对象），依据 `combatLog` 的行数 / 首行 / 尾行 + 过滤状态变化才重建，每 250 ms 节流用 `Infinity_GetPortraitTooltip(0..n-1)` 第一行刷新队员名（去掉颜色标签）；人员状态 `all / member(name) / other`，二级状态 `all / cast / invalid / damage / removed`（默认 `all`）。人员判定为去色后子串匹配队员名（`other` = 一个队员名都不含）；二级分类在去色后的 `名字: 正文` 上判定：
  - `伤害`：正文匹配 `点…伤害` 或 `takes … damage`（不会把「施法 伤害术」算进来）；
  - `无效`：正文整句为 `武器无效` / `法术无效`（英文 `Weapon Ineffective` / `Spell Ineffective`，忽略结尾标点），不会把「法术无效结界」算进来；
  - `施法`：正文以 `施法` / `施放` / `施展` / `Casts` / `Cast Spell` 开头且不含失败字样；
  - `效果移除`：只收 `M_GSDSP.lua` 的驱散 / 破魔 / 移除学派移除播报行——正文含 `→` 且含 `：失去 `（`施法者：法术 → 目标：失去 …`），或正文以 `被 ` 开头且含 ` 移除了 `（`目标：被 法术 移除了 …`）。
  切另一名队员保留二级选择；切到 `全部` / `其它` 或队员离队时二级重置为 `all`；切换筛选时重置 `chatboxScrollToBottom=1` / `chatboxScrollTimeLast`。
- **按钮平铺与自动折行**：第一行槽位 1=`全部`，2..N+1=各队员（按头像顺序，最多 6），N+2=`其它`，最多 8 个；第二行槽位 9..13 固定 5 个 `全部 / 施法 / 无效 / 伤害 / 效果移除`，仅选中具体队员时可见（未选中时预留空行，避免列表跳动）。按钮块在列表上方等分平铺（间距 4、高 20、行距 2），总行数 = 第一行行数 + 1 行二级；经典 / 现代 HUD 第一行单行；解锁消息框按 `rgMessagesRectUnlocked` 内宽计算，若 `innerW < n*40+(n-1)*4` 则第一行自动折两行（每行 `ceil(n/2)` 个），第二行顺延在其下，列表顶部偏移基准为 50 px（`+12/+50`，第一行两行时再 +22），高度相应减去。按钮文本由 `gsLogBtnLabel(slot)` / `gsLogSubBtnLabel(i)` 提供：当前筛选项用 `[]` 包住，按格子像素宽度估算截断（CJK ≈13 px、ASCII ≈6 px，超出加 `..`）；点击 `gsLogClickBtn(slot)` / `gsLogClickSubBtn(i)` 直接设置对应过滤目标。
- **按钮注入**：`gslogui.menu` 的 `GSCLF_TEMPLATES` 为三种模式各定义 8 个第一行 `text` 模板（`GSCLF_PC_1..8` / `GSCLF_MOD_1..8` / `GSCLF_UNL_1..8`）+ 5 个第二行模板（`GSCLF2_PC_1..5` / `GSCLF2_MOD_1..5` / `GSCLF2_UNL_1..5`）；`enabled` 分别为模式条件 + `gsLogBtnVisible(n)` / `gsLogSubBtnVisible(n)`，`text lua "gsLogBtnLabel(n)"` / `"gsLogSubBtnLabel(n)"`，`action "gsLogClickBtn(n)"` / `"gsLogClickSubBtn(n)"`，`text align center center`。`M_GSLOG.lua` 在 `EEex_Menu_AddAfterMainFileLoadedListener` 回调里 `EEex_Menu_LoadFile("gslogui")` 后对三个消息菜单各注入 13 个实例（第一行 instanceId 1..8，第二行 9..13），每帧按 `Infinity_GetArea` 定位。没有 EEex 模板 API 时只保留消息列表绑定（默认全部）。
- **自检**：`UI.MENU` 已含 `gsLogView` 时跳过（幂等）；替换后计数 `text=4 / table=3 / tick=1 / area=1+1+1`，不符 `PATCH_WARN`；`M_GSLOG.lua` 复制后确认含 `gsLogFilterTick`；未装 InfinityUI 或找不到 `UI.MENU` 时打印并跳过。
- **验证**：`scripts/test_gslog.lua` 在 Lua 5.2.4 与 LuaJIT 2.1 下输出一致（58 checks / 0 failure）：13 个按钮注入与两行布局、二级行仅选队员可见、`[]` 选中态、人员 + 四类二级 AND 过滤、法术名不误判（法术无效结界 / 伤害术）、效果移除两种播报格式命中且不误收普通带「移除了」字样消息、切队员保留 / 切全部或其它重置 / 离队回退、窄解锁框折行（两行一级 + 二级，列表 `y=132 / h=66`）；WeiDU 沙箱（真实 `UI.MENU`）组件安装成功、无 `PATCH_WARN`，卸载后恢复原样；**未进游戏实测**（按钮注入与真实消息文本匹配效果待实机确认）。
- **注意**：名字与分类都靠文字匹配：单字名/常见名可能误命中；同名生物无法区分；召唤物按自身名字归类为「其它」；无名字的通用消息归「其它」；二级分类依赖引擎/播报措辞，未知的新提示行只在二级「全部」显示；被引擎反馈选项关掉的消息本来就不在 `combatLog` 里。

### 2.8 物品栏打开三层提速（`u013_20261231_inv_fastopen`）

- **目标**：在不回到 u007 名单签名旧缓存（§2.4 已导致幽灵图标/错配/点不中的“幻影”物品）、也不改变 u008 正确性语义的前提下，把打开物品栏那一瞬间（`INVENTORY.onOpen`）的同步耗时压下来，争取 50 倍以上提升。

- **安装/重跑说明**：本功能并入 `u013_20261231`（子函数 `u013_20261231_inv_fastopen`），不新增 tp2 组件；新机器随 u013 一次装齐。若本机开发环境此前已装过旧版 u013（已有 `upgrade.u013_20261231.mrk` 和 WeiDU 组件记录），用 `--force-install-list 12`（u013 对应 0 基编号 12）让 WeiDU 先卸载组件 13 再重装，即可删掉旧 u013 marker 并把新子函数跑上；仅手动覆盖 mod 源码而不触发 WeiDU 时，旧 marker 会让外层 `gs_apply_unit` 跳过 u013。

#### 历史教训复盘（为什么不再用名单签名缓存）

- u007 把 `INVENTORY.onOpen` 缓存命中改成只看 `rgCharNames ~= rgCharInvNames` 并去掉 `#combatLog < 7` 门槛：`characters[]` 是引擎按 `m_id` 同步的快照，名单不变但读档、拿取、换装、转交、买卖、鉴定后就命中旧快照，出现图标与实物错配、点不中的 UI 假象（非存档损坏）。u008 把缓存门硬改成 `if true then` 每次重建，安全但把卡顿拉了回来。
- 本单元**完全不改 `UI.MENU` 里 `rgUpdateSlots` 的函数文本和 `onOpen` 的 `if true` 重建语义**，而是从运行期包装全局 `rgUpdateSlots`（兼容 `RgInvPartyFastLoad` 0 和 1 两个分支），并把“要不要跳过某个人的刷新”建立在**引擎实时内存内容指纹逐项相等**上，而不是队员名字。

#### 二进制根因（BG2EE 2.7.3.0 `Baldur.exe` 反汇编核实，VA 按首选基址 `0x140000000`）

- `CGameSprite::UpdateLuaStats`（`0x14037F2E0`）：
  - 静态统计含 94 次 `FetchDialogString`、83 次 `CString::Format`、41 次 `lua_createtable`、50 次 `lua_settable`、81 次 `lua_setfield`，并调 1 次 `UpdateLuaEquipment`（76 槽循环 + `CItem::PushToLua`）与 1 次 `UpdateLuaSpells`（法术建表含描述/图标/名字）。
  - 它按 `[sprite+0x48]` 的 `m_id` 写入全局 `characters[m_id]`，**不读也不写全局 `id`**，因此可以直接对任意 `CGameSprite*` 调用，不需要靠点头像选人。
  - 函数末尾 `UpdateLuaStats+0x673B`（`0x140385A1B`）是唯一一处 `call lua_gc`（字节 `E8 90 0F D5 FF` → `lua_gc` `0x1400D69B0`，`edx=2` 即 `LUA_GCCOLLECT`、`r8d=0`）——**每次刷新都强制全量 GC 一次**，是最大单凶。
- `Infinity_OnPortraitLClick`（`0x1403CACB0`）：一次调用内部就调 **3 次** `UpdateLuaStats`（当前引擎 `OnPortraitLClick` 一次、随后自身一次、设 `CScreenInventory+0x48` 后再一次），外加 `luaL_loadstring("updateAttrTable()")` + `lua_pcallk` 现场编译执行一次。
- 原版 `rgUpdateSlots()`（`UI.MENU:10205`）循环 0..5 每槽 `Infinity_OnPortraitLClick(i)` + `Infinity_UpdateLuaStats()`，收尾再点回一次选中人，连同 `Infinity_ActivateInventory()` 里的刷新，一次 `onOpen` 合计 **28 次 `UpdateLuaStats`、28 次全量 GC、7 次 `updateAttrTable()` 现场编译执行**。且原 `rgUpdateSlots` 对人不满 6 个的队伍也会往 `charTable` 无条件塞满 6 项（`table.insert` 在 `numChars > i` 判断外面）。
- `updateAttrTable()` 读的全局 `currentID` 在 `UI.MENU` 里只在 `1140` 行赋初值、从不随切人更新，其产出的 `listItems` / `attributeItems` 等变量在 `INVENTORY` 菜单里零引用，对打开物品栏纯属浪费。

#### 三层提速机制（`override/M_GSINV.lua`，u013 复制安装）

- **第 1 层：NOP 强制全量 GC（`GsInvNoFullGC`，默认 1）**
  - 运行期解析 `CGameSprite::UpdateLuaStats` 地址后扫描 `0..0x6800` 找 `call lua_gc`：优先用 `EEex_TryLabel("lua_gc"/"Hardcoded_lua_gc")` 且目标匹配 16 字节 prologue（`48 89 5C 24 08 ...`）要求调用点**唯一为 1**；标签缺失时兜底要求调用点前有 `45 33 C0 41 8D 50 02`（`xor r8d,r8d; lea edx,[r8+2]`）且目标 prologue 匹配，同样要求唯一为 1。
  - 写入前保存原 5 字节 `E8 <rel32>`，在 `EEex_DisableCodeProtection()` / `EEex_EnableCodeProtection()` 配对保护下写 5 个 `0x90` 并回读校验。引擎自动增量 GC 照常运行，不牺牲内存安全；连带让打开期间 `TimerAsynchronousUpdate` 等其它刷新路径也免掉强制全量 GC。只改运行期内存，不改磁盘 `Baldur.exe`，关游戏即失效。
- **第 2 层：JIT 原生刷新桥替代 `rgUpdateSlots`（`GsInvFastOpen`，默认 1）**
  - 地址解析不盲信固定 VA：先用一小段 JIT C 函数调 `lua_tocfunction(L,1)` 拿到全局 `Infinity_UpdateLuaStats` 的真实 C 地址（兼容 ASLR），再扫它前 `0x120` 字节里的 `E8` 调用，匹配 `UpdateLuaStats` 32 字节 prologue 且唯一（解析失败才尝试固定候选 VA `0x14037F2E0` 并同样过签名）。JIT 字符串里的 64 位地址用 `string.format("%.0f", addr)` 格式化，避免 `%d` 截断。
  - 原生桥 `gsInvUpdateStatsNative(spritePtr)`（Lua C 函数）：`sub rsp, 40`（入口 `rsp≡8 mod 16` → `call` 前 `rsp≡0`，留足 32 字节 shadow space），调 `lua_tonumberx` 取参数 1 → `cvttsd2si rax, xmm0` → `rcx=rax` 直接 `call UpdateLuaStats` → `xor eax,eax` 返回 0 个值。只碰易失寄存器，Lua 栈不动；字节编码与入口栈对齐已在 RWX 内存沙盒实跑验证。
  - 替代 `rgUpdateSlots` 流程：
    - 收集 `1..numChars`（最多 6）的头像精灵指针与 `m_id`：用 `EEex_Sprite_GetInPortraitID` / `EEex_Sprite_GetInPortrait` / `EEex_UDToPtr` 取址，并回读 `[ptr+0x48]` 校验等于 `m_id`，不匹配直接回退原版。
    - 按 `id` 全局找到当前选中槽 `activeIdx`（不在队伍里则回退第 1 槽），**当前选中角色每次必刷 1 次**；`charTable` / `rgCharTable` / `rgCharInvNames` 每次都按当前头像顺序现算（不碰越界槽、不保留陈旧 `charTable`）。
    - 选中状态同步优先用 `EEex_WriteU32` 写 `CScreenInventory+0x48 = activeIdx-1` 和 `+0x684 = 0`（`CBaldurEngine::GetSelectedCharacter` 已反汇编确认读 `+0x48`，非堆内存不碰 `.text` 保护）并回读校验，再写 Lua 全局 `id`；直写失败时兜底调一次原版 `Infinity_OnPortraitLClick(activeIdx-1)`。写 `id`、`rgInvId`、`rgActiveArea`、`rgInvChar` 保持 UI 一致。不再跑 `updateAttrTable()`。
    - 保留 `INVENTORY.onOpen` 原有的 `Infinity_ActivateInventory()`（含 `ResetGroundPile` 与一次 `CScreenInventory::UpdateLua`），不动其它流程。
- **第 3 层：非当前角色内容指纹缓存（`GsInvContentCache`，默认 1，TTL `GsInvContentCacheTTL` 默认 30000ms）**
  - 只对**非当前选中角色**做跳过判断，且必须同时满足：缓存存在、精灵指针 `ptr` 相同、`characters[mid]` 与 `.equipment` 为表、`.name` 非空、距上次刷新未超 TTL、**指纹元组逐项相等**（长度也相等；不取哈希摘要，零哈希碰撞风险）。命中跳过时 `M_GSINV` 只花几十微秒读内存比对。
  - 指纹字段按 `INVENTORY` 非注释 `charTable` 消费点精确反推（队友 16 格 `equipment.group0..15`、灰显 `rgShouldGreyOutInventory` 用的 `HP.current` 与 `statusEffects`）：
    - HP：`sprite+0x57C` 的 `m_baseStats.m_hitPoints` 原始 u16（已核对 `HP.current` 反汇编 `movsx eax, word ptr [r15+0x57c]`）。
    - 状态图标（`statusEffects` 的真实来源）：`sprite+0x4CC0` 的 `m_portraitIcons` `CPtrList`（计数 `+0x4CD8`、头节点 `+0x4CC8`、节点 `data` 在 `+0x10`），逐项记录每个 `CPortraitIcon` 的 `icon`（`+0`）、`frame`（`+4`）、BAM resref 8 字节（`+0x118/+0x11C`）及遍历节点数；链表上限 128 节点防环。
    - 装备/背包：全部 39 个 `m_items` 的 `CItem*` 指针（`sprite+0xFC0` 起，含装备槽与背包槽）+ `m_selectedWeapon`（`+0x10F8`）；每件非空物品记录 `pRes`（`+0x08`）、resref 8 字节（`+0x10/+0x14`）、`m_useCount1/2/3`（`+0x1C/1E/20`）、`m_wear`（`+0x22`）、`m_flags`（`+0x24`）。覆盖换物品、同指针原地改数量/堆叠、鉴定 flags 变化、原地改 resref、HP 灰显与禁控状态图标变化。
  - 缓存清理：`EEex_GameState_AddDestroyedListener` 与 `EEex_GameState_AddInitializedListener` 时清空；精灵指针或 `m_id` 变化自然失配。u013 不依赖也不恢复 `rgCharInvNames` 名单门，读档/切场由清空监听 + 指针校验 + 指纹三重兜底。
- **回退链（任何一层坏都不影响物品栏可用与数据正确）**
  - 原生桥未装/禁用/抛 Lua 错/调用后未生成 `characters[mid]` 表：立即调保存的原版 `rgUpdateSlots()`（出错时闩锁 `M._bridgeBroken=true`，本会话后续走原版直到重启或重装），完整重建并恢复选中。
  - 单个非当前角色指纹读取异常（返回 nil）：只对那个人照常刷新，不误跳过。
  - 原生桥安装或 GC NOP 签名不匹配/调用点不唯一：只关闭对应层，互不拖累；`AfterMainFileLoaded` 与 `AfterMainFileReloaded` 都幂等重包 `rgUpdateSlots`（更新 `M.origUpdateSlots` 引用前先排除自身包装函数，防 UI 重载后自递归）。

#### `UI.MENU` 计时钩子（`gs_u013_inv_onopen_bench`）

- 仅做 2 处单行 `EXACT_MATCH` 替换（未打补丁的原版 `UI.MENU` 与打过 u007/u008 的 `UI.MENU` 均验证锚点唯一）：
  - `\t\tInfinity_ActivateInventory()` → 行内前缀插入 `if gsInvBenchEnter then gsInvBenchEnter() end; `；
  - `\t\trgClassString = rgGetInvPaperdollSeq()` → 行尾追加 `; if gsInvBenchExit then gsInvBenchExit() end -- gs_u013_inv_onopen_bench`（前一行同样带尾注释标记 `gs_u013_inv_onopen_bench`）。
- 自检计数：`gs_u013_inv_onopen_bench` = 2，`gsInvBenchEnter then` = 1，`gsInvBenchExit then` = 1（不用裸 `gsInvBenchEnter` 计数，因为守卫+调用在一行里出现 2 次）。`gsInvBenchEnter/Exit` 在 `M_GSINV.lua` 顶层纯 Lua 赋值定义，即使玩家手动删掉 Lua 文件，`if` 守卫也会静默跳过，不会报错。
- 计时源用 `EEex_GetMicroseconds()`（EEex 卡顿检测器同款微秒计时器），缺失回退 `os.clock()`。样本按 fast / orig 分开累计（各保留最近 256 个），支持 `GSINV.phase("名字")` 分阶段统计。

#### INI 开关与控制台命令

- `Baldur.lua` `[Game Options]`（改完重开游戏，或用控制台 `SetPrivateProfileString` 后开关物品栏）：

| 键 | 默认 | 作用 |
|---|---|---|
| `GsInvFastOpen` | 1 | 第 2 层总开关：0 = 不替代 `rgUpdateSlots`（走原版刷新，仍计入计时） |
| `GsInvNoFullGC` | 1 | 第 1 层：NOP `UpdateLuaStats` 内强制 `lua_gc(LUA_GCCOLLECT)` |
| `GsInvContentCache` | 1 | 第 3 层：非当前队友内容指纹缓存（0 = 非当前队友也每次全刷） |
| `GsInvContentCacheTTL` | 30000 | 第 3 层缓存最长保留毫秒数（钳到 1000..600000） |
| `GsInvFastDebug` | 0 | 每次快速刷新向 `print`（EEex 控制台 `INFO: LPRINT:`）输出毫秒耗时/刷新人数/命中数 |

- 游戏内 EEex 控制台实时命令（不用重启、不用改 INI）：
  - `GSINV.setMode("off")`：当场恢复原 `lua_gc` 5 字节调用，并把 `rgUpdateSlots` 切回计时包装的原版函数（做严格同会话 A/B 基线）。
  - `GSINV.setMode("fast", opts)`：开启快速模式；`opts` 可选 `{ gcNop = true/false, cache = true/false, cacheTtl = 毫秒数 }`（布尔或 0/1 均可），用来单独量某一层的贡献。
  - `GSINV.setMode("auto")`：回到按 INI 配置。
  - `GSINV.phase("阶段名")` / `GSINV.resetStats()` / `GSINV.report()`：打阶段标签 / 清零样本 / 打印 `onOpen` 与 `rgUpdateSlots` 的 `n / mean / med / min / max`（毫秒）及中位数倍率（overall + 各 phase 分开列）。

#### 验收协议（用户拍板口径：6 人队）

1. 进游戏（6 名队员），先 `GSINV.setMode("off")`、`GSINV.resetStats()`、`GSINV.phase("off_nochange")`，手动连续开关物品栏 **10 次**；再 `GSINV.phase("off_item")` 做道具变化测试。
2. `GSINV.setMode("fast")`、`GSINV.phase("fast_nochange")`：无道具变化连续开关 **10 次**（预期第 1 次后其余 9 次非当前队友全命中缓存）。
3. 道具变化阶段 **5 轮 × 每轮道具变化后开关 3 次**：`GSINV.phase("fast_item_r1")` … `phase("fast_item_r5")`（基线对照同理打 `off_item_r1..r5`），每轮做拿取 / 换装 / 转交 / 堆叠数量变化 / 鉴定 / 给非当前队友换装备等真实道具变动，每轮后连续开关物品栏 3 次。
4. 输入 `GSINV.report()` 读各 phase 的 `onOpen` 和 `rgUpdateSlots` 中位数与倍率（基线 phase 看标 `(orig)` 的行，快速 phase 看标 `(fast)` 的行），同时核对每次道具变化后**第一次打开**图标就是最新实物、能正常点选/悬停描述，切人顺序与当前高亮人物正确，读档后再开无旧缓存。

#### 验证与实机状态

- **离线 Lua 测试**：`scripts/gsinv/test_gsinv.lua` 在 Lua 5.2.4 与 LuaJIT 2.1 下均 **598 项断言通过**、规范化换行后输出逐字节一致（ASCII 输出）。覆盖 1/3/6 人 `charTable` 不越界、选中角色保留、无变化 10 连开只刷当前人（总原生刷新 15 次而非 28 次）、5 轮×3 开关道具变化首轮即刷中且无幽灵物品、HP/图标 frame/BAM/空格增删物品/二次充能指纹覆盖、TTL 过期、`characters` 外部清空重建、环链表防死循环、各类回退路径、模式切换布尔覆盖、Destroy/Init 清缓存、UI 重载幂等防自递归；以及嵌入真实 `Baldur.exe` hex 在 >4GB 模拟 ASLR 基址下的 `UpdateLuaStats` rel32 解析、有/无标签两种 `lua_gc` 定位、NOP 与恢复原字节、保护开关配对、外部改字节/双调用点拒绝写入、缺 JIT API 回退。
- **原生机器码 ABI 沙盒**：把两段 JIT 桥按精确编码在 Windows `VirtualAlloc(RWX)` 页中实跑，用假 `lua_tonumberx` / `lua_tocfunction` / `lua_pushnumber` / `UpdateLuaStats` 桩读取入口 `rsp`，确认 64 位指针经 double 往返精确、参数寄存器 `rcx/edx/r8` 与浮点返回 `xmm0`/参数 `xmm1` 正确、两次 `call` 的被调入口 `rsp % 16 == 8`（即 `call` 前 16 字节对齐）、返回值 `eax` 分别为 1 和 0。
- **WeiDU 25100 沙箱**（临时目录，不动主游戏 `override`/`WeiDU.log`；拷入完整 u013 所需的 `AR1100.BCS`/`DELON.DLG`/`MAIRYN.DLG` 等起点）：以主游戏打过 u007/u008 的真实 `UI.MENU` 和组件 4 备份的未打 u007/u008 `UI.MENU` 两种起点，跑完整 u013 组件 `--use-lang zh_CN --force-install-list 12`（含本单元 `u013_20261231_inv_fastopen` 与其余 u013 子函数）：均 `SUCCESSFULLY INSTALLED`、无物品栏子函数 `PATCH_WARN`，`UI.MENU` 仅改 2 行、标记 `gs_u013_inv_onopen_bench` 计数 2、守卫计数 1，`M_GSINV.lua` 字节级一致，内嵌 `onOpen` Lua 体用 `lua52 loadstring` 编译通过；模拟本机已有旧 u013 安装记录与 marker 的情况再次 `--force-install-list 12`（WeiDU 先卸后装组件 12），结果与首次安装哈希完全一致、标记不翻倍；在已有计时钩子的 `UI.MENU` 且无 u013 marker 的沙箱里跑，子函数内部幂等跳过分支保持 `UI.MENU` 字节不变；`--force-uninstall-list 12` 后 `UI.MENU` 逐字节还原、`M_GSINV.lua` 与 u013 marker 删除、`base.mrk` 与 u012 marker 保留；无 EEex 起点物品栏子函数正确跳过且不告警。
- **待实机确认**：`EEex_ExposeToLua` 与 `lua_tocfunction` JIT 在真实游戏进程中的首次安装、`EEex_UDToPtr` 对 `EEex_Sprite_GetInPortrait` userdata 的实机指针（已用 `[ptr+0x48]==m_id` 回读兜底）、`CScreenInventory+0x48` 直写后所有切人/换装路径表现、第 1+2 层与三层全开的真实提速倍率（按上面 6 人协议实测，估算数据未当作实测结论）。

---

## 3. 原版 UI / InfinityUI（毁灭魔剑熟练度锁定）

**涉及文件**：`override/UI.MENU`（原版 UI 时 `COPY_EXISTING` 从游戏资源读入并写出 override；已装 InfinityUI 时直接改它的 override 版本）、新增 `override/M_GSBB.lua`、`override/GSBBOICO.BAM`、`override/GSBBOEFF.EFF`、`override/GSBBOSPL.SPL`、`STATDESC.2DA` 追加一行。

### 3.1 锁定升级 / 转职按钮（`u011_20261230_black_blade_proficiency` / `u011_20261230_black_blade_ui_lock`）

- **问题**：毁灭魔剑改用普通法术效果列表的 `op233` 加 5 星后，装备期间角色如果升级或转职，可能把临时 5 星带进职业成长/永久保留（EE Fixpack 也专门堵这个漏洞）。
- **检测方式**：`GSBBOSPL.SPL` 通过 `op142` 显示状态图标 `GSBBOICO`（`STATDESC.2DA` 追加行，BAM 从 `SPWI417D.BAM` 复制；缺失时退回 `SPPR750D.BAM`）。`M_GSBB.lua` 的 `gsBBoDClassUIAllowed()` 扫描 `characters[currentID].statusEffects`：存在 `GSBBOICO` / `SPPR750D` 图标或迷宫图标索引 `143` 时返回 false，死亡（HP<=0）也返回 false，否则返回 true；不依赖 EEex。
- **安装期改动**：在 `UI.MENU` 中把 `characterScreen:IsLevelUpButtonClickable()` 与 `characterScreen:IsDualClassButtonClickable()` 替换成 `(gsBBoDClassUIAllowed() and ...)`。
  - 原版 UI / EET 原版界面：升级 1 处 + 转职 1 处（共 2 处）；InfinityUI：升级 2 处（`glow` + `clickable`）+ 转职 1 处（共 3 处）。
  - 先数锚点：升级必须为 1 或 2、转职必须为 1；不符只 `PATCH_WARN` 不替换。替换后数 guard 与旧调用，确保每处都被包住且原调用数不变。
  - `UI.MENU` 已含 `gsBBoDClassUIAllowed` 或 `AreWeaponProficienciesModified` 时跳过（幂等，不重复套娃）。
- **与 EE Fixpack 共存**：检测到 `cdbblade.spl` / `blakblad.eff` 且 `m_cdprof.lua` 含 `AreWeaponProficienciesModified` 时，跳过物品侧修复，只在 UI.MENU 缺少锁定时用 `AreWeaponProficienciesModified` 补包装（因为 InfinityUI 会整份覆盖 UI.MENU，可能冲掉 EE Fixpack 早先写的两行 UI 补丁）。
- **验证**：Lua 单测 `scripts/test_gsbb.lua` 双运行时 12 checks / 0 failure 通过；WeiDU 沙箱分别用原版 UI.MENU（2 处）与 InfinityUI UI.MENU（3 处）安装，diff 只多出对应包装行，卸载恢复原样；另模拟 EE Fixpack 已装（`cdbblade.spl` + 含 `AreWeaponProficienciesModified` 的 `m_cdprof.lua`）时只补 InfinityUI 的 3 处 UI 包装，不改物品 / `STATDESC`；未进游戏实测（按钮变灰与实际点击拦截、状态图标显示待实机确认）。
