- 什么时候读:要新增功能、重构或重写之前，以及评审一份「只加不减」的方案时。
- 约束哪个动作:约束动手顺序：先删死代码、多余校验和空壳引用，再在变简单的底座上施工。
- 违反的典型症状:旧分支还留着、新分支已上线，两条路都能走；为一个想象中的场景先写了校验器。

<!-- 以下为上游原文，commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT，作者 Lauren Tan -->

# Subtract Before You Add

When evolving a system, remove complexity first, then build. Default to subtraction.

Make simplification a continual investment. Leave the design slightly simpler and more capable behind the same or smaller surface than you found it.

- Sequence removal before construction
- Cut before you polish (get to the minimum before investing in quality)
- Design for observed usage, not speculative edge cases
- No speculative validators, parsers, or guards beyond what the spec demands
- Simplify prompts (remove redundant instructions, excessive templates)
- When a reference has no novel content, delete it rather than leaving a stub
