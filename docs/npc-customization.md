# 原版 NPC 定制化（c_npcs 设计稿）

**状态**：2026-12-17 设计定稿；**机制骨架已实装**（`lib/c_npcs.tph`、`baf/c_npc_join.baf`、
`lua/M_GSNPC.lua`、`components/base/c_npcs.tpa`）。2026-12-18 起逐 NPC 配置，已加入凯东、寇根、拉萨德、明斯克、海尔达利、维康妮亚、贾希拉、瑟恩、瓦里格、多恩、玛兹、涅拉、克拉拉、艾黎、姚恩、阿诺门、娜里亚、艾德温（其中阿诺门/娜里亚/维康妮亚为转职双职业，艾德温改为术士，维康妮亚旧盗贼配置已整段注释停用）；其余 NPC
设计后继续填入 `c_npcs.tpa` 的配置区。本版本尚未发布，实现直接写进 base（不新建 upgrade 单元）。

**已配置 NPC（2026-12-19）**：

| NPC | 等级变体 CRE | class / kit | 属性 | HP | 熟练 | 入队脚本 |
|---|---|---|---|---|---|---|
| 凯东 Keldorn | `KELDOR8` / `9` / `10` / `12` / `14` | `PALADIN` / `qin06qs`（QIN06QS 蔷薇骑士；未安装则整段跳过） | 力量 18/00、敏捷 18（其余保留原值，CON 18） | 10 | 双手剑 2 星（stat 93）、手杖 2 星（stat 102） | `KELDORN.BCS`（8/9/10/12）、`KELD25.BCS`（14），`safe_join=1` |
| 寇根 Korgan | `KORGAN8` / `9` / `11` / `12` / `15` | `FIGHTER` / `qin06zs`（QIN06ZS 瑟银战士；未安装则整段跳过） | 力量 18/00、敏捷 17（其余保留原值，CON 19） | 10 | 连枷 2 星（stat 100）、战锤 2 星（stat 97） | `KORGAN.BCS`（8/9/11/12）、`KORG25.BCS`（15），`safe_join=1` |
| 拉萨德 Rasaad | `RASAAD8` / `9` / `10` / `11` / `12` / `13` | `MONK` / `c4Monk`（C4MONK 混元武僧；未安装则整段跳过） | 体质 18（其余保留原值，STR 18 / DEX 18） | 8 | 手杖 1 星（stat 102）、短剑 1 星（stat 91） | `RASAAD.BCS`（8/9/10/11/13）、`RASA25.BCS`（12），`safe_join=1` |
| 明斯克 Minsc | `MINSC7` / `8` / `9` / `10` / `12` / `14` | `FIGHTER` / `qin06hu`（QIN06HU 行者；未安装则整段跳过） | 力量 18/00、MINSC14 体质 19（其余保留原值） | 10 | 双手剑 2 星（stat 93）、双手武器风格 1 星（stat 111）、手杖 1 星（stat 102） | `MINSC.BCS`（7/8/9/10/12）、`MINS25.BCS`（14），`safe_join=1` |
| 海尔达利 Haer'Dalis | `HAER10` / `11` / `13` / `15` / `19` | `BARD` / `c4CelticBard`（C4CELTICBARD 凯尔特诗人；未安装则整段跳过） | 力量 18、敏捷 18、体质 16、阵营守序中立（其余保留原值） | 6 | 短剑 1 星（stat 91）、战锤 1 星（stat 97）；已知法术：目盲、防护邪恶、隐形术、幸运术、镜影术、加速术（记忆法术清空） | `HAERDALI.BCS`（10/11/13/15）、`HAER25.BCS`（19），`safe_join=1` |
| 维康妮亚 Viconia（转职） | `VICONI6` / `8` / `9` / `11` / `13` / `16` | `CLERIC_MAGE`（14；转职 法师 10 → 牧师 1，`old_class=MAGE`）/ `OHTEMPUS`（BG2EE 原版宗派 0x4029，不判断存在） | 力量 17、体质 16；阵营改绝对中立（34）；其余属性保留原值（INT 16、WIS 18、DEX 19、CHA 14）；魔抗保持原 65（`keep_mr=1`） | 40 | 第一职业（法师/original）手杖 1 星（stat 102）、投石索 1 星（stat 107）；第二职业（牧师/active）硬头锤 1 星（stat 101）、棍棒 1 星（stat 115）；已知法师 25 条（SPWI102/108/110/112/113/114、201/203/209/212/215、305/319/320/321、408/414/417/420/413/424、517/512/522/513）+ 牧师 1 级标准 11 条；记忆槽：法师 10 级 4/4/3/2/2（`mxsplwiz.2da`）、牧师 1 级 1 格（`mxsplprs.2da`）；记忆法术清空 | `VICONIA.BCS`（6/8/9/11/13）、`VICO25.BCS`（16），`kit=OHTEMPUS`，`xp_deduct=250000`（Mage 10 门槛），`safe_join=1` |
| 阿诺门 Anomen（转职） | `ANOMEN6` / `7` / `8` / `9` / `10` / `12` | `FIGHTER_CLERIC`（8；转职 战士 7 → 牧师 1，`old_class=FIGHTER`）/ `LATHANDER_X`（BG2EE 原版宗派；与 LATHANDER 共用 KITIDS 0x4015，KIT.IDS 符号 GODLATHANDER，不判断存在） | 力量 18/00、敏捷 18、体质 18（其余保留原值：INT 10、WIS 12、CHA 13、阵营 18） | 70 | 第一职业（战士/original）连枷 4 星（stat 100）、双武器 2 星（stat 114）；第二职业（牧师/active）手杖 1 星（stat 102）、战锤 1 星（stat 97）；已知牧师 1 级标准 11 条（SPPR101/102/103/104/106/107/108/109/110/111/113）；记忆槽牧师 1 级 1 格、记忆法术清空 | `ANOMEN.BCS`（6/7/8/9/10）、`ANOM25.BCS`（12），`kit=GODLATHANDER`，`xp_deduct=64000`（Fighter 7 门槛），`safe_join=1` |
| 娜里亚 Nalia（转职） | `NALIA8` / `10` / `11` / `13` / `15` / `18` | `FIGHTER_MAGE`（7；转职 狂战士 9 → 法师 1，`old_class=FIGHTER`）/ `BERSERKER`（原版战士宗派 0x4001） | 力量 18/00、敏捷 18、体质 18、智慧 18（其余保留原值：INT 17、CHA 13、阵营 49） | 90 | 第一职业（狂战士/original）连枷 5 星（stat 100）、双武器 2 星（stat 114）；第二职业（法师/active）手杖 1 星（stat 102）；已知法术不动（`keep_known=1`，保留原 27/39 条 wizard 已知法术）；记忆法术清空；记忆槽法师 1 级 1 格 | `NALIA.BCS`（8/10/11/13/15）、`NALI25.BCS`（18），`kit=BERSERKER`，`xp_deduct=250000`（Fighter 9 门槛），`safe_join=1` |
| 贾希拉 Jaheira | `JAHEIR7` / `8` / `11` / `12` | `DRUID` / `BEASTFRIEND`（不变） | 全部保留原值（STR 17、DEX 17、CON 16、INT 10、WIS 18、CHA 12、中立） | 8 | 手杖 2 星（stat 102）；已知法术：德鲁伊 1 级 8 个（SPPR101/103/104/105/108/110/111/113）；记忆槽按 `mxspldru.2da` 1 级写基础 1 格（WIS 18 额外 2 格由引擎叠加）；记忆法术清空 | `JAHEIRA.BCS`（7/8/11/12），`safe_join=1` |
| 瑟恩 Cernd | `CERND10` / `12` / `13` / `13B` / `14` | `DRUID` / `AURAMASTER`（不变；KIT.IDS `0x402b`，CLAB AMDK） | 力量 18、敏捷 18、体质 16（其余保留原值：INT 12、WIS 18、CHA 15、阵营 34） | 8 | 手杖 1 星（stat 102）、弯刀 1 星（stat 95）；已知法术：德鲁伊 1 级标准 7 个（SPPR101/103/104/105/110/111/113）；记忆槽按 `mxspldru.2da` 1 级写基础 1 格（WIS 18 额外 2 格由引擎叠加）；记忆法术清空 | `CERND.BCS`（10/12/13/13B）、`CERN25.BCS`（14），`safe_join=1` |
| 瓦里格 Valygar | `VALYG8` / `9` / `11` / `12` / `14` | `RANGER` / `PROTECTOR`（不变；KIT.IDS `0x402d`，CLAB PROTEC） | 力量 18/00、体质 18（其余保留原值：INT 10、WIS 14、DEX 18、CHA 10、阵营 33） | 10 | 武士刀 2 星（stat 94）、双武器风格 2 星（stat 114）、硬头锤 2 星（stat 101）；已知法术、记忆法术、记忆槽清空（游侠 1 级不会施法） | `VALYGAR.BCS`（8/9/11/12）、`VALY25.BCS`（14），`safe_join=1` |
| 多恩 Dorn | `DORN8` / `9` / `10` / `12` / `14` | `PALADIN` / `Blackguard`（宗派保持不变） | 敏捷 18、体质 18（其余保留原值，STR 19、阵营中立邪恶） | 10 | 双手剑 2 星（stat 93）、双手武器风格 1 星（stat 111）、戟 1 星（stat 99）；特技清空（入队时由 JoinParty CLAB 自动获得） | `DORN.BCS`（8/9/10/12）、`DORN25.BCS`（14），`safe_join=1` |
| 玛兹 Mazzy | `MAZZY8` / `9` / `11` / `12` / `15` | `FIGHTER` / `ARVOREEN`（职业、宗派保持不变） | 全部保留原值（STR 17、DEX 19、CON 18 等） | 10 | 短剑 2 星（stat 91）、双武器风格 2 星（stat 114） | `MAZZY.BCS`（8/9/11/12）、`MAZZ25.BCS`（15），`safe_join=1` |
| 涅拉 Neera | `NEERA8` / `10` / `11` / `12` / `13` / `15` | `MAGE` / `WILDMAGE`（不变；KIT.IDS `0x80000000`） | 力量 17、敏捷 18（其余保留原值：INT 18、WIS 18、CON 16、CHA 11、阵营 50） | 4 | 手杖 1 星（stat 102）；已知法术保持原样（变体 8/10/11/12/13 各 30 条，变体 15 为 55 条）；记忆法术清空，记忆槽按 `mxsplwiz.2da` 1 级写法师基础 1 格（Wizard type 1） | `NEERA.BCS`（8/10/11/12/13）、`NEER25.BCS`（15），`safe_join=1` |
| 克拉拉 Clara | `YF_clara` / `YF_cla25`（LivingClara 存在对应 CRE 且已安装 `qin06dz` 时才处理；base 处理 `YF_clara`，`u006_20261224` 补 `YF_cla25` ToB 变体） | `THIEF` / `qin06dz`（QIN06DZ 盗贼宗派；未安装则整段跳过） | 力量 17（力量百分位清零）、敏捷 18、体质 16（其余保留原值：INT 12、WIS 10、CHA 14、阵营 19）；保留 opcode 360 Ignore reputation breaking point | 6 | 武士刀 1 星（stat 94）、短剑 1 星（stat 91）；盗贼技能 1 级默认开锁 50（其余 0）；效果清空后补回 opcode 360；已知/记忆法术与记忆槽清空（原为 0） | `YF_CLARA.BCS`（`YF_clara`，首次入队 `!Kit(Myself,qin06dz)` 时 AddKit(qin06dz)）、`YF_CLA25.BCS`（`YF_cla25`），`safe_join=1` |
| 艾黎 Aerie | `AERIE6` / `7` / `9` / `10` / `11` / `12` | `CLERIC_MAGE`（牧师/法师兼职）/ `OHTYR`（提尔牧师；KIT.IDS `0x4028`，KITLIST CLASSID 3=CLERIC，未安装则整段跳过） | 力量 17、敏捷 18（其余保留原值：INT 17、WIS 17、CON 16、CHA 14、阵营 17 守序善良） | 6（牧师 d8 + 法师 d4 平均） | 手杖 1 星（stat 102）、硬头锤 1 星（stat 101）；牧师已知法术只保留 1 级（SPPR101/102/103/104/106/107/108/109/110/111/113），法师已知法术各变体原样保留；记忆法术清空；记忆槽牧师 1 格（`mxsplprs.2da`）+ 法师 1 格（`mxsplwiz.2da`），WIS 17 额外牧师槽由引擎运行期叠加 | `AERIE.BCS`（6/7/9/10/11）、`AERI25.BCS`（12），`kit=OHTYR`，`safe_join=1` |
| 姚恩 Jan | `JAN8` / `10` / `11` / `12` / `15` | `FIGHTER_MAGE`（战士/法师兼职；CLASS.IDS 7）/ `MAGESCHOOL_ILLUSIONIST`（幻术师保持不变；KIT.IDS `1024`） | 力量 18/00、敏捷 18、体质 18、智慧 18（其余保留原值：INT 17、CHA 10、阵营 50 混乱中立） | 7（战士 d10 + 法师 d4 平均） | 十字弓 1 星（stat 103）、武士刀 2 星（stat 94）、连枷 2 星（stat 100）；已知法术全部保留（各变体原样，含 innate SPIN829）；记忆法术清空；记忆槽法师 1 级 2 格（`mxsplwiz.2da` 基础 1 + 幻术师专精 +1）+ innate 1 格 | `JAN.BCS`（8/10/11/12）、`JAN25.BCS`（15），`kit=MAGESCHOOL_ILLUSIONIST`，`safe_join=1` |
| 艾德温 Edwin | `EDWIN7` / `9` / `11` / `12` / `13` / `15` | `SORCERER`（19；原法师/专精 Conjurer）/ `TRUECLASS`（0x4000，术士默认无宗派） | 力量 17、敏捷 18、体质 16、智慧 18（其余保留原值：INT 18、CHA 10、阵营 19） | 4（术士 d4） | 手杖 1 星（stat 102）；已知法术改为 SPWI112、SPWI119；记忆槽按 `mxsplsrc.2da` 1 级 = 3 格（wizard 行）；memorized spells 表每个已知法术重复 3 条（共 6 条）；原法师已知/记忆/记忆槽清空 | `EDWIN.BCS`（7/9/11/12/13）、`EDWI25.BCS`（15），`kit=TRUECLASS`，`safe_join=1`；`EDWIN.DLG` 的 `S!xp` 清理；ToB 对话 `EDWIN25A.DLG` 本身不含 `S!xp` |

