# partyai.2da 与「高级人工智能」脚本映射（IA 改动说明 · 待后续处理）

> 状态：**2026-12-25 已按彻底方案处理**——u006 恢复默认单元格 `BDDEFAI`；u007
> `u007_20261225_partyai_npc_ai_restore` 把 24 个原版 NPC 行恢复回各自的原版 `BD*` 脚本，
> 等于完全撤销 IA 对 `partyai.2da` 的改动（见 §4、§5）。

## 1 背景

Improved Anvil 在 `ImprovedAnvil/lib/core/2da.tph`（第 382–385 行）安装时改写 `partyai.2da`：

```
// disable automatic assignment of auto AI to the party
COPY_EXISTING ~partyai.2da~ ~override~
  REPLACE_TEXTUALLY ~BD[A-Z]+~ ~DEFAULT~
  BUT_ONLY
```

原版（干净基线）`partyai.2da`：第 2 行默认单元格 `BDDEFAI`，表头 `AI_SCRIPT`，24 个可入队 NPC 行（AERIE、ANOMEN、JAHEIRA、IMOEN2、NEERA、DORN、HEXXAT、RASAAD、VICONIA 等）均为 `BDDEFAI` 或各自的 `BD*` 脚本；`BDDEFAI.bcs` 存在。
IA 版：24 个 NPC 行及第 2 行默认单元格全部变成字面量 `DEFAULT`。

## 2 运行期：引擎怎么读 partyai.2da（BG2EE 2.7.3.0 反汇编）

- `CGame::m_tPartyAI` 位于 `this+0x3A58`（`C2DArray` 成员）。
- 唯一运行期读取点：`CRuleTables::GetDefaultScript`（`0x1402400A0`），内部用 `C2DArray::GetAt(partyai.2da, 列 "AI_SCRIPT", 角色脚本名)`；角色在表里查不到时取第 2 行默认单元格。
- 4 个调用点：
  1. 脚本页完成按钮 `CScreenCharacter::OnDoneButtonClick` 一处（`0x1402AA59A`）：处理「高级人工智能」选项时用它解析真实脚本；玩家自建角色脚本名为空/不在表里，走默认单元格。
  2. `CGameSprite::JoinParty` 两处（`0x14039FBDC`、`0x1403A039C`）：入队时把查到的脚本写进角色脚本槽；结果为空/无效时回退字面量 `"DEFAULT"`。
  3. `CGameSprite::ExecuteAction` case `0x199`（409）= `ResetPlayerAI()`（`0x1403986A1`）。
- IA 环境下 `override/AERIE.CRE` 五个脚本槽（Override/Class/Race/General/Default）全为 None、Script name = `Aerie`：NPC 的脚本完全依赖入队时查这张表。

## 3 IA 为什么改成 DEFAULT

- **动机**：源码只有一句注释 `// disable automatic assignment of auto AI to the party`。Beamdog 的「高级人工智能」（`BD...BCS`）会自己施法、喝药、用道具/能力；IA 是面向原版 AI 的高难度改造，不想队友一入队就被引擎自动挂上 Beamdog AI 脚本（队友 CRE 的脚本槽保持空），以免干扰 IA 自己的战斗与难度设计。IA 没有在别处写更多原因，上面是注释 + 行为推断。
- **做法**：`REPLACE_TEXTUALLY ~BD[A-Z]+~ ~DEFAULT~` 是粗暴全局替换，把 24 个 NPC 行和第 2 行默认单元格 `BDDEFAI` 一起换成 `DEFAULT`。`DEFAULT` 不是有效脚本 resref，JoinParty 自动分配加载失败、相当于不挂脚本，目的达到。
- **副作用**：脚本页手动选「高级人工智能」也走同一张表的默认单元格，同样拿到 `DEFAULT`，选项失效（从注释看禁用手动选项应非本意，属连带误伤）。

## 4 如果把 IA 这个覆盖整个恢复回原版（会怎样）

即恢复原版干净的 `partyai.2da`（24 行 `BD...C` + 默认 `BDDEFAI`）：

- 脚本页「高级人工智能」对所有人（含队友）生效。
- 24 个表内队友入队即被挂上各自 `BD...C`；表外角色（LivingClara 的克拉拉、SadoEE 威瑟斯招募的新同伴、自建/多人角色）走默认 `BDDEFAI`。
- `ResetPlayerAI()` 恢复为 `BDDEFAI`。
- 等于**完全撤销 IA 的这条改动**，队友行为重新交给 Beamdog 高级 AI。

## 5 处理经过（u006 折中 → u007 彻底恢复）

- u006（2026-12-24）：只把默认单元格 `DEFAULT` → `BDDEFAI`（`BDDEFAI.bcs` 存在时），24 个 NPC 行保持 `DEFAULT`。玩家自建角色能正常选高级人工智能；按 IA 原意队友不自动获得。
- u007（2026-12-25 `u007_20261225_partyai_npc_ai_restore`）：用户要求 24 个原版 NPC 也解除限制，逐行把 `^NAME<空格>DEFAULT` 恢复成原版各自的 `BD*` 脚本（与干净基线一致），现在完全按 §4 生效。旧档里已经入队、脚本槽仍为空的队友不会被自动补上脚本，需要到角色脚本页手动选一次「高级人工智能」或触发重置 AI。
- 原先的未决风险（2DA 单元格写 `DEFAULT` 是否会被第 2 行默认值替换）已不再影响本方案：24 行都显式写成 `BD*`，不再依赖 `DEFAULT` 字面量的解析语义。
- **未验证的 2DA 语义（后续要查）**：2DA 单元格值写 `DEFAULT` 时，引擎加载/解析是否会把 `DEFAULT` 替换成第 2 行默认值？
  - 若会：u006 把默认行恢复为 `BDDEFAI` 后，24 个 NPC 行的 `DEFAULT` 在运行期也会被解析成 `BDDEFAI`，实际效果等价于完全撤回 IA 的改动（队友入队又自动获得高级 AI）。
  - 验证方法：查 `C2DArray` 加载/`GetAt` 对 `DEFAULT` 的处理，或进游戏招募队友后看其脚本槽。
  - 若确认会被替换：要让队友仍不拿自动 AI，需要另找写法（如 NPC 行留空/改用别的占位，需先验证引擎对每种写法的行为），或接受队友也获得高级 AI。
- **重装提示**：重装/修复 IA 会把 `partyai.2da` 再次整体覆盖回 `DEFAULT`；`upgrade.u006_20261224.mrk` 已存在时 u006 不会自动重跑，需删该 marker 或手动改回 `BDDEFAI`。

## 6 相关文件

- `ImprovedAnvil/lib/core/2da.tph` 第 382–385 行
- `gsConfigIA/components/upgrade/u006_20261224.tpa`
- `gsConfigIA/components/upgrade/u007_20261225.tpa`（`u007_20261225_partyai_npc_ai_restore`）
- [ui-mods.md](ui-mods.md) §2.2、[update-notes.md](update-notes.md)
