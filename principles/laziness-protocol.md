- 什么时候读:改完准备收工时，或正想再加一层抽象、再存一份状态、把同一个选择在第二处重写一遍时。
- 约束哪个动作:约束 diff 的大小和决策的落点：同一个决定只留一处真相，能少写的行不写。
- 违反的典型症状:同一个判断在三个文件里各写一份，改一处忘两处；diff 里一半是脚手架而不是解法。

<!-- 以下为上游原文，commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT，作者 Lauren Tan -->

# Laziness Protocol

- **Consolidate decisions.** Do not repeat the same choice in several places. Put it behind one source of truth and pass the result as a simple flag.
- **Minimize the diff.** Make the smallest change that solves the problem. Fewer lines beat "elegant" boilerplate.
