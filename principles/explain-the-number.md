- 什么时候读:准备报一个性能数字、涨幅、通过率,或准备相信别人报来的这个数时。
- 约束哪个动作:约束说数字之前:写出限住它的资源和噪声底,并列出这个数还可能测到了什么。
- 违反的典型症状:只说快了 3 倍,不说跑了几次、波动多大、被什么卡住;靠读代码猜瓶颈。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Explain the Number

- **Write the decision before you run.** Name the result that would change it, and the noise floor. Stop when the run-to-run spread is larger than the effect.
- **Ask "why not double?"** Name the resource or code path that bounds the result, from a profile or counters taken during a run. A guess from reading the code is not a limiter.
- **List what else the number could be measuring** (errors, skipped or cached work, code that never ran, an untuned side, noise, a piece too small to matter) and rule out each one with evidence.
- **Keep the run count, the spread, and the limiter with the number.**

For a performance number, run the [benchmark-checklist](../benchmark-checklist/SKILL.md) skill. For an eval result, ask whether every run did the task, whether the gap holds across trials and models, and whether the scenario matters.
