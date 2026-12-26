# 离队再入队重复刷 CLAB（kit 能力重复）调研

> 状态：2026-12-26 调研记录，**未实装任何修改**，方案待定。
> 范围：qin06 系列 kit（`qin06dz` / `qin06hu` / `qin06qs` / `qin06xd` / `qin06zs`）、gsConfigIA 的 NPC 定制化。

## 1 现象

队员离队后再次入队，部分技能 / 能力会重复：特殊能力栏出现重复项、法术位或被动加成叠加等。

gsConfigIA 的入队块（`baf/c_npc_join.baf`，用 `Global("gs_npcs_join","LOCALS",0/1)` 守卫）
只在首次入队做保命 / XP 同步 / `!Kit(Myself,<kit>)` 时的 AddKit，**挡不住引擎在 JoinParty
里自己做的 CLAB 处理**。

## 2 机制（已核实的部分与社区结论）

- **JoinParty 会按 kit 的 CLAB 处理一遍**（EE 行为）。IESDP 在 EFF v2 `0x94 Parent resource`
  条明确提到 join 时的 `CLAB processing`；2026-12-19 实测也确认过：寇根入队后敏捷 17→13
  来自 `qin06zs` 1 级 `AP_Q6ZS000` 的 DEX -2（入队块再无条件 AddKit 同一 kit 会叠两遍）。
- **离队时引擎清旧 CLAB 效果不彻底**（Beamdog 论坛 2.5 线程 kjeron：
  "CLAB effects are not fully cleared before new kit effects are processed"；
  "immunity effects remain active during reapplication"）。社区排查结论：通过子法术
  （opcode 146）发放的效果、opcode 171 给的天生能力等 parent resource 不是 CLAB 表项本身，
  离队时清不掉，重入时 CLAB 再应用一次就重复了。
- **同款问题的现成修复**：QDMULTI / ADD_KIT_EX 修过
  "ability stacking when NPC are kicked out and re-recruited"（fix by subtledoctor），
  做法见 §3.2。

### qin06 的 CLAB 结构正好是「大包裹法术」

已核对的 override CLAB 表：

| kit | CLAB 表 | 关键表项 |
|---|---|---|
| qin06qs（蔷薇骑士） | `CLABQ6QS.2DA` | 1 级 `AP_Q6QS000`、`GA_Q6QSA`、`AP_Q6QSB0_1`；8 级 `AP_Q6QSB0_2`；9 级 `GA_Q6QSJ`；19 级 `AP_Q6QSB0_3` |
| qin06xd（翡翠德鲁伊） | `CLABQ6XD.2DA` | 1 级 `GA_Q6XD00`（大包裹法术，内含大量子法术 / 资源） |
| qin06zs（战土） | `CLABQ6ZS.2DA` | 1 级 `AP_Q6ZS000`、`GA_Q6ZSS1`、`GA_Q6ZSS3`；`GA_Q6ZSS1` 在多级重复；另有 `GA_Q6ZSK1`~`3`、`GA_Q6ZSS2` |
| qin06dz（潜行者） | `CLABQ6DZ.2DA` | 1 级 `AP_q6dz000`、`AP_q6dz003`、`GA_q6dzs1`；`AP_q6dz002`/`003`/`004`/`005` 在多级反复出现 |
| qin06hu（行者） | `CLABQ6HU.2DA` | 未逐项核对，结构可能类似 |

`q6qs000.spl` 为例（78 条效果）：

| 效果 | 数量 | 作用 |
|---|---:|---|
| opcode 171 Give innate ability | 8 | 发 `Q6QSH1`~`4`、`Q6QSS1`~`4`（特殊能力） |
| opcode 62 Bonus priest spells | 4 | 牧师 1~4 级各 +3 法术位 |
| opcode 146 Cast spell | 10 | 继续施放 `Q6QS001`~`008` 等子法术 |
| opcode 180 Disallow item | 45 | 禁其它 kit 的武器 |
| opcode 101 / 206 / 167 / 286 / 305 / 181 | 11 | 免疫、命中/伤害加成、物品类型限制等 |

`q6zs000`、`q6dz000`、`q6xd00` 同样是「146 一堆子法术 + 171 / EFF / 62 等」的大包裹。
重入时最可能重复的就是 171 发的技能条、62 叠的法术位、146 子法术带来的被动；
**具体哪几项会重复尚未进游戏逐项实测**（见 §4）。

## 3 方案评估

### 3.1 EEex 记录入队 + 再次入队走「不刷 CLAB 的 join」（不建议）

- **记录是否入过队**本身简单：现有 `Global("gs_npcs_join","LOCALS",1)` 就能当标记，
  或 `EEex_Sprite_Get/SetLocalInt`。