> HP 列是安装期静态写入的 1 级职业基础 HP（职业 HD 骰，不含 CON 加成）；CON 加成由引擎在入队时另加。
> 寇根的 qin06zs CLAB 还会按种族（矮人）给 +10 最大 HP（Q6ZS00D，opcode 18），因此他入队后 HP 会比基础值多这些。
> 涅拉的 `WILDMAGE` 符号值为 `0x80000000`（有符号读作负数）：`IDS_OF_SYMBOL` 判缺失只认 `-1`，不能用 `< 0`；
> CRE 0x244 的 32 位 kit 字段按高低字反序存放（WILDMAGE 写 0x244=0x8000、0x246=0）。已知法术用
> `gs_npc_rebuild_cre` 的 `keep_known=1` 保留原样，只清记忆法术与记忆槽信息。
> 德鲁伊/牧师这类自动学法术的职业：`JoinParty` 不会自动补 Known Spells，只有升级流程会按
> `SPELLS.2DA`（默认 SPPR<级>01..50）和法术 `Exclusion flags` 补已知法术；因此改成 1 级时必须在安装期
> 静态写好 1 级已知法术和 Memorization Info 的**职业基础槽数**（如贾希拉 1 级用 `mxspldru.2da` 的 1 格；
> WIS 的额外法术位由引擎按 `mxsplwis.2da` 在运行期叠加，不要手算进 CRE）。
> 转职 NPC 的入队经验对齐要扣掉第一职业已占用的门槛 XP（`xp_deduct`，安装期从 `xplevel.2da` 读取），
> 不能直接把第二职业拉到主角 XP（否则第一职业等级等于白嫖）；如 Anomen 扣 Fighter 7=64000、
> Nalia 扣 Fighter 9=250000、Viconia 扣 Mage 10=250000。
> Viconia 的卓尔魔抗（0x5d=65）用 `gs_npc_rebuild_cre` 的 `keep_mr=1` 保留，其余抗性仍清零。
> 读 `xplevel.2da` 的 `READ_2DA_ENTRY` 实测行号从 1 起（MAGE=1、FIGHTER=2，第 0 行被当列标题行），
> 见 `gs_npc_xp_for_level` 注释。
> 术士（Edwin）：专精法师在 CRE 里只由 `0x244` kit 字段（MAGESCHOOL_CONJURER=0x80）标识，`0x10`
> 只有原职业位（Mage bit4）；改为 `SORCERER` 后 `gs_cre_set_class_kit` 清掉 bit4，kit 写 `TRUECLASS`
> （0x4000）即「宗派清空」，没有别的专精 flag（实测 PC 术士 `SOR.chr`：class=SORCERER、
> kit=TRUECLASS、flags 仅 Export allowed）。术士的 CRE 除 Known Spells 与 Memorization Info 外，
> 还必须在 memorized spells 表里把每个已知法术按每日法术位重复写入（实测 PC 术士：5 已知 × 6 槽
> = 30 条），否则没有可施放副本；`gs_npc_add_memorized_spell` 用 WeiDU 的 `ADD_MEMORIZED_SPELL`
> 一次写好 known + memorized + 行索引/计数，再用 `gs_npc_set_spell_slots` 写 `mxsplsrc.2da` 1 级 = 3 格。

