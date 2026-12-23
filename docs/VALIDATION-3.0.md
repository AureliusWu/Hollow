# 第一案 3.0.0：本地候选验收（2026-12-22）

开发基线为 `release/hollow-3.0` 的 `30df6f36`，正式 2.0 与原工作目录未改动。3.0 基线已包含邮政所和「回铃」调查，本轮修复的是玩家记录的保全。这里记录的是源码候选验证，并非已发布的新安装包。

## 修复与复现

1. 在**一次性测试目录**准备损坏的主记录和损坏的上一份备份，让游戏加载这一档。此前读档警告被当成写盘失败，未取得任何新线索，退出前的自动重试也会写入空白档。针对旧行为增加测试后，实际得到六项失败，包括现场文件内容被替换。
2. 现在只读警告不会触发菜单写入重试、返回标题或退出时的自动写入。仅余损坏的回滚文件、缺主记录时同样会显示警告。
3. 如果继续调查并真正取得新线索，在写新档前为每个损坏的已提交文件留存逐字节校验的 `.damaged-…` 副本，不覆盖同名不符的文件。保全失败时保留磁盘原件、内存新线索和重试入口。有效备份优先恢复、旧版本迁移和明确重开仍按原规则处理。保全不等于恢复损坏内容。

## 本次实测

- Windows，Godot Standard `4.7.2.stable.official.ed1daf0bf`。在独立 APPDATA 中导入本地候选，未对玩家存档造故障。未下载额外依赖。
- 文件系统与游戏场景：`PERSISTENCE_OK: 77`。覆盖写入/回滚失败、旧档迁移、损坏通知、无新线索离开、首次新进度、保全冲突、修复后重试，以及缺主文件的损坏档。
- 共通过 19 个既有测试入口（含上述 persistence）：smoke、case01、exploration、player_ux、school、inquiry、title、capture_studio、darkroom、exhibits、fieldcraft、sound、lines_logic、callback、post_office、continuity、places、release。另通过导出材质校验（16 个着色器、23 种表面组合、2 种文字组合）。这些为 headless 回归，不据此声称画质或帧率。
- 独立检查真实退出路径：四个损坏文件退出前后内容哈希一致；合法备份能恢复，取得首条新线索时四个损坏文件均在保全副本中保留原字节。
- 本轮没有重新导出 Windows EXE/MSI，没有重跑两种结局的完整图形通关，也没有发布、合并或替换正式版。在本机 GTX 1660 SUPER 上，官方 Windows 编辑器二进制的默认 Vulkan Forward+ 启动复现了 `0xC0000374`；不是只在截帧时发生。同机改用 OpenGL Compatibility，游戏实际标题入口连续输出 15 帧 1280×720 并正常退出；目视可见题图和五个菜单项。本候选没有修复默认 Vulkan 的已知问题，试玩脚本显式改走 OpenGL 兼容渲染，不改系统驱动或正式版全局设置。

## 在本机重跑

首次检出用 Godot 编辑器完成导入。双击 Windows 的 `tools/play_candidate.cmd` 可用 OpenGL 兼容渲染试玩；试玩存档独立于正式记录。测试可在另一个专用 APPDATA 下运行：

```powershell
$env:APPDATA = Join-Path $PWD 'build/rc-qa/profile'
New-Item -ItemType Directory -Force $env:APPDATA | Out-Null
$godot = "$env:LOCALAPPDATA/Programs/Godot/4.7.2-Standard/Godot_v4.7.2-stable_win64_console.exe"
& $godot --headless --editor --path . --import
& $godot --headless --path . --fixed-fps 60 --script res://tests/persistence.gd
```

不要将损坏样本写进真实玩家存档。Windows 发行流程与已知的官方引擎并发着色器问题见 [WINDOWS.md](WINDOWS.md)。
