# UI 类 mod 修改记录

> 记录 gsConfigIA 对 UI 类 mod 的修改 / 优化。按 mod 分节，每条注明来源升级单元。
> 未安装对应 mod 时相关安装步骤自动跳过。

## 索引

| mod | 修改概要 | 来源单元 | 详情 |
|---|---|---|---|
| **Bubb's Spell Menu Extended（BSME）** | 法术格 F1–F11 快捷键与游戏内绑定、快捷键标签点击修复、文本宽度计算缓存、选项齿轮按钮定位、法术列表按队员缓存 | `u003_20261222`、`u004_20261223`、`u005_20261223` | 本文件 §1 |
| **InfinityUI** | 雷达 / PC 效果组件每帧回调节流（每 5 帧一次）；角色脚本页「高级人工智能」完成按钮修复；「高级人工智能」脚本映射修复（partyai.2da） | `u003_20261222`、`u005_20261223`、`u006_20261224` | [stutter-troubleshooting.md](stutter-troubleshooting.md) §7、本文件 §2 |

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
- **待后续处理（2026-12-24 暂缓）**：IA 为什么改成 `DEFAULT`、全量恢复回原版的后果、引擎 4 个 `GetDefaultScript` 调用点，以及一个未决风险（2DA 里单元格写 `DEFAULT` 是否会被第 2 行默认值替换——若会，u006 实际等价于撤回 IA 改动）都记在 [partyai-default-ai.md](partyai-default-ai.md)，后续再决定是否/如何彻底处理。
