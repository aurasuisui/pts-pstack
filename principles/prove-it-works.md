- 什么时候读:准备说「做完了」之前，以及有人拿「编译过了」「文件时间戳变了」当证据时。
- 约束哪个动作:约束宣布完成这个动作：必须对真实产物跑一次，而不是看代理指标或自述。
- 违反的典型症状:功能从没被真正运行过；验证靠的是缓存输出或「应该没问题」。

<!-- 以下为上游原文，commit eb55343ae3a4756eb49fee9367d1e870992414b4,MIT，作者 Lauren Tan -->

# Prove It Works

Verify every output by checking the real thing directly: run the feature, read the actual value, inspect the diff. Proxies (file mtimes, self-reports, cached output, "it compiles") do not count. When a check fails, suspect the observation method before the system.

Script the check when you can. A deterministic script that reruns the comparison beats a one-time look. Keep its output where the human can see it, and commit it only when the trail must be auditable later.
