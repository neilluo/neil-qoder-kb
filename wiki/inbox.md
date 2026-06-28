# Inbox — 来源状态机

> **Karpathy LLM Wiki 角色**：本文件是 Raw Sources 层的索引与状态机。
> **写入优先红线**：收到任何更新的第一个动作就是在这里登记 pending。
>
> 格式：`[status] date | type | title | raw-file | wiki-pages`
> 状态机：pending → processing → done

## Pending（待处理）

<!-- 新来源在此登记 -->

## Processing（处理中）

<!-- 正在蒸馏的来源移到这里 -->

## Done（已完成）

- [done] 2026-06-21 | official-docs | 初始全量导入（15个raw文件） | raw/*.md | wiki/entities/* + wiki/concepts/* + wiki/guides/* + wiki/comparisons/*
