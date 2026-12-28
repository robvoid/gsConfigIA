# 中文伤害反馈文字颜色丢失与修复（u009）

> 2026-12-27 u009 增量项 `u009_20261227_damage_type_color_template_order`。
> 根因结论来自 2.7.3 引擎静态分析与主环境资源对比，未进游戏实测；安装/卸载在 WeiDU 沙箱验证。

## 现象与根因

原版 BG2EE/BG2EE 在消息记录里按伤害类型给整段伤害反馈文字着色（火 `0xff002a9c`、
冷 `0xffffbf00`、电 `0xfffff97d`、酸 `0xff19bba8`、魔法 `0xff00d7ff`、物理系默认 `0xffbed7d7`，
见 IESDP opcode 12 注记）。主环境中文消息记录里这些颜色消失，原因是
**cdtweaks #250「NPC 名字和提示信息赋予颜色」（正常亮度）** 与中文伤害反馈模板的语序叠加：

1. `cdtweaks/lib/colorize_npc_names.tpa` 的 `a7#colorize_string` 会把可入队 NPC / 魔宠 / 特殊同伴的
   CRE `NAME1` / `NAME2` 写成新的带颜色 strref，格式为 `^0xFFxxxxxx名字^-`
   （主环境 `dialog.tlk` 112061–112104；如 `MINSC7.CRE` 的 Name/Tooltip = 112086 =
   `^0xFF996774明斯克^-`）。
2. 中文 `dialog.tlk` 的三条原版伤害反馈模板把来源名 `<DAMAGER>` 放在伤害类型 `<TYPE>` 前：
   - `1254`：`受到<DAMAGER>的<AMOUNT>点<TYPE>伤害（<RESISTED>点伤害被抗性抵消）`
   - `1255`：`受到<DAMAGER>的<AMOUNT>点<TYPE>伤害（<RESISTED>点额外伤害）`
   - `3805`：`受到<DAMAGER>的<AMOUNT>点<TYPE>伤害`
3. 引擎 2.7.3 `Baldur.exe` 中，`CGameEffectDamage::DisplayDamageAmount` 按伤害类型的
   `m_dWFlags` 高位选择对应颜色存进 `CMessageDisplayText::m_textColor`；
   `CMessageDisplayText::Run` 调 `CScreenWorld::DisplayText`，用 `^%#010x%s^-` 包整段消息文本。
   `<DAMAGER>` 替换为 `CGameSprite::GetName()` 的返回值，而该名字现在自带 `^0xFF...^-`；
   名字里的 `^-` 会提前结束外层伤害颜色，后面的 `<TYPE>` 于是回到默认色。
4. 英文原版模板是 `Takes <AMOUNT> <TYPE> damage from <DAMAGER>`，`<TYPE>` 在 `<DAMAGER>` 前，
   所以英文环境不明显；中文翻译把 `<DAMAGER>` 前置，伤害类型文字就整段失去颜色。

被排除的方向：主环境与干净 2.7 的 `DMGTYPES.2DA`、伤害类型名 strref 103082–103094、
1254/1255/3805 模板原文一致；`gsCombatStats` 的削弱层保留 `m_dWFlags` 的 `typeBits`；
EEex / InfinityUI / SadoEE 没有修改伤害消息颜色或 `DisplayDamageAmount` 的逻辑。

## 修法

u009 的 `u009_20261227_damage_type_color_template_order` 只改中文 `dialog.tlk` 三条已有模板，
把 `<DAMAGER>` 移到句尾：

- `1254` → `受到<AMOUNT>点<TYPE>伤害（<RESISTED>点伤害被抗性抵消），来自<DAMAGER>`
- `1255` → `受到<AMOUNT>点<TYPE>伤害（<RESISTED>点额外伤害），来自<DAMAGER>`
- `3805` → `受到<AMOUNT>点<TYPE>伤害，来自<DAMAGER>`

实现要点：

- 用 `ACTION_GET_STRREF` 精确比较原版中文文本，匹配后才 `STRING_SET_EVALUATE` 原地改写；
  非中文 / 其它 mod 已改过 / 已经是目标文本都跳过并打印，不改英文或其它语言 TLK。
- 保留 cdtweaks #250 的彩色 NPC 名字；`<DAMAGER>` 在句尾，名字的颜色结束标记不再影响前面
  的伤害类型颜色。
- WeiDU 记录 `STRING_SET_EVALUATE` 的旧值，卸载组件时还原原模板。

## 验证

WeiDU 25100 沙箱（克隆的本地测试环境，zh_CN `dialog.tlk`）：

- 应用 u009 后 `lang\zh_CN\dialog.tlk` 的 1254 / 1255 / 3805 均变为上述目标文本，
  安装日志输出三条「模板已改为伤害在前、来源在后」且无警告，组件 `SUCCESSFULLY INSTALLED`。
- `--force-uninstall-list 8` 卸载后三条模板恢复为原版中文文本（`受到<DAMAGER>的...`），
  `SUCCESSFULLY REMOVED`。
- 未进游戏实测；进游戏后预期队友（名字被 #250 染色）造成的伤害行重新按伤害类型着色，
  且 NPC 名字仍保持各自颜色。
