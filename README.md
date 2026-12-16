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
- **2.5D 透视阵法与动态运镜、全实体像素特效**：地面八卦阵法法印采用 2.5D 俯仰透视变形与变阵收缩展开演出，战前与战中随时切换五大古阵；飞剑、火符、玄龟灵盾防御、月牙剑气、天劫紫雷与仙莲绽放全部采用 Codex 水墨像素精灵贴图渲染，并支持高/中/省电三档画质与粒子控制。
- **城池立绘、御风入城与立即灵阵传送**：浮云山门、青云坊市、落霞灵脉、霜华仙城均配备独立像素化城池实景场景地图；点击远方城池可选择「御风步行前往（抵达自动入城）」或「灵阵传送（消耗 50 灵石立即直达城内）」。
- **独立城内场景地图、建筑地标与右侧快捷导航**：入城后切换为独立城池实景地图（`CityScreen`），城内收徒堂、炼丹阁、宗门建设、护山灵泉、珍宝阁、灵材行、除魔悬赏榜、上古泉眼均以可交互建筑地标形式标注于实景之上，并在屏幕右侧常驻「城内快捷导航」栏与「出城返回九州」入口。
- **专属状态图标与完整中文规范**：为灵石、弟子、道心、修为、气血、灵力、妖煞配备 40 色水墨像素专属图标，大地图与战场 HUD 及神通按键均附挂图标并采用完整规范中文（杜绝随意缩写）。
- **战场技能图标下置、长按详情与左侧可收起弟子栏**：将万剑齐发、玄龟固阵、五行天雷、掌门绝技与红颜同心援护 5 大技能统一配备 32×32 水墨像素专属图标迁移至屏幕底部居中排布，支持长按 `0.35s` 弹出战法详情浮卡（缺灵力或冷却中亦可查阅）；左侧弟子气血栏支持一键收起/展开简化，释放更大战场视野。
- **全弹窗富文本卡片化重设计与「天命问仙骰」真物理抛掷抽卡**：在 [ink_theme.gd](godot_project/scripts/autoload/ink_theme.gd) 建立彩色品阶徽章、左侧高亮竖条卡片、多色富文本体系及高对比浓墨金色按钮；浮云山门收徒堂内置 [DiceTrayCanvas](godot_project/scripts/ui/dice_tray_canvas.gd) 真物理抛掷玉骰盘，支持 1~5 枚问仙骰抛射、重力弹跳、盘壁碰撞、伪 3D 翻滚、落地水墨波纹与延迟弹性出卡演出。
- **四季灵候、每日波动行情与独立刷怪生态**：大地图实时轮转春夏秋冬四季灵候；青云坊市与霜华仙城每日换日刷新灵材收购行情（紧俏高价/充裕低价/平价）；各妖修敌群拥有独立复活计时器。
- **三阶段红颜养成与 160px 精致立绘**：全角色立绘升格至 160px 像素精细度；红颜解锁大幅提高门槛并新增「初遇相识剧情 -> 高门槛正式结缘 -> 同心大典觉醒盛装立绘」三阶段体验，支持初识常服与道侣盛装自由切换。
- **镇妖古塔深化**：新增「凡劫 / 灵劫 / 天劫」三档难度切换、塔内「妖商秘阁」商店（以塔内灵石购买赐福、镇妖弱化符或疗伤）以及同流派赐福羁绊共鸣（剑魄共鸣 / 金身护塔 / 阵符同辉）。
- **统一宗门设置中心**：整合「玉简存档 / 音效 / 画质 / 模式」四大板块，支持 PC 标准模式（16px）与手机大字模式（19px）一键切换并持久化记忆。
- **个体弟子名册、战功输出占比与职阶晋升体系（v2.0.0）**：将宗门「战阵弟子编队」重塑为个体「弟子列表」，逐一展示头像、天资品阶（蓝/紫/金/红）、境界、个人修为、寿限与战功功勋；战斗实时追踪每位参战弟子的输出占比并据此分配个人修为与功勋，支持凭功勋突破境界（寿元 +40 载）、紫品及以上晋升内门三修、升职外门/内门/护法长老及护山老祖，以及二次确认降级回外门。
- **分层弟子养成与掌门亲传/自动托管体系（v2.1.0）**：外门弟子保留由天资与境界分配的纯攻防血三维；晋升内门后解锁「修为 / 装备 / 功法 / 丹药」四维精养（主兵器/法衣/辅宝三法位、个人双功法修炼、灵丹淬体增寿），并支持收为「掌门亲传（+8%全属性光环、+25%战功、师尊传功、每日自主悟道）」或将其他内门弟子拜入亲传名下实现每日自动穿戴、自动服丹、自动修法与自动破境。
- **弟子分类筛选排序、同系徒孙托管、刷怪生态与古风 BGM（v2.2.0）**：弟子列表新增「亲传弟子 / 长老 / 内门弟子 / 外门弟子」4 分类筛选与天资降序排序；同系流派（剑修/体修/符修）亲传方可收对应内门弟子为徒孙，晋升长老自动出师；大地图扩充 6 个安全距离生态敌群与分级复活（不足 3 群自动加速复活）；内置《浮云问道》《古阵斗法》中式五声音阶古风 BGM 并于设置页开放 BGM/音效双音量滑块；同步备齐 TapTap 商店页图标、宣传横幅与 5 张 1920×1080 实机截图（均已通过 `taptap-cli` 规则校验）。
- **竖排左侧筛选、破境引导、左侧常驻任务栏与新手教程（v2.3.0）**：弟子列表 4 分类筛选移至最左侧竖排书签外边栏；正式导入 `Railway2_unity` 正宗中式古风 MP3（`bgm_silver_courtyard.mp3` 与 `bgm_pipa_classical_cn.mp3`）；修为满时顶部 HUD 亮起金色【可破境】按钮与底部【功法(可破境)】提示一键直达破境台；大地图左上方新增可折叠「宗门待办」常驻任务栏与 5 步水墨新手教程；修复大地图默认暂停问题实现时间自然流动，并为「打坐吐纳」补充功效说明与剩余时辰倒计时；采用 Codex 内置生图工具重制 TapTap 商店横幅与图标并通过校验。
- **无尽镇妖古塔与 Godot H5 出包（v2.4.0）**：镇妖古塔移除 9 层封顶，重构为按需动态生成的无限层无尽模式，每 3 层轮换三大守关妖王 Boss，敌人强度随层数徐徐向上无限增长，支持随时「携宝归宗（结算撤离）」带回全部收益；新增 Godot 4.7 Web（GL Compatibility）H5 导出配置并成功导出 `build/fuyun_h5_v2.4.0.zip`。
- **TapTap H5 激励视频广告接入（v2.5.0）**：新增 `AdMgr` 与 `export_presets.cfg` TapTap 激励视频桥接（广告位 `1065044`），覆盖大地图仙缘赐礼、五骰免费寻仙、灵泉全宗疗伤、战后战利品翻倍、渡劫天道护脉 +20% 与红颜双修重置 6 大痛点激励点，含每日限额与跨日清空。
- **骑砍向留存、经济循环与大地图生态改造（v2.6.0）**：基于 10 天实机无头模拟诊断（[playtest_mb_report.md](docs/playtest_mb_report.md)），修复战斗战利品假掉落使其真实入袋并在结算弹窗展示；新增 4 种区域特产与四地差异化“今日商路行情”跨城跑商系统；实装按弟子职级计算的每日维护费与灵脉产销循环；封堵原悬赏重领漏洞并增加跨日刷新；升级大地图敌军三态追逃 AI（强敌追击/弱敌溃逃/超距返航）与左侧任务链一键领奖。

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
| ![城池步行与灵阵传送](docs/audit_screens/19_city_travel_confirm.png) | ![青云坊市与每日行情](docs/audit_screens/20_city_qingyun_market.png) | ![红颜盛装觉醒](docs/audit_screens/22_beauty_bonded.png) |
| ![浮云山门城内场景](docs/audit_screens/23_city_scene_fuyun.png) | ![青云坊市城内场景](docs/audit_screens/24_city_scene_qingyun.png) | ![城内灵材行行情](docs/audit_screens/25_city_market_modal.png) |
| ![弟子列表与战功晋升](docs/audit_screens/31_sect_disciple_roster.png) | ![真物理问仙骰翻滚](docs/audit_screens/30_city_recruit_rolling.png) | ![问仙骰出卡演出](docs/audit_screens/29_city_recruit_card_reveal.png) |
| ![战斗底部技能与左侧弟子栏](docs/audit_screens/15_tower_battle.png) | ![长按技能详情与收起弟子栏](docs/audit_screens/26_battle_skill_detail_collapsed.png) | ![统一宗门设置中心](docs/audit_screens/21_settings_hub.png) |
| ![卡片化宗门建设](docs/audit_screens/27_city_halls_redesigned.png) | ![天命问仙骰盘](docs/audit_screens/28_city_recruit_dice.png) | ![真物理玉骰翻滚](docs/audit_screens/30_city_recruit_rolling.png) |
| ![金品天骄出卡揭晓](docs/audit_screens/29_city_recruit_card_reveal.png) | ![外门三维资质卡片](docs/audit_screens/33_outer_disciple_stats.png) | ![内门四维精养与亲传托管](docs/audit_screens/32_inner_disciple_cultivation.png) |
| ![弟子四分类筛选与同系徒孙](docs/audit_screens/34_sect_roster_filtered.png) | ![古风BGM与双音量滑块](docs/audit_screens/35_settings_audio_sliders.png) | ![TapTap商店宣传横幅](docs/store_assets/header_banner_1920x1080.png) |
| ![可破境引导与左侧常驻任务栏](docs/audit_screens/36_world_quest_tracker_breakthrough.png) | ![五步水墨新手教程](docs/audit_screens/37_beginner_tutorial.png) | ![TapTap商店应用图标](docs/store_assets/icon_512x512.png) |
