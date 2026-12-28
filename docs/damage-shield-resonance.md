# 火焰盾类反伤无限互弹与修复（u009）

> 2026-12-27 u009 增量项 `u009_20261227_damage_shield_resonance_guard`。
> 结论来自主环境法术资源核对与 WeiDU 沙箱安装验证，未进游戏实测。

## 现象与机制

BG2EE 2.6 起 opcode 232（`Cast spell on condition`，条件 `HitBy([ANYONE])`）
被移入外部 EFF 文件；两个带火焰盾类反伤的单位互相命中时，反击伤害会再次触发
对方的反伤，形成无限互弹直到一方死亡。既有防法是在**反击伤害法术自身**追加
`Protection from spell (206)`：目标为 `Preset target`、`Duration=1`、
`Resource=自身`。第一次反击命中后目标在 1 秒内免疫同一反击，后续触发被挡掉，
循环断开。IA 的 `SPPR951D`/`SPPR952D`/`SPPR953D`、`SPWII35`/`SPWII36` 与
`KELDORN.SPL` 都采用这一模式。

主环境核对时发现以下链路没有自防护：

- `SPWI403` 火焰盾（蓝）→ `SPWI403D.EFF` → `SPWI403D.SPL`：只有 1 条冷伤
  `Damage (12)`，无 206。
- `SPWI418` 火焰护盾（红）→ `SPWI418D.EFF` → `SPWI418D.SPL`：只有 1 条火伤
  `Damage (12)`，无 206。
- `SPWII33` 羽翼拍击（普通天鹅女 `S!SWANSU.ITM` 的受击反击）：9 条效果，无 206；
  同级 `SPWII35`/`SPWII36` 都有 206 自防护。
- `Q6XDS4`/`Q6XDS4B` 荆棘术 → `Q6XDS4A.EFF` → `Q6XDS4A.SPL`：只有 1 条酸伤
  `Damage (12)`，无 206。
- 强酸护盾 `SPPR418`：IA 原本想把反击改指 `SPPR953D.SPL`（酸伤 + 206），
  但 2.6 把 232 移入 `SPWI418D.EFF` 后，`ALTER_SPELL_EFFECT` 在 `SPPR418.SPL`
  本体找不到 232，改写落空；安装后的 `SPPR418` 仍走 `SPWI418D.EFF` →
  `SPWI418D.SPL`（火伤，且无 206），`SPPR953D.SPL` 没有任何引用。

## 修法

`u009_20261227_damage_shield_resonance_guard` 做两件事：

1. 给 `SPWI403D.SPL`、`SPWI418D.SPL`、`SPWII33.SPL`、`Q6XDS4A.SPL`
   各追加一条 `Protection from spell (206)`：`target=2`、`power=0`、
   `timing=0`、`resist_dispel=0`、`duration=1`、`probability1=100`、
   `resource=自身`（与 `SPPR953D` / `SPWII35` 的 206 字段一致）。
   `Q6XDS4` 与 `Q6XDS4B` 共用 `Q6XDS4A`，一条覆盖两个版本。
2. 强酸护盾不走 `SPPR953D`（避免改回旧的近战射程 / 投射物并携带其全局移除效果），
   而是复制 `SPWI418D.SPL` 为私有法术 `GSU9ACD.SPL`：
   - `Damage (12)` 的 `parameter2` 从 FIRE（`0x00080000`）改成
     ACID（`0x00010000`，Mode 仍为 Normal），保留 2 + 1d8、范围 1000、
     投射物 `RANGE10`、`Bypass mirror image`；
   - 删掉复制时可能带上的旧 206，再追加一条 `Resource=GSU9ACD.SPL` 的 206；
   - 复制 `SPWI418D.EFF` 为 `GSU9ACE.EFF`，把 Resource 字段（偏移 `0x30`）
     改成 `GSU9ACD`；
   - 把 `SPPR418.SPL` 全部 14 个法术等级头（1..20 级）里的
     `Use EFF file (177)` 资源从 `SPWI418D.EFF` 改成 `GSU9ACE.EFF`。
3. 已用 `FILE_CONTAINS_EVALUATED` 检查目标文件是否已含对应防护资源（例如
   已装 EE Fixpack 的 `SPWI403D`/`SPWI418D`），已有则跳过；缺少 IA / qin06xd
   文件时打印跳过而不报错。