**已拍板**：

- 入队保命：高风险入队 NPC 用 `safe_join=1`，入队块里施放 `gsnpcgrd.spl`（opcode 208 HP 下限 1，120 秒）。
- 经验同步：有 EEex 时入队一次性精确同步为主角 XP；无 EEex 时跳过 `BD_JOINXP` 短路，回退原版档位块。
  转职 NPC 同步目标 = 主角 XP - 第一职业门槛 XP（下限 0，`GS_NPC_JOIN(xp_deduct)`）。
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

> 离队再入队时引擎会再刷一遍 CLAB，导致部分能力重复；机制、EEex 思路评估与 206 自保护方案见
> [rejoin-clab-stacking.md](rejoin-clab-stacking.md)（2026-12-26 调研，尚未实装）。

## 一、安装期：1 级 CRE 重建清单

每个 NPC 的 tph 用 patch 函数处理；工具函数接收显式参数（尤其 `hp`），不要写死。

### 必改 / 必清

| 项 | 位置 / 说明 |
|---|---|
| class | `0x273`，写 CLASS.IDS 值；转职见下文 |
| kit | `0x244/0x246`（CRE kit 字段是反序 WORD，IATweaks 写法是 `WRITE_SHORT 0x246 <kit>`）；kit 必须与 class 匹配 |
| 原职业位 | `0x10` bits 3..8：Fighter bit3 / Mage bit4 / Cleric bit5 / Thief bit6 / Druid bit7 / Ranger bit8（**Ranger 在 `0x11` bit0**）。单职业写本职业位；多职业清这些位；转职写旧职业位。换职业时清 fallen paladin/ranger（bit9/10）。只动这些位，别整块清 `0x10` 的其它身份 flag |
| 等级 | `0x234/0x235/0x236`；单职业该职业对应字节写 **1**，未用字节沿用原 CRE 习惯（常见为 `1`，如 Minsc `7/1/1`）；不要误把未用字节当第二职业 |
| HP | `0x24` Current HP / `0x26` Max HP 写同值 = **1 级职业基础生命骰满值**（不是固定 1，也不含体质修正）：战士/圣武士/游侠 d10、野蛮人 d12、牧师/德鲁伊/武僧 d8、盗贼/吟游诗人 d6、法师/术士 d4，kit 继承基础职业。**实测引擎入队时会再加一次 CON 加成**（凯东静态 14 = 10+4 时入队变 18），所以静态只写职业骰基础值（如战士 10、武僧 8、盗贼 6），CON 加成不要手算进去 |
| 状态 | `0x20` 永久状态 flag 清零 |
| 战斗派生值 | 按 1 级基线写/清：AC `0x46..0x50`（无甲自然/有效 10、修正 0）、THAC0 `0x52`、攻击次数 `0x53`、五类豁免 `0x54..0x58`（安装期读 `savewar/saveprs/saverog/savewiz/savemonk.2da`，按 class 与各职业等级取标准值；多职业/双职业逐项取各表最小值）、抗性 `0x59..0x63`、疲劳 `0x6b`、醉酒 `0x6c`、幸运 `0x6d`、知识 `0x66`、驱散不死 `0x82`、追踪 `0x83/0x84`、盗贼技能 `0x45/0x64/0x65/0x67..0x6a`（默认清 0；`open_locks` 参数可给开锁 `0x67`） |
| 熟练度 | 清 CRE 头 `0x6e..0x75` 的熟练字段 + effects 里所有 opcode 233；再按新 class/kit 的 1 级分配重写 opcode 233（武器 + 武器风格；`parameter1` 区分 active/original class 位，参考 IATweaks `custom_kits`）。**不要清 `0x6e..0x81` 整段**：`0x7d` 噩梦模式、`0x7e` 半透明、`0x7f/0x80/0x81` 击杀/入队/离队声望增减 |
| 法术 | 清三张表：known spells（含 type 2 innate）、memorization info、memorized spells；按 per-NPC 白名单保留角色绑定 innate/特殊能力。再按新 class/kit 重写 1 级初始法术书与记忆槽（法师/牧师/术士等；槽位数看职业/kit 的 1 级数据，注意 CLAB 的 `AP_*` 可能改槽位，实机确认） |
| effects | 删除除白名单外的所有 CRE 效果；白名单保留角色绑定/种族/剧情/脚本关键项（可用 EFF v2 `0x94 Parent resource` 识别 CLAB 来源的 `AP_*` 效果）。**旧 kit 残留清掉，新 kit 的 CLAB 不要在安装期补**（交给 `AddKit()`） |
| 物品 | 移除/卸下新职业穿不上的旧职业装备；剧情/个人绑定物品用白名单保留；快速物品栏槽位一并处理 |
| 脚本 | 与新职业绑定的 Class script `0x250` / Default script `0x268` 按需更换；Override script `0x248` 用于挂 `AddKit()` 块（见第二节） |
| 种族宿敌 | `0x241`：新职业是游侠时按需设，否则清成无 |

