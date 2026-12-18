# 原版 NPC 定制化（c_npcs 设计稿）

**状态**：2026-12-17 设计定稿；**机制骨架已实装**（`lib/c_npcs.tph`、`baf/c_npc_join.baf`、
`lua/M_GSNPC.lua`、`components/base/c_npcs.tpa`）。2026-12-18 起逐 NPC 配置，已加入凯东、寇根、拉萨德、明斯克、海尔达利、维康妮亚；其余 NPC
设计后继续填入 `c_npcs.tpa` 的配置区。本版本尚未发布，实现直接写进 base（不新建 upgrade 单元）。

**已配置 NPC（2026-12-19）**：

| NPC | 等级变体 CRE | class / kit | 属性 | HP | 熟练 | 入队脚本 |
|---|---|---|---|---|---|---|
| 凯东 Keldorn | `KELDOR8` / `9` / `10` / `12` / `14` | `PALADIN` / `qin06qs`（QIN06QS 蔷薇骑士；未安装则整段跳过） | 力量 18/00、敏捷 18（其余保留原值，CON 18） | 14 | 双手剑 2 星（stat 93）、手杖 2 星（stat 102） | `KELDORN.BCS`（8/9/10/12）、`KELD25.BCS`（14），`safe_join=1` |
| 寇根 Korgan | `KORGAN8` / `9` / `11` / `12` / `15` | `FIGHTER` / `qin06zs`（QIN06ZS 瑟银战士；未安装则整段跳过） | 力量 18/00、敏捷 17（其余保留原值，CON 19） | 15 | 连枷 2 星（stat 100）、战锤 2 星（stat 97） | `KORGAN.BCS`（8/9/11/12）、`KORG25.BCS`（15），`safe_join=1` |
| 拉萨德 Rasaad | `RASAAD8` / `9` / `10` / `11` / `12` / `13` | `MONK` / `c4Monk`（C4MONK 混元武僧；未安装则整段跳过） | 体质 18（其余保留原值，STR 18 / DEX 18） | 10 | 手杖 1 星（stat 102）、短剑 1 星（stat 91） | `RASAAD.BCS`（8/9/10/11/13）、`RASA25.BCS`（12），`safe_join=1` |
| 明斯克 Minsc | `MINSC7` / `8` / `9` / `10` / `12` / `14` | `FIGHTER` / `qin06hu`（QIN06HU 行者；未安装则整段跳过） | 力量 18/00、MINSC14 体质 19（其余保留原值） | 15 | 长剑 2 星（stat 90）、双武器风格 2 星（stat 114） | `MINSC.BCS`（7/8/9/10/12）、`MINS25.BCS`（14），`safe_join=1` |
| 海尔达利 Haer'Dalis | `HAER10` / `11` / `13` / `15` / `19` | `BARD` / `c4CelticBard`（C4CELTICBARD 凯尔特诗人；未安装则整段跳过） | 力量 18、敏捷 18、体质 16、阵营守序中立（其余保留原值） | 8 | 短剑 1 星（stat 91）、战锤 1 星（stat 97）；已知法术：目盲、防护邪恶、隐形术、幸运术、镜影术、加速术（记忆法术清空） | `HAERDALI.BCS`（10/11/13/15）、`HAER25.BCS`（19），`safe_join=1` |
| 维康妮亚 Viconia | `VICONI6` / `8` / `9` / `11` / `13` / `16` | `THIEF` / `qin06dz`（QIN06DZ 盗贼宗派；未安装则整段跳过） | 力量 18、体质 16（其余保留原值，阵营中立邪恶） | 10 | 短剑 1 星（stat 91）、匕首 1 星（stat 96）；已知法术（牧师）清空、记忆法术清空 | `VICONIA.BCS`（6/8/9/11/13）、`VICO25.BCS`（16），`safe_join=1` |

**已拍板**：

- 入队保命：高风险入队 NPC 用 `safe_join=1`，入队块里施放 `gsnpcgrd.spl`（opcode 208 HP 下限 1，120 秒）。
- 经验同步：有 EEex 时入队一次性精确同步为主角 XP；无 EEex 时跳过 `BD_JOINXP` 短路，回退原版档位块。
- 旧档不处理（不迁移、不保护旧档已入队角色）。

