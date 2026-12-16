# b2 两条 kit 专属任务线的条件清单

给「要不要做 b2、做到哪一层」当依据，只列条件与依赖，不含改法。
依据是 `ImprovedAnvil/` 的源码（IA v7.0）行号；编译产物用主游戏目录 `ni decompile` 抽过关键几处。

## 0. 判读规则

每条判定按三种性质分类，改不改它后果完全不同：

| 类别 | 含义 | 动了会怎样 |
|---|---|---|
| **任务门** | 不满足就推进不下去 | 必须动，否则 b2 等于没做 |
| **奖励门** | 不影响推进，只挡「能不能捡 / 能不能造」 | 可单独决定，玩家体验差别很大 |
| **噪音** | 目标选择、掉落位置随机、一句 flavor 台词 | 别动；动了等于偷偷改平衡 |

另外注意 `OR(n)`：它要求「至少 n 条同时成立」，列表里正好 n 条时等于**全部都要成立**。
这两条线里所有「没收物品」的块都是这种结构，删一行会让整块恒假。

---

## 1. 死灵法《The Old Ones》

### 1.1 入口公式（全部要成立）

```
吉普赛线做完（GypsyJob=14，iapasha.d:74）
Chapter > 5
Class(MAGE_ALL) + !FIGHTER_ALL + !CLERIC_ALL + !THIEF_ALL
Kit(MAGESCHOOL_NECROMANCER)          ← 真死灵法（本机 KIT.IDS 0x1000，Xzar 也是这个值）
Alignment(MASK_GOOD) + Reputation(Player1,20) + !GlobalGT("Iap1notgood",0)
PartyRested() + HasItemEquiped("S!robe01",Player1) + Iarobeforged=1
```

### 1.2 主线步骤

| # | 触发位置 | 条件要点 | 结果 |
|---|---|---|---|
| 1 | `AR0411.baf:131-146` | 上面那整套（不含 robe 与休息） | `Iaoldonespawn=1` + 3 天计时器 |
| 2 | `AR0411.baf:148-168` | 同上 + 休息过 + 装备 `S!robe01` + `Iarobeforged=1` + 计时器到期 | `Iaoldonespawn=2`，生成 `S!oldone` |
| 3 | `iaoldone.d`（整篇） | **无任何职业判定** | 接受 → `Iaoldonejob=1`；拒绝 → `Iaoldonefailed=1`、声望 -4、3 天后 `S!grlch8`（`AR0411.baf:182-216`） |
| 4 | `AR0411.baf:170-181` | `Iaoldonespawn=2` + `Iaoldonejob=1` + 职业/kit | 过场 `Trania24` |
| 5 | `iagrlch6.d:21` | 对话 | `Iaoldonejob=2` |
| 6 | `ARia20.baf:16-42` | `job=2` + 三只守护死 + `CombatCounter(0)` | 首领活着 → `job=3`；首领死 → `job=4` |
| 7 | `iaoldon2.d:45` | `job=3` | `job=4` + 50000 XP + `S!clck06` |
| 8 | `ARia20.baf:44-52` | `job=4` | 生成 `S!morid1` |
| 9 | `iamorid1.d:42/47` | 对话 | `job=5` + `Iamoridjob=1` |
| 10 | `AR0411.baf:222-234` | `job=5` + `Iamoridjob=1` + Chapter>5 + 职业/kit | 生成 `S!morid2`（定制 NPC） |

`S!oldone` 全库只有一个生成点（`AR0411.baf:167`），没有第二条入口。

### 1.3 任务门清单（不删就进不去 / 走不完）

| 位置 | 判定 | 备注 |
|---|---|---|
| `AR0411.baf:139`（块 131-146） | `Class(MAGE_ALL)` + 三个 `!Class` + `Kit(NECROMANCER)` | 出生 |
| `AR0411.baf:157`（块 148-168） | 同上 | 正式登场 |
| `AR0411.baf:174` 附近（块 170-181） | 同上 | 过场（无阵营/声望） |
| `AR0411.baf:224`（块 222-234） | 同上 | `S!morid2` 出现 |

共 4 块、8 条 class/kit 行。**但这 4 块都不是最先卡人的地方** —— 真正的死结是 `S!robe01`，见 1.6。

### 1.4 奖励门（不影响推进，影响能拿什么）

