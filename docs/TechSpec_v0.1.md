# 《浮云宗：像素斗法录》Demo v0.1 功能实现规格书 (Tech Spec)

> **适用引擎**：Unity 2D (URP) / 通用 2D 游戏引擎  
> **画面建议**：横屏 16:9（兼顾大地图多线视野与 2D 团战阵型调度）  
> **实现目标**：跑通“大地图 RTwP 行军 → 派遣小队猎妖 → 传音符告急驰援 → 2D 实时阵法团战 → 透明诊断复盘”完整最小闭环。

## 一、 工程目录与架构分层
采用 **数据驱动（Config） + 状态机（FSM） + 全局事件总线（EventBus）** 的轻量化架构，严格解耦“大地图世界层”与“实时战斗层”。

## 二、 核心数据结构设计
- `UnitConfig`：弟子/妖兽属性与兵种树（`unitId`, `name`, `role`, `tier`, `maxHp`, `atk`, `def`, `attackRange`, `moveSpeed`, `attackInterval`, `weeklyWage`, `nextTierId`, `upgradeCost`）
- `SquadData`：统一管理主角主力队与外派猎妖/守矿小队
- `FormationConfig`：阵法修正与站位偏移（`formationId`, `name`, `cooldown`, `atkSpeedMod`, `armorPenMod`, `damageTakenMod`, `moveSpeedMod`）

## 三、 五大核心模块功能实现逻辑
1. **大地图 RTwP 与天象系统**（WorldTimeSystem + 血月潮汐）
2. **2D 实时战斗**（单位 FSM、阵法动态站位、实时战令与集火、士气条与妖兽 Boss 12s/1.8s 红圈预警及玄龟完美格挡）
3. **小队派遣与“传音符救场”闭环**
4. **动态坊市跑商与经济维持**
5. **首屏 15 秒冲突与“透明诊断复盘”**（5 项埋点采集与规则诊断）

## 四、 工程开发排期与联调验收顺序
- **Milestone 1：战斗白盒切片**：单位 FSM、4 职业普攻与弹幕、3 阵法 + 3 战令、1 只红圈预警妖兽 Boss（30v30 同屏 ≥ 60 FPS）。
- **Milestone 2：大地图与派遣**：RTwP 移动、4 资源点 + 2 坊市、小队编组外派与图标同步。
- **Milestone 3：传音符与闭环**：传音符 30s 倒计时驰援合并战场、动态坊市、首屏 15s 引导、复盘面板。
