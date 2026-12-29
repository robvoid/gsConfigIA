# 遗产模式豁免回绕修复（u010）

> 2026-12-29 移植自 `bg-eeex-ExpandedLegacy` 的核心逻辑；只带原版档位 1 与豁免修复，
> 不含扩展三档难度和难度选单 UI。已做 Lua 逻辑单测与 WeiDU 安装级验证，未进游戏实测。

## 问题

BG2EE 的遗产模式（Legacy of Bhaal）在 `CGameSprite::Unmarshal` 的噩梦数值块里
把五个 base 豁免（`m_baseStats + 0x4C..0x50`）各减去 5。豁免是字节，且
`CDerivedStats::Reload` / `CGameSprite::UpdateLuaStats` 读取时用 `movzx`（零扩展），
所以原本 0..4 的豁免会被写成 251..255，派生豁免直接变成 251 等离谱数值。

`bg-eeex-ExpandedLegacy` 的默认做法是在写入时改成 `clamp(v - 5, 0, 255)`；
本补丁把这一做法搬到 gsConfigIA，并保持其余遗产加成与 `m_bNightmare` 标记与原版一致。

## 实现

- 新增两个 Lua 文件（复制到 `override/`，由引擎按 `M_*.lua` 自动加载）：
  - `gsConfigIA/lua/M_GSLEG.lua` — 主脚本。用 EEex 钩子接管 `CGameSprite::Unmarshal`
    的噩梦字段块（2.7.3.0 的 `0x14037AD4A` / 2.6.6.0 的 `0x14037A70A`，签名匹配后才安装），
    按原版适用条件（nightmare 开关、EA/XP、CRE flags bit22、当前 HP>0）重算 HP / AC /
    THAC0 / 豁免 / 等级 / XP 值 / 金币；只有豁免的写入改成默认钳到 0。
  - `gsConfigIA/lua/M_GSLCFG.lua` — 档位数值表 `gsConfigIALegacy_tiers`，本版只有
    `[1]` 巴尔遗产（原版数值）。
- 不安装 `NightmareDowngrade` 与 `Reload APR` 的替换钩子：单档时原版这两个行为就是正确的
  （撤销 +5、APR +1）。`m_bNightmare` 仍只有 0/1。
- 不含 `bg-eeex-ExpandedLegacy` 的 UI 部分（`components/ui.tpa`、`GSE_UIL.LUA`、
  `GSELEGDF.BAM`、难度标签、`UI.MENU` 补丁），也不含班恩 / 米尔寇 / 耶格三档配置。
- 与独立的 `bg-eeex-ExpandedLegacy` 使用不同的文件名、全局表和回调名
  （`M_GSLEG.lua` / `M_GSLCFG.lua` / `gsConfigIALegacy` / `gsConfigIALegacy_OnUnmarshal`），
  避免两个 mod 同时安装时冲突；但同一存档若曾被独立版写过 `m_bNightmare=2..4`，
  本版不支持该档位（按原版 1 档撤销）。
- 安装条件：`EEex_Sprite.lua` 或 `M___EEex.lua` 存在才复制这两个文件；未装 EEex 时跳过。

## 开关与旧存档

- `Baldur.lua` 的 `[Game Options]` 节 `ExpandedLegacyFixSaves`（沿用 ExpandedLegacy 的原键名）：
  - `1` / 缺省：豁免写入钳到 0（修复）；
  - `0`：保留原版无符号 byte 回绕（给故意取巧的玩家）。
- 旧存档修复：读取一个已标为 `m_bNightmare == 1` 的生物时，若五个 base 豁免里有
  251..255（原版 0..4 −5 回绕的结果），直接改成 0。因此本补丁装上前就已经坏掉的老存档
  重新读档后也会恢复。
- 撤销遗产时的还原口径：钳 0 是有损的（原 0..4 的豁免撤销后都会变成 5）；若遇到的是
  旧存档里原版回绕值 251..255，撤销时按 `(v + 5) % 256` 精确还原回 0..4。
  这是不额外存档原值时的固有取舍，与 ExpandedLegacy 一致。

## 后续扩展难度

`M_GSLEG.lua` 的 `applyTier` / `revertTier` 已按配置表驱动。以后要加扩展档位时：
1. 在 `M_GSLCFG.lua` 补 `[2..4]` 的数值；
2. 在 `M_GSLEG.lua` 的 `resolveActiveTier()` 接入存档级档位（GAM 全局变量 / 新角色待生效值）；
3. 从 `bg-eeex-ExpandedLegacy/lua/M_GSELEG.lua` 移植 `NightmareDowngrade` 与
   `CDerivedStats::Reload` APR 钩子（多档时原版 APR 固定 +1 不再适用）；
4. 最后再单独加难度选单 UI（本次明确不做）。

## 验证

- Lua 语法：`luac52.exe -p` 检查 `M_GSLEG.lua` / `M_GSLCFG.lua`；逻辑测试脚本在
  工作区 `scripts/test_gsleg.lua`（纯 Lua 模拟 EEex 内存，Lua 5.2.4 与 LuaJIT 双跑）。
- 覆盖：原版加成数值、豁免钳 0、`ExpandedLegacyFixSaves=0` 时的回绕、重复 Unmarshal
  幂等、旧存档 251..255 修正、关闭遗产时回绕值精确还原、EA/flags 不适用生物跳过、HP 上限。