### 法术书与记忆槽（2026-12-19 贾希拉踩坑）

**症状**：牧师/德鲁伊类 NPC 重建为 1 级后，入队时已知法术只剩本 kit 1 级 CLAB 送的 `GA_*` 法术
（如 Beast Friend 的 `GA_SPPR108` 移除恐惧），法术位显示 0；升一级后才恢复正常。

**原因**：

1. `JoinParty` 不按职业自动补 Known Spells；升级流程才会按 `SPELLS.2DA` 的 `PRIEST` 列（默认 50，
   即扫描 `SPPR<级>01..50`）配合每个 SPL 的 `Exclusion flags` 补该级的可用法术。1 级静态 CRE 的
   Known Spells 清零后不会在入队时自动恢复，只有升级事件才补。
2. kit CLAB 里的 `GA_xxx` 与上面机制无关：它按 Gain Ability 语义单独把那个法术发到已知法术表
   （Beast Friend 1 级 `GA_SPPR108` → 移除恐惧），所以重建后若未静态写法术，就只剩这一条。
3. Memorization Info 存的是**职业基础槽数**，不是最终每日法术位：牧师/德鲁伊看
   `mxsplprs.2da` / `mxspldru.2da`（两表数值相同）的角色等级行；WIS 的额外法术位由引擎按
   `mxsplwis.2da` 在运行期叠加，**不要手算进 CRE**（否则会重复加成）。原版证据：Aerie（Cleric 7 /
   WIS 17）CRE 记 `3/3/2/1` = 表第 7 行基础值，没有把 WIS 的 +2/+2/+1 写进去；Viconia（Cleric 8 /
   WIS 18）记 `3/3/3/2` = 第 8 行基础值；原版 Jaheira 已记忆的 1 级法术 5 个 = 基础 3 + WIS 18 的 2。
