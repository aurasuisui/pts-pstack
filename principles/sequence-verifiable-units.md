- 什么时候读:做批量替换、迁移、清扫,或要把一件事拆成多个 commit / PR 的时候。
- 约束哪个动作:约束推进节奏:每个单元必须停在一个可检查的状态,绿了才进下一个。
- 违反的典型症状:十处一起改完才跑一次测试;上一个 commit 红着,下一个已经提了。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Sequence work into verifiable units

Order work as small units that each end in a state you can check, and do not advance until the current one is green.

In a sweep, migration, or run of similar edits, each unit is a bracket: known-good state, one change, run the check, proceed. Run the per-unit check even when a tool does the edits.

Deliver in the order that proves the work: the failing test first, then the fix. The subtraction before the reshape. The baseline before the treatment. Each commit lands on its own.