| 位置 | 判定 | 给什么 |
|---|---|---|
| `S!bolich.BAF:270-280` | `Kit(NECROMANCER)` | 书库巫妖掉 `S!clck04`（换 `S!clck07` 的三件之一） |
| `cespy.d:137` / `cespy.d:1660` | `Class(MAGE_ALL)` + `Kit(NECROMANCER)` | 换 `S!clck07`（死灵法法袍） |
| `crom.d:139` / `crom.d:1713` | **只有 `Class(MAGE_ALL)`，没查 kit** | 同上（克伦威尔这条本来就宽） |
| `cespy.d:139` / `cespy.d:1687` | `MAGE_ALL` + `NECROMANCER` + 非战/牧/盗/术士 | 换 `S!amul06`（护符） |
| `crom.d:1740` | 同上（含 kit） | 同上 |
| `AR2802.baf:1-44` | 3 块带 kit，1 块只查法师 | `Container 4` 上锁/解锁、放 `S!misc50` |
| `AR2811.baf:49-66` | class + kit + 善良 + 声望 20 | `Table 1` 放 `S!scrl10` |
| `AR0809.BAF:123-136` | class + kit | `Altar 1` 放 `S!misc49` |
| `AR3014.baf:77-89` | class + kit | `Container 1` 放 `S!book01` |
| `S!orcus.baf:2098-2108` | `Kit(NECROMANCER)` | 奥库斯掉 `potn33` ×3 |
| `iamorid2.d:63-200` | 无职业判定，但只有 `job=5` 时 NPC 才存在 | 7 条定制：`S!scrl08`（新法术）、药水、六把钥匙（木/金/红宝/琥珀/骨/…） |

`cespy.d:1608-1621` 那条把 `S!amul04` 换成 `S!amul05` 的配方**没有职业判定**（克伦威尔有同名分支），
但它的前置 `S!clck04` 有 —— 所以整条链对非法师依然是断的。

### 1.5 噪音（建议一律不动）

| 位置 | 内容 | 为什么别动 |
|---|---|---|
| `iaorcus.d:10-12` | `!Kit` / `Kit` 两句不同台词，都会开战 | 纯 flavor |
| `AR0602.baf:215-250`、`AR0711.BAF:246-253` | `Iavecnaplace`（维康娜法袍放哪儿）的随机分支，死灵法给一个专属分支 | 掉落位置逻辑，改了就变平衡 |
| `S!orcus.baf:1505-1510` 等 18 处 | `Class(RANGER_ALL)` 出现在 `OR(4)` 里，是「Power Word: Stun 优先打谁」 | 目标选择，与任务无关 |
| `iaspy4.d:5-8, 33-34` | 死灵法 / 非死灵法不同概率的 flavor 台词 | 纯演出 |

### 1.6 死结：入口要的 `S!robe01` 是法师专属

1. `S!robe01`（学徒的记忆）全库只有一个来源：`cespy.d:797` / `crom.d:811` 的 robe 分支，
   条件里有 `Global("Iaclck29made","GLOBAL",1)` + 材料 + 75000 金，**分支本身不查职业**。
2. `Iaclck29made=1` 全库只有一个写入点：`AR0411.baf:918-927`，带 `Class(Player1,MAGE_ALL)`
   + `Iarotaforge=1` + `Apprenti` 13-16。`Iarotaforge` 又只在那 9 块带职业分档的成功率网格里写。
   —— 也就是「扩展法师据点」那 13 块。
3. 法袍本身对非法师不可用：`S!robe01.itm` 的 `Unusable by` 列表里含 Bard / Cleric / Fighter 及多数兼职，
   kit 级还列了 Archer / Stalker / Beastmaster / Totemic druid 等。

所以：**只删 1.3 那 4 处任务门，非死灵法仍然永远进不去**（`HasItemEquiped("S!robe01")` 永远为假）。
死灵法线在结构上依赖「据点单元」，不是依赖一次图案替换。要绕开只有两条路：

- 把入口从 `HasItemEquiped` 改成 `PartyHasItem`，并另给一件非死灵法能穿的等价袍子（改物品可用性）；
- 让任何人都能拿 `S!robe01`：2026-12-16 的基础修改 `b_mage_stronghold` 已用「出口改 1 +
  无职业镜像块」落地学徒法袍出口（不再拆 13 块），配合「全职业据点」类 mod 认领球体后任何职业
  都能造 `S!robe01`；但 `S!robe01` 仍对非法师不可穿，所以死灵法线还要按上一条改 `HasItemEquiped`
  （或改物品可用性）。

---

## 2. 浪人《The Ancient Secret of Suldanesselar》

### 2.1 入口公式

