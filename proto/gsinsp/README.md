# 属性 / 免疫多窗口查看器（gsInspectorProto 原型暂存区）

本目录是 `gsConfigIA` 仓库里的**临时原型暂存区**，与正式组件完全隔离：

- 不修改 `gsConfigIA.tp2`、`components/upgrade.tpa`、`u013_20261231.tpa`、`M_GSDSP.lua` 等任何已有文件。
- 不写 `dialog.tlk`（Lua 文案走 `tra → 构建期生成语言 Lua`，WeiDU `setup.tra` 只用于安装器组件名）。
- 不打原生汇编钩子、不硬编码游戏版本地址，只调用 EEex Lua API 读属性与免疫列表，零外部美术资源（纯 `.menu` `fill` 背景 + 原版 `GUISCRP` 滚动条）。
- 独立 WeiDU mod 目录 `gsinsp_proto/`，安装/卸载为独立 WeiDU 条目，不触发 gsConfigIA 的 marker / `gs_upgrade_install`。

## 交互行为（已确认的需求）

- 鼠标指向**活着的生物**按一下 **V**（默认键）：在鼠标附近弹出一个独立窗口。
  - 鼠标下没有生物或不是生物：不响应。
  - 该生物窗口已开着：不重复开，只把已有窗口提到最前。
- 每个窗口可拖动标题栏移动（`.menu` `handle` + `actionDrag` 读 `motionX/motionY`，出屏自动夹取），点右上角「关闭」按钮关闭。
- 最多同时开 **8** 个窗口（`GSINSP1`..`GSINSP8` 槽位池）；开满后再按 V 在屏幕提示一句上限提示（1.5 秒冷却）。
- 数据每 **0.5 秒**节流刷新一次（法术名带缓存，不重复读 SPL 资源）。
- **目标死亡或离开当前区域时自动关闭对应窗口**（死亡判定走 `EEex_GameObject_IsSpriteID(id, false)`，离场判定比对当前区域 resref）。
- **读档 / 退出到主菜单时全部关闭**：沿用 `M_GSQC.lua` 的安全做法——`EEex_GameState_AddDestroyedListener` 里只清 Lua 槽位状态，`GameState_AddInitializedListener` 里再统一 `Infinity_PopMenu` 清扫引擎菜单栈。F5 重载 UI 后自动重载菜单并恢复仍开着的窗口。
- 不按 V、无窗口打开时**没有任何每帧回调开销**（窗口 tick 挂在各自菜单的 `enabled` label 上，关闭菜单即不再执行）。
- 可选改键：在游戏 `Baldur.lua` 里写 `SetPrivateProfileString('gsInspector','InspectKey','x')`，键名为 `EEex_Key_GetFromName` 识别的名字（默认 `"v"`），重新进存档生效。默认不建议动。

## 目录结构

```
proto/gsinsp/
├── README.md                 # 本说明
├── build_gsinsp.py           # 生成 i18n Lua 和 8 槽 GSINSP.menu（支持 --check 同步校验）
├── test_gsinsp.lua           # 离线单测（Lua 5.2 与 LuaJIT 5.1 双兼容）
├── verify_install.py         # WeiDU 安装→核对→卸载→还原脚本（绝不启动游戏）
├── lang/
│   ├── ui_keys.tsv           # id \t key \t args（args 与 %s/%d 个数一致）
│   ├── schinese/ui.tra       # 中文源文案（@id 只是条目 ID，不进 tlk）
│   └── english/ui.tra        # 英文源文案（未知语言回退英文）
└── gsinsp_proto/             # 自包含 WeiDU mod 目录（拷到游戏根目录即可安装）
    ├── gsinsp_proto.tp2      # 1 个组件，只 COPY 4 个文件到 override/，无 SAY / STRING_SET
    ├── lang/{zh_CN,en_US}/setup.tra
    ├── lua/
    │   ├── M_GSINSP.lua      # 主模块（手写维护）
    │   ├── M_GSINSPZH.lua    # 生成产物（勿手改）
    │   └── M_GSINSPEN.lua    # 生成产物（勿手改）
    └── menu/GSINSP.menu      # 生成产物（勿手改）
```

## 构建与离线测试

工作区 Python 解释器用绝对路径（Windows 商店占位符不可用）：

