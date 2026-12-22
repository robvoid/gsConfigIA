# 铁匠升级物品梳理（`s!` 产物）

本文档梳理 4 个铁匠类 NPC 对话中产物资源名为 `s!` 开头的装备升级配方，以及相关 `s!` 合成材料的出处。数据基于游戏目录 `override` 的已安装资源（`WSMITH01.dlg`、`BOTSMITH.dlg`、`S!SELOW.dlg`、`SHOP03.dlg` 及相关 `are`/`cre`/`bcs`/`dlg`/`sto`/`2da`）。

## 说明

- **名称**：取物品 ITM 的 Identified name（TLK 已鉴定名称）。
- **所需材料**：来自对话选项的触发条件；数量来自 `PartyHasItem` / `NumItemsPartyGT`。标注“任一”表示该组材料只需持有其中任意一件。
- **工费**：来自 `PartyGoldGT` 阈值（阈值 +1 即为所需金币）。
- **前提条件**：触发条件中除材料与金币以外的脚本条件（如 `Global`、`Chapter`、`Dead` 等）。
- **链接**：点击带下划线的 `s!` 材料或物品名可直接跳到对应条目。若某 `s!` 材料本身是其他配方的产物，直接链接到产物条目，不重复查出处。
- **合成材料**章节只列非产物的 `s!` 材料；非 `s!` 材料只在合成公式中给出资源名与名称，不查出处、不建条目。
- 合成材料出处只统计真正能获得物品的引用（`are` 容器/地面物品、`cre` 物品栏、`bcs` 的 `CreateItem`/`GiveItemCreate`、`dlg` 给与、`sto` 出售）；仅检查或消耗材料的脚本引用不计。单一出处会具体列出；存在多个来源的标为“多处来源”；`s!misc01`、`s!misc02`、`s!misc06` 单列子章节列举全部出处。
- 跨 NPC 共有的物品在首次出现的 NPC 章节完整列出，其余 NPC 章节仅给出链接（若工费或前提条件与该 NPC 不同会另加注明）。

## 目录