```
Iaswanmejob > 8        ← 微光的秘密收尾（iaaurie3.d:38）
Iaoldsquijob > 3       ← 善恶丑推进（SHCRYSTA.baf:29）
Chapter > 5
PartyHasItem("S!misc46")   ← 善恶丑物品
PartyHasItem("S!misc45")   ← 太阳宝石台座给的（同块，无职业判定）
Class(RANGER_ALL) + !Class(CLERIC_ALL) + Kit(VAGRANT) + !Global("Iap1notgood",1)
```

### 2.2 主线步骤（`Iammirrorjob` 0 → 6）

| 阶段 | 位置 | 条件要点 | 结果 |
|---|---|---|---|
| 0→1 | `Trania28.baf:1-33` | 上面整套 + `Clicked` + 距离 10 | 吃掉 `S!misc45`，传送 `ARia23`，`job=1` |
| 1 | `ARia23.baf:3-11` | `job=1` | 生成 `S!swanfa` |
| 1→2 | `iaswanfa.d:32/42` | 对话 | 给 `S!misc53`，`job=2` |
| 2 | `AR2806.baf:60-71` | `job>1` + 游侠/浪人 | `Container 1` 放 `S!misc57` |
| 2→3 | `iarngspi.d:225` | 对话 | `job=3` |
| 3-5 | `AR2806.baf:73-149` | `job>2` + `Iapennyroyal=2` + `S!misc58`（`murcrag.d:9` 买） | 过场 → `S!vipmir` ×4 → 首领 `S!vipmi1` |
| 收尾 | `AR2806.baf:151-172` | 7 只刷完 + 首领死 | `Iaunseal=1`；若手上有 `S!misc45` → `Iarubyregained=1` |
| 修镜 | `S!mirror.baf:15-48`、`AR2810.baf:15-28` | `S!misc45` + `Iarubyregained` + 首领死，或干脆离开再进 | `Iastarttomend` 1→7（2/4/6 各出一只守卫：骨/风/蛛；中间要休息） |
| 3→4 | `AR2810.baf:129-143` | `Iastarttomend=7` | 镜修好，`job=4`，15000 XP |
| 4 | `iamircre.d:5-9` | 三种镜片对话（火/血染/木） | `Iasendblazing` / `Iasendbldstain` / `Iasendwooden` |
| 4 | `AR2810.baf:145-178` | 上面三个开关 | 过场 `Trania30/32/34`，发 `S!misc54/55/56` |
| 4→5 | `AR2810.baf:180-194` | `job=4` + 三镜 + 三件 | `job=5` |
| 5→6 | `ARia27.baf:23-39` | 镜母 `S!mom` 战结束 | `job=6` |
| 6 | `S!wetlan.baf:29-41` → `iaponcre.d` | `job=6` + `S!misc53` + `S!misc45` | 交件 → `potn33` / `S!axe03`（有 `S!axe02` 时），25500 XP |
| 6 | `AR4500.BAF:110-120` | `Iawetlander=1` + 游侠/浪人 | 生成维特兰德领主（`iawetlan.d` → 天鹅女助战） |

### 2.3 任务门清单

| 位置 | 判定 | 备注 |
|---|---|---|
| `Trania28.baf:3-5`、`37-39` | 游侠 + `!CLERIC` + 浪人 | **唯一入场口**，卡死则整条线为零 |
| `AR2806.baf:64/66、77/79、93/95、121/123、141/143` | 同上 | 容器、过场、刷怪、首领，5 块 |
| `AR2800.BAF:23-25、38-40` | 同上 + `S!misc53` | 解锁 `Door07`、定时刷 `S!spy6`（`S!spy6.baf:1-17`） |
| `AR4500.BAF:113-115` | 同上 | 维特兰德领主（纯助战演出，可不动） |
| `S!rakp.baf:120-122、133-135` | 同上 | 浪人 → 先召领主，非浪人 → 直接召魔像 |

### 2.4 奖励门清单

| 位置 | 判定 | 给什么 |
|---|---|---|
| `cespy.d:129` / `cespy.d:1527-1535`、`crom.d:130` / `crom.d:1567-1575` | 游侠 + 浪人 + `S!leat04` + `S!misc34` + `S!clck03` | 珊瑚甲 `S!leat05` |
| `cespy.d:14` / `cespy.d:316`、`crom.d:12` / `crom.d:314` | 游侠 + `!CLERIC` + `waflail` | 链枷/三叉戟那条 |
| `SHCRYSTA.baf:63-109` | 游侠 + 浪人 | `S!shadm1` 相关与 `S!misc59`（可替代喝药呼吸；喝 `potn33` 也能过） |
| `AR2811.baf:68-83` | `OR(6)` 任一队员是游侠 | 抽屉里放 `scrl7q` |
| `AR0310.baf:33-42`、`AR1514.BAF:1-13` | 游侠 + 浪人 | `S!misc34` / `S!clck03` —— **b1 已拆**，现在任何职业都能拿 |