```powershell
$py = 'C:\Users\robov\miniconda3\python.exe'
$proto = 'C:\robovoid\tools\ni_test\gsConfigIA\proto\gsinsp'

& $py "$proto\build_gsinsp.py"
& $py "$proto\build_gsinsp.py" --check

# 语法与双运行时单测
& 'C:\tools\lua-5.2.4_Win64_bin\luac52.exe' -p "$proto\gsinsp_proto\lua\M_GSINSP.lua"
& 'C:\tools\lua-5.2.4_Win64_bin\lua52.exe' "$proto\test_gsinsp.lua"
Set-Location 'C:\robovoid\tools\ni_test\scripts\luajit-host'
dotnet run --no-build -- "$proto\test_gsinsp.lua"
```

## 安装验证（不启动游戏）

```powershell
& $py "$proto\verify_install.py" --game-dir "C:\robovoid\tools\bgt\Baldur's Gate II Enhanced Edition"
```

脚本流程：确认游戏未运行且目标文件名不冲突 → 记录 markers / `WeiDU.log` / 根目录文件清单快照 → 拷贝 `gsinsp_proto` 进游戏目录并安装组件 0 → 核对 4 个文件哈希与 `WeiDU.log` 新增条目、确认 gsConfigIA marker 不变 → 卸载组件 0 → 清理临时安装器与备份目录并还原 `WeiDU.log`/`WeiDU_bak.log` → 断言游戏目录恢复原状。

### 手动安装试玩（留给确认后/需要时）

如需在游戏里看实际效果，把 `gsinsp_proto/` 拷进游戏根目录，连同任意 WeiDU 25100 安装器副本改名为 `Setup-gsinsp_proto.exe` 放游戏根目录，运行 `Setup-gsinsp_proto.exe --language 0 --force-install-list 0`，用 `InfinityLoader.exe` 启动游戏即可。测完用 `Setup-gsinsp_proto.exe --force-uninstall-list 0` 干净卸载。
**注意**：试玩期间 `override/M_GSINSP*.lua` 会被 EEex 自动加载；测完不玩时及时卸载，避免影响后续专门测试 `u013` 其它功能。

## 文案与映射表扩展

1. 在 `lang/ui_keys.tsv` 加一行 `id \t key \t args`，在两个 `ui.tra` 里加同名 `@id` 文本（ID 只作生成期对齐）。
2. 增加 opcode 中文/英文免疫名：加 `op.<编号>` 行，ID 用 `1000 + 编号`，重跑 `build_gsinsp.py` 即可同时进入 `GSINSP_OPCODE_IDS` 和语言表。
3. 没有收录的免疫 opcode 不会丢失，会按 `OP#编号` 显示；纯颜色/发光/文字类 opcode 在 `M_GSINSP.lua` 的 `SKIP_OPCODES` 里排除。

## 合并进正式版的路径（待 u013 其它功能测完确认后）

1. 若游戏里曾手动装过原型，先 WeiDU 卸载 `gsinsp_proto`，保证 `override/` 文件归属干净移交。
2. 把 `M_GSINSP.lua`、`M_GSINSPZH.lua`、`M_GSINSPEN.lua` 移到 `gsConfigIA/lua/`（或沿用 `gscs` 子目录模式），`GSINSP.menu` 一并放入。
3. 新建 `components/upgrade/u014_YYYYMMDD.tpa`（不要改已发布/已测的 `u013`）：内含 EEex 检测（注意本整合包 EEex 脚本在根目录 `EEex_scripts/`，门条件宜查 `EEex.dll` 或 `InfinityLoader.ini` 而非仅 `override/EEex_Sprite.lua`）并 `COPY` 这 4 个文件。
4. 在 `components/upgrade.tpa` 的 `INCLUDE` 和 `ACTION_FOR_EACH` 清单注册 `u014_YYYYMMDD`，并在 `gsConfigIA.tp2` 末尾追加一个新的 `BEGIN` 调 `gs_upgrade_install`。
5. 更新 `README.md`、`docs/update-notes.md` 和新建 `docs/` 说明页；安装新组件做正式进游戏验收；删除本 `proto/gsinsp/` 暂存区。

## 参考与许可

- 武器附魔门槛与物理/效果免疫的展示思路参考了 BG2RadarOverlay 的字段用法（项目为 MIT License，`Copyright (c) 2022 Aleksandra Lukianchenko`），Lua 实现为独立重写；未使用雷达任何图片、字体或二进制资源。
- 拖动 handle、`fill` 背景、销毁/初始化两阶段清栈、i18n 构建期生成等模式分别来自 EEex 自带 `B3EffMen`、本仓库 `GSQC`/`M_GSQC.lua`、buffbot 与 gsCombatStats 的现有实现。