4. CRE Spell Memorization Info 行结构（0x10 字节）：`+0x00` 法术等级（0 起，0 = 1 级）、`+0x02`
   Max Memorizable、`+0x04` Max Memorizable after effects、`+0x06` 类型（0=priest / 1=wizard /
   2=innate）、`+0x08` 已用索引、`+0x0c` 已用数量。`gs_cre_clear_spells` 会把各行 0x2/0x4 清零
   （并清 Known/Memorized 表），所以重建后必须用 `gs_npc_set_spell_slots` 按 level/type 写回。
5. Known Spells、Memorization Info、Memorized Spells 是三张不同的表：知道法术和槽位恢复后，
   `Memorized Spells` 仍可能是空的，需要玩家进游戏记忆或休息；若要求 NPC 入队即可施法，要另填
   已记忆法术表。

**正确做法（1 级牧师/德鲁伊）**：

- 安装期静态写 1 级 Known Spells：可从原变体 CRE 的 Known Spells 过滤 level=0 得到（贾希拉是
  `SPPR101/103/104/105/108/110/111/113`），逐条调用
  `gs_npc_add_known_spell INT_VAR spell_level=1 STR_VAR spl=... spell_type=~priest~`；
  也可按 `SPELLS.2DA` + SPL `Exclusion flags` 动态扫，但注意 kit 的 `GA_*` 奖励要保留。
