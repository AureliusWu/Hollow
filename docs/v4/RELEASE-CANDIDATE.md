# 旧梦乡 4.0.0 本地开发候选｜屋檐下的第二声铃

启动 `tools/play_candidate.cmd`，在标题选「番外｜屋檐下的第二声铃」。先拿起小卖部雨棚下挂着的登记夹，走进旧街广播站、邮政所查两份原件，再回屋檐下交回单。原画面、第一案按钮和存档结构继续保留，新增的独立附卷没有强制前置。

- 来源：本地 3.0 候选 3c653c9；未合并 main、未发布 GitHub/Steam，公开 2.0 未更新。
- 引擎与目标：当地已有 Godot 4.7.2 Standard、Windows x64、OpenGL Compatibility，不下载付费插件或外部素材。工程版本号 4.0.0 不代表发行审核。
- 操作：WASD/鼠标转身；面向原件按 E、F 或点左键，再主动翻面调查；J 随身夹，Esc 暂停。旧案其他功能键请看仓库 README。
- 进度：三份应可任意顺序调查；主张与两份引用分开选择，错误可以反复填写或重读原件；全卷归档后可回看或单独重新走访。本卷只用 `user://second-bell-v1.cfg` 与其备份，不调用老案的存档或迁移。
- 音画：2.40 秒檐下试音、4.40 秒室内监听，两段单声道原创程序合成。文字提供等价时序；招领没有配音。自制可动磁带机/纸夹，程序建模，及一张原创号筒插画，展示于屋檐证据页。
- 详细过程与出处：[学习卡](LEARNING.md)、[案件设计来源](DESIGN-SOURCES.md)、[音轨说明](SECOND-BELL-AUDIO.md)、[插图溯源](eaves_horn_card_provenance.md)。
- 导出说明：本机候选可用已装引擎；项目启动器隔离原案玩家资料。独立裸机 EXE / MSI、Steam 上传和第三方真人盲测不在这次交付范围。不要用旧正式 EXE 改名冒充新二进制。

### 可重复验收

引擎导入完成后，工作目录为工程根，运行 `Godot --headless --path . --script res://tests/<用例>.gd`。用例：`second_bell_record` （异常磁盘/备份/当前证据）、`second_bell_deck_contract`（实体与枢轴）、`second_bell_scene`（真实场景/射线、使用可信的定位夹具，不冒充走图）；旧案 `smoke`、`case01`、`persistence`、`title`、`continuity`、`release`。请用临时的独立 APPDATA。可视端到端走图与这些结果分开记录。

实测结论与试包哈希见 [QA.md](QA.md)。