@echo off
rem ============================================================================
rem gsConfigIA 卸载钩子（由 tp2 的 AT_UNINSTALL 调用）
rem
rem WeiDU 重装组件时会先"卸载旧的"，把上次的 COPY/PATCH 回滚；
rem 回滚完如果标记还在，下一次安装就会误判"已经装过"而跳过 —— 所以要在
rem 回滚阶段把标记一起清掉，让重装从干净状态全量执行。
rem
rem 参数：base = 清基础标记；upgrade = 清全部升级单元标记。
rem 命令的工作目录是游戏目录（WeiDU 的约定），所以用相对路径。
rem ============================================================================

if /i "%~1"=="base" (
  del /q "_gsmods_external\gsConfigIA_markers\base.mrk" 2>nul
  exit /b 0
)
if /i "%~1"=="upgrade" (
  del /q "_gsmods_external\gsConfigIA_markers\upgrade.*.mrk" 2>nul
  exit /b 0
)