**目标**：在 gsConfigIA 里对原版可入队 NPC 做定制化调整——改基础职业 / kit、重置为 1 级、
手动配置 1 级的熟练度、初始法术、派生数值等。

**前提**：

- **只处理新入队的角色**；旧档兼容不在本次范围内（不改已入队角色，不写旧档迁移逻辑）。
- 原版可入队 NPC 通常有多个等级变体 CRE（如 Nalia `NALIA8/10/11/13/15`、Anomen `ANOMEN6..12`、
  Aerie `AERIE6..12`），**所有变体都要同样处理**。
- 安装顺序仍在 mod 列表最后；目标 kit 来自的前置 mod（IA 等）必须在 gsConfigIA 之前安装。

## 方案：两步走

**① 安装期静态重建 CRE 到 1 级**：改 class/kit 与等级、清旧内容、按 1 级手动写好非 CLAB 的初始内容。

**② 运行时一次性入队块**：在 NPC 的 override 脚本加一次性块，用 local 变量守卫；
JoinParty 入队时引擎会按 CRE 的 kit 做 CLAB 处理（应用 1 级 `AP_*`/`GA_*`），所以正常不再调
`AddKit()`；只有首次入队发现当前 kit 与目标不一致（`!Kit(Myself,<kit>)`）时才补一次
`AddKit(<新 kit>)`。

**为什么不用 0 级重练**：0 级一次跳到高等级会跳过 1 级的熟练/法术选择（NPC_EE 踩过的坑），
重练目的落空。1 级把 1 级内容静态配好，就不依赖这条路径。

**关于 CLAB 与 AddKit**：旧假设是「只静态改 CRE 的 class/kit/等级不会获得新 kit 的 1 级 CLAB，必须
运行时 AddKit」，但 2026-12-19 实测确认 **JoinParty 入队本身会按 CRE 的 kit 做 CLAB 处理**（IESDP
EFF v2 `0x94 Parent resource` 条也提到 join 时的 CLAB processing）。因此安装期把 kit 静态写好后，
入队块里再无条件 `AddKit(同一 kit)` 会把 1 级被动叠两遍——寇根入队后敏捷 17→13 就是
`qin06zs` 1 级 `AP_Q6ZS000` 的 DEX -2 生效了两次。改为只在 `!Kit(Myself,<kit>)` 时 AddKit。
**安装期仍不手动挂 kit CLAB**。

## 一、安装期：1 级 CRE 重建清单

每个 NPC 的 tph 用 patch 函数处理；工具函数接收显式参数（尤其 `hp`），不要写死。

### 必改 / 必清