- [克伦威尔（WSMITH01.dlg）](#npc-wsmith01dlg)
- [塞斯潘纳（BOTSMITH.dlg）](#npc-botsmithdlg)
- [康沃尔女士（S!SELOW.dlg）](#npc-sselowdlg)
- [马赫（SHOP03.dlg）](#npc-shop03dlg)
- [合成材料](#合成材料)

<a id="npc-wsmith01dlg"></a>
## 克伦威尔（`WSMITH01.dlg`）

### 护符与项链

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="samul02"></a>`s!amul02` | 强力防御护身符 | `amul20`（卡力根抗魔护符） ×1<br>`amul14`（保护者+1） ×2<br>`amul22`（抗毒护符） ×1<br>`amul19`（5%抗魔护符） ×1 | 60000 | `Global("Iaamul02forged","GLOBAL",0)` |
| <a id="samul03"></a>`s!amul03` | 花卉宗师 | [s!amul01 纪律大师](#samul01) ×1<br>[s!misc14 魔法花种子](#smisc14) ×1<br>`amul14`（保护者+1） ×3<br>`amul05`（蓝石项链） ×3<br>`potn37`（复活之油） ×3 | 75000 | — |
| <a id="samul05"></a>`s!amul05` | 冥王护符 | [s!amul04 冥使护符](#samul04) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`amul21`（威力护符） ×1<br>`amul16`（法术增益护身符） ×1<br>[s!scrl21 发声术](#sscrl21) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | — |
| <a id="samul06"></a>`s!amul06` | 冥界之主 | [s!amul05 冥王护符](#samul05) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc29 奥库斯的黑血](#smisc29) ×1 | 90000 | `Global("Iaamul06forged","GLOBAL",0)`、`Global("Iahespforged","GLOBAL",0)`、`Dead("S!orcus")`、`GlobalGT("Iaorcusdead","GLOBAL",0)` |
| <a id="samul07"></a>`s!amul07` | 竖琴手之庇护 | `misc5x`（竖琴手别针） ×1<br>`misc5e`（竖琴手护符） ×1<br>`amul14`（保护者+1） ×2<br>`potn31`（抗电药水） ×3<br>[s!misc01 记忆增强卷轴](#smisc01) ×1 | 75000 | `Global("Iaharperforged","GLOBAL",0)` |
| <a id="samul08"></a>`s!amul08` | 复苏之光吊坠 | `amul14`（保护者+1） ×1<br>`potn35`（魔法屏障药水） ×1<br>`miscau`（精灵圣水） ×1<br>[s!misc63 被诅咒的吸血鬼灰烬](#smisc63) ×1<br>`scrl1q`（吸血鬼之触） ×1<br>[s!scrl06 预知术](#sscrl06) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="samul10"></a>`s!amul10` | 黑玛瑙护身符 | [s!misc79 黑玛瑙](#smisc79) ×1<br>[s!misc80 黑玛瑙的力量](#smisc80) ×1<br>`amul21`（威力护符） ×1<br>`wastaff`（阿伦多之杖+3） ×1<br>`ring07`（守卫之戒+2） ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1 | 60000 | — |

### 护甲

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="schan01"></a>`s!chan01` | 终极链甲+6 | `chan03`（亡者之甲+2） ×1<br>`chan09`（暗黑之甲+3） ×1<br>`chan11`（绯红锁子甲+5） ×1<br>`chan17`（灰鳞之甲+2） ×1 | 30000 | — |
| <a id="schan02"></a>`s!chan02` | 永恒的旋律+5 | `chan10`（小丑锁子甲+4） ×1<br>`chan15`（乐音锁子甲+3） ×1<br>`chan16`（剑咏者锁子甲+4） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×2<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | `Dead("dragblac")`、`GlobalGT("Chapter","GLOBAL",5)` |
| <a id="sjan01"></a>`s!jan01` | 姚森冒险服（改良型） | `nparm`（姚森冒险服） ×1<br>`clck16`（中立大法师之袍） ×1<br>`potn24`（防御药水） ×5<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>`potn34`（魔法防护药水） ×1 | 75000 | — |
| <a id="sleat01"></a>`s!leat01` | 强化人皮魔甲 | `leat21`（人皮魔甲+5） ×1<br>`misc9t`（龙蛋） ×1<br>`potn24`（防御药水） ×5<br>`potn42`（再生药水） ×5<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc32 龙巫妖的尸粉](#smisc32) ×1 | 40000 | `Global("Iafleshforged","GLOBAL",0)`、`Global("Iadracoldead","GLOBAL",1)`、`Dead("S!dracol")` |
| <a id="sleat02"></a>`s!leat02` | 夜魂 | `leat17`（深夜之甲+4） ×1<br>`leat14`（夜之礼赞+5） ×1<br>`leat08`（影甲+3） ×1<br>`scrl5k`（魂甲） ×1<br>`potn39`（感知力药水） ×1<br>`misc35`（角珊瑚石） ×3<br>[s!misc02 固化卷轴](#smisc02) ×1 | 30000 | — |
| <a id="sleat03"></a>`s!leat03` | 强化寇萨拉家传之甲 | `npchan`（寇萨拉传家之甲） ×1<br>`leat19`（影龙鳞甲） ×1<br>`scrl6h`（防护火焰） ×1<br>`leat20`（艾格之皮+3） ×1<br>`leat03`（副手守护者+2） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrl7j`（防护魔法能量） ×1 | 75000 | `Global("Iavalycforged","GLOBAL",0)`、`Global("Iaaegerplace","GLOBAL",3)` |
| <a id="sleat05"></a>`s!leat05` | 红珊瑚甲+6 | [s!leat04 绿叶甲+3](#sleat04) ×1<br>[s!misc34 红珊瑚石](#smisc34) ×1<br>[s!clck03 魔法屏蔽斗篷](#sclck03) ×1 | 60000 | `Global("Iacoralforged","GLOBAL",0)` |
| <a id="sleat06"></a>`s!leat06` | 强化耐力之甲+6 | [s!misc60 红色的星形石榴石](#smisc60) ×1<br>`leat09`（耐力之甲+5） ×1<br>`potn37`（复活之油） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | `Global("Ialeat06forged","GLOBAL",0)`、`Global("Iamisc60found","GLOBAL",1)`、`Dead("TELWRAI")` |
| <a id="sleat09"></a>`s!leat09` | 锈龙盔甲 | [s!misc75 锈龙鳞片](#smisc75) ×1 | 75000 | — |
| <a id="sleat10"></a>`s!leat10` | 复仇者之梦 | [s!leat09 锈龙盔甲](#sleat09) ×1<br>[s!leat04 绿叶甲+3](#sleat04) ×1<br>`potn33`（野蛮人的精元） ×1<br>`potn37`（复活之油） ×1<br>`potn28`（强化药水） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 50000 | `Kit(Player1,BEASTFRIEND)` |
| <a id="splat01"></a>`s!plat01` | 强化军团之光+4 | `plat15`（军团之光+2） ×1<br>`plat18`（红龙鳞甲） ×1<br>`plat19`（全身板链甲+2） ×1 | 20000 | — |
| <a id="splat02"></a>`s!plat02` | 哈斯克王铠甲+5 | `plat16`（雄鹿之铠+3） ×1<br>`plat12`（末日铠甲+3） ×1<br>`scrl1n`（防护远程武器） ×1<br>`plat04`（全身板链甲） ×2<br>`dwdust`（精金尘粉） ×2<br>`scrl9c`（高级壁罩术） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | — |
| <a id="splat03"></a>`s!plat03` | 强化掘地虫铠甲 | `plat06`（掘地虫板链甲） ×1<br>[s!misc12 塔毕沙之皮](#smisc12) ×1<br>`plat13`（石化牛铠甲+4） ×1<br>`misc20`（血玉髓） ×3<br>`misc16`（火玛瑙宝石） ×3 | 50000 | — |
| <a id="splat04"></a>`s!plat04` | 强化费尔康全身甲+4 | `npplat`（费尔康全身板甲） ×1<br>`npsw03`（圣之救赎+2） ×1<br>`plat16`（雄鹿之铠+3） ×1<br>`plat17`（特拉契铠甲+5） ×1<br>`scrl7j`（防护魔法能量） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`misc6z`（贝裘里宝石） ×3<br>`misc41`（星形蓝宝石） ×5 | 75000 | `Global("Iaplat04forged","GLOBAL",0)`、`Reputation(Player1,20)` |
| <a id="splat05"></a>`s!plat05` | 绿色巨龙之鳞甲+4 | [s!scaleg 绿色巨龙的鳞片](#sscaleg) ×1 | 75000 | `Global("Iagrplatforged","GLOBAL",0)`、`Dead("S!draggr")`、`!Alignment(Player1,MASK_EVIL)`、`!GlobalGT("Iap1notgood","GLOBAL",0)`、`XPGT(Player1,4249999)`、`GlobalGT("Iadraggrdead","GLOBAL",0)` |
| <a id="splat06"></a>`s!plat06` | 远古巨龙之鳞甲+5 | [s!scaler 远古巨龙的鳞片](#sscaler) ×1 | 125000 | `Global("Iaplat06forged","GLOBAL",0)`、`Dead("fsdragon")`、`Global("Iaancientdead","GLOBAL",1)` |
| <a id="srobe01"></a>`s!robe01` | 学徒的纪念 | `wa2robe`（维克那之袍） ×1<br>`clck01`（防护斗篷+1） ×2<br>`clck29`（学徒长袍） ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×3<br>`scrl5k`（魂甲） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | `Global("Iaclck29made","GLOBAL",1)`、`Global("Iarobeforged","GLOBAL",0)` |
| <a id="srobe02"></a>`s!robe02` | 元素抗性法袍 | `clck09`（抗寒法师袍） ×1<br>`clck10`（抗火法师袍） ×1<br>`clck11`（抗电法师袍） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`boot03`（寒霜的拥抱） ×1<br>`boot05`（塔洛斯的礼物） ×1<br>`scrl6h`（防护火焰） ×1 | 80000 | — |
| <a id="srobe03"></a>`s!robe03` | 大祈祷长袍 | `ohnrobe2`（聚能法袍） ×1<br>`ohnrobe3`（盲眼外衣） ×1<br>`ohnmbird`（机械鸟） ×1<br>[s!misc33 迷宫印记](#smisc33) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×2<br>`scrl8e`（防护元素） ×1 | 75000 | `Global("Iarobe03forged","GLOBAL",0)`、`GlobalGT("Chapter","GLOBAL",5)` |

### 腰带

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sbelt01"></a>`s!belt01` | 帝王之力腰带 | `belt02`（恩斯特的黄金束带） ×1<br>`belt03`（丘陵巨人毁灭者） ×1<br>`belt04`（精灵的痛苦） ×1<br>`belt06`（丘陵巨人力量束带） ×1<br>`belt09`（坚忍束带） ×1 | 60000 | `Global("Iabelt01forged","GLOBAL",0)` |
| <a id="sbelt02"></a>`s!belt02` | 云巨人之力腰带 | [s!misc13 一绺云巨人胡须](#smisc13) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`potn06`（云顶巨人怪力药水） ×3<br>`misc21`（天滴宝石） ×3<br>`belt01`（束带） ×1 | 30000 | — |

### 靴子

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sboot01"></a>`s!boot01` | 大侠客之靴 | `boot01`（猎豹之爪） ×2<br>`scrl7q`（高等加速术） ×3<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!boot03 林地之靴](#sboot03) ×1 | 125000 | `Global("Iabootsforged","GLOBAL",0)`、`Dead("S!draggr")`、`!Alignment(Player1,MASK_EVIL)`、`!GlobalGT("Iap1notgood","GLOBAL",0)`、`XPGT(Player1,4249999)`、`GlobalGT("Iadraggrdead","GLOBAL",0)` |
| <a id="sboot02"></a>`s!boot02` | 传奇大侠客之靴 | `brac18`（接镖手套） ×1<br>[s!boot01 大侠客之靴](#sboot01) ×1<br>`brac07`（格斗之手） ×1<br>`boot04`（猫之感官） ×1 | 50000 | `Global("Iabootsforged","GLOBAL",1)`、`Dead("S!draggr")`、`!Alignment(Player1,MASK_EVIL)`、`!GlobalGT("Iap1notgood","GLOBAL",0)`、`XPGT(Player1,4249999)`、`GlobalGT("Iadraggrdead","GLOBAL",0)` |
| <a id="sboot04"></a>`s!boot04` | 高尚足迹 | `rsboot`（月光行者） ×1<br>`key23`（阿曼纳塔圣徽） ×1<br>`ohramul1`（流浪剑客的胸针） ×1<br>`ohrclck3`（赎罪披风） ×1<br>`ohreyeb`（眼魔之眼） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!scrl03 祝福术](#sscrl03) ×3 | 75000 | `Global("Iaboot04forged","GLOBAL",0)`、`GlobalGT("Chapter","GLOBAL",5)` |

### 手套与护腕

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sbrac01"></a>`s!brac01` | 毁灭打击之拳套 | `brac19`（碎击护手） ×1<br>`brac10`（大师的传承） ×1<br>`misc9a`（戴斯之手） ×1<br>`misc30`（金绿宝石） ×8 | 80000 | — |
| <a id="sbrac03"></a>`s!brac03` | 狂猫之爪 | [s!brac02 蓟毛手套](#sbrac02) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`potn14`（速度之油） ×3 | 50000 | `Global("Iabrac03forged","GLOBAL",0)` |
| <a id="sbrac04"></a>`s!brac04` | 神圣力量护手 | `brac22`（圣武士护腕） ×1<br>`brac09`（夏尔努斯的第二只剑腕） ×1<br>`brac20`（医疗手套） ×1<br>`potn14`（速度之油） ×2<br>`ring06`（王子之戒+1） ×2<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |

### 头饰

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="shelm01"></a>`s!helm01` | 靛蓝艾欧石 | `helm18`（珍珠白艾恩石） ×1<br>`helm19`（灰红色艾恩石） ×1<br>`helm20`（浅绿色艾恩石） ×1<br>`misc29`（廉石） ×3<br>`misc26`（菫石） ×3 | 20000 | — |
| <a id="shelm02"></a>`s!helm02` | 强化龙鳞盔 | `helm21`（龙鳞之盔） ×1<br>`helm04`（和平之礼） ×1<br>`misc16`（火玛瑙宝石） ×3 | 40000 | `Global("Iahelm04place","GLOBAL",4)` |
| <a id="shelm04"></a>`s!helm04` | 金色花卉之头环 | [s!helm03 树林之头环](#shelm03) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>[s!misc14 魔法花种子](#smisc14) ×1 | 100000 | — |
| <a id="shelm08"></a>`s!helm08` | 赤红色艾欧石 | [s!helm06 绯红色艾欧石](#shelm06) ×1<br>[s!helm07 深红色艾欧石](#shelm07) ×1<br>[s!misc45 诸神的红宝石](#smisc45) ×1 | 40000 | `Global("Iahelm08forged","GLOBAL",0)`、`GlobalGT("Chapter","GLOBAL",5)`、`GlobalGT("Ialavokjob","GLOBAL",4)`、`GlobalGT("Iaoldsquijob","GLOBAL",3)`、`GlobalGT("Iasquirjob","GLOBAL",8)` |

### 戒指

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sring01"></a>`s!ring01` | 守护戒指+4 | `ring41`（守门人的印戒+3） ×2<br>`misc45`（盗贼之石） ×2 | 90000 | — |
| <a id="sring02"></a>`s!ring02` | 强化葛斯之戒 | `ring39`（葛斯之戒） ×1<br>`ring41`（守门人的印戒+3） ×1<br>`ring31`（再生戒指） ×1<br>`scrl07`（防护魔法） ×1 | 150000 | `Global("Iakeepdagg21","GLOBAL",1)` |
| <a id="sring04"></a>`s!ring04` | 大型风巨灵召唤之戒 | `misc3c`（火巨灵魔瓶） ×1<br>`plot03f`（风之图书馆手札） ×1<br>`ring26`（风巨灵召唤戒指） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`ring28`（御风之戒） ×1 | 60000 | `Global("Iaring04forged","GLOBAL",0)` |
| <a id="sring05"></a>`s!ring05` | 偷盗之戒 | `ring35`（开锁指环） ×1<br>`brac17`（扒窃手套） ×1<br>`ring36`（危险感知戒指） ×1<br>`ring06`（王子之戒+1） ×1<br>`misc45`（盗贼之石） ×2 | 30000 | — |

### 盾牌

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sshld01"></a>`s!shld01` | 德尔林家族遗产+4 | `npshld`（德尔林家传护盾） ×1<br>`shld26`（失落之盾+2） ×1<br>`shld25`（和谐之盾+2） ×1<br>[s!misc32 龙巫妖的尸粉](#smisc32) ×1 | 75000 | `Global("Iaanomforged","GLOBAL",0)`、`Global("Iadracoldead","GLOBAL",1)`、`Dead("S!dracol")` |
| <a id="sshld02"></a>`s!shld02` | 至尊庇护者+6 | `shld31`（黑钢盾牌+4） ×1<br>`shld21`（龙鳞之盾+2） ×1<br>`shld23`（堡垒巨盾+3） ×1<br>`shld27`（救赎之恩+3） ×1 | 90000 | `Global("Iasheltforged","GLOBAL",0)` |
| <a id="sshld03"></a>`s!shld03` | 小圆盾+3 | `shld17`（小圆盾+1） ×3<br>`misc45`（盗贼之石） ×3<br>`misc43`（绿宝石） ×3<br>`misc33`（海蓝宝石） ×3 | 20000 | — |
| <a id="sshld05"></a>`s!shld05` | 阿尔孚琳防御者+5 | [s!shld04 阿尔孚琳之盾+2](#sshld04) ×1<br>`shld27`（救赎之恩+3） ×1<br>[s!shld03 小圆盾+3](#sshld03) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrlb1`（比格拜巨力拳） ×1<br>`shld22`（守护之盾+4） ×1 | 50000 | `Global("Iashld05forged","GLOBAL",0)` |

### 匕首

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sdagg01"></a>`s!dagg01` | 影贼王的梦想+4 | `dagg24`（匕首+3） ×2<br>`nebdag`（奈柏的邪恶砍刀+2） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`misc42`（钻石） ×3 | 75000 | — |
| <a id="sdagg02"></a>`s!dagg02` | 暗杀者鼻祖+5 | [s!dagg01 影贼王的梦想+4](#sdagg01) ×1<br>`dagg21`（星辰匕首+4） ×1<br>`misc42`（钻石） ×4 | 150000 | `Global("Iakeepdagg21","GLOBAL",1)`、`Global("Iadagg02forged","GLOBAL",0)` |

### 钉头锤

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sblun01"></a>`s!blun01` | 树精的手臂+3 | `scrl98`（力量术） ×1<br>`blun10`（祸根+1） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`blun22`（棍棒+3：黑血） ×1 | 50000 | — |
| <a id="sblun02"></a>`s!blun02` | 白霜之棍+4 | `blun31`（棍棒+3） ×1<br>`plot03i`（冰之图书馆手札） ×1<br>`compon18`（白龙鳞片） ×1<br>`wand06`（寒霜法杖） ×1<br>`misc33`（海蓝宝石） ×1 | 50000 | — |
| <a id="sblun04"></a>`s!blun04` | 树精手臂+4 | [s!blun01 树精的手臂+3](#sblun01) ×1<br>`blun23`（白骨棍+2，对不死生物+3） ×1<br>`blun18`（碎颅者+3） ×1<br>`blun17`（飞龙之尾+2） ×1<br>[s!misc62 皇家巨魔之血](#smisc62) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 50000 | — |
| <a id="sblun05"></a>`s!blun05` | 树精之怒+5 | [s!blun04 树精手臂+4](#sblun04) ×1<br>`blun28`（风暴之星+3） ×1<br>`blun26`（爆破木棒+3） ×1<br>[s!blun02 白霜之棍+4](#sblun02) ×1<br>[s!scrl07 巨人之力](#sscrl07) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 75000 | — |

### 短剑

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssw02"></a>`s!sw02` | 真实的阿尔孚琳之剑+5 | `npsw01`（阿尔孚琳之剑+2） ×1<br>`scrl58`（自由行动） ×3<br>`sw1h27`（亚班的敏捷之刃+2） ×1<br>`sw1h74`（短剑+3） ×1<br>`scrl5i`（毒咒） ×1<br>`scrl6m`（附魔武器） ×2<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc33 迷宫印记](#smisc33) ×1 | 75000 | `Global("Iadracoldead","GLOBAL",1)`、`Dead("S!dracol")` |
| <a id="ssw05"></a>`s!sw05` | 烈熵+5 | `npsw05`（熵之刃+2） ×1<br>[s!misc33 迷宫印记](#smisc33) ×1<br>`npsw06`（混沌之刃） ×1<br>`misc6m`（恶魔之心） ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 75000 | `Global("Iadracoldead","GLOBAL",1)`、`Dead("S!dracol")` |
| <a id="ssw15"></a>`s!sw15` | 割喉+5 | `sw1h28`（割喉者+4） ×1<br>`sw1h25`（昆丹+2） ×1<br>`sw1h74`（短剑+3） ×1<br>`sw1h73`（长剑+3） ×1<br>`misc42`（钻石） ×4<br>`misc20`（血玉髓） ×4 | 75000 | — |

### 长剑

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssw01"></a>`s!sw01` | 真·寇萨拉家传之刃+5 | `npsw04`（寇萨拉家传之刃） ×1<br>`sw1h45`（玛拉卡+2） ×1<br>`sw1h35`（亚德加萨吸血剑+2） ×1<br>[s!misc35 金色的星形石榴石](#smisc35) ×3<br>`sw1h75`（武士刀+3） ×1<br>[s!misc05 寇萨拉家传之刃的剑鞘](#smisc05) ×1<br>`misc6m`（恶魔之心） ×2 | 75000 | `Global("Iavalykforged","GLOBAL",0)`、`GlobalGT("Iadracoldead","GLOBAL",0)`、`Dead("S!dracol")`、`Global("Iamalakplace","GLOBAL",5)` |
| <a id="ssw03"></a>`s!sw03` | 神圣复仇者+5 | `sw2h10`（卡索弥尔+5） ×1<br>[s!misc11 神圣剑鞘](#smisc11) ×1<br>[s!misc21 四十八面的石榴石](#smisc21) ×1<br>`misc41`（星形蓝宝石） ×3 | 50000 | `Global("Iasw03forged","GLOBAL",0)`、`Global("Iagemgained","GLOBAL",1)`、`Dead("S!vipe1")` |
| <a id="ssw04"></a>`s!sw04` | 审判日+5 | [s!misc07 审判日精元（野蛮人半块）](#smisc07) ×1<br>[s!misc17 恶魔领主之血](#smisc17) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc08 审判日精元（法师半块）](#smisc08) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`sw1h60`（安格维多+4） ×1<br>`scrl9x`（毁灭魔剑） ×1<br>`scrl9d`（法术启动） ×1<br>`scrlb4`（愿望术） ×1 | 250000 | `Global("Iajdplot","GLOBAL",1)`、`Dead("gorgit")`、`Dead("S!dlord")`、`Dead("fsdragon")` |
| <a id="ssw06"></a>`s!sw06` | 金星+5 | `sw1h31`（白昼之星+2） ×1<br>[s!scrl09 防御吸取等级](#sscrl09) ×5<br>`key23`（阿曼纳塔圣徽） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc29 奥库斯的黑血](#smisc29) ×1<br>[s!misc32 龙巫妖的尸粉](#smisc32) ×1<br>[s!scrl05 不死生物分解术](#sscrl05) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 100000 | `Global("Iahespforged","GLOBAL",0)`、`Global("Iaamul06forged","GLOBAL",0)`、`Dead("S!orcus")`、`Dead("S!dracol")`、`GlobalGT("Iaorcusdead","GLOBAL",0)`、`Global("Iadracoldead","GLOBAL",1)` |
| <a id="ssw07"></a>`s!sw07` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw08"></a>`s!sw08` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw09"></a>`s!sw09` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw10"></a>`s!sw10` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw11"></a>`s!sw11` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw12"></a>`s!sw12` | 军阀之刃+5 | `sw2h09`（战刃+4） ×1<br>`sw2h14`（利拉寇尔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×2 | 50000 | — |
| <a id="ssw13"></a>`s!sw13` | 凌迟+4 | `sw1h38`（乔尔放血剑+2） ×1<br>`sw1h72`（巨剑+3） ×1<br>[s!misc21 四十八面的石榴石](#smisc21) ×1 | 50000 | `Global("Iasw13forged","GLOBAL",0)`、`Global("Iagemgained","GLOBAL",1)`、`Dead("S!vipe1")` |
| <a id="ssw14"></a>`s!sw14` | 钻石剑+4 | `sw2h15`（银剑） ×1<br>`sw2h16`（混乱之剑+2） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h20`（双手剑+3） ×3<br>`misc42`（钻石） ×4 | 100000 | — |
| <a id="ssw16"></a>`s!sw16` | 真理+5 | [s!misc30 真理的剑柄](#smisc30) ×1<br>[s!misc31 真理的剑刃](#smisc31) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`misc6m`（恶魔之心） ×1 | 100000 | `Global("Iattforged","GLOBAL",0)` |
| <a id="ssw17"></a>`s!sw17` | 长剑+4 | `sw1h73`（长剑+3） ×3<br>`scrla4`（有限愿望） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!scrl03 祝福术](#sscrl03) ×3 | 45000 | `Global("Ialongfforged","GLOBAL",0)`、`Global("Iaspideqdead","GLOBAL",1)`、`Dead("S!spideq")`、`GlobalGT("VanyaJob","GLOBAL",1)` |
| <a id="ssw19"></a>`s!sw19` | 水之锋+4 | `sw1h52`（锐水之锋+3） ×1<br>`sw1h23`（拉夏之爪+2） ×1<br>`waninja`（赤红忍者刀+3） ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 50000 | `Global("Iasw19forged","GLOBAL",0)` |
| <a id="ssw22"></a>`s!sw22` | 吉斯瑟雷之刃+5 | `wa2dak`（达肯的泽锡剑+2） ×1<br>[s!sw20 漆黑荣耀+2](#ssw20) ×1<br>[s!sw21 庄严使命+3](#ssw21) ×1<br>`sw2h15`（银剑） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>`misc9y`（盐卤药剂） ×3 | 75000 | `Global("Iadakkonforged","GLOBAL",0)` |
| <a id="ssw23"></a>`s!sw23` | 深渊使者+5 | `sw2h07`（先驱者+3） ×1<br>`sw2h08`（夺魂者+4） ×1<br>`sw2hd1`（怨恨+1） ×1<br>[s!misc66 高级恶魔之血](#smisc66) ×1<br>`helm17`（亡骨头盔） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`ohdsw2ha`（深渊之剑） 或 `ohdsw2hb`（深渊之剑） 或 `ohdsw2hc`（深渊之剑） 或 `ohdsw2hd`（深渊之剑）（任一，×1） | 75000 | — |
| <a id="ssw24"></a>`s!sw24` | 莱瑟曼之剑+5 | `was2h`（裘瑞的匕首+3） ×1<br>`bdsw2h01`（龙刃+3） ×1<br>`sw2h12`（北地之焰+2） ×1<br>`potn33`（野蛮人的精元） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`sw2h02`（双手剑+1） ×1 | 75000 | — |

### 战锤

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sblun06"></a>`s!blun06` | 艾黎之力+4 | [s!misc64 奥术精灵石](#smisc64) ×1<br>[s!misc65 神圣精灵石](#smisc65) ×1<br>`hamm12`（战锤+3） ×1<br>`miscau`（精灵圣水） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | — |
| <a id="shamm01"></a>`s!hamm01` | 雷神之锤+5 | `hamm09`（克伦·斐尔+5） ×1<br>`sw1h67`（臼野之刃+4） ×1<br>`hamm05`（战锤+2：巴洛克之拳） ×1<br>`hamm03`（战锤+2：阿诗迪娜） ×1<br>`sw1h51`（天圣怒火+3） ×1<br>`scrl05`（防护电击） ×2<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc27 琥珀块](#smisc27) ×8 | 75000 | `Global("Iaspidehdead","GLOBAL",1)`、`Global("Iausunoplace","GLOBAL",3)` |

### 晨星锤

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sblun03"></a>`s!blun03` | 晨星+4 | `blun34`（晨星锤+3） ×2<br>`potn07`（风暴巨人怪力药水） ×3<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`blun19`（拳手之臂+2） ×1 | 60000 | — |

### 连枷

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sfla01"></a>`s!fla01` | 防御和血光链枷+5 | `blun32`（连枷+3） ×2<br>`blun24`（撕咬之棍+2） ×1<br>`waflail`（东流亡地防卫者+3） ×1<br>`misc42`（钻石） ×6<br>`miscal`（秘银代币） ×10 | 150000 | `Global("Iaflailplace","GLOBAL",3)`、`GlobalGT("Chapter","GLOBAL",5)` |

### 斧

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="saxe01"></a>`s!axe01` | 火山+5 | `ax1h12`（石火+3） ×1<br>[s!misc09 火山矿石](#smisc09) ×1 | 60000 | — |
| <a id="saxe04"></a>`s!axe04` | 不倦狂暴+5 | `sw2h03`（诅咒狂暴剑+3） ×1<br>`blun09`（凯尔的晨星锤+3） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`potn28`（强化药水） ×3<br>`potn05`（火巨人怪力药水） ×3<br>`ax1h16`（克罗格斯+4） 或 `ax1h16m`（克罗格斯+4） 或 `ax1h16f`（克罗格斯+4）（任一，×1） | 75000 | — |

### 法杖

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sstaf01"></a>`s!staf01` | 高贵的烈焰之杖+4 | [s!misc02 固化卷轴](#smisc02) ×1<br>`scrl7g`（谭森变形术） ×1<br>`scrl6h`（防护火焰） ×1<br>`scrl06`（防护火焰） ×1<br>`blun26`（爆破木棒+3） ×1<br>`staf17`（控火之杖+2） ×1<br>`staf08`（武术之杖+3） ×1 | 60000 | — |
| <a id="sstaf02"></a>`s!staf02` | 高贵的空气之杖+4 | [s!misc02 固化卷轴](#smisc02) ×1<br>`scrl7g`（谭森变形术） ×1<br>`scrl5t`（防护电击） ×1<br>`scrl05`（防护电击） ×1<br>`scrl7s`（连环闪电） ×1<br>`blun28`（风暴之星+3） ×1<br>`staf15`（驭风之杖+2） ×1<br>`staf20`（莱恩之杖+4） ×1 | 60000 | — |
| <a id="sstaf03"></a>`s!staf03` | 皇家元素之杖+5 | [s!staf01 高贵的烈焰之杖+4](#sstaf01) ×1<br>[s!staf02 高贵的空气之杖+4](#sstaf02) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 100000 | — |
| <a id="sstaf04"></a>`s!staf04` | 密林橡树+4 | `npstaf`（密林之杖+2） ×1<br>`potn28`（强化药水） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc33 迷宫印记](#smisc33) ×1 | 40000 | `Global("Iadracoldead","GLOBAL",1)`、`Dead("S!dracol")` |
| <a id="sstaf05"></a>`s!staf05` | 魔像杀手+5 | `rods04`（猛击权杖） ×1<br>`scrl5i`（毒咒） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`staf24`（手杖+3） ×1<br>`staf19`（牧师之杖+3） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!scrl01 破裂射线](#sscrl01) ×3 | 150000 | — |
| <a id="sstaf06"></a>`s!staf06` | 力量之杖+4 | `staf24`（手杖+3） ×1<br>`staf05`（打击之杖+3） ×1<br>`potn12`（石巨人怪力药水） ×3<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="sstaf07"></a>`s!staf07` | 精金力量之杖+5 | [s!staf06 力量之杖+4](#sstaf06) ×1<br>`staf20`（莱恩之杖+4） ×1<br>`dwdust`（精金尘粉） ×2<br>[s!misc02 固化卷轴](#smisc02) ×1<br>[s!scrl07 巨人之力](#sscrl07) ×1<br>`scrlb2`（比格拜粉碎掌） ×1 | 75000 | `GlobalGT("Chapter","GLOBAL",5)`、`Global("Iarynnplace","GLOBAL",5)`、`Global("Iastaf07forged","GLOBAL",0)` |
| <a id="sstaf11"></a>`s!staf11` | 高贵的土元素之杖+4 | `scrl03`（防护强酸） ×1<br>`staf16`（操土之杖+2） ×1<br>`staf14`（林地之杖+4） ×1<br>`staf13`（雷霆之杖+2） ×1<br>`staf21`（公羊之杖+4） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrl6y`（防护强酸） ×1 | 60000 | — |
| <a id="sstaf13"></a>`s!staf13` | 改良的无声狩猎+5 | [s!staf12 无声狩猎+4](#sstaf12) ×1<br>[s!misc79 黑玛瑙](#smisc79) ×1<br>[s!misc80 黑玛瑙的力量](#smisc80) ×1<br>`ring07`（守卫之戒+2） ×1<br>`potn33`（野蛮人的精元） ×1<br>`potn35`（魔法屏障药水） ×1<br>`potn02`（抗火药水） ×1<br>`potn37`（复活之油） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 40000 | — |

### 弩

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sjanbow"></a>`s!janbow` | 改良型闪光弩 | `xbow12`（闪光弩） ×1<br>`xbow06`（军队之镰+1） ×1<br>`scrl7r`（死亡之雾） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrl95`（马友夫强酸箭） ×2 | 40000 | — |

### 长矛

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssper01"></a>`s!sper01` | 腐蚀长矛+5 | `sper08`（穿刺者+3） ×1<br>`sper06`（长矛+3） ×1<br>`staf07`（长矛之杖+2） ×1<br>`plot03h`（黏液图书馆手札） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrl03`（防护强酸） ×1<br>`scrl95`（马友夫强酸箭） ×3 | 75000 | `Global("Iasper01forged","GLOBAL",0)` |

### 戟

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="shalb01"></a>`s!halb01` | 龙王戟+5 | `halb04`（屠龙战戟+3） ×1<br>`halb05`（龙息战戟+4） ×1<br>`sw1h32`（普立丹+3） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!misc03 红龙血](#smisc03) ×1<br>[s!misc04 影龙牙齿](#smisc04) ×1 | 200000 | `Global("Iahalbforged","GLOBAL",0)`、`Global("Iaancientdead","GLOBAL",1)`、`Dead("fsdragon")` |
| <a id="shalb02"></a>`s!halb02` | 波塞东的愤怒+5 | `halb12`（戟+3） ×1<br>`halb08`（幽暗战戟+2） ×1<br>`halb09`（波涛战戟+4） ×1<br>`ax1h13`（冰裂斧+3） ×1<br>`scrl04`（防护寒冷） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`misc33`（海蓝宝石） ×1<br>`misc36`（珍珠） ×1<br>`misc39`（水色蛋白石） ×1 | 150000 | `Global("Iakpvipedead","GLOBAL",1)` |

### 斗篷与长袍

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sclck01"></a>`s!clck01` | 密林大师 | `npclck`（密林斗篷+1） ×1<br>`clck05`（博德安斗篷） ×1<br>`clck01`（防护斗篷+1） ×2<br>[s!misc01 记忆增强卷轴](#smisc01) ×1 | 50000 | — |
| <a id="sclck02"></a>`s!clck02` | 防御斗篷+3 | `clck02`（灵盾+2） ×2<br>`amul12`（拉瑞儿之泪项链） ×2 | 60000 | — |
| <a id="sclck07"></a>`s!clck07` | 奥术不朽之斗篷 | [s!clck04 经院斗篷](#sclck04) ×1<br>[s!clck06 老人党的斗篷](#sclck06) ×1<br>[s!clck02 防御斗篷+3](#sclck02) ×1 | 60000 | `GlobalGT("Chapter","GLOBAL",5)`、`GlobalGT("Iaoldonejob","GLOBAL",3)`、`Dead("S!BOLICH")` |
| <a id="sclck12"></a>`s!clck12` | 强化雪怪毛皮斗篷 | [s!clck11 雪人皮斗篷](#sclck11) ×1<br>`clck01`（防护斗篷+1） ×1 | 30000 | — |
| <a id="sclck13"></a>`s!clck13` | 锈龙斗篷 | [s!clck12 强化雪怪毛皮斗篷](#sclck12) ×1<br>[s!misc78 锈龙皮](#smisc78) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 60000 | — |

### 其它

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="scatfi2"></a>`s!catfi2` | 强化金猫雕像 | [s!catfig 金猫雕像](#scatfig) ×1<br>`scrlb4`（愿望术） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`scrl58`（自由行动） ×6 | 80000 | — |
| <a id="smisc10"></a>`s!misc10` | 瓦哈拉精金号角 | `misc3k`（瓦尔哈拉的铁号角） ×1<br>`misc44`（帝王之泪） ×2<br>`misc42`（钻石） ×2<br>`dwdust`（精金尘粉） ×1 | 10000 | — |
| <a id="spotn01"></a>`s!potn01` | 自然的礼物 | [s!misc15 魔法花](#smisc15) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 50000 | — |
| <a id="spotn02"></a>`s!potn02` | 精灵的古代知识 | [s!misc16 精灵祖先的遗产](#smisc16) ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>`misc44`（帝王之泪） ×2 | 50000 | `Global("Ialegacybook","GLOBAL",1)` |
| <a id="spotn03"></a>`s!potn03` | 超强精神力药剂 | [s!misc20 利麦克的大脑](#smisc20) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 50000 | — |
| <a id="spotn22"></a>`s!potn22` | 清醒思维药水 | [s!misc06 精巧手册](#smisc06) ×1<br>[s!misc36 混沌精华](#smisc36) ×1 | 50000 | `Global("Iapotn22forged","GLOBAL",0)` |
| <a id="sspifig"></a>`s!spifig` | 金蜘蛛雕像 | `misc3e`（黑蜘蛛雕像） ×1<br>[s!misc18 蜘蛛蛋](#smisc18) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 75000 | `Global("Iaspideqdead","GLOBAL",1)` |

<a id="npc-botsmithdlg"></a>
## 塞斯潘纳（`BOTSMITH.dlg`）

> 注：塞斯潘纳的 `s!sw23` 配方脚本中 `DestroyItem` 误写为 `s!misc02`（触发条件与 `TakePartyItemNum` 均为 `s!misc06`）；文档统一按 `s!misc06` 记录。

### 短剑

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssw18"></a>`s!sw18` | 即兴混合+5 | [s!sw17 长剑+4](#ssw17) ×1<br>[s!sw15 割喉+5](#ssw15) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 80000 | `Global("Iasw18forged","GLOBAL",0)`、`Global("Ialongfforged","GLOBAL",1)`、`Dead("S!spideq")` |

### 长剑

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssw25"></a>`s!sw25` | 重铸混沌之剑+5 | `sw2h16`（混乱之剑+2） ×1<br>[s!misc67 巴尔后裔之血](#smisc67) ×3<br>[s!misc02 固化卷轴](#smisc02) ×1 | 75000 | — |

### 法杖

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sstaf08"></a>`s!staf08` | 强化密林橡树+5 | [s!staf04 密林橡树+4](#sstaf04) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1<br>`miscbq`（生命之树大果实） ×1<br>`potn33`（野蛮人的精元） ×1 | 80000 | `Global("Iadracoldead","GLOBAL",1)`、`Global("Iastaf08forged","GLOBAL",0)`、`Dead("S!dracol")` |

### 斗篷与长袍

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sclck08"></a>`s!clck08` | 强化版德拉戈米尔斗篷 | `ohhcloak`（德拉戈米尔的披风） ×1<br>`clck01`（防护斗篷+1） ×1<br>[s!clck10 亡者斗篷](#sclck10) ×1 | 30000 | — |
| <a id="sclck09"></a>`s!clck09` | 日行者斗篷 | [s!clck08 强化版德拉戈米尔斗篷](#sclck08) ×1<br>`clck01`（防护斗篷+1） ×1<br>`dwdust`（精金尘粉） ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 60000 | — |

### 仅链接（已在前面章节完整列出）

**护符与项链**

- [s!amul02 强力防御护身符](#samul02)
- [s!amul03 花卉宗师](#samul03)
- [s!amul05 冥王护符](#samul05)
- [s!amul06 冥界之主](#samul06)
- [s!amul07 竖琴手之庇护](#samul07)
- [s!amul08 复苏之光吊坠](#samul08)

**护甲**

- [s!chan01 终极链甲+6](#schan01)
- [s!chan02 永恒的旋律+5](#schan02)
- [s!jan01 姚森冒险服（改良型）](#sjan01)
- [s!leat01 强化人皮魔甲](#sleat01)
- [s!leat02 夜魂](#sleat02)
- [s!leat03 强化寇萨拉家传之甲](#sleat03)
- [s!leat05 红珊瑚甲+6](#sleat05)
- [s!leat06 强化耐力之甲+6](#sleat06)
- [s!leat09 锈龙盔甲](#sleat09)
- [s!leat10 复仇者之梦](#sleat10)
- [s!plat01 强化军团之光+4](#splat01)（工费 40000，克伦威尔为 20000）
- [s!plat02 哈斯克王铠甲+5](#splat02)
- [s!plat03 强化掘地虫铠甲](#splat03)
- [s!plat04 强化费尔康全身甲+4](#splat04)
- [s!plat05 绿色巨龙之鳞甲+4](#splat05)
- [s!plat06 远古巨龙之鳞甲+5](#splat06)
- [s!robe01 学徒的纪念](#srobe01)
- [s!robe02 元素抗性法袍](#srobe02)
- [s!robe03 大祈祷长袍](#srobe03)（前提条件与克伦威尔不同（不需要 `GlobalGT("Chapter","GLOBAL",5)`））

**腰带**

- [s!belt01 帝王之力腰带](#sbelt01)
- [s!belt02 云巨人之力腰带](#sbelt02)

**靴子**

- [s!boot01 大侠客之靴](#sboot01)
- [s!boot02 传奇大侠客之靴](#sboot02)
- [s!boot04 高尚足迹](#sboot04)（前提条件与克伦威尔不同（不需要 `GlobalGT("Chapter","GLOBAL",5)`））

**手套与护腕**

- [s!brac01 毁灭打击之拳套](#sbrac01)
- [s!brac04 神圣力量护手](#sbrac04)

**头饰**

- [s!helm01 靛蓝艾欧石](#shelm01)
- [s!helm02 强化龙鳞盔](#shelm02)
- [s!helm04 金色花卉之头环](#shelm04)
- [s!helm08 赤红色艾欧石](#shelm08)

**戒指**

- [s!ring01 守护戒指+4](#sring01)
- [s!ring02 强化葛斯之戒](#sring02)
- [s!ring04 大型风巨灵召唤之戒](#sring04)
- [s!ring05 偷盗之戒](#sring05)

**盾牌**

- [s!shld01 德尔林家族遗产+4](#sshld01)
- [s!shld02 至尊庇护者+6](#sshld02)
- [s!shld03 小圆盾+3](#sshld03)
- [s!shld05 阿尔孚琳防御者+5](#sshld05)

**匕首**

- [s!dagg01 影贼王的梦想+4](#sdagg01)
- [s!dagg02 暗杀者鼻祖+5](#sdagg02)

**钉头锤**

- [s!blun01 树精的手臂+3](#sblun01)
- [s!blun02 白霜之棍+4](#sblun02)
- [s!blun04 树精手臂+4](#sblun04)
- [s!blun05 树精之怒+5](#sblun05)

**短剑**

- [s!sw02 真实的阿尔孚琳之剑+5](#ssw02)
- [s!sw05 烈熵+5](#ssw05)
- [s!sw15 割喉+5](#ssw15)

**长剑**

- [s!sw01 真·寇萨拉家传之刃+5](#ssw01)
- [s!sw04 审判日+5](#ssw04)
- [s!sw06 金星+5](#ssw06)
- [s!sw07 军阀之刃+5](#ssw07)
- [s!sw08 军阀之刃+5](#ssw08)
- [s!sw09 军阀之刃+5](#ssw09)
- [s!sw10 军阀之刃+5](#ssw10)
- [s!sw11 军阀之刃+5](#ssw11)
- [s!sw12 军阀之刃+5](#ssw12)
- [s!sw13 凌迟+4](#ssw13)
- [s!sw14 钻石剑+4](#ssw14)
- [s!sw16 真理+5](#ssw16)
- [s!sw17 长剑+4](#ssw17)
- [s!sw19 水之锋+4](#ssw19)
- [s!sw22 吉斯瑟雷之刃+5](#ssw22)
- [s!sw23 深渊使者+5](#ssw23)
- [s!sw24 莱瑟曼之剑+5](#ssw24)

**战锤**

- [s!blun06 艾黎之力+4](#sblun06)
- [s!hamm01 雷神之锤+5](#shamm01)

**晨星锤**

- [s!blun03 晨星+4](#sblun03)

**连枷**

- [s!fla01 防御和血光链枷+5](#sfla01)

**斧**

- [s!axe01 火山+5](#saxe01)
- [s!axe04 不倦狂暴+5](#saxe04)

**法杖**

- [s!staf01 高贵的烈焰之杖+4](#sstaf01)
- [s!staf02 高贵的空气之杖+4](#sstaf02)
- [s!staf03 皇家元素之杖+5](#sstaf03)
- [s!staf04 密林橡树+4](#sstaf04)
- [s!staf05 魔像杀手+5](#sstaf05)
- [s!staf06 力量之杖+4](#sstaf06)
- [s!staf07 精金力量之杖+5](#sstaf07)
- [s!staf11 高贵的土元素之杖+4](#sstaf11)

**弩**

- [s!janbow 改良型闪光弩](#sjanbow)

**长矛**

- [s!sper01 腐蚀长矛+5](#ssper01)

**戟**

- [s!halb01 龙王戟+5](#shalb01)
- [s!halb02 波塞东的愤怒+5](#shalb02)

**斗篷与长袍**

- [s!clck01 密林大师](#sclck01)
- [s!clck07 奥术不朽之斗篷](#sclck07)（前提条件与克伦威尔不同（额外需要 `Class(Player1,MAGE_ALL)`、`Kit(Player1,MAGESCHOOL_NECROMANCER)`））
- [s!clck13 锈龙斗篷](#sclck13)

**其它**

- [s!catfi2 强化金猫雕像](#scatfi2)
- [s!misc10 瓦哈拉精金号角](#smisc10)
- [s!potn01 自然的礼物](#spotn01)
- [s!potn02 精灵的古代知识](#spotn02)
- [s!potn22 清醒思维药水](#spotn22)
- [s!spifig 金蜘蛛雕像](#sspifig)

<a id="npc-sselowdlg"></a>
## 康沃尔女士（`S!SELOW.dlg`）

### 护符与项链

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssamu01"></a>`s!samu01` | 大护盾护符 | [s!amul02 强力防御护身符](#samul02) ×1<br>`amul15`（护盾护符） ×1<br>`amul14`（保护者+1） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="ssamu02"></a>`s!samu02` | 冥河项链 | [s!amul04 冥使护符](#samul04) ×1<br>`amul16`（法术增益护身符） ×1<br>`amul14`（保护者+1） ×1<br>`scrl7j`（防护魔法能量） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 40000 | `!CheckStat(Player1,6,SCRIPTINGSTATE1)` |
| <a id="ssamu03"></a>`s!samu03` | 事件的转折 | `amul14`（保护者+1） ×1<br>[s!scrl06 预知术](#sscrl06) ×1<br>`scrl93`（幸运术） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 40000 | — |
| <a id="ssgamul"></a>`s!sgamul` | 微光琥珀护身符 | [s!samul 琥珀护符](#ssamul) ×1<br>[s!sesse 闪烁的琥珀精华](#ssesse) ×1<br>`ring31`（再生戒指） ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 75000 | — |

### 护甲

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sschan1"></a>`s!schan1` | 野蛮人的梦想 | [s!chan01 终极链甲+6](#schan01) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>`potn33`（野蛮人的精元） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="sslea04"></a>`s!slea04` | 红珊瑚甲 +8 | [s!leat05 红珊瑚甲+6](#sleat05) ×1<br>[s!helm06 绯红色艾欧石](#shelm06) ×1<br>`potn33`（野蛮人的精元） ×1<br>`potn35`（魔法屏障药水） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="ssplat1"></a>`s!splat1` | 强化全身甲+5 | `plat19`（全身板链甲+2） ×1<br>[s!plat03 强化掘地虫铠甲](#splat03) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>`potn37`（复活之油） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 100000 | — |
| <a id="ssplat2"></a>`s!splat2` | 终极全身铠甲 | [s!splat1 强化全身甲+5](#ssplat1) ×1<br>[s!plat06 远古巨龙之鳞甲+5](#splat06) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | `Global("Iaplat06forged","GLOBAL",1)` |
| <a id="ssrobe1"></a>`s!srobe1` | 狂野法师的梦想 | [s!robe04 野法师之袍](#srobe04) ×1<br>[s!scrl06 预知术](#sscrl06) ×1<br>`scrl6h`（防护火焰） ×1<br>`potn24`（防御药水） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>[s!misc01 记忆增强卷轴](#smisc01) ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 60000 | — |
| <a id="ssrobe2"></a>`s!srobe2` | 涅拉的草率愿望 | [s!robe03 大祈祷长袍](#srobe03) ×1<br>[s!srobe1 狂野法师的梦想](#ssrobe1) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 60000 | — |

### 腰带

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssbel01"></a>`s!sbel01` | 威严的腰带 | [s!belt01 帝王之力腰带](#sbelt01) ×1<br>`belt10`（惯性障壁腰带） ×1<br>`ring07`（守卫之戒+2） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |

### 靴子

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssboo03"></a>`s!sboo03` | 破险者领主的靴子 | [s!sboo02 慢跑和闪避靴](#ssboo02) ×1<br>`clck02`（灵盾+2） ×1<br>`potn14`（速度之油） ×1<br>`potn37`（复活之油） ×1<br>`potn35`（魔法屏障药水） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 30000 | — |
| <a id="ssboo04"></a>`s!sboo04` | 专注战斗靴 | [s!boot05 军团之靴](#sboot05) ×1<br>`boot05`（塔洛斯的礼物） ×1<br>[s!smisc7 专注剑术的艺术](#ssmisc7) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 50000 | — |

### 手套与护腕

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssbrac1"></a>`s!sbrac1` | 大领主手套 | `brac10`（大师的传承） ×1<br>`brac06`（塔卡克之手） ×1<br>`brac07`（格斗之手） ×1<br>`brac20`（医疗手套） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 30000 | — |

### 头饰

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sshelm1"></a>`s!shelm1` | 强化的博德之盔 | **方案 A**：`helm07`（博德安之盔） ×1<br>`helm04`（和平之礼） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 40000 | — |
| ↳ 同上（方案 B） | 强化的博德之盔 | **方案 B**：`helm07`（博德安之盔） ×1<br>[s!helm02 强化龙鳞盔](#shelm02) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 40000 | — |
| <a id="ssioun2"></a>`s!sioun2` | 强化的琥珀艾恩石 | [s!sioun1 琥珀艾恩石](#ssioun1) ×1<br>[s!smisc2 琥珀壳](#ssmisc2) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 30000 | — |
| <a id="ssioun3"></a>`s!sioun3` | 强化靛蓝艾恩石 | [s!helm01 靛蓝艾欧石](#shelm01) ×1<br>`helm24`（黑曜艾恩石） ×1<br>`helm26`（淡紫艾恩石） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 40000 | — |

### 戒指

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssrin01"></a>`s!srin01` | 富有成效的尝试 | [s!ssama2 萨马拉果实](#sssama2) ×1<br>`shld25`（和谐之盾+2） ×1<br>`ring07`（守卫之戒+2） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 30000 | — |
| <a id="ssrin02"></a>`s!srin02` | 智慧的象征 | **方案 A**：`belt12`（洛山达圣徽） ×1<br>`ring22`（淑娜的光荣之戒） ×1<br>`ring07`（守卫之戒+2） ×1 | 30000 | — |
| ↳ 同上（方案 B） | 智慧的象征 | **方案 B**：`belt13`（海姆圣徽） ×1<br>`ring22`（淑娜的光荣之戒） ×1<br>`ring07`（守卫之戒+2） ×1 | 30000 | — |

### 盾牌

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssshld1"></a>`s!sshld1` | 传教士之盾 +5 | `shld31`（黑钢盾牌+4） ×1<br>`shld27`（救赎之恩+3） ×1<br>`potn35`（魔法屏障药水） ×1<br>`potn33`（野蛮人的精元） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 40000 | — |
| <a id="ssshld2"></a>`s!sshld2` | 传教士之盾 +6 | [s!sshld1 传教士之盾 +5](#ssshld1) ×1<br>`shld32`（骑士团之盾+4） ×1<br>`potn33`（野蛮人的精元） ×1<br>[s!misc02 固化卷轴](#smisc02) ×1 | 40000 | — |

### 钉头锤

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssblu03"></a>`s!sblu03` | 白霜之棍 +5 | [s!blun02 白霜之棍+4](#sblun02) ×1<br>`blun35`（寒冰之星+4） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | `GlobalGT("Chapter","GLOBAL",7)` |

### 长剑

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sssw01"></a>`s!ssw01` | 大马士革钢刀 | [s!sw07 军阀之刃+5](#ssw07) 或 [s!sw08 军阀之刃+5](#ssw08) 或 [s!sw09 军阀之刃+5](#ssw09) 或 [s!sw10 军阀之刃+5](#ssw10) 或 [s!sw11 军阀之刃+5](#ssw11) 或 [s!sw12 军阀之刃+5](#ssw12)（任一，×1）<br>`sw1h30`（贝姆+2） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 75000 | — |
| <a id="sssw02"></a>`s!ssw02` | 装饰的玫瑰之刃 +5 | `sw1h40`（玫瑰之刃+3） ×1<br>`sw1h25`（昆丹+2） ×1<br>`ring07`（守卫之戒+2） ×1<br>[s!misc21 四十八面的石榴石](#smisc21) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |

### 晨星锤

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssblu04"></a>`s!sblu04` | 晨星 +5 | [s!blun03 晨星+4](#sblun03) ×1<br>`waflail`（东流亡地防卫者+3） ×1<br>`ring41`（守门人的印戒+3） ×1<br>[s!smisc3 琥珀星宝石](#ssmisc3) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 40000 | — |

### 斧

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssaxe01"></a>`s!saxe01` | 炽热熔岩之斧 +5 | [s!axe01 火山+5](#saxe01) ×1<br>`ring07`（守卫之戒+2） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 60000 | — |
| <a id="ssaxe02"></a>`s!saxe02` | 锤斧 +5: 破险者的梦想 | `ax1h12`（石火+3） ×1<br>`hamm12`（战锤+3） ×1<br>`compon09`（克兰格丁的符文） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |
| <a id="ssaxe03"></a>`s!saxe03` | 湖岸行者的梦想 +5 | [s!axe02 湖岸行者之斧+4](#saxe02) 或 [s!axe03 湖岸行者之斧+5](#saxe03)（任一，×1）<br>[s!sopal 精致水蛋白石](#ssopal) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 40000 | `GlobalGT("Chapter","GLOBAL",7)` |

### 法杖

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssstaf1"></a>`s!sstaf1` | 强化的力量之杖+5 | [s!staf07 精金力量之杖+5](#sstaf07) ×1<br>`shld22`（守护之盾+4） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 90000 | `Global("Iastaf07forged","GLOBAL",1)` |
| <a id="ssstaf2"></a>`s!sstaf2` | 破坏者 +5 | [s!staf05 魔像杀手+5](#sstaf05) ×1<br>`scrlb4`（愿望术） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1<br>[s!shead 高等琥珀魔像的头](#sshead) ×1 | 75000 | — |

### 长矛

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="ssspe01"></a>`s!sspe01` | 凋零长矛 +5 | `sper10`（凋敝毒矛+4） ×1<br>[s!smisc6 高等龙巫妖的尸粉](#ssmisc6) ×1 | 60000 | — |

### 其它

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sshorn"></a>`s!shorn` | 瓦哈拉琥珀号角 | [s!misc10 瓦哈拉精金号角](#smisc10) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |
| <a id="sshorn2"></a>`s!shorn2` | 强化瓦哈拉之角 | [s!shorn 瓦哈拉琥珀号角](#sshorn) ×1<br>`misc7t`（月犬雕像） ×1<br>`misc3d`（金狮雕像） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |
| <a id="sshorn3"></a>`s!shorn3` | 究极瓦哈拉号角 | [s!shorn2 强化瓦哈拉之角](#sshorn2) ×1<br>`figure01`（沙克提小人像） ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |
| <a id="ssmisc5"></a>`s!smisc5` | 高等许愿瓶 | [s!smisc4 安德里亚·安伯维尔空酒瓶](#ssmisc4) ×1<br>`scrlb4`（愿望术） ×1<br>[s!misc06 精巧手册](#smisc06) ×1<br>[s!sramb 大块强化琥珀](#ssramb) ×1 | 50000 | — |
| <a id="ssramb"></a>`s!sramb` | 大块强化琥珀 | [s!misc27 琥珀块](#smisc27) ×2 | 5000 | — |

<a id="npc-shop03dlg"></a>
## 马赫（`SHOP03.dlg`）

### 护甲

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="schan03"></a>`s!chan03` | 染血+6 | [s!chan01 终极链甲+6](#schan01) ×1<br>[s!misc66 高级恶魔之血](#smisc66) ×1<br>[s!misc68 绿龙之血](#smisc68) ×1<br>[s!misc69 牛头人酋长之血](#smisc69) ×1<br>[s!misc06 精巧手册](#smisc06) ×1 | 60000 | — |

### 手套与护腕

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sbrac02"></a>`s!brac02` | 蓟毛手套 | [s!misc61 蓟毛布](#smisc61) ×1<br>[s!misc12 塔毕沙之皮](#smisc12) ×1 | 10000 | `Global("Iabrac02forged","GLOBAL",0)` |

### 斗篷与长袍

| 资源名 | 名称 | 所需材料 | 工费 | 前提条件 |
|---|---|---|---|---|
| <a id="sclck11"></a>`s!clck11` | 雪人皮斗篷 | [s!misc74 雪人皮](#smisc74) ×1<br>`clck01`（防护斗篷+1） ×1 | 10000 | — |

### 仅链接（已在前面章节完整列出）

**斗篷与长袍**

- [s!clck08 强化版德拉戈米尔斗篷](#sclck08)
- [s!clck09 日行者斗篷](#sclck09)

<a id="合成材料"></a>
## 合成材料

本部分列出所有不是上述配方产物的 `s!` 材料（共 85 个），按物品类型聚类。

### 护符与项链

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="samul01"></a>`s!amul01` | 纪律大师 | 区域脚本：`AR0711.BCS`（放入容器 Container 1） |
| <a id="samul04"></a>`s!amul04` | 冥使护符 | 生物：拉沃克（`lavok02.cre`） |
| <a id="ssamul"></a>`s!samul` | 琥珀护符 | 对话：`S!SBOY01.dlg`（“有人付钱让我把这个信封交给你。”） |
| <a id="ssmisc2"></a>`s!smisc2` | 琥珀壳 | 区域脚本：`AR0711.BCS`（放入容器 Container 1） |

### 护甲

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sleat04"></a>`s!leat04` | 绿叶甲+3 | 区域脚本：`AR1904.bcs`（放入容器 Container 2） |
| <a id="srobe04"></a>`s!robe04` | 野法师之袍 | 区域脚本：`AR1512.BCS`（放入容器 Container 16） |

### 靴子

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sboot03"></a>`s!boot03` | 林地之靴 | 生物：绿色巨龙（`S!draggr.cre`） |
| <a id="sboot05"></a>`s!boot05` | 军团之靴 | 区域：`AR1508.ARE` 容器 Container 1（架子） |
| <a id="ssboo02"></a>`s!sboo02` | 慢跑和闪避靴 | 区域脚本：`AR0310.BCS`（放入容器 Pool 1） |

### 头饰

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="shelm03"></a>`s!helm03` | 树林之头环 | 生物：恰克（`chak.cre`） |
| <a id="shelm06"></a>`s!helm06` | 绯红色艾欧石 | 多处来源 |
| <a id="shelm07"></a>`s!helm07` | 深红色艾欧石 | 生物：高阶巴洛炎魔IA（`S!balorf.cre`） |
| <a id="ssioun1"></a>`s!sioun1` | 琥珀艾恩石 | 生物：琥珀魔像（`S!samb01.cre`） |

### 卷轴

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sscrl01"></a>`s!scrl01` | 破裂射线 | 多处来源 |
| <a id="sscrl03"></a>`s!scrl03` | 祝福术 | 多处来源 |
| <a id="sscrl05"></a>`s!scrl05` | 不死生物分解术 | 多处来源 |
| <a id="sscrl06"></a>`s!scrl06` | 预知术 | 多处来源 |
| <a id="sscrl07"></a>`s!scrl07` | 巨人之力 | 多处来源 |
| <a id="sscrl09"></a>`s!scrl09` | 防御吸取等级 | 多处来源 |
| <a id="sscrl21"></a>`s!scrl21` | 发声术 | 多处来源 |

### 盾牌

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sshld04"></a>`s!shld04` | 阿尔孚琳之盾+2 | 生物：玛兹（`MAZZY15.CRE`） |

### 长剑

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="ssw20"></a>`s!sw20` | 漆黑荣耀+2 | 商店：`uddrow24.sto` |
| <a id="ssw21"></a>`s!sw21` | 庄严使命+3 | 生物：费里克·艾隆布雷德（`deshar.cre`） |

### 斧

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="saxe02"></a>`s!axe02` | 湖岸行者之斧+4 | 对话：`IASWANME.dlg`（“真是太好了！就个人而言，我不知道该如何感谢你。但是作为任务的一部分，我把这件特殊…”） |
| <a id="saxe03"></a>`s!axe03` | 湖岸行者之斧+5 | 对话：`IAPONCRE.dlg`（“如你所愿。”） |

### 法杖

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sstaf12"></a>`s!staf12` | 无声狩猎+4 | 生物：贾格杜（`S!jagdu.cre`） |

### 斗篷与长袍

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="sclck03"></a>`s!clck03` | 魔法屏蔽斗篷 | 区域脚本：`AR1514.BCS`（玩家获得） |
| <a id="sclck04"></a>`s!clck04` | 经院斗篷 | 生物：图书管理员（`S!bolich.cre`，脚本 `S!bolich.bcs`） |
| <a id="sclck06"></a>`s!clck06` | 老人党的斗篷 | 对话：`IAOLDON2.dlg`（“趁我还没忘记，请接受这个斗篷作为感谢和纪念。再见，&lt;CHARNAME&gt;。”） |
| <a id="sclck10"></a>`s!clck10` | 亡者斗篷 | 生物：墓穴之王（`bhcrypt.cre`，脚本 `S!crypt.bcs`） |

### 宝石

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="smisc21"></a>`s!misc21` | 四十八面的石榴石 | 区域脚本：`DDWELL.bcs`（ar1202.are，脚本给与） |
| <a id="smisc34"></a>`s!misc34` | 红珊瑚石 | 区域脚本：`AR0310.BCS`（放入容器 Pool 1） |
| <a id="smisc35"></a>`s!misc35` | 金色的星形石榴石 | 多处来源 |
| <a id="smisc45"></a>`s!misc45` | 诸神的红宝石 | 多处来源 |
| <a id="smisc64"></a>`s!misc64` | 奥术精灵石 | 生物：卡亚迪（`obshal05.cre`，脚本 `S!kayard.bcs`） |
| <a id="smisc65"></a>`s!misc65` | 神圣精灵石 | 区域脚本：`AR3011.BCS`（放入容器 Tent） |
| <a id="ssmisc3"></a>`s!smisc3` | 琥珀星宝石 | 生物：魔符刺客（`S!samb07.cre`） |
| <a id="ssopal"></a>`s!sopal` | 精致水蛋白石 | 区域脚本：`AR5204.BCS`（放入容器 Container 2） |

### 书籍

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="smisc16"></a>`s!misc16` | 精灵祖先的遗产 | 生物：精英赏金女猎人（`pbhunt03.cre`） |
| <a id="ssmisc7"></a>`s!smisc7` | 专注剑术的艺术 | 区域脚本：`AR0809.BCS`（放入容器 Chest 1） |

### 其它

| 资源名 | 名称 | 来源 |
|---|---|---|
| <a id="scatfig"></a>`s!catfig` | 金猫雕像 | 生物：九命妖猫（`S!cat9.cre`） |
| <a id="smisc01"></a>`s!misc01` | 记忆增强卷轴 | 多处来源（[详细出处](#smisc01-detail)） |
| <a id="smisc02"></a>`s!misc02` | 固化卷轴 | 多处来源（[详细出处](#smisc02-detail)） |
| <a id="smisc03"></a>`s!misc03` | 红龙血 | 生物：费尔克拉格（`firkra02.cre`） |
| <a id="smisc04"></a>`s!misc04` | 影龙牙齿 | 生物：萨克索西利亚（`shadra01.cre`） |
| <a id="smisc05"></a>`s!misc05` | 寇萨拉家传之刃的剑鞘 | 生物：拉沃克（`lavok02.cre`） |
| <a id="smisc06"></a>`s!misc06` | 精巧手册 | 多处来源（[详细出处](#smisc06-detail)） |
| <a id="smisc07"></a>`s!misc07` | 审判日精元（野蛮人半块） | 生物：托盖尔（`torgal.cre`，脚本 `S!torgal.bcs`） |
| <a id="smisc08"></a>`s!misc08` | 审判日精元（法师半块） | 生物：远古之龙（`fsdragon.cre`，脚本 `S!fsdrag.bcs`） |
| <a id="smisc09"></a>`s!misc09` | 火山矿石 | 区域脚本：`AR3017.BCS`（放入容器 Container 3） |
| <a id="smisc11"></a>`s!misc11` | 神圣剑鞘 | 生物：大型元素魔像（`S!elegos.cre`） |
| <a id="smisc12"></a>`s!misc12` | 塔毕沙之皮 | 生物：塔毕沙（`coplion.cre`） |
| <a id="smisc13"></a>`s!misc13` | 一绺云巨人胡须 | 生物：至高领袖（`gorgit.cre`） |
| <a id="smisc14"></a>`s!misc14` | 魔法花种子 | 生物：驯兽师（`beast.cre`） |
| <a id="smisc15"></a>`s!misc15` | 魔法花 | 生物：恰克（`chak.cre`） |
| <a id="smisc17"></a>`s!misc17` | 恶魔领主之血 | 生物：恶魔领主（`S!dlord.cre`） |
| <a id="smisc18"></a>`s!misc18` | 蜘蛛蛋 | 生物：蜘蛛女王（`S!spideq.cre`） |
| <a id="smisc20"></a>`s!misc20` | 利麦克的大脑 | 生物：奇才利麦克（`S!limak.cre`） |
| <a id="smisc27"></a>`s!misc27` | 琥珀块 | 多处来源 |
| <a id="smisc29"></a>`s!misc29` | 奥库斯的黑血 | 生物：奥库斯（`S!orcus.cre`） |
| <a id="smisc30"></a>`s!misc30` | 真理的剑柄 | 生物：林利尔（`obsdem01.cre`） |
| <a id="smisc31"></a>`s!misc31` | 真理的剑刃 | 生物：五彩恶魔（`gorchr.cre`） |
| <a id="smisc32"></a>`s!misc32` | 龙巫妖的尸粉 | 生物：龙巫妖（`S!dracol.cre`） |
| <a id="smisc33"></a>`s!misc33` | 迷宫印记 | 区域：`aria11.are` 容器 Pool 1（隐藏容器） |
| <a id="smisc36"></a>`s!misc36` | 混沌精华 | 生物：混乱（`drshch01.cre`，脚本 `DRSHCH01.bcs`） |
| <a id="smisc60"></a>`s!misc60` | 红色的星形石榴石 | 区域脚本：`ar3014.BCS`（放入容器 Container 1） |
| <a id="smisc61"></a>`s!misc61` | 蓟毛布 | 生物：奇怪的生物（`S!tanncr.cre`） |
| <a id="smisc62"></a>`s!misc62` | 皇家巨魔之血 | 生物：巨魔之王（`S!trollk.cre`，脚本 `S!trollk.bcs`） |
| <a id="smisc63"></a>`s!misc63` | 被诅咒的吸血鬼灰烬 | 生物：芭荻（`c6bodhi.cre`，脚本 `S!BODHI.bcs`） |
| <a id="smisc66"></a>`s!misc66` | 高级恶魔之血 | 生物：五彩恶魔（`gorchr.cre`，脚本 `GORCHR.bcs`） |
| <a id="smisc67"></a>`s!misc67` | 巴尔后裔之血 | 多处来源 |
| <a id="smisc68"></a>`s!misc68` | 绿龙之血 | 生物：绿色巨龙（`S!draggr.cre`） |
| <a id="smisc69"></a>`s!misc69` | 牛头人酋长之血 | 生物：梅弗伦（`hlmafer.cre`） |
| <a id="smisc74"></a>`s!misc74` | 雪人皮 | 对话：`TRCUT07.dlg`（“我只能说，跟他们打交道时要小心。我这里有一笔酬劳，是镇上的商人凑出来给你的。别忘…”） |
| <a id="smisc75"></a>`s!misc75` | 锈龙鳞片 | 生物：德拉古·费若斯（`S!dracof.cre`） |
| <a id="smisc78"></a>`s!misc78` | 锈龙皮 | 生物：德拉古·费若斯（`S!dracof.cre`） |
| <a id="smisc79"></a>`s!misc79` | 黑玛瑙 | 区域：`S!0004.are` 容器 Table（桌子） |
| <a id="smisc80"></a>`s!misc80` | 黑玛瑙的力量 | 对话：`IAGDRU03.dlg`（“的确，他那可恶的变形能力将无法与我们的真理之力相匹敌。”） |
| <a id="sscaleg"></a>`s!scaleg` | 绿色巨龙的鳞片 | 生物：绿色巨龙（`S!draggr.cre`） |
| <a id="sscaler"></a>`s!scaler` | 远古巨龙的鳞片 | 生物：远古之龙（`fsdragon.cre`） |
| <a id="ssesse"></a>`s!sesse` | 闪烁的琥珀精华 | 生物：高等琥珀魔像（`S!sgamb.cre`） |
| <a id="sshead"></a>`s!shead` | 高等琥珀魔像的头 | 生物：安德里亚斯·安伯维尔（`S!sandri.cre`） |
| <a id="ssmisc4"></a>`s!smisc4` | 安德里亚·安伯维尔空酒瓶 | 生物：安德里亚斯·安伯维尔（`S!sandri.cre`） |
| <a id="ssmisc6"></a>`s!smisc6` | 高等龙巫妖的尸粉 | 生物：高等龙巫妖（`S!slawr2.cre`） |
| <a id="sssama2"></a>`s!ssama2` | 萨马拉果实 | 对话：`S!SREGI2.dlg`（“那些怪物没啦！太神了！谢谢，谢谢。我现在能安息啦。请收下这些小礼物，算是我的一点…”） |

<a id="smisc01-detail"></a>
### s!misc01 记忆增强卷轴 详细出处

- 资源名：`s!misc01`
- 名称：记忆增强卷轴
- 类型：其它

**生物携带**

- 远古巫妖（`S!mflich.cre`）
- 大祭司怒龙迦（`S!nulong.cre`）
- 香格拉（`hlshang.cre`）
- 拉沃克（`lavok02.cre`）
- 海盗协调员（`pirsea03.cre`）
- 混血魔人（`teltief3.cre`）

**脚本**

- `AR1514.BCS`：玩家获得（GiveItemCreate）
- `AR3016.BCS`：放入容器 Table5
- `AR5204.BCS`：放入容器 Container 2
- `PPBOOK.bcs`（AR1513.ARE）：脚本给与（GiveItemCreate）

**对话**

- `S!SREGI2.dlg`：“那些怪物没啦！太神了！谢谢，谢谢。我现在能安息啦。请收下这些小礼物，算是我的一点心意。”

<a id="smisc02-detail"></a>
### s!misc02 固化卷轴 详细出处

- 资源名：`s!misc02`
- 名称：固化卷轴
- 类型：其它

**生物携带**

- 贝尔查瑞斯克（`S!belch.cre`）
- 远古魔像（`S!crogua.cre`）
- 安德里亚斯·安伯维尔（`S!sandri.cre`）
- 杰米斯·汤贝尔森（`amtgen01.cre`）
- 卓可尼斯（`bazdra02.cre`）
- 尼兹卓曼尼亚特（`dragblac.cre`）
- 阿巴济戈（`dragblue.cre`）
- 费尔克拉格（`firkra02.cre`）
- 远古之龙（`fsdragon.cre`）
- 萨拉德瑞克斯（`gorsal.cre`）
- 葛罗姆尼尔·伊尔-汗（`gromnir.cre`）
- 贝理恩（`hgber01.cre`）
- 蕾茵（`hllayen.cre`）
- 典狱长（`pwarden.cre`）
- 赛林斯（`senken01.cre`）
- 拉沙拉（`senspi01.cre`）
- 萨克索西利亚（`shadra01.cre`）
- 派娜（`sppain.cre`）
- 恶魔缚灵（`telwrai.cre`）
- 托盖尔（`torgal.cre`）
- 寇涛鱼人王子（`udprince.cre`）
- 雅加-苏拉（`yaga01.cre`）

**区域物品**

- `S!0006.are` 容器 Chest01（箱子）

**脚本**

- `AR0204.BCS`：玩家获得（GiveItemCreate）
- `AR0405.BCS`：放入容器 Drawer 1
- `AR0711.BCS`：放入容器 Container 1
- `AR1513.BCS`：放入容器 Table 1
- `AR2209.BCS`：放入容器 Shelf 1
- `AR2300.BCS`：放入容器 Chest6
- `AR3016.BCS`：放入容器 Secret1
- `AR5204.BCS`：放入容器 Container 2
- `S!efree2.bcs`（火巨灵贵族，`S!efree2.cre`）：脚本给与（GiveItemCreate）
- `S!gpmage.bcs`（奈许塔，`gpmage1.cre`）：脚本给与（GiveItemCreate）
- `S!karun.bcs`（黑心卡伦，`gromg08.cre`）：脚本给与（GiveItemCreate）

**对话**

- `IAAMARI2.dlg`：“来吧，安玛！让我们赶快离开这个可怕的地方。”
- `S!SLIIA.dlg`：“您胜利归来，&lt;CHARNAME&gt;！城市完好无损。请接受这些礼物，以感谢您的及时相助。”
- `S!SREGI2.dlg`：“那些怪物没啦！太神了！谢谢，谢谢。我现在能安息啦。请收下这些小礼物，算是我的一点心意。”

<a id="smisc06-detail"></a>
### s!misc06 精巧手册 详细出处

- 资源名：`s!misc06`
- 名称：精巧手册
- 类型：其它

**生物携带**

- 图书管理员（`S!bolich.cre`）
- 远古魔像（`S!crogua.cre`）
- 龙巫妖（`S!dracol.cre`）
- 罗斯梵克（`S!rozvan.cre`）
- 卓可尼斯（`bazdra02.cre`）
- 突米须人队长（`bdturm01.cre`）
- 阿巴济戈（`dragblue.cre`）
- 康斯特（`firmag01.cre`）
- 痛苦的巫妖（`grvlch01.cre`）
- 蕾茵（`hllayen.cre`）
- 奴隶工头（`sengua04.cre`）
- 欧达马隆（`senlich.cre`）
- 赛修尔（`theshal.cre`）
- 长老之眼（`udelder.cre`）
- 梅瑞拉（`uhrang01.cre`）

**脚本**

- `AR0711.BCS`：放入容器 Container 1
- `AR3016.BCS`：放入容器 Shelf14
- `AR5204.BCS`：放入容器 Container 2

**对话**

- `S!SREGI2.dlg`：“那些怪物没啦！太神了！谢谢，谢谢。我现在能安息啦。请收下这些小礼物，算是我的一点心意。”

