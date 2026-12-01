- 什么时候读:写有状态的逻辑时,或发现分支越写越多、同一个形状假设散落在多个文件里时。
- 约束哪个动作:约束状态放在哪:把领域压进一个数据结构,让非法状态根本表达不出来。
- 违反的典型症状:多了一个必须和另一个保持同步的布尔;if/else 链每加一个功能就长一节。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Model the Domain

Encode the domain in a data structure instead of scattering it across conditionals. The right structure makes invalid states unrepresentable and deletes branches.

Reach for a state machine instead of scattered booleans or phase checks, a typed model instead of loose parameters, a map, registry, or discriminated union instead of branching spread across files, a reducer instead of ad hoc mutations, and an index, queue, or normalized collection where the access pattern calls for it.

Do not force it. Keep boring code when the shape is clear, local, and unlikely to grow, and distrust an abstraction that adds indirection without removing branches or invalid states.

The sign that you skipped this: a feature that grows an if/else chain by one more branch, or a second boolean that must stay in sync with the first.
