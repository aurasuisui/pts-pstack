---
name: pts-pstack
description: "plan-to-ship 之上的工程层扩展（engineering layer on top of plan-to-ship）：任务分型 triage、原则接线 principle wiring、无人值守增补 unattended addendum、三镜头审查 three-lens review。触发词：分型 / 接线 / 三镜头 / 无人值守派单 / 工程层 / pts-pstack / triage this task / wire principles / three-lens review。依赖 plan-to-ship，单独使用无效。"
license: MIT
metadata:
  version: "0.1.0"
  requires: ["plan-to-ship"]
---

# pts-pstack —— plan-to-ship 的工程层扩展

本技能 = plan-to-ship 的全部规则 + 下面三层增补。
开工前先完整读 plan-to-ship 的 SKILL.md：
`C:\Users\aurasui\Desktop\Anything\pts-dev\plan-to-ship\SKILL.md`

本文件只写它没有的部分；凡它已写的（派单形状、独立复跑、判分权归属、审查清单），一律以它为准，本文件不复述、不改写。
若 plan-to-ship 不存在 → 停用本技能，退回直接用 plan-to-ship。

## 一、任务分型（派单前必做）

派单前先给这张单子定型；型决定第一交付物，也决定出口条件该盯哪里。一单只定一型，跨型就拆单。

| 型 | 第一交付物 | 出口条件重点 |
|---|---|---|
| 调查 | 结论：现象 + 因果链，附证据 | 每条结论有可复跑的命令或读数；说不出「还不知道的部分」不算完 |
| 修复 | 先红后绿的复现用例 | 用例修复前红、修复后绿；根因写进报告，不是「改完好了」 |
| 新增 | 能跑通的最小端到端路径 | 新能力被真实调用过一次；边界输入有处理 |
| 重构 | 行为不变的证据（同一组测试前后都绿） | 结构改动与目标的对应写清；不许顺手加功能 |
| 性能 | 基线数字，含限住它的资源 | 改进前后同口径，跑次与波动一起报 |
| 多步 | 单元清单，每个单元一个可检查状态 | 当前单元绿了才进下一个 |

## 二、原则接线（写进派单）

按型从 `principles/` 点名必读，派单里只写**绝对路径**，不写原则内容。

| 型 | 必读（≤2） | 可选 |
|---|---|---|
| 修复 | fix-root-causes + prove-it-works | attack-the-premise |
| 新增 | model-the-domain | type-system-discipline、laziness-protocol |
| 重构 | laziness-protocol + subtract-before-you-add | boundary-discipline |
| 性能 | explain-the-number | prove-it-works |
| 调查 | prove-it-works | — |
| 多步 | sequence-verifiable-units | — |

接线指令原文（照抄进派单，一个字不改）：

```text
读 <绝对路径>/principles/<name>.md；读后 3 行复述每条约束了你的哪个具体动作，不是复述原则内容。
```

复述不出「哪个具体动作」= 没真读，直接打回；复述对了但做法没变，同样打回。

## 三、无人值守增补

先读 plan-to-ship §3.6（待执行队列）、§3.7（熔断）、§3.8（幂等锁）、§4.1（三档分级）。本节只写它没写的三件事：

- **认领**：派单前先在看板该行写入 `🚧 由 <session-id> 于 <时间> 认领`。写不进去（别人已认领）就换下一个里程碑，不等待、不抢占。
- **排队**：B 类动作把准备工作做完就写进计划第十节，然后继续下一个里程碑。无人值守时不发问、不空等，只在报告里标「等口令」。
- **熔断后写什么诊断**：触发 §3.7 任一条件即停止派单，诊断报告固定四段 —— ①触发的是哪一条、计数是多少；②被驳回/失败的里程碑与驳回理由原样；③这些失败共享的那一句前提（按 attack-the-premise 的写法）；④要继续需要谁给什么口令。写完即停，不自作主张换方案重试。

## 四、三镜头审查

`interrogate` 的降级版：只有一个模型时，用同一模型跑三轮，每轮换一个先验，不许合并成一轮。

| 镜头 | 先验 | 只许问 |
|---|---|---|
| ① 反方 | 这个改动是错的 | 哪一处会在什么输入下坏掉？给出能触发它的最小输入 |
| ② 边界 | 它只在被测试的那条路上对 | 哪些调用方、边界、失败路径没被覆盖？ |
| ③ 减法 | 有一半可以删掉 | 删掉哪一段，行为和现在完全一样？ |

三条硬规则：

1. 一轮只带一个先验，上一轮的结论不进下一轮的 prompt。
2. 每条发现必须附可复跑的命令或最小输入；给不出就丢。
3. 三镜头由**没写这份代码的那一轮**来跑，三轮都由主会话发起，不交给被审者自审。

触发条件（满足任一即跑）：改动跨 3 个以上文件；改了公共接口或数据形状；修复类单子第二次被驳回；无人值守连续运行超过 2 个里程碑。