| 项 | 位置 / 说明 |
|---|---|
| class | `0x273`，写 CLASS.IDS 值；转职见下文 |
| kit | `0x244/0x246`（CRE kit 字段是反序 WORD，IATweaks 写法是 `WRITE_SHORT 0x246 <kit>`）；kit 必须与 class 匹配 |
| 原职业位 | `0x10` bits 3..8：Fighter bit3 / Mage bit4 / Cleric bit5 / Thief bit6 / Druid bit7 / Ranger bit8（**Ranger 在 `0x11` bit0**）。单职业写本职业位；多职业清这些位；转职写旧职业位。换职业时清 fallen paladin/ranger（bit9/10）。只动这些位，别整块清 `0x10` 的其它身份 flag |
| 等级 | `0x234/0x235/0x236`；单职业该职业对应字节写 **1**，未用字节沿用原 CRE 习惯（常见为 `1`，如 Minsc `7/1/1`）；不要误把未用字节当第二职业 |
| HP | `0x24` Current HP / `0x26` Max HP 写同值 = **1 级生命骰满值 + 体质修正**（不是固定 1）：战士/圣武士/游侠 d10、野蛮人 d12、牧师/德鲁伊/武僧 d8、盗贼/吟游诗人 d6、法师/术士 d4，kit 继承基础职业； warrior/非 warrior 的 CON 上限按 BG2 规则。**每个 NPC 人工算好，作为 `hp` 参数传入** |
| 状态 | `0x20` 永久状态 flag 清零 |
| 战斗派生值 | 按 1 级基线写/清：AC `0x46..0x50`（无甲自然/有效 10、修正 0）、THAC0 `0x52`、攻击次数 `0x53`、五类豁免 `0x54..0x58`、抗性 `0x59..0x63`、疲劳 `0x6b`、醉酒 `0x6c`、幸运 `0x6d`、知识 `0x66`、驱散不死 `0x82`、追踪 `0x83/0x84`、盗贼技能 `0x45/0x64/0x65/0x67..0x6a`（按新 class/kit 的 1 级值） |
| 熟练度 | 清 CRE 头 `0x6e..0x75` 的熟练字段 + effects 里所有 opcode 233；再按新 class/kit 的 1 级分配重写 opcode 233（武器 + 武器风格；`parameter1` 区分 active/original class 位，参考 IATweaks `custom_kits`）。**不要清 `0x6e..0x81` 整段**：`0x7d` 噩梦模式、`0x7e` 半透明、`0x7f/0x80/0x81` 击杀/入队/离队声望增减 |
| 法术 | 清三张表：known spells（含 type 2 innate）、memorization info、memorized spells；按 per-NPC 白名单保留角色绑定 innate/特殊能力。再按新 class/kit 重写 1 级初始法术书与记忆槽（法师/牧师/术士等；槽位数看职业/kit 的 1 级数据，注意 CLAB 的 `AP_*` 可能改槽位，实机确认） |
| effects | 删除除白名单外的所有 CRE 效果；白名单保留角色绑定/种族/剧情/脚本关键项（可用 EFF v2 `0x94 Parent resource` 识别 CLAB 来源的 `AP_*` 效果）。**旧 kit 残留清掉，新 kit 的 CLAB 不要在安装期补**（交给 `AddKit()`） |
| 物品 | 移除/卸下新职业穿不上的旧职业装备；剧情/个人绑定物品用白名单保留；快速物品栏槽位一并处理 |
| 脚本 | 与新职业绑定的 Class script `0x250` / Default script `0x268` 按需更换；Override script `0x248` 用于挂 `AddKit()` 块（见第二节） |
| 种族宿敌 | `0x241`：新职业是游侠时按需设，否则清成无 |

### 保留不动

名字/头像（`0x08/0x0c/0x34/0x3c`）、声音表、颜色、对话 `0x2cc`、Death Variable `0x280`、
种族/性别/阵营/EA/General/Specific、脚本名、现有脚本内容（除新增块）、个人绑定物品等身份字段。

### XP 与入队经验（已定：C 有 EEex / 回退原版档位）

CRE 只有一个 `0x18` XP 字段（静态写 1 级门槛 0）。入队经验块与 `BD_JOINXP` 的处理见下；**采用策略 C 的
EEex Lua 精确同步，无 EEex 时不短路、回退原版 BD_JOINXP 档位**。

**原版 EE 的入队经验块（`BD_JOINXP`）**：不是引擎在入队时自动计算，而是 Beamdog 写在每个可入队
NPC 的 override 脚本里的一组 BCS 块（已安装 IA 的目录里也保留）：

- `Global("BD_JOINXP","LOCALS",0)` + `InParty(Myself)` + `XPGT(Player1,<档-1>)` + `XPLT(Myself,<档>)`
  → `SetGlobal("BD_JOINXP","LOCALS",1)` + `ChangeStat(Myself,XP,<档>,SET)`。
- 档位：`125000 / 250000 / 500000 / 750000 / 1000000 / 1250000`，从上往下判定；另一个兜底块
  `XPLT(Player1,89001)` 只置 guard 不改 XP。语义是「取整到主角所在档位的上限」，不是复制主角 XP
  （主角 <89,001 不改；≥1,250,000 封顶 1,250,000）；每个 NPC 实例只处理一次。
- **对 1 级重建的影响**：CRE 静态改好后，这些块在新 NPC 入队时仍会触发，把 XP 改成档位值
  （例如 500,000）。因此 XP 策略必须和 `BD_JOINXP` 的处理一起定。

**三种候选策略**（已选 C+回退，下表保留备查）：