- 安装期写记忆槽：只写 `mxspldru.2da` / `mxsplprs.2da` 对应等级的**基础值**（贾希拉 1 级 = 1 格；
  WIS 18 的额外 2 格由引擎叠加，实际 3 格）。
- 验证：贾希拉 4 变体沙箱检查 = Known Spells 8 条（level 0, type priest）、memorization row0
  `(0, 1, 1, 0, 0)`、其余行 0。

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

### 转职（dual-class）实现（2026-12-19 实装）

已按下列规则落地（阿诺门/娜里亚/维康妮亚）：

- `0x273` 写**组合职业**的 CLASS.IDS 值（Anomen `FIGHTER_CLERIC`=8、Nalia `FIGHTER_MAGE`=7、
  Viconia `CLERIC_MAGE`=14），`old_class` 传第一职业；`0x10` 的 original-class 位写第一职业
  （Fighter bit3=0x08、Mage bit4=0x10；Ranger 在 `0x11` bit0）。
- 三个等级字节按组合职业名里的顺序分：`FIGHTER_CLERIC` → `0x234` fighter / `0x235` cleric；
  `FIGHTER_MAGE` → `0x234` fighter / `0x235` mage；`CLERIC_MAGE` → `0x234` cleric / `0x235` mage
  （所以 Viconia 法师 10/牧师 1 写 level1=1（cleric）、level2=10（mage））。`0x236` 沿用原版
  双职业习惯写 1。
- 熟练用 opcode 233 的 active/original 位：第一职业（未激活）写 original 星数（`points=0 original=N`），
  第二职业写 active 星数（`points=N`）。`gs_npc_add_prof` 已允许 `points=0` 且 `original>0`。
- 入队 XP：只有一个 `0x18` XP 字段；安装期用 `gs_npc_xp_for_level` 读 `xplevel.2da` 得到第一职业
  当前等级的门槛 XP，作为 `xp_deduct` 写进 `EEex_LuaAction("GS_NPC_JOIN(<xp_deduct>)")`。
  `M_GSNPC.lua` 把目标 XP 设为主角 XP - xp_deduct（下限 0）。
- 宗派保持写在 CRE kit 字段，入队块 `!Kit` 兜底同普通 NPC；原版宗派 `LATHANDER_X` 在 KITLIST 与
  `LATHANDER` 共用 KITIDS 0x4015（KIT.IDS 符号 GODLATHANDER），所以 CRE 静态值与 `Kit()`/`AddKit()`
  都写 GODLATHANDER；`OHTEMPUS` 为 0x4029；Nalia 的 `BERSERKER` 为 0x4001。
- 魔抗等需要的原生字段用 `keep_mr=1` 跳过清零（Viconia 0x5d=65）。

### IA 的 `S!xp` 入队动态补经验机制与冲突（2026-12-19 排查）

**机制**（Improved Anvil 自带，位于只读参考 `ImprovedAnvil/`）：

1. `ImprovedAnvil/lib/tpa/creatures.tpa` 的 `S!join_dlg_xp` 宏被
   `ImprovedAnvil/lib/creatures/04_patches_joinable.tph` 对 21 个入队对话调用：
   `anomen`、`cernd`、`imoen10`、`imoen2`、`minsca`、`nalia`、`neera`、`valygar`、`edwin`、
   `jaheira`、`jan`、`keldor`、`korgana`、`mazzy`、`rasaad`、`aerie`、`dorn`、`haerda`、`viconi`、
   `yoshimo`、`hexxat`。
2. 宏先数 D 文本里有没有 `ReallyForceSpellRes("S!xp",Myself)`，没有才把 `JoinParty()`（以及
   `ActionOverride("X",JoinParty())`）替换成
   `ReallyForceSpellRES("S!xp",Myself) JoinParty()`——所以 **IA 装的每个入队对话在 `JoinParty()`
   之前都会先放一次 `S!xp`**，且重复安装不会叠第二份。
3. 运行链条：`S!xp.spl` → `S!xp.eff`（opcode 67 召唤）→ `S!xp.cre`（隐形、override 脚本
   `S!xp.bcs`）。脚本读主角 `Player1` 和 `LastSummonerOf(Myself)`（即刚入队的 NPC）的 XP（stat 44），
   用成对的 `CheckStatGT(Player1,…,44)` + `CheckStatLT(LastSummonerOf(Myself),…,44)` 判断缺口，
   用 `AddXpObject(LastSummonerOf(Myself), N)` 把 NPC 的 XP 往上补。块大小从大到小为
   1,000,000 / 333,333 / 100,000 / 33,333 / 10,000 / 3,333，具体哪一档生效取决于 `Player1` XP
   所在的区间；补到 NPC 与主角的差小于当前最小块后落到末尾 `True() → DestroySelf()`；主角 XP 低于
   约 20,000 时不补。它不区分职业、不改等级，只补 XP。
