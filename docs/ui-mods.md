# UI 类 mod 修改记录

> 记录 gsConfigIA 对 UI 类 mod 的修改 / 优化。按 mod 分节，每条注明来源升级单元。
> 未安装对应 mod 时相关安装步骤自动跳过。

## 索引

| mod | 修改概要 | 来源单元 | 详情 |
|---|---|---|---|
| **Bubb's Spell Menu Extended（BSME）** | 法术格 F1–F11 快捷键与游戏内绑定、快捷键标签点击修复、文本宽度计算缓存、选项齿轮按钮定位、法术列表按队员缓存 | `u003_20261222`、`u004_20261223`、`u005_20261223` | 本文件 §1 |
| **InfinityUI** | 雷达 / PC 效果组件每帧回调节流（每 5 帧一次）；角色脚本页「高级人工智能」完成按钮修复；「高级人工智能」脚本映射修复（partyai.2da）；物品描述窗 `descPicture` 空值保护；物品栏加速缓存命中修正（去掉战斗日志行数门槛）；物品栏每帧优化（ITM 元数据缓存 / 纸娃娃快路径 / 灰显 strRef 集合 / 负重直读）；物品栏缓存安全化（每次打开重建全队 `characters[]`）；消息记录按人员筛选（全部 / 队员 / 其它） | `u003_20261222`、`u005_20261223`、`u006_20261224`、`u007_20261225`、`u008_20261227`、`u010_20261228` | [stutter-troubleshooting.md](stutter-troubleshooting.md) §7、本文件 §2 |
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