| 策略 | 做法 | 适用 |
|---|---|---|
| A. 1 级 + 预支 XP（Level1NPCs 核心做法） | CRE 保留/写入原等级变体的 XP（`0x18` 不清零），保留原 `BD_JOINXP` 块。入队后 XP 等于原版 EE 结果，角色从 1 级手动升级到该 XP 对应等级 | 目标「起步 1 级，最终强度和原版一致」，零运行时新代码，推荐优先考虑 |
| B. 纯 1 级起步 | CRE 写 1 级门槛 XP（0 或 1，按样本实测），并在该 NPC override 脚本最前面插入 `BD_JOINXP` 短路守卫（`Global("BD_JOINXP","LOCALS",0)` + `InParty(Myself)` → `SetGlobal(...,1)` + `Continue()`），让原档位块不再触发 | 目标「从 1 级 0 经验开始升级」 |
| C. 精确跟随主角 | 用 EEex Lua 在入队时一次性算值并写 XP（见下） | 明确要求 XP 精确对齐主角时；否则不必引入 |

**不建议用纯 BCS 写精确 XP 拉齐**：BCS 不能读两个角色的 XP 做运算，只能写常量档位/增量循环。
同族 mod 先例：

- **Level1NPCs**：核心组件是「1 级 + 超额 XP（静态保留原版 XP）」，接近上面策略 A；另有可选组件
  `Joinable NPCs more closely match the PC's experience`（初次入队 / 初次+再次入队），用脚本
  adjuster 把 XP 慢慢加到接近 PC（约落后 3%），会显示反馈、XP 逐段跳（twitching），结束后挂一次性
  休息脚本补法术位；v2 修过双职业识别。属于脚本逼近，不是引擎级同步。
- **NPC_EE**：没有 XP 对齐机制（源码无 XP 写入、无 `BD_JOINXP` 处理）。它的 tome 改 class/kit/属性后
  只把等级字节设为 0、2 HP、清熟练，**保留原 XP**；EE 下入队 XP 仍走原版 `BD_JOINXP`。
  0 级直接升到高等级会跳过 1 级熟练/法术选择（它发 innate 补熟练对话，法术问题 README 至今未解决），
  这正是本文放弃 0 级方案的原因。
- **BGEE-XPSync**（现代重写）：为把误差压到约 0.5%，要生成约 5 万行 BCS（按十的幂分档 + 双职业扣减）、
  一个隐藏 CRE 跑 override AI 状态机，并改所有入队对话插入法术；说明 BCS 层做精确同步本质很重。

**策略 C 的 EEex 做法（可选，不强制依赖）**：Lua 里直接读主角和 NPC 的 XP，按规则算目标值
（精确相等或按比例），再用 `EEex_Action_ExecuteResponseStringOnAIBaseInstantly` 动态执行
`ChangeStat(Myself,XP,<算好的值>,SET)`。触发可挂在 NPC 的一次性 BAF 块上用 `EEex_LuaAction(...)`
（不必写 `CGameSprite::JoinParty` 汇编钩子）。优点：一段 Lua 替代所有档位/分档脚本；代价：要求运行
环境有 EEex。gsConfigIA 前置里的 gsCombatStats 是 EEex 环境，但 gsConfigIA 自身目前未声明 EEex
依赖——若采用 C，需加 EEex 存在性守卫，无 EEex 时退回 A/B。

**工具函数处理**：主函数 `gs_cre_rebuild_level1` 增加 `xp` 参数（约定 `-1` = 保留 CRE 原值，`>=0` =
写入指定值），由各 NPC tph 显式传入；策略 B 的 `BD_JOINXP` 守卫块与 `AddKit()` 块分开生成/挂载，
不依赖 XP 值。无论选哪种策略，`2..N` 级 CLAB 是否随手动升级逐级补全、以及 0 级/1 级起步的行为，
都列入实机验证项（见第三节）。

### 转职（dual-class）参数

- `0x273` 写**组合职业**的 CLASS.IDS 值（如 `FIGHTER_MAGE`=7、`FIGHTER_CLERIC`=8、`MAGE_THIEF`=13、
  `CLERIC_RANGER`=18），不是只写新职业；`0x10` 的 original-class 位写旧职业（Ranger 在 `0x11` bit0）。
- 三个等级字节按组合职业名里的顺序分：`MAGE_THIEF` → `0x234` mage / `0x235` thief；
  `FIGHTER_CLERIC` → `0x234` fighter / `0x235` cleric。旧职业等级保留在它的字节，新职业侧按 1 级写；
  未用字节沿用原习惯。
