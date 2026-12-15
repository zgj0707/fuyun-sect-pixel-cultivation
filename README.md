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
- **破境台、三档天劫渡劫与四大道脉 12 节点悟道盘**：攒满修为即可冲击练气、筑基、金丹、元婴、化神九大境界；跨越大境界提供人道、地道、天道三档渡劫抉择（支持天劫护脉丹与劫火保底机制）；四大道脉 × 3 阶共 12 门 52 级深度功法（含前置解锁、灵石/修为/悟道残页消耗、流派道韵共鸣与重修洗点）。
- **宗门传承与师徒谱系树**：开局拥有亲传弟子，可寻访灵童拜入掌门或二代弟子门下形成再传谱系，支持师尊灌顶传功反哺悟道点，并可晋升宗门大殿品阶（练气宗门 → 筑基宗门 → 金丹宗门 → 元婴圣地）。
- **红颜阁与双修仙缘**：4 位专属水墨像素立绘红颜（苏清璃、云芷、林晚照、白夭夭），支持结缘、每日双修吐纳、赠礼提升好感品阶、主护道常驻光环以及战场 `[G]` 同心援护绝学。
- **镇妖古塔（Rogue 爬塔）**：9 层 3 重天分支节点（妖阵死斗、魔道精英、古修奇遇、灵泉休整、3 大守关妖王），6 种实时战场环境法则词条，战后三选一 18 种可叠加天道赐福，撤离或通关带回大量悟道残页与同心玉佩反哺宗门。
- **修仙剧情剧场与仙缘分支**：内置 8 段完整古风修仙剧场（《浮云残灯》等 4 章主线里程碑 + 苏清璃/云芷/林晚照/白夭夭 4 位红颜专属仙缘），含水墨像素剧情背景与守山老祖/赤阳少主立绘、左右对称高亮演播与修仙抉择奖励，可在红颜阁与仙途录随时重温。
- **动态运镜、全实体像素特效与古风牌匾按键**：战前与战中均可随时一键切换玄龟守元阵、青莲剑阵、八卦两仪阵、五行散灵阵、破军锥锋阵（触发地面八卦法印收缩展开变阵演出）；飞剑、火符、玄龟灵盾防御、月牙剑气、天劫紫雷与仙莲绽放全部采用 Codex 水墨像素精灵贴图渲染，UI 全量替换为 6 套古风雕花牌匾 9-Slice 实体按键。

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
| ![宗门师徒谱系](docs/audit_screens/10_sect_lineage.png) | ![红颜阁](docs/audit_screens/11_beauty_hall.png) | ![四大道脉悟道盘](docs/audit_screens/12_skill_tree.png) |
| ![镇妖古塔分支](docs/audit_screens/13_tower_map.png) | ![天道赐福三选一](docs/audit_screens/14_tower_blessing.png) | ![古塔妖虎战](docs/audit_screens/15_tower_battle.png) |
| ![开宗序章剧场](docs/audit_screens/16_story_prologue.png) | ![红颜仙缘抉择](docs/audit_screens/17_story_beauty.png) | ![运镜炫光绝技](docs/audit_screens/18_battle_cinematic.png) |