### 2.5 「没收」块与一个死变量

| 位置 | 内容 |
|---|---|
| `BALDUR.baf:1000-1024` | 装备 `S!axe02` 且 `OR(5)` 全成立 → 收走销毁 |
| `BALDUR.baf:1026-1046` | 装备 `S!axe03` 且 `OR(7)` 全成立 → 收走销毁 |
| `BALDUR.baf:1149-1161` | 持有 `S!leat05` 且 `OR(5)` 全成立 → 收走销毁（b1 把其中 `!Class(RANGER_ALL)` 换成了 `True()`） |
| `BALDUR25.baf:909/929/1045` | 同上三块 |
| `AR0334.baf:68-77`、`AR4500.BAF:193-203` | `OR(2)`：`Iamvagrant=2` + 非游侠 → 收走 `S!misc34` |

**关键发现**：这些 `OR(n)` 里都夹着 `Global("Iamvagrant","GLOBAL",2)`，而全库**没有任何地方写这个变量**
（`ImprovedAnvil/` 全目录只有 8 处读、0 处写）。按 `OR(n)` 的语义，等于这些块永远不会触发 ——
是死代码。也就是说 IATweaks 说的「非游侠做完善恶丑会被收走三件」在这份 IA 上其实不会发生；
b1 那次 `True()` 替换无害，但也没改变行为。

### 2.6 断点与疑点（做之前必须先定）

1. **`S!misc45` 只有一份，却被多处消耗 / 需要**：`Trania28.baf:18`（入场吃掉）、`AR2806.baf:168`
   （判 `Iarubyregained`）、`S!mirror.baf:20/38`（修镜）、`iaponcre.d:12/13`（收尾交件）、
   `cespy.d:1673`（换头盔）。产出只有 `SHCRYSTA.baf:35` 一处、一次、一个。
   按字面读，这条线不可能全走通 —— 要么上游把这些分支设计成互斥，要么是 bug。
   **b2 要不要动它，必须先实机确认（或问作者）**。
2. `S!misc53` 同时用于 `AR2800` 开门（不消耗）和池子收尾（消耗），顺序错了会卡。
3. kit 编号：本机 `AR4500` / `AR2800` / `AR2806` / `S!rakp` / `SHCRYSTA` / `Trania28` 里的浪人判定
   编译成 **16426（真 `VAGRANT`）**，只有微光/善恶丑那批（`AR1100` 等）是 16431（`c4JediA`）。
   所以**这条线对真浪人是通的**，与 `iatweaks-port.md` §6 那条漂移不冲突。

---

## 3. 汇总结论

| | 死灵法《The Old Ones》 | 浪人《The Ancient Secret》 |
|---|---|---|
| 任务门 | 4 块（8 行），集中在 `AR0411` | 1 个入口 + `AR2806` 5 块（+ 可选的 `AR2800`/`AR4500`） |
| 能否独立做 | **不能**：入口要的 `S!robe01` 来自据点学徒链（`b_mage_stronghold` 已放开来源，但非法师穿不上） | **能**：不依赖法师据点，只依赖 b1 的微光/善恶丑 |
| 奖励侧 | 5 处锻造/掉落 + 7 条定制配方 | 珊瑚甲、链枷、`S!misc59` |
| 没收块 | 无 | 4 块，但**全是死代码**（`Iamvagrant` 无写入） |
| 主要风险 | 法袍可用性、`HasItemEquiped`、据点依赖 | `S!misc45` 单份矛盾、`S!misc53` 双用 |

## 4. 需要拍板的点

1. 死灵法线入口的 `HasItemEquiped("S!robe01",Player1)` 改成 `PartyHasItem`，还是改 `S!robe01`
   的可用性？（`b_mage_stronghold` 已放开学徒法袍来源，但非法师穿不上袍子，只拆 4 处任务门仍等于零收益。）
2. 死灵法奖励（`S!clck07`、`S!amul06`、四个专属拾取、`S!morid2` 的 7 条配方）开不开？
3. 浪人线开到哪一层：只开主线（`Trania28` + `AR2806`），还是连珊瑚甲/链枷/`S!misc59`？
4. `S!misc45` 的疑点怎么处理（先实机验证 / 改成一进多份 / 只保留一种消耗）？
5. `AR2800`/`AR4500`/`S!rakp` 这三处「助战演出」门的游侠判定要不要一起拆（不拆也不影响主流程）。
