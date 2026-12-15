# 《浮云宗：像素斗法录》

基于 **Godot 4.7** 构建的中式水墨像素修仙宗门策略斗法 RPG。以 40 色中国水墨限定调色板与松烟青墨宣纸 9-Slice 界面为基底，围绕「测灵根问道 — 九州大地图游历 — 山门炼丹与灵脉聚灵 — 五大古阵实时斗法 — 境界破境」构建原生修仙闭环。

## 核心修仙系统

- **3 步问道玉简**：测五行灵根（金/木/水/火/土，真实影响剑道、气血、灵力回复、符法与承伤）、择六大传承道脉、定掌门道号与立绘。
- **九州仙域、昼夜天时与奇遇**：
  - **浮云山门四堂建设**：收徒堂、炼丹阁（炼制回春/清心/聚气/天劫护脉/九转还魂丹）、聚灵大阵（每日自动聚灵产出与战场初始灵力加成）、传功堂、护山剑冢与护山灵泉。
  - **青云坊市 / 霜华仙城**：珍宝阁购宝与出售灵材，除魔悬赏榜接取悬赏。
  - **落霞灵脉**：清剿盘踞妖邪后可布设护脉符阵，每日自动聚灵产出灵石与修为。
  - **行军奇遇玉简与天时**：晨/午/暮/夜天时轮转（夜间灵材额外掉落），行军途中有概率触发上古剑冢残碑、灵泉秘眼等九州奇遇。
- **五大本命法位与祭炼温养**：本命飞剑、护道阵盘、仙衣道袍、护法灵兽、镇魂符宝 5 槽对称配置，支持消耗灵石与灵材温养至 `+5重`。
- **破境台与九霄天劫渡劫**：攒满修为即可冲击练气、筑基、金丹、元婴、化神九大境界；跨越大境界需引动九霄天劫渡劫（支持天劫护脉丹与劫火保底机制）；搭配剑道、体道、符道、阵道 8 门核心功法与宗门五阶晋升星图。
- **五大修仙古阵、宗门灵力池与掌门绝技**：战前择定玄龟守元阵、青莲剑阵、八卦两仪阵、五行散灵阵、破军锥锋阵；战中自然聚灵并可通过攻击/击杀充能至宗门灵力池，催动万剑齐发、玄龟固阵、五行天雷三大神通，亦可释放掌门本命绝技（青锋破月斩 / 碧霄贯虹剑）迎战黑水玄蛟与上古剑傀儡。

## 目录结构

- `godot_project/`：Godot 4.7 游戏工程源码与资产
  - `scripts/autoload/`：`GameState`、`InkTheme`、`PixelArtGen`、`AudioMgr`
  - `scripts/ui/`：主菜单、问道玉简、御敌战书、四大管理玉简弹窗
  - `scripts/world/`：九州大地图与据点交互
  - `scripts/battle/`：实时阵法斗法战场与水墨渲染画布
  - `assets/raw/` 与 `assets/pixel/`：原生水墨画稿与 40 色像素化资产
  - `tools/`：`pixelize_pipeline.py`（像素量化管线）与 `build_ink_visuals.py`（9-Slice UI 皮肤生成）
- `docs/audit_screens/`：实机截图验收记录
- `PROJECT_RULES.md`：UI 文案与布局规范

## 运行与测试

```powershell
# 运行游戏
Godot_v4.7.2-stable_win64_console.exe --path godot_project

# 无头深度冒烟测试
Godot_v4.7.2-stable_win64_console.exe --headless --path godot_project --script res://scripts/smoke_test.gd

# 实机截图采集
Godot_v4.7.2-stable_win64_console.exe --path godot_project --script res://scripts/capture_ui_audit.gd
```

## 实机画面

| 主菜单 | 问道玉简 | 九州大地图 |
|---|---|---|
| ![主菜单](docs/audit_screens/01_title.png) | ![问道玉简](docs/audit_screens/02_creation.png) | ![九州大地图](docs/audit_screens/03_world_map.png) |

| 山门炼丹房 | 本命法位与乾坤袋 | 实机古阵斗法 |
|---|---|---|
| ![山门炼丹房](docs/audit_screens/04_sect_hall.png) | ![本命法位](docs/audit_screens/06_modal_items.png) | ![实机古阵斗法](docs/audit_screens/09_battle_combat.png) |
