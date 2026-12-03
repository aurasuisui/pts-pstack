# pts-pstack

> **plan-to-ship 管「谁说了算」，pts-pstack 管「活儿怎么干」。**

一个给 AI coding agent 用的 skill：**plan-to-ship 之上的工程层**。
它回答一个问题——当工作已经交给子智能体、判定权也已经归了主会话，**子智能体该按什么标准动手**。

**来源**：上游是 [cursor/plugins](https://github.com/cursor/plugins) 的 `pstack/`（作者 Lauren Tan，MIT），
锁定 commit `eb55343`。本仓库取了其中 10 条原则的原文，加了中文导读，并按同一套工程标准写了 4 篇 playbook。

---

## 它管什么

| 层 | 管什么 | 在哪 |
|---|---|---|
| **协作层** | 契约、派单、独立复跑、判分权、目标回看 | [plan-to-ship](https://github.com/aurasuisui/plan-to-ship)（依赖它） |
| **工程层** | 任务分型、原则接线、三镜头审查、无人值守增补 | 本仓库 |

**依赖方向是单向的**：`pts-pstack → plan-to-ship`。前者不知道后者存在，可以独立装载、独立降级。

## 里面有什么

```
SKILL.md                        入口：任务分型 / 原则接线 / 无人值守增补 / 三镜头审查
principles/                     10 条工程原则（上游原文 + 3 行中文导读）
  laziness-protocol             偏向删除，最小改动
  subtract-before-you-add       先删再加
  fix-root-causes               追到第一次做错决定的那一层
  attack-the-premise            共享前提失败两次，去测前提
  sequence-verifiable-units     切成小的、各自可验证的单元
  explain-the-number            报数字前先问什么限住了它
  prove-it-works                对真实产物验证，不对代理指标
  model-the-domain              用结构表达领域，不用散落的条件分支
  boundary-discipline           守卫集中在系统边界
  type-system-discipline        让非法状态不可表示
playbooks/                      4 篇分型的执行形状
  bug-fix                       先红后绿，根因，同界面验证
  investigation                 只读，产出结论不产出 diff
  feature                       先定数据形状，再定最小端到端路径
  perf-issue                    先测基线，找出限住它的资源，只改那一处
NOTICE                          上游来源、commit、许可
```

**不带任何脚本。** 判据靠读，不靠跑。换平台、换运行时都不用改一行。

## 装与用

放进 agent 的 skills 目录（`<workspace>/.dsh/skills/`、`<workspace>/.agents/skills/` 或用户级目录），
**同时**要装 [plan-to-ship](https://github.com/aurasuisui/plan-to-ship)——单独装载本技能无效。

触发词：分型 / 接线 / 三镜头 / 无人值守派单 / 工程层 / pts-pstack / triage this task / wire principles / three-lens review。

**怎么和 plan-to-ship 配合**：`plan-to-ship` 负责派单、复跑、判分；`pts-pstack` 负责在派单之前定这一单是哪一型、
该带哪条原则进派单、以及判定前后要不要跑三镜头。两者不重叠，也不互相引用内部结构。

## 几条最有用的

**任务分型先于派单。** 一单只定一型，跨型就拆单。型决定第一交付物：

| 型 | 第一交付物 | 出口条件重点 |
|---|---|---|
| 调查 | 结论（现象 + 因果链 + 证据） | 每条结论有可复跑的命令或读数 |
| 修复 | 先红后绿的复现用例 | 修前红、修后绿；根因写进报告 |
| 新增 | 能跑通的最小端到端路径 | 被真实调用过一次；边界输入有处理 |
| 重构 | 行为不变的证据 | 同一组测试前后都绿 |
| 性能 | 基线数字，含限住它的资源 | 改进前后同口径，加报波动 |
| 多步 | 单元清单，每个单元一个可检查状态 | 当前单元绿了才进下一个 |

**原则接线一次最多两条。** 点多了等于没点——子智能体会全部复述一遍然后全部忽略。派单里写绝对路径，要求复述「这条约束了你的哪个具体动作」，不是复述原则内容。

**三镜头只报不改。** 同一模型跑三轮，每轮换一个先验（反方 / 边界 / 减法），一轮只带一个先验，上一轮结论不进下一轮 prompt。每条发现必须附可复跑的命令或最小输入，给不出就进 `Dropped`。

## 深入阅读

- 分型与接线：`SKILL.md` §一、§二
- 无人值守怎么接：`SKILL.md` §三
- 三镜头怎么跑：`SKILL.md` §四
- 上游来源与许可：[NOTICE](NOTICE)

## English

An **engineering layer on top of plan-to-ship** for coding agents. It answers the second question:
once work is delegated and the verdict sits with the main session, *what standard should the worker
hold itself to?*

Ships 10 engineering principles (upstream prose from `cursor/plugins/pstack` @ `eb55343`, with
Chinese reading guides), 4 task-typed playbooks, and a three-lens review protocol. No scripts —
judgement is read, not executed, so it loads on any runtime.

Single dependency: [plan-to-ship](https://github.com/aurasuisui/plan-to-ship).

## License

MIT. Upstream portions © Lauren Tan, see [NOTICE](NOTICE).
