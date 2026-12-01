- 什么时候读:出 bug、测试红了,或你正想加一个 try/catch、重试、clamp、默认值把它压下去时。
- 约束哪个动作:约束在哪一层修:修第一次做错决定的那个点,不是现象冒头的地方。
- 违反的典型症状:症状消失了但没人说得清原因;同一个错在别处又冒一次;guard 越加越多。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Fix Root Causes

Fix the fault, not the place where it surfaced. The root cause is the first place the system did something it should not do, or failed to handle a state it should handle.

- Reproduce first. Ask "why" until the answer is a wrong decision in the code. When stuck, instrument and read the actual state.
- Ask whether the state that triggered the symptom is legitimate. If it is, handle it where the code broke. If it should never exist, a check there hides the bug, so find what produced it. Guards, retries, swallowed errors, clamped values, and discarded state are the usual ways to hide a bug.
- Fix the pattern, not the instance. Find every place with the same fault.
- If the deciding fact took a deep dig, propose the cheap, always-on signal that would have shown it at first look.
