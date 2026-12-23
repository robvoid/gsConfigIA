# UI 类 mod 修改记录

> 记录 gsConfigIA 对 UI 类 mod 的修改 / 优化。按 mod 分节，每条注明来源升级单元。
> 未安装对应 mod 时相关安装步骤自动跳过。

## 索引

| mod | 修改概要 | 来源单元 | 详情 |
|---|---|---|---|
| **Bubb's Spell Menu Extended（BSME）** | 法术格 F1–F11 快捷键与游戏内绑定、快捷键标签点击修复、文本宽度计算缓存 | `u003_20261222`、`u004_20261223` | 本文件 §1 |
| **InfinityUI** | 雷达 / PC 效果组件每帧回调节流（每 5 帧一次） | `u003_20261222` | [stutter-troubleshooting.md](stutter-troubleshooting.md) §7 |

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