4. 例：主角 XP 300,000 时，阿诺门目标 300,000−64,000=236,000，命中
   `Player1 > 299,999` 且 `NPC < 266,667` 这一条 → `+33,333` 变成 269,333（多出来的正是 33,333）。

**为什么我们踩到**：

- 普通 NPC：`GS_NPC_JOIN(0)` 把 XP 设为与主角完全相等，`S!xp` 找不到 `NPC < 下限` 的条件，不会补。
- 转职 NPC：我们刻意扣掉第一职业门槛 XP（`xp_deduct`），正好给 `S!xp` 留了缺口，于是它按块补回
  一部分——阿诺门/娜里亚各多 33,333 XP。**与「战士转职」无关，任何故意让入队 XP 不等于主角 XP 的
  设计都会和它打架**。
- 维康妮亚同属转职（扣 250,000），当时实测总 XP 正确，属于脚本时序/档位差异，冲突本身依然存在。
- 触发点在 DLG 的 `JoinParty()` 前，和我们 NPC override 脚本里的一次性入队块（`GS_NPC_JOIN`）是两个
  独立时机，不能靠改 Lua 顺序绕过。

**修复（已实装）**：

- `lib/c_npcs.tph` 的 `gs_npc_remove_ia_join_xp`：对入队 DLG 做
  `COPY_EXISTING ... DECOMPILE_AND_PATCH`，用
  `REPLACE_TEXTUALLY CASE_INSENSITIVE ~ReallyForceSpellRES("S!xp",Myself)[ %TAB%%LNL%%MNL%%WNL%]*~ ~~`
  移除调用（保留 `JoinParty()` 和同一 action 行上的其它动作），并 `COUNT_REGEXP_INSTANCES ~S!xp~`
  检查残留，非 0 时 `PATCH_WARN`。
- `components/base/c_npcs.tpa` 末尾：仅当
  `FILE_CONTAINS_EVALUATED (~ACTION.IDS~ ~EEex_LuaAction~)`（有 EEex，走我们的 XP 精确同步）时，
  对已定制 NPC 的 17 个入队 DLG（`aerie`、`anomen`、`cernd`、`dorn`、`edwin`、`haerda`、`jaheira`、
  `jan`、`keldor`、`korgana`、`mazzy`、`minsca`、`nalia`、`neera`、`rasaad`、`valygar`、`viconi`；克拉拉无此注入）调用；
  无 EEex 时不移除，保留 IA 的动态补经验（此时我们只回退原版 `BD_JOINXP` 档位，不会与之叠加）。
- 沙箱 WeiDU 25100 验证：17 个 DLG 都打印已移除；`ni` 检查 ANOMEN/NALIA/VICONI/EDWIN 的 `S!xp` 计数为 0，
  `JoinParty()` 数量与原文件一致。旧档已入队角色不追溯修正。

**以后再配新 NPC 的检查项**：

- 配了非 0 `xp_deduct`（或任何让入队 XP ≠ 主角 XP 的规则）的 NPC，必须确认其入队 DLG 已列入
  `c_npcs.tpa` 的 `gs_npc_ia_xp_dlg` 清单；IA 还会处理但尚未定制的 4 个对话是 `imoen10`、`imoen2`、
  `yoshimo`、`hexxat`，将来配置时要补进去。
- 验证时除核对 `GS_NPC_JOIN` 的 Lua 与 BCS 外，还要用 `ni` 确认安装后 DLG 里没有残留 `S!xp`
  且 `JoinParty()` 还在。卸载/重装 IA 后若把 DLG 还原为含 `S!xp` 的版本，重装 gsConfigIA 会重新清理。

### 转职（dual-class）设计备注

- `7→1` 的转职角色即使旧职业未激活仍算 HD 7（IESDP），写效果最大等级判定时注意。
- 组合职业里新职业 1 级的行为（双职业法术位/CLAB、旧职业何种等级恢复激活）仍需实机验证；
  本版只保证静态 CRE 与入队 XP 规则按上述写入。

### 工具函数建议

- 主函数 `gs_cre_rebuild_level1`：显式 `INT_VAR class, kit, hp, xp`（转职另加 `old_class, old_level`；
  `xp` 传 `-1` 保留原 `0x18`，否则写入指定值），`STR_VAR keep_spells, keep_effects, keep_items`；
  内部依次记录白名单 → 清效果/法术/熟练 → 写 class/kit/等级/HP/派生值（及按 `xp` 写 XP）→ 重挂白名单与
  1 级熟练/初始法术 → 打印前后计数与清掉/保留的资源名。
- 拆小函数便于单测：`gs_cre_clear_spells`、`gs_cre_clear_effects`、`gs_cre_clear_proficiencies`、
  `gs_cre_reset_derived_stats`、`gs_cre_set_class_kit`、`gs_npc_saves_from_2da`。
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
		[有 EEex 时] EEex_LuaAction("GS_NPC_JOIN(<xp_deduct>)")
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
		[有 EEex 时] EEex_LuaAction("GS_NPC_JOIN(<xp_deduct>)")
		SetInterrupt(TRUE)