## 验证

WeiDU 25100 沙箱（放入主环境的 `SPPR418`、`SPWII33`、`Q6XDS4A` 后安装 u009）：

- 安装日志全部走对应分支并 `SUCCESSFULLY INSTALLED`；`ni` 核对：
  - `SPWI403D` / `SPWI418D`：2 条效果（原冷/火伤 + 206 自防护），伤害类型与
    `1d8+2`、`Range 1000`、`RANGE10`、`Bypass mirror image` 不变；
  - `SPWII33`：10 条效果，末条 206 自防护；
  - `Q6XDS4A`：2 条效果（1d8+2 酸伤 + 206 自防护）；
  - `GSU9ACD`：2 条效果（1d8+2 酸伤 + 206 `Resource=GSU9ACD.SPL`），其余字段与
    `SPWI418D` 一致；
  - `GSU9ACE.EFF`：`232 HitBy([ANYONE])` → `LastHitter` → `GSU9ACD.SPL`；
  - `SPPR418`：14 个能力头的 177 均指向 `GSU9ACE.EFF`，无 `SPWI418D.EFF` 残留。
- 卸载组件 #8 后：`SPWI403D`/`SPWI418D` 回滚为 1 条伤害效果，`SPWII33` 回滚为 9 条，
  `Q6XDS4A` 回滚为 1 条，`GSU9ACD.SPL`/`GSU9ACE.EFF` 被移除，`SPPR418` 恢复指向
  `SPWI418D.EFF`；随后重新安装再次成功。
- 未进游戏实测；进游戏后预期火焰盾（蓝/红）、强酸护盾、普通天鹅女羽翼拍击、
  荆棘术之间不再无限互弹，强酸护盾反击显示为酸伤。

## 待定：其它受击反伤漏网候选（2026-12-28 扫描，未改动）

> 仅记录候选，暂未加入任何补丁；待实测后决定是否处理。

扫描范围：全部 SPL / EFF / ITM / CRE 的 opcode 232，条件为 `0 HitBy` /
`7 AttackedBy` / `11 TookDamage`（未发现使用条件 7），沿 146/148 施法、
177/272/283/248/249 EFF 递归检查最终 opcode 12 伤害及路径上的 206。
共 94 条触发，52 条最终造成伤害。以下为**无 206 保护且未被 u009 覆盖**的候选：

### BG2EE 原版内置

1. **`SPCL237` 圣日术（日魂武僧 / 拉萨德）**：14 个能力头
   `177 → SPCL237D.EFF → 232 HitBy → SPCL237D.SPL`；`SPCL237D.SPL` 为
   2+1d8 火伤，无 206。玩家 / EE 日魂武僧可用。
2. **`OHBGLOV1` 如飞的手套**：物品装备 `232 HitBy → OHBGLOV1.SPL`
   （罪罚，2d4 魔法，无 206）；`OHBWING` / `OHBWING2`「飞翼」佩戴。
3. **`BALSHLD` / `SPIN644` → `BALSHLD2`；`OHBDEM01` / `OHNVBALR`**：
   原版重复的火焰护盾（红）资源，`BALSHLD2` 为 4d6 火伤无 206
   （`BALSHLD` 描述仍写 1d8+2）；CRE `OHBDEM01`「提奥克」、
   `OHNVBALR`「巴洛炎魔」内嵌 `232 HitBy → BALSHLD2`。
4. **元素头骨 `ELEMCRYO` / `ELEMHYDR` → `SPCRYOD`；`ELEMIMIX` / `ELEMZAAM` → `SPIMIXD`**：
   分别 8+1d12 冷 / 8+1d12 火，均无 206；佩戴者「克优那厮 / 欧利卓 /
   伊米克斯 / 扎曼·鲁」。
5. **`BDSHA12A` / `BDSHA18A` → `BDSHA12A.SPL`**：原版「小型火灵 / 火灵」
   物品（攻击），232 HitBy → 1 点或 1d3 火伤，无 206。

### Improved Anvil 怪物装备（`S!*` 内部装备）