- **难的是「不刷 CLAB 的 join」**：
  - IESDP 只有 `JoinParty()` / `JoinPartyOverride()`（后者 = `MakeGlobalOverride` + `JoinParty`，
    不涉及 CLAB），没有无 CLAB 的加队动作；
  - EEex v1.3.1 Lua API 没有 join 监听 / 跳过 CLAB 的导出函数；`CGameSprite::JoinParty` 只是
    底层方法（EEex loader `function_names.db` 里有地址，如 bg2ee 2.7.3.0 为 `0x14039F800`，
    不同游戏版本地址不同，无 Lua 绑定）；
  - 真要做只能在 `CGameSprite::JoinParty` 或内部 CLAB 处理函数打 EEex 汇编钩子按标记跳过，
    属于逆向工程 + 每版本维护地址，不简单也不稳；
  - 变通（入队前临时把 kit 换成空 CLAB kit，入队后 `AddKit` 还原）也很脏：`JoinParty()` 在
    对话 / 脚本多处直接调用，要先改所有入队入口；`AddKit` 可能抹掉原宗派 HLA；换 kit 期间
    `Kit()` 相关脚本会读到错值。

### 3.2 CLAB 自保护包装（206 免疫，推荐候选；纯资源层，不需要 EEex）

QDMULTI 0.10 / ADD_KIT_EX（subtledoctor、argent77）的成熟做法：

1. 给每个要防重入的 CLAB 表项 **S**（如 `Q6QS000`）建一个**不在任何 CLAB 里**的辅助法术 **H**：
   - H 只放一条效果：opcode **206 Protection from Spell**，target=self，timing=9，
     resource = `S`。
2. 原表项 **S** 改成只做两件事（opcode 146，对自己 Cast instantly）：
   - 施放 H（给自己上「对 S 免疫」）；
   - 施放 T：新建子法术，装原 S 的全部效果。
3. **为什么必须把原效果挪进 T**：离队清理按 parent resource 匹配 CLAB 表项；若原效果还挂在
   S 名下，离队时被清掉、重入又被 206 挡住，会直接丢效果。挪到不在 CLAB 的 T 后，效果
   parent = T（离队不清），重入时 S 被 206 挡住不会重复。
4. 社区踩过的坑：206 不能直接写在 CLAB 表项 S 里——它自己的 parent resource 也是 S，
   离队会被一起清掉，必须由不在 CLAB 的二级法术来放。

注意 / 待处理细节：

- **同一表项多列复用**（`CLABQ6DZ` 的 `AP_q6dz003` 在奇数级反复出现、`CLABQ6ZS` 的
  `GA_Q6ZSS1` 反复出现等）：如果设计上每级都要再叠一次，不能只按法术名做一把 206；
  要像 ADD_KIT_EX 那样按 CLAB 列各生成唯一包装名（每列独立免疫），升级正常叠、重入不重复。
- **GA_ 表项**（引擎走「给天生能力」而非施法）是否会重复待验证；若会，可改成 AP_ 包装 +
  内部 opcode 171（同 ADD_KIT_EX 对 GA_ 的处理）。
- 影响面：改 CLAB 会影响所有使用该 kit 的角色（包括玩家自建的 qin06 角色），不只是
  gsConfigIA 定制的 NPC。
- 这是给第三方 mod（qin06 系列）的资源打补丁，需决定是放进 gsConfigIA 的升级单元，还是另做。

## 4 待决事项 / 下一步

1. **先实测确认**：用一名 qin06 队员离队→再入队，记录特殊能力栏多了什么、法术位多了几格、
   哪些属性/加成变了；确定要包哪些表项（可能先拿 `qin06qs` 凯东 + `AP_Q6QS000` 试）。
2. **范围**：只处理 gsConfigIA 的 NPC，还是全部 5 个 qin06 kit（含玩家自建角色）？
3. **逐列表项**：核对所有「同一法术多列出现」的 CLAB 表项，决定按列包装的范围。
4. **GA_ 表项**：验证重入是否重复；决定是否转成 171 包装。
5. **验证计划**（实装后）：新开档首次入队 / 离队再入队 / 升级逐级 / 旧档兼容；
   确认重复消失且首次入队的能力、法术位、被动不丢。

## 5 参考

- 本地：`override\CLABQ6QS.2DA`、`CLABQ6XD.2DA`、`CLABQ6ZS.2DA`、`CLABQ6DZ.2DA`；
  `override\q6qs000.spl` / `q6zs000.spl` / `q6dz000.spl` / `q6xd00.spl`；
  gsConfigIA `baf/c_npc_join.baf`、`lib/c_npcs.tph`、`docs/npc-customization.md`。
- QDMULTI 讨论帖（CLAB 重入叠加、206 二级法术技巧）：
  https://forums.beamdog.com/discussion/59743/tool-qdmulti-a-library-for-multiclass-kits/p7
- Beamdog 2.5 CLAB 清理不彻底（kjeron）：
  https://forums.beamdog.com/discussion/72903/joinable-npcs-and-kit-ability-tables-changed-in-2-5
- ADD_KIT_EX 实现（`a7#add_kit_ex#ensure_qdmc_spl` 等）：
  https://github.com/Argent77/A7-MultiKits
