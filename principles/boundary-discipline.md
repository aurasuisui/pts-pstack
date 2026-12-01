- 什么时候读:接外部输入(CLI、配置、网络、第三方 API),或写框架适配层的时候。
- 约束哪个动作:约束校验写在哪:只在数据跨边界处校验并转成领域类型,内部相信类型。
- 违反的典型症状:内部函数层层重复校验和判空;业务逻辑里混着框架类型,离开框架就测不了。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Boundary Discipline

Validate, narrow types, and handle errors where data crosses a system boundary (CLI args, config files, external APIs, network). Inside, trust the types: no re-validation and no redundant nil checks. Parse raw data into domain types at the boundary, and keep transport and framework types out of the public surface. Business logic lives in pure functions with no framework dependencies. The shell that calls them is thin.

Two tests. Is this data crossing a boundary right now? If not, the validation is redundant. Can this be a pure function the shell just calls? If yes, extract it.
