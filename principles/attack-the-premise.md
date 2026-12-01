- 什么时候读:两个以上修法卡在同一道门禁上,或同一类失败第二次出现时。
- 约束哪个动作:约束下一次动手之前:先把所有失败共享的那一句前提写下来,并直接去测它。
- 违反的典型症状:第三个修法仍假设同一个前提;每次失败都被单独解释成合理,合起来却没人看过。

<!-- 以下为上游原文,commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT,作者 Lauren Tan -->

# Attack the Premise

When two or more fixes that share one premise have failed the same gate, suspect the premise, not the fixes.

- Write the premise down: the one sentence every failed fix assumed.
- Test it before the next fix. Find an observation that would come out differently if the premise were false, and make it. Look at how the failures are distributed, not only at how large they are.
- If the evidence contradicts the premise, look for what the failures share that it did not predict. If one part always lands on the losing side, change what puts it there instead of adding a mechanism that cleans up after it.

Do not start the next fix before the premise is written down and tested.