- **`S!CHAOS` → `SPWII37`**：2d4 魔法 ×2，无 206；佩戴者 `DRSHCH01`「混乱」。
- **`S!FORCE2` / `S!SHADEL` → `SPWII29`**：2+1d8 魔法 ×2，无 206；
  佩戴者「次阶原力」（`S!FORCE1` / `S!FORCE2`）与 `SHADEL`「暗影之王」。
- **`S!RAKP` → `SPWII25`**：6+3d8 魔法 ×2，无 206；佩戴者 `S!RAKP`「罗煞妖王子」。
- **`S!SUPGOL` → `SPWII27`**：酸 / 冷各 1+1d4 ×多段（共 8 条伤害），无 206；
  佩戴者 `S!SUPGOL` / `S!SUPGOW`「至尊魔像IA」。

### 淬炼：火神宫 BOSS / 随从装备（`Q6MC*`）

- `Q6MC_B` 杜马达尔：`Q6MCB1` → `232 HitBy → Q6MCB4`，6d6 火伤，无 206。
- `Q6MC_C` 盖尔赫纳斯：`Q6MCC1` → `Q6MCC3` → `232 HitBy → Q6MCC30`
  （寒冰箭），1d10 穿刺 + 4d10 寒冷 ×多段，无 206。
- `Q6MC_DA` 岩誓者：`Q6MCD3` → `Q6MCD5` → `232 TookDamage → Q6MCD50`
  （流沙献祭），12d10 火 + 3d10 火 ×4，无 206。
- `Q6MC_E` 伊格顿：`Q6MCE2` → `Q6MCE1` → `Q6MCE10 → Q6MCE11`，
  20d10（类型 0x1000，DAMAGES.IDS 未定义），无 206。
- `Q6MC_GA` 信徒：`Q6MCG4` → `Q6MCG6` → `232 HitBy → Q6MCG60`
  （噬灵瘟疫），6d10 魔法 ×4，无 206。
- `Q6MC_J` 埃克瑟科：`Q6MCJ2` → `Q6MCJ3A` → `232 HitBy → Q6MCJ3B`，
  25 点（类型 0x1000），无 206。
- `Q6MC_K` 拉达洛斯：`Q6MCK1` → `Q6MCK2` → `232 TookDamage → Q6MCK2A`，
  10 点（类型 0x1000），无 206。

### 玩家宗派 / 技能受击触发链

- **翡翠德鲁伊（qin06xd）熊形态「野性回复」**：`Q6XDX2` 及分级
  `Q6XDX2B` / `Q6XDX2D` / `Q6XDX2F` / `Q6XDX2H` 的 `232 TookDamage` 链，
  末端 `Q6XDD2C` 造成 2+1d2 ～ 10+1d10 三种物理伤害（5 档能力头），无 206。
- **瑟银战士（qin06zs）「激怒」**：`Q6ZSE6`（`luq6zs.2da` 能力）
  `232 TookDamage → Q6ZSE6A → 248 Q6ZSE6B → Q6ZSE6B → Q6ZSB2A →
  Q6ZSB2B → Q6ZSB2C → Q6ZSB2D`，末端旋风斩 10+1d8 ～ 10+6d8 挥砍
  （6 档能力头）；`Q6ZSB2B` 里的 206 只针对 `Q6ZSB2A`，伤害法术
  `Q6ZSB2D` 无 206。
- **地窖刺客（qin06dz）先手技（a1勒脖 / a2伏击 / a3闷棍）**：
  `Q6DZS2A/B/C` 自身挂 `Q6DZX0A`，`232 TookDamage → Q6DZX0 →
  Q6DZX1A/2A/3A → 248/249 Q6DZX1B/2B/3B → Q6DZC6C → Q6DZC6C0`，
  末端 12+1d4 穿刺（两段延时伤害），无 206；属于受击后给后续命中附伤，
  非即时反伤。

### 已排除（扫描中确认已有 / 已被覆盖）

- 已有 206：`SPPR730D`、`SPINI94D`、`SPINI97D`、`LEAT23A`、
  `KELDORN`（`NPSW03` / `S!PLAT04`）、`SPWII04/05/12/35/36` 等。
- u009 刚覆盖（重装前当前效果仍显示无 206）：`SPWI403D`、`SPWI418D`、
  `Q6XDS4A`、`SPWII33`、`SALGRFIR` / `SALGRICE`、强酸护盾。
