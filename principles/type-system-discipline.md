- 什么时候读:设计类型、评审函数签名,或要在静态类型语言里写新代码时。
- 约束哪个动作:约束类型的粒度:同类不同义的原始值各自成类型,外部数据在边界解析成模型。
- 违反的典型症状:两个 string 互相传错编译器毫无反应;JSON 一路 as 到底;变体只处理了其中一支。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Type System Discipline

Make the compiler reject impossible states, mismatched primitives, and unhandled variants.

- **Brand semantic primitives.** If two arguments share a primitive type but mean different things, give each its own type. Validate once at creation.
- **External data is untyped until parsed.** JSON, RPC payloads, CLI args, config, environment variables, and database rows go through a parse function at the boundary that returns the typed model.
- **Derive types from authoritative schemas.** When a schema file owns a shape, derive the type from it instead of hand-rolling a parallel one.

For TypeScript syntax, see the **typescript-best-practices** skill.