END
```

- **必须带 `InParty(Myself)`**：override 脚本在 NPC 未入队时也会执行，否则会在招募前触发。
- **为什么分两段且 `!Kit` 段在前**：安装期已把 CRE 的 kit 静态写好，JoinParty 入队时引擎自己会
  处理一次 CLAB；正常情况走第二段、不调 `AddKit()`。只有当前 kit 不一致（例如被别的 mod 改过）
  才在第一段用 `AddKit()` 补一次。不能只看 `InParty` 就无条件 AddKit，否则 1 级 `AP_*` 被动会
  生效两次（寇根敏捷 17→13 的根因）。两段都置 `gs_npcs_join=1`，同一个 creature 只跑一次。
- flag 名用 `gs_npcs_join`（同一块兼管 kit / 保命 / XP 的一次性初始化）。
- 有 EEex：`M_GSNPC.lua` 的 `GS_NPC_JOIN(xp_deduct)` 读主角 XP（`EEex_Sprite_GetInPortrait(0)` + STAT 44 XP），
  减去 `xp_deduct`（转职第一职业门槛，普通 NPC 传 0）后经
  `EEex_Action_QueueResponseStringOnAIBase` 排队 `ChangeStat(Myself,XP,<值>,SET)`；读不到时把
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
| `lib/c_npcs.tph` | `gs_npc_create_spell` / `gs_npc_spell_effect` / `gs_npc_install_safety_spell`、`gs_cre_clear_*`（含 `gs_cre_clear_memorized`、`gs_cre_trim_known_priest_above_lv1`）、`gs_cre_reset_derived_stats`（`keep_mr=1` 保留 0x5d 魔抗；五类豁免由上层传入）、`gs_cre_set_class_kit`、`gs_npc_read_save_table` / `gs_npc_merge_save_table` / `gs_npc_saves_from_2da`（读 `save*.2da` 算标准豁免，多/双职业逐项取最小）、`gs_npc_rebuild_cre`（`keep_known=1` 保留全部已知法术；`keep_known=2` 保留法师/先天全部 + 牧师仅 1 级；`keep_mr=1` 保留魔抗；`open_locks` 写开锁 0x67；`level1/level2/level3` 按组合职业顺序写）、`gs_npc_add_prof`（`points=0 original=N` 写第一职业熟练）、`gs_npc_add_known_spell`、`gs_npc_add_memorized_spell`（术士：`ADD_MEMORIZED_SPELL` 按次数写 known + memorized）、`gs_cre_set_spell_slots` / `gs_npc_set_spell_slots`、`gs_npc_xp_for_level`（读 `xplevel.2da` 升级门槛）、`gs_npc_remove_ia_join_xp`（清理 IA `S!xp`）、`gs_npc_install_join_block`（`xp_deduct` 传第一职业门槛） |
| `baf/c_npc_join.baf` | 入队块模板（`%gs_npc_tmp_kit%` 等由 `EVALUATE_BUFFER` 代入） |
| `lua/M_GSNPC.lua` | `GS_NPC_JOIN(xp_deduct)`：EEex 入队 XP 精确同步（减第一职业门槛）+ 失败回退 |
| `components/base/c_npcs.tpa` | 安装保命法术 / Lua，逐 NPC 配置区（已配置 18 名 NPC，含 3 名转职 + 艾德温术士） |

骨架阶段工具函数已能写：class/kit/等级字节/HP/XP/状态/六维属性（`attr_str_bonus` 写 0x239 力量百分位，18/00 传 100）/阵营 `attr_align`（ALIGNMEN.IDS 值）/原职业位/AC·THAC0·攻击次数及动态字段清零、
三张法术表清空（含 memorization info 计数）、效果清空、熟练度清空与 `gs_npc_add_prof`（opcode 233，
`parameter1 = active星数 + original星数*8`）、`gs_npc_add_known_spell`（按 wizard/priest/innate 加已知法术）。
**未完成（骨架预留，使用前补）**：`keep_spells` /
`keep_effects` / `keep_items` 白名单保留（当前传非空会跳过并警告）、物品与脚本槽调整、
高级转职（双职业）实机验证。1 级五类豁免已改为安装期读 `save*.2da` 标准值；
盗贼技能默认清 0（克拉拉 `open_locks=50`）。

## 三、验证清单

1. 静态：WeiDU `--parse-check` 过；安装沙箱里 `ni info` 检查改后 CRE 的 class/kit/等级/HP/熟练/法术表，
   `ni validate` 过；反编译 override script 确认新块与 `AddKit` 编译正确。
2. 实机（另一台机器，新档）：逐个等级变体招募测试——1 级 `AP_*`/`GA_*` CLAB 已获得、
   local 变量阻止重复触发、1→2 升级不重复叠加、初始法术书/记忆槽/熟练/HP 正确；
   检查入队瞬间 XP 是否符合所选策略（`BD_JOINXP` 是否按预期触发/被短路）、手动升级到 2..N 级时
   CLAB 是否逐级补全；留意入队时是否还有另一趟 CLAB 处理造成重复。
3. 改动后同步更新 `README.md` 与 `docs/architecture.md` 的当前状态。
