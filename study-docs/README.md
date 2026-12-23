# Claude Code 智能体编排学习文档

> 以 [Claude Code Game Studios](file:///workspace/README.md) 项目为范例，带你从零理解 Claude Code 的智能体编排（Agent Orchestration）。

---

## 这套文档是给谁的

给**小白**。你不需要懂游戏开发，也不需要写过智能体。只要你：

- 大致知道 Claude Code 是一个能在终端里读写文件、跑命令的 AI 编程助手；
- 想搞明白"一个 AI 怎么变成一支团队"这件事。

我们会用这个项目当"活教材"——它把一个 Claude Code 会话编排成了 **49 个智能体、73 个技能、12 个钩子、11 条规则**的虚拟游戏工作室。这是目前公开范围内最完整、最工程化的 Claude Code 编排范例之一。

---

## 为什么用这个项目学编排

市面上大部分 Claude Code 教程停留在"写个好 prompt"。这个项目不一样，它示范了**真正的工程化编排**：

| 维度 | 这个项目示范了什么 | 你能学到什么 |
|------|---------------------|--------------|
| **角色分工** | 49 个智能体分三层（总监/主管/专家） | 如何用 subagent 做职责隔离 |
| **流程编排** | 7 阶段流水线（概念→发布） | 如何用 skill 串成可控的工作流 |
| **自动守卫** | 12 个 hook 在提交/推送/会话事件自动校验 | 如何让 AI"不敢"犯错 |
| **规则约束** | 11 条按路径生效的编码规则 | 如何让规则只在该管的地方管 |
| **人在环中** | Question→Options→Decision→Draft→Approval | 如何让 AI 提议而非独断 |
| **上下文管理** | 文件即记忆 + 增量写入 + 压缩恢复 | 如何让长会话不"失忆" |

---

## 文档地图

建议按顺序读，每篇都自包含。

| # | 文档 | 核心问题 | 关键概念 |
|---|------|----------|----------|
| 01 | [项目概览](file:///workspace/study-docs/01-项目概览.md) | 这是什么？为什么值得学？ | 49/73/12/11、工作室隐喻 |
| 02 | [Claude Code 基础概念](file:///workspace/study-docs/02-Claude-Code基础概念.md) | Claude Code 的"配置文件"长啥样？ | `CLAUDE.md`、`.claude/`、`settings.json` |
| 03 | [Agent 编排体系](file:///workspace/study-docs/03-Agent编排体系.md) | 49 个智能体怎么分工合作？ | 三层层级、委派规则、升级路径 |
| 04 | [Skill 技能系统](file:///workspace/study-docs/04-Skill技能系统.md) | `/dev-story` 这种命令怎么来的？ | slash 命令、7 阶段流水线、路由 |
| 05 | [Hook 自动化守卫](file:///workspace/study-docs/05-Hook自动化守卫.md) | 怎么让 AI 自动守规矩？ | 8 类钩子、退出码语义 |
| 06 | [Rules 路径规则](file:///workspace/study-docs/06-Rules路径规则.md) | 规则怎么"按目录"生效？ | `paths` frontmatter |
| 07 | [协作协议与人在环](file:///workspace/study-docs/07-协作协议与人在环.md) | AI 怎么提议而不越权？ | 五步协作、`AskUserQuestion` |
| 08 | [上下文管理艺术](file:///workspace/study-docs/08-上下文管理艺术.md) | 长会话怎么不失忆？ | 文件即记忆、增量写入、压缩 |
| 09 | [实战案例剖析](file:///workspace/study-docs/09-实战案例剖析.md) | 一个功能从设计到上线全流程 | `/dev-story`、`/team-combat` |
| 10 | [学习路径与练习](file:///workspace/study-docs/10-学习路径与练习.md) | 我该怎么练？ | 阶梯任务、自检清单 |
| 11 | [CLAUDE.md 编写指导](file:///workspace/study-docs/11-CLAUDE.md编写指导.md) | CLAUDE.md 怎么写？ | 定位、`@` 引用、分层、反模式、三种加载机制 |
| 12 | [适配任意游戏项目](file:///workspace/study-docs/12-适配任意游戏项目.md) | 从 concept 推不出修仙需要法宝系统怎么办？ | 领域知识缺口分析、三件适配动作、genre 系统清单、实操路线图 |
| 13 | [从零编排智能体协作](file:///workspace/study-docs/13-从零编排智能体协作.md) | 主会话怎么触发智能体？工作室怎么从零搭？ | `Task` 工具、三层规则源、调用流程、8 步搭建、9 种编排模式 |
| 13 | [术语对照表](file:///workspace/study-docs/13-术语对照表.md) | TD-ENGINE-RISK 是什么？ADR Approve 是什么？ | 门禁 ID 体系、游戏开发流程术语、智能体编排术语、25 个门禁速查 |
| 14 | [四大机制协作工作流](file:///workspace/study-docs/14-四大机制协作工作流.md) | Agent/skill/门禁/hook 怎么配合？大模型怎么触发它们？ | 用 /dev-story 例子串起四机制、触发方式、返回原节点、流程定位 |
| 18 | [会话状态保存与选项澄清机制](file:///workspace/study-docs/18-会话状态保存与选项澄清机制.md) | 中断后怎么接着干？选项 + 澄清循环怎么转？ | active.md 状态环、4 个 hook、Question→Options→Approval 循环、Explain→Capture 三步法 |
| 19 | [Claude Code 工具系统详解](file:///workspace/study-docs/19-Claude-Code工具系统详解.md) | AskUserQuestion 怎么用？还有哪些工具？ | 工具 vs Skill vs Hook vs Rules、AskUserQuestion 三步法、Read/Write/Edit/Glob/Grep/Bash/Task/TodoWrite/Web 工具、5 种组合模式 |
| 20 | [.claude/docs 目录指南](file:///workspace/study-docs/20-claude-docs目录指南.md) | `.claude/docs/` 里每个文件干什么？ | 17 个主文件 + 2 子目录逐个讲、6 大分组、术语速查、开发流程映射 |
| 21 | [游戏开发流程与软件工程实践](file:///workspace/study-docs/21-游戏开发流程与软件工程实践.md) | 游戏开发完整流程？每个实践解决什么问题、原理是什么？ | 7 阶段流程、15 个软件工程实践（GDD/ADR/门禁/单一事实源/数据驱动/验证驱动等）每个的问题与原理 |
| 22 | [Claude Code Memory 机制与 active.md 分工](file:///workspace/study-docs/22-Claude-Code-Memory机制与active.md分工.md) | 为什么不用 Auto Memory 而用 active.md？ | CLAUDE.md + Auto Memory 双轨、Auto Memory 六条局限、三层分工模型、契约 vs 背景、迁移指南 |
| 23 | [上下文体系与逻辑流程总览](file:///workspace/study-docs/23-上下文体系与逻辑流程总览.md) | 数据体系长什么样？skill 怎么消费数据、派 agent？ | 9 环文档链、每 skill 读写派总表、按图索骥双向索引、4 条数据设计原则 |
| 24 | [增量演化与玩家补设定](file:///workspace/study-docs/24-增量演化与玩家补设定.md) | AI 推不出我要的系统怎么办？开发到一半加新系统会不会推翻重来？ | 逐章节协作补设定、quick-design vs design-system 决策树、7 步加系统流程、ADR 标 Superseded、propagate/哈希重跑/注册表三张安全网 |
| W1 | [workflow/技能与智能体映射指南](file:///workspace/study-docs/workflow/技能与智能体映射指南.md) | 做一个游戏要用哪些技能、哪些智能体？为什么？ | 7 阶段×技能×智能体全景表、design-system 13 行路由表、dev-story 程序员路由表、9 个 team 班底、总监评审团、15 个核心智能体速查 |
| W2 | [workflow/配置体系与rigor心智模型](file:///workspace/study-docs/workflow/配置体系与rigor心智模型.md) | docs.density、modes.rigor 是什么？配置从哪来？ | 主开关+6子旋钮+5独立配置心智模型、三档rigor展开表、resolve_config解析链、provenance来源、project.yaml vs local |
| W3 | [workflow/skill-rules/ 73个技能规则抽取](file:///workspace/study-docs/workflow/skill-rules/README.md) | WORKFLOW-GUIDE 每个技能的规则怎么抽取来复用？ | 73 份 AGENTS.md 移植版文档（统一六节结构）、十类索引、三种组装策略（拿通用规则/拿流程线/整套移植） |
| W4 | [workflow/7阶段逐阶指南](file:///workspace/study-docs/workflow/7阶段逐阶指南.md) | 每阶段要输入什么？AI 读什么上下文？输出什么？每个文档干什么？ | 7 阶段逐阶输入→命令→输出对照表、门禁检查清单、rigor/review_mode/三种原型完整差异、7 个常见误区 |
| W5 | [workflow/回填与哈希重跑机制](file:///workspace/study-docs/workflow/回填与哈希重跑机制.md) | 设计改了之后，怎么知道哪些东西过期了？回填和哈希重跑是怎么回事？ | review-receipts.sh 内容指纹回执、UNCHANGED/CHANGED/NEW/GONE 五种输出、design-review 三分支决策树、retrofit 回填铁律、STALE REGISTRY vs CONFLICT、变更传播闭环、7 个误区 |
| W6 | [workflow/注册表机制详解](file:///workspace/study-docs/workflow/注册表机制详解.md) | entities.yaml / architecture.yaml / tr-registry.yaml 是干什么的？为什么这样设计？格式怎么读？ | 三本注册表逐字段解剖、五条铁律、grep 优先的布局契约、registry.sh 7 个命令、写前钩子、哥布林全链路时间线、单一事实源家族（control-manifest/systems-index/asset-manifest 等） |
| W7 | [workflow/系统设计阶段详解](file:///workspace/study-docs/workflow/系统设计阶段详解.md) | Phase 1 的 `/map-systems`（枚举+依赖+门禁）和 Phase 2 的 `/design-system`（骨架+逐节+会话隔离）怎么分工？ | 显式+隐式推断机制（6 组映射表）、依赖五层+循环检测、TD-SYSTEM-BOUNDARY 为什么在写 GDD 前、空骨架三理由、会话隔离四机制、哈希+会话怎么配合、10 条设计思路对照表 |
| W8 | [workflow/概念阶段详解](file:///workspace/study-docs/workflow/概念阶段详解.md) | Phase 1 每一步做什么？brainstorm 两条路径+四个总监门禁+setup-engine 12 子阶段怎么配合？ | Lean Brief vs Full Concept 分叉、四个门禁判决流（CD-PILLARS/AD-CONCEPT-VISUAL/TD-FEASIBILITY/PR-SCOPE）、AD-CONCEPT-VISUAL→art-bible 跨阶段耦合、setup-engine 双写+Knowledge Gap+Version Awareness、NOT ASSESSED 规则、13 条设计思路对照表 |
| W9 | [workflow/guidance/templates-guidance目录详解](file:///workspace/study-docs/workflow/guidance/templates-guidance目录详解.md) | templates/guidance/ 目录是给谁用的？模板+guidance 为什么拆两份？怎么按节懒加载？ | 8 组模板+guidance 完整对照、六件套格式、interaction-pattern-library 拆分、跨层传播机制、4 条设计原理、为什么 5 个有 guidance 59 个没有 |
| W10 | [workflow/审核与门禁/审核与门禁全景指南](file:///workspace/study-docs/workflow/审核与门禁/README.md) | 整个流程有哪些 review 和门禁？怎么实施的？背后有哪些项目管理和工程经验？ | 五卡口×四机制全景图、verdict 四档与取最严规则、rigor 三旋钮、/gate-check 执行链、28 张总监门禁全清单、审查技能分类表、hook 哨兵总表、人在环五步协议、PM/工程经验字典、四轮学习路径索引 |

---

## 一句话总览

> **Claude Code 编排 = 用 `CLAUDE.md` 定方向 + 用 `agents/` 分角色 + 用 `skills/` 串流程 + 用 `hooks/` 守底线 + 用 `rules/` 管细节 + 用文件当记忆。**

这套文档就是把这六个部件一个一个拆给你看。

---

## 阅读约定

- **代码引用**：所有提到项目里文件的地方都是可点击链接，形如 [creative-director.md](file:///workspace/.claude/agents/creative-director.md)，点开就能看原文。
- **类比**：每讲一个抽象概念，都会配一个生活化的类比，帮你建立直觉。
- **"小测验"**：部分章节末尾有 1-2 个小问题，答案就在当节，帮你自检。
- **"动手"**：标着"动手"的小节是建议你亲自去项目里翻一翻的地方。

开始吧 → [01 项目概览](file:///workspace/study-docs/01-项目概览.md)
