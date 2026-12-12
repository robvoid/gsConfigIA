# gsConfigIA 架构

在 Improved Anvil（IA）环境上叠加自定义修改的 mod。核心诉求：**前置 mod 装好之后，
后续版本可以只跑一次安装器完成增量更新，不用卸载玩家已有的 mod**。

## 两层结构

| 组件 | 作用 | 安装条件 | 状态标记 |
|---|---|---|---|
| 1 基础修改 | 一次性铺底（系统 / 关卡 / NPC / 法术物品职业） | 已装 IA + 已装 gsCombatStats | `_gsmods_external/gsConfigIA_markers/base.mrk` |
| 2 增量升级 | 之后每版追加的新内容，按单元逐条应用 | 已完成基础修改 | 每单元一个 `upgrade.<unit>.mrk` |

两个组件都带 `NO_LOG_RECORD`（见下文「为什么」）。

## 目录

```
gsConfigIA/
├── gsConfigIA.tp2          # 入口：两个组件 + 前置条件
├── lib/
│   ├── _core.tph           # 标记读写 + 单元调度（gs_marker_* / gs_apply_unit）
│   └── blank.mrk           # 标记源文件（空文件）
├── components/
│   ├── base.tpa            # 基础编排：查 base.mrk，按顺序跑四个单元
│   ├── base/
│   │   ├── a_system.tpa            # a. 游戏系统（dialog.tlk / 字体 / InfinityUI 图鉴）
│   │   ├── b_areas.tpa             # b. 关卡（遭遇 / 奖励 / 战斗）
│   │   ├── c_npcs.tpa              # c. NPC（基础职业 / 属性）
│   │   └── d_spells_items_kits.tpa # d. 法术 / 物品 / 职业
│   ├── upgrade.tpa         # 升级编排：按清单跑 upgrade/ 下的单元
│   └── upgrade/
│       ├── _TEMPLATE.tpa   # 新单元模板（不在清单里，不会被安装）
│       └── u001_placeholder.tpa
├── lang/schinese/{setup,game}.tra
├── font/ lua/ dlg/ baf/ spl/ itm/ cre/ eff/ 2da/ ui/   # 资源目录
└── docs/architecture.md
```

## 标记协议

标记是 `_gsmods_external/gsConfigIA_markers/` 下的空文本文件，只看文件名：

```
<游戏目录>/_gsmods_external/gsConfigIA_markers/
├── base.mrk                 # 基础部分整块完成（升级组件的安装条件）
└── upgrade.u001_placeholder.mrk   # 每个升级单元一个
```

- 基础部分只有一个标记：a/b/c/d 只是源码分块，装的时候整块执行、整块记一个 `base.mrk`。
- 升级单元各自一个标记，装过的跳过。
- 放在 `_gsmods_external`（与其它 mod 的工作目录同级）而不是 `gsConfigIA/` 里：换 mod 版本、删掉旧 mod 目录再解压，标记都还在。
- 想强制重做：删掉对应 `.mrk`（或整个 `_gsmods_external/gsConfigIA_markers/`）。注意**重跑不是幂等的**，
  已应用过的定点补丁再叠一次可能出错，只在明确知道后果时这么做。
- 判断逻辑集中在 `lib/_core.tph`；基础组件的唯一标记在 `components/base.tpa` 里直接查/写。

## 安装 / 升级流程

**首次**

1. 装好全部前置：IA、gsCombatStats 以及其它玩家自己的 mod（gsConfigIA 要排在最后）。
2. 运行 `Setup-gsConfigIA.exe`，选「基础修改」→ 四个子文件依次执行，最后写 `base.mrk`。
3. 同一轮里可以顺手选「增量升级」，把当前版本已有的升级单元也装上。

**以后每个版本**

1. 把新版 `gsConfigIA/` 覆盖到游戏目录（保留 `_gsmods_external/gsConfigIA_markers/` 不动）。
2. 运行 `Setup-gsConfigIA.exe`，选「增量升级」即可；也可以在菜单里两个都选——
   基础组件看到 `base.mrk` 会直接跳过，升级组件只跑新单元。
3. 已完成的单元按标记跳过，不会再动玩家已经装好的文件。

## 为什么用 NO_LOG_RECORD

普通组件重装时，WeiDU 会先卸载再安装，卸载会把上次的改动**回滚**；这时标记还在，
单元又跳过，结果就是「内容没了、标记还在」。所以这两个组件都不进 `weidu.log`：
WeiDU 不会卸载它们，重跑安装只做「没标记的单元」，标记是唯一状态源。

代价：

- `weidu.log` 里看不到 gsConfigIA，WeiDU 也无法单独卸载它；要彻底回退只能重装前置 mod /
  还原备份。
- 组件菜单里它永远显示「未安装」，每次都靠标记自我跳过，这是预期行为。

## 新增内容

**升级单元（推荐）**

1. 复制 `components/upgrade/_TEMPLATE.tpa` 为 `uNNN_<名字>.tpa`，函数名与文件同名。
2. 在 `components/upgrade.tpa` 的 `INCLUDE` 与 `ACTION_FOR_EACH` 清单里各加一行
   （顺序即执行顺序）。
3. 发布后**不要改这个文件**：要修正/补偿就再新建一个单元。

**基础单元**

只有在还没发布、标记尚未产生时才改 `components/base/*.tpa`。基础部分一旦发布就视为冻结；
后续所有演化都走升级单元。

## 已知边界

- 当前四个基础单元与 `u001_placeholder` 都是占位（只打印一行）。如果在填入正式内容之前
  先装过一次，标记已经写下；正式填内容前请先删掉 `_gsmods_external/gsConfigIA_markers/` 再装，
  否则对应单元会被整块跳过。
- IA 判定用 `MOD_IS_INSTALLED ~ImprovedAnvil\Setup-ImprovedAnvil.tp2~ 0`，依赖 tp2 的相对路径；
  如果 IA 换了目录名/安装器名，需要同步改 `gsConfigIA.tp2`。
- gsCombatStats 判定用 `FILE_EXISTS_IN_GAME ~M_GSCS.lua~`（override 里的核心 Lua）。
- WeiDU 退出码不可信：验证看 `SETUP-GSCONFIGIA.DEBUG` 里的 `[gsConfigIA]` 行与
  `_gsmods_external/gsConfigIA_markers/` 产物，必要时再用 `ni` 校验资源。
- 标记是「做过」的记录，不记录「当前是否仍然有效」；其它 mod 后来覆盖了同一资源时，
  需要用新的升级单元重新打补丁，而不是删标记。