- 只有一个 `0x18` XP 字段，旧/新职业两份 XP 的定义与目标需要单独确认并实测。
- 旧职业要设定的参数由调用方传入：旧职业（写 original-class 位）、旧职业等级（影响 HD/效果最大等级判定）、
  旧职业熟练（若保留：opcode 233 的 original-class 位段）与旧职业法术书/能力保留策略（走白名单）；
  新职业 kit 必须属于新职业。
- `7→1` 的转职角色即使旧职业未激活仍算 HD 7（IESDP），写效果最大等级判定时注意。
- 组合职业里新职业 1 级的行为需先拿一个样本实测，不直接假定。

### 工具函数建议

- 主函数 `gs_cre_rebuild_level1`：显式 `INT_VAR class, kit, hp, xp`（转职另加 `old_class, old_level`；
  `xp` 传 `-1` 保留原 `0x18`，否则写入指定值），`STR_VAR keep_spells, keep_effects, keep_items`；
  内部依次记录白名单 → 清效果/法术/熟练 → 写 class/kit/等级/HP/派生值（及按 `xp` 写 XP）→ 重挂白名单与
  1 级熟练/初始法术 → 打印前后计数与清掉/保留的资源名。
- 拆小函数便于单测：`gs_cre_clear_spells`、`gs_cre_clear_effects`、`gs_cre_clear_proficiencies`、
  `gs_cre_reset_derived_stats`、`gs_cre_set_class_kit`。
- 保留项由每个 NPC 的 tph 显式传入，不写死在通用工具里；找不到 CRE 时优雅跳过（遵循项目惯例）。

## 二、运行时：入队一次性块（`!Kit` 时才补 `AddKit()`）

往 NPC 的 override script（`0x248` 对应的 BCS）用 `EXTEND_TOP ... EVALUATE_BUFFER` 挂模板
`baf/c_npc_join.baf`（入口 `gs_npc_install_join_block`）。模板含两段、只跑其一：

```
IF
	Global("gs_npcs_join","LOCALS",0)
	InParty(Myself)
	!Kit(Myself,<KITNAME>)
THEN
	RESPONSE #100
		SetInterrupt(FALSE)
		SetGlobal("gs_npcs_join","LOCALS",1)
		[有 EEex 时] SetGlobal("BD_JOINXP","LOCALS",1)
		AddKit(<KITNAME>)
		[safe_join=1 时] ReallyForceSpellRES("gsnpcgrd",Myself)
		[有 EEex 时] EEex_LuaAction("GS_NPC_JOIN()")
		SetInterrupt(TRUE)
END

IF
	Global("gs_npcs_join","LOCALS",0)
	InParty(Myself)
THEN
	RESPONSE #100
		SetInterrupt(FALSE)
		SetGlobal("gs_npcs_join","LOCALS",1)
		[有 EEex 时] SetGlobal("BD_JOINXP","LOCALS",1)
		[safe_join=1 时] ReallyForceSpellRES("gsnpcgrd",Myself)
		[有 EEex 时] EEex_LuaAction("GS_NPC_JOIN()")
		SetInterrupt(TRUE)
END
```

- **必须带 `InParty(Myself)`**：override 脚本在 NPC 未入队时也会执行，否则会在招募前触发。
- **为什么分两段且 `!Kit` 段在前**：安装期已把 CRE 的 kit 静态写好，JoinParty 入队时引擎自己会
  处理一次 CLAB；正常情况走第二段、不调 `AddKit()`。只有当前 kit 不一致（例如被别的 mod 改过）
  才在第一段用 `AddKit()` 补一次。不能只看 `InParty` 就无条件 AddKit，否则 1 级 `AP_*` 被动会
  生效两次（寇根敏捷 17→13 的根因）。两段都置 `gs_npcs_join=1`，同一个 creature 只跑一次。
- flag 名用 `gs_npcs_join`（同一块兼管 kit / 保命 / XP 的一次性初始化）。
- 有 EEex：`M_GSNPC.lua` 的 `GS_NPC_JOIN()` 读主角 XP（`EEex_Sprite_GetInPortrait(0)` + STAT 44 XP），
  经 `EEex_Action_QueueResponseStringOnAIBase` 排队 `ChangeStat(Myself,XP,<值>,SET)`；读不到时把
  `BD_JOINXP` 置回 0，让原版档位块下一 tick 接管。无 EEex：模板里不出现 `BD_JOINXP=1` 和 Lua 调用。
- 保命：`gsnpcgrd.spl` 由 `gs_npc_install_safety_spell` 生成，自身施放，opcode 208 HP 下限 1、持续 120 秒；
  只给入队即可能进战斗的 NPC（`safe_join=1`），不永久改属性。
- 多个 CRE 变体共用同一 override 脚本也可以：local 变量挂在每个 creature 实例上，每个新 NPC 各跑一次；
  **但同一脚本里不要给两个不同 kit 的 NPC 各挂一个块**（条件相同会冲突，需独立脚本或加区分条件）。
- 某 NPC 原 override script 为空时，给它补一个脚本/编译产物（骨架目前会打印并跳过）。
- 脚本里 `AddKit()` 的 kit 参数用 KIT.IDS 符号名，安装期用 `IDS_OF_SYMBOL` 校验存在性。
- **CLAB 的实际来源（2026-12-19 实测确认）**：JoinParty 入队时引擎会按 CRE 当前 kit 处理 CLAB
  （含 1 级 `AP_*` / `GA_*`），所以静态写好 kit 后不需要再 `AddKit`。`AddKit` 只作为 kit 不一致时的
  兜底；如果同一 kit 同时走了 JoinParty CLAB 处理和 `AddKit`，被动效果会叠两次。永恒原力实测
  “`AddKit` 不重放 CLAB”是玩家在队内转职的路径，不能套到首次入队上。
- 旧档不处理：已入队角色不要求补跑；新档里新生成的 NPC 实例走上述块。注意旧档里已在队的 NPC
  也会因没有 local flag 而触发一次，不保护旧档时即接受此行为。

### 骨架实现文件

| 文件 | 内容 |
|---|---|
| `lib/c_npcs.tph` | `gs_npc_create_spell` / `gs_npc_spell_effect` / `gs_npc_install_safety_spell`、`gs_cre_clear_*`、`gs_cre_reset_derived_stats`、`gs_cre_set_class_kit`、`gs_npc_rebuild_cre`、`gs_npc_add_prof`、`gs_npc_add_known_spell`、`gs_npc_install_join_block` |
| `baf/c_npc_join.baf` | 入队块模板（`%gs_npc_tmp_kit%` 等由 `EVALUATE_BUFFER` 代入） |
| `lua/M_GSNPC.lua` | `GS_NPC_JOIN()`：EEex 入队 XP 精确同步 + 失败回退 |
| `components/base/c_npcs.tpa` | 安装保命法术 / Lua，逐 NPC 配置区（已配置 6 名 NPC） |

骨架阶段工具函数已能写：class/kit/等级字节/HP/XP/状态/六维属性（`attr_str_bonus` 写 0x239 力量百分位，18/00 传 100）/阵营 `attr_align`（ALIGNMEN.IDS 值）/原职业位/AC·THAC0·攻击次数及动态字段清零、
三张法术表清空（含 memorization info 计数）、效果清空、熟练度清空与 `gs_npc_add_prof`（opcode 233，
`parameter1 = active星数 + original星数*8`）、`gs_npc_add_known_spell`（按 wizard/priest/innate 加已知法术）。
**未完成（骨架预留，使用前补）**：`keep_spells` /
`keep_effects` / `keep_items` 白名单保留（当前传非空会跳过并警告）、按 class/kit 的 1 级豁免/盗贼技能等
精确派生值（当前写占位 20/0）、物品与脚本槽调整、双职业样本实测。

## 三、验证清单

1. 静态：WeiDU `--parse-check` 过；安装沙箱里 `ni info` 检查改后 CRE 的 class/kit/等级/HP/熟练/法术表，
   `ni validate` 过；反编译 override script 确认新块与 `AddKit` 编译正确。
2. 实机（另一台机器，新档）：逐个等级变体招募测试——1 级 `AP_*`/`GA_*` CLAB 已获得、
   local 变量阻止重复触发、1→2 升级不重复叠加、初始法术书/记忆槽/熟练/HP 正确；
   检查入队瞬间 XP 是否符合所选策略（`BD_JOINXP` 是否按预期触发/被短路）、手动升级到 2..N 级时
   CLAB 是否逐级补全；留意入队时是否还有另一趟 CLAB 处理造成重复。
3. 改动后同步更新 `README.md` 与 `docs/architecture.md` 的当前状态。
