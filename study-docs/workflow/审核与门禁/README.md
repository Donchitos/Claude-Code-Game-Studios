# 审核与门禁全景指南 —— 流程、机制与工程经验总索引

依据 [director-gates.md](file:///workspace/.claude/docs/director-gates.md)、[hooks-reference.md](file:///workspace/.claude/docs/hooks-reference.md)、[gate-check/SKILL.md](file:///workspace/.claude/skills/gate-check/SKILL.md)、[COLLABORATIVE-DESIGN-PRINCIPLE.md](file:///workspace/docs/COLLABORATIVE-DESIGN-PRINCIPLE.md) 和 [7阶段逐阶指南](file:///workspace/study-docs/workflow/7阶段逐阶指南.md) 整理。

> **给初学者的阅读方式**：这篇是**地图**，不是教科书。第 0–3 节建立总框架（第一次读，读完这三节就够了）；第 4–8 节把五种机制逐个拆开讲；第 9 节把背后的项目管理和工程化经验翻译成大白话；第 10 节是**后续索引**——以后想深入哪一块，按索引去找源文件和配套文档，逐步吸收，不必一次读完。每节末尾的"深入入口"就是为这个准备的。

---

## 0. 必读概念：审核与门禁到底在防什么

### 一句话总结

> 这套体系 = **7 道阶段大门**（`/gate-check`）+ **28 张总监门禁**（director gates）+ **一串审查技能**（review skills）+ **十几个自动哨兵**（hooks）+ **每次写文件前的人工批准**（人在环）。五种手段各管一段，共同保证一件事：**AI 干的每一步活，都有"人"（或程序）检查过才放行。**

### 用盖大楼来类比

把游戏项目当成盖一栋大楼，审核与门禁就是建筑行业的验收体系：

| 大楼验收 | 本项目对应 |
|---------|-----------|
| 开工前要审图纸（不能边盖边想） | 概念/设计阶段的 CD-PILLARS、`/design-review` |
| 每层封顶要验收才能盖下一层 | `/gate-check` 阶段门禁（7 道） |
| 监理随时抽查钢筋标号 | 总监门禁（28 张，随做随审） |
| 交房前的消防/水电验收单 | `/release-checklist`、`/launch-checklist` |
| 电梯超重就拒载（机械规则，不讲情面） | hooks（自动拦截/提醒） |
| 业主签字才能动工改户型 | 人在环审批（`May I write this to ...?`） |

### 它到底在防什么（三个"防"）

这个框架里有 49 个智能体、73 个技能在自主干活，出错的方式和人类团队一模一样，所以防的也是三件事：

| 防什么 | 具体例子 | 谁来防 |
|--------|---------|--------|
| **防 AI 犯错** | 代码没跑测试就说"我做完了"；没数据也敢写"性能达标"报告 | `/code-review`、`/story-done`、NOT ASSESSED 机制 |
| **防流程跳步** | 没写 GDD 直接开始写代码；没验收就宣布完成 | 阶段门禁 `/gate-check` + 各种 hook |
| **防范围失控** | 越做越大没人拦；故事做到一半偷偷加需求 | PR-SCOPE、`/scope-check`、`/cut` |

### 先分清两个词：审核（Review）vs 门禁（Gate）

- **审核（review）**：检查**产出物的质量**，给出意见和报告。例：`/code-review` 审一段代码写得好不好。
- **门禁（gate）**：一个检查点，决定**能不能往前走**。例：`/gate-check` 决定能不能从生产阶段进打磨阶段。
- 两者关系：门禁**包含**审核动作；审查技能嵌进流程里、带"不通过就不许走"的效力时，就成了门禁。后文经常混用，记住这个区别就不会迷路。

---

## 1. 总框架：四种机制 × 五个卡口

### 1.1 全景图

想象一个五层楼的检查站，**越往上越需要判断力，越往下越机械**：

```
┌─────────────────────────────────────────────────────────────────────┐
│ 卡口⑤ 人工审批（人在环）                                             │
│   Question → Options → Decision → Draft → Approval                  │
│   每次写文件前都要问："May I write this to [filepath]?"              │
│   —— 一切判决都是建议，用户拍板（它罩着下面所有层）                    │  ← 最需要判断力
├─────────────────────────────────────────────────────────────────────┤
│ 卡口④ 审查技能（review skills，/xxx 命令）                          │
│   /design-review /code-review /story-done /milestone-review ...     │
│   按流程手册编排检查：何时查、查什么、结果写到哪里                    │
├─────────────────────────────────────────────────────────────────────┤
│ 卡口③ 总监门禁（28 张 director gate）                                │
│   技能 spawn 总监/主管智能体亲自读材料、下判决                       │
│   CD-*/TD-*/PR-*/AD-*/LP-*/QL-*/ND-*（每张门禁一个定义文件）         │
├─────────────────────────────────────────────────────────────────────┤
│ 卡口② 阶段大门（7 道，/gate-check）                                 │
│   概念→系统设计→技术搭建→预制作→生产→打磨→发布                      │
│   过一道才能进下一道；四总监会审                                     │
├─────────────────────────────────────────────────────────────────────┤
│ 卡口① 自动哨兵（hooks，十几个 shell 脚本）                          │
│   commit / push / 写 / 读 / 注册表 / 资产，机械校验，自动触发         │
│   —— 不判断、只拦截或提醒                                           │  ← 最机械
└─────────────────────────────────────────────────────────────────────┘
```

### 1.2 四种实现机制：是 skill、是 agent、还是什么？

这是本篇要回答的核心问题——"怎么实施的"。答案是**四种都用，按需分工**：

| 机制 | 它是什么 | 在审核里的角色 | 类比 | 实例 |
|------|---------|---------------|------|------|
| **Skill（技能）** | 一段可复用的流程说明书，用户敲 `/xxx` 触发 | 审查的**编排者**：规定何时查、查什么、按什么标准、结果给谁 | 裁判手里的规则手册 | `/gate-check`、`/code-review` |
| **Agent（智能体）** | 有独立职责、独立上下文窗口的"虚拟员工"（共 49 个） | 审查的**执行者**：总监们亲自读材料、动用判断力下判决 | 评审员本人 | `creative-director`、`qa-lead` |
| **Hook（钩子）** | 挂在工具调用事件上的 shell 脚本，自动触发 | **无脑强制**的安检门：机械校验，拦截或提醒，从不判断 | 地铁安检机 | `validate-commit.sh` |
| **人（用户）** | 坐在终端前的你 | **终审法官**：所有判决是建议，你点头才算数 | 法官 | 每次 `May I write ...?` |

**分工原则**（这是这套框架最值得学的工程经验之一）：

- 需要**判断力**的审查（"这个设计损害核心体验吗？"）→ 派 **Agent**
- 需要**流程编排**的审查（"先查产物存在性，再会审，再汇总判决"）→ 用 **Skill**
- 可以**机械验证**的规则（"这文件超 40KB 不许整读"）→ 用 **Hook**
- 涉及**所有权**的决定（"这个文件能不能改"）→ 留给**人**

### 1.3 一个功能的完整过审旅程（主线）

以"做一个战斗系统"为例，看各种审核/门禁怎么串起来：

```
写 GDD ──CD-GDD-ALIGN 审──→ 拆故事 ──QL-STORY-READY 审──→ 实现（/dev-story）
                                                        │
        ┌───────────────────────────────────────────────┘
        ↓
/code-review 审代码 ──→ /story-done 关故事（QL-TEST-COVERAGE + LP-CODE-REVIEW）
        │                （每条验收标准逐条对证据；关闭要用户点头）
        ↓
PR-SPRINT 审冲刺计划 ──→ /milestone-review 里程碑（Go/No-Go 建议）
        ↓
/gate-check 阶段门禁（四总监会审）──→ 进入下一阶段
```

以上每一步**中间穿插着**：hook 在每次 commit/push/写文件/读文件时自动守卫；每次 Write/Edit 之前用户人工批准。也就是说：**大门 7 道、专项门禁 28 张、审查技能 20 来个，是"显式"的检查；hook 和人工审批是"每次动作都生效"的隐式背景检查。**

### 深入入口

- 四机制的协作细节 → [14-四大机制协作工作流.md](file:///workspace/study-docs/14-四大机制协作工作流.md)
- 7 阶段流程全貌 → [7阶段逐阶指南.md](file:///workspace/study-docs/workflow/7阶段逐阶指南.md)

---

## 2. 判决语言：学会看 verdict

所有门禁的输出都叫 **verdict（判决）**。看不懂判决就看不懂整个体系。

### 2.1 通用四级判决

每张门禁的判决词是它自己定义的（定义文件里的 Verdicts 行是权威），但语义都落在四档：

| 判决档位 | 含义 | 默认动作 |
|---------|------|---------|
| **APPROVE / READY**（批准/就绪） | 没发现问题，可以继续 | 继续流程 |
| **CONCERNS [问题清单]**（有顾虑） | 有问题但**不阻塞** | 用选项问用户：`修改被标记项` / `接受并继续` / `再讨论` |
| **REJECT / NOT READY [阻塞项]**（拒绝/未就绪） | 有阻塞级问题 | **不许继续**：不写文件、不推进阶段，直到解决 |
| **NOT ASSESSED [缺什么]**（没评成） | 门禁要的输入缺失/不可读，**根本没做成判断** | 说明缺什么；补上重跑，或如实记录 NOT ASSESSED |

### 2.2 严格度排序与"取最严"规则

四档的**严重度排序**（从重到轻）：

```
REJECT / NOT READY  ＞  CONCERNS  ＞  NOT ASSESSED  ＞  APPROVE / READY
```

多个总监并行审同一道门（比如阶段门禁四总监会审）时，**取最严的那个**：

- 任何一位 NOT READY → 整体至少 FAIL
- 任何一位 CONCERNS → 整体至少 CONCERNS
- 任何一位 NOT ASSESSED（且没人更严）→ 整体最多算 NOT ASSESSED
- 全员 READY → 才有资格 PASS

> 💡 为什么"没评成"要压过"批准"？原文的道理很精彩：**"a known problem is more actionable than an unknown, and a gate that could not look has approved nothing"**——已知的问题还能修，未知的风险什么都没验证过。"没看"不等于"看了没问题"。

### 2.3 各处门禁的判决词表（不完全对照）

门禁的判决词是量身定制的，看几个例子感受一下"同档不同词"：

| 门禁/技能 | 它的判决词 |
|----------|-----------|
| `/gate-check` | PASS / CONCERNS / NOT ASSESSED / FAIL |
| TD-FEASIBILITY | VIABLE / CONCERNS / HIGH RISK |
| PR-SCOPE | REALISTIC / OPTIMISTIC / UNREALISTIC |
| PR-MILESTONE | ON TRACK / AT RISK / OFF TRACK |
| `/story-readiness` | READY / NEEDS WORK / BLOCKED / NOT ASSESSED |
| `/ux-review` | APPROVED / NEEDS REVISION / MAJOR REVISION NEEDED / NOT ASSESSED |
| `/architecture-review` | PASS / CONCERNS / NOT ASSESSED / FAIL |
| `/test-evidence-review` | ADEQUATE / INCOMPLETE / MISSING / NOT ASSESSED |
| `/prototype` | PROCEED / PIVOT / KILL（进 / 改设计 / 放弃） |
| `/milestone-review` | Go / No-Go 建议 |

### 2.4 最重要的一条：NOT ASSESSED 不许被当成 PASS

这是整个体系反复强调的纪律（在 `/code-review`、`/gate-check`、`/test-evidence-review` 等技能里都有整节规定）：

- 输入不存在时，正确答案是"跑不成"（NOT ASSESSED — NO DATA），**不是填一份看起来正常的报告**
- 没有 `could-not-run` 状态的审查会制造**假阳性通过**（false clean pass）：一个项目没资产没标准，资产审计照样输出"合规"——这就是灾难
- 原话：**"Absence of evidence is never evidence of absence"**（查无实据 ≠ 证实清白）
- 对应地，`/code-review` 甚至规定："A verdict of NOT ASSESSED is a success"——诚实说没评成，本身就是合格答案

### 深入入口

- 判决语义权威原文 → [director-gates.md 的 Standard Verdict Format 节](file:///workspace/.claude/docs/director-gates.md)
- "跑不成"哲学 → [code-review/SKILL.md 开头](file:///workspace/.claude/skills/code-review/SKILL.md)

---

## 3. 强度旋钮：审查多严，由配置决定

所有门禁都不是恒定强度的。`project.yaml` 里一个 `modes.rigor` 主开关，展开成六个子旋钮（[配置体系与rigor心智模型](file:///workspace/study-docs/workflow/配置体系与rigor心智模型.md) 有完整心法）。

### 3.1 三档总开关 `modes.rigor`

| rigor | 类比 | 适合 | 门禁表现 |
|-------|------|------|---------|
| `minimal` | 骑自行车 | solo 开发者、game jam | 门禁全跳（review_mode=solo） |
| `standard` | 开车 | 大多数独立项目 | 只跑阶段门禁（review_mode=lean） |
| `full` | 开飞机 | 工作室、多人团队 | 每步都审（review_mode=full） |

`/start` 会按项目描述自动选档，之后随时 `/project-settings modes.rigor=full` 改。

### 3.2 三个最关键的子旋钮

| 旋钮 | 管什么 | 三档差异 |
|------|--------|---------|
| `modes.review_mode` | **总监门禁跑不跑** | `full` 全跑；`lean` 只跑 4 张 PHASE-GATE；`solo` 全跳（ND-CONSISTENCY 一个例外：叙事团队在场就必跑） |
| `modes.workflow` | **阶段门禁的会审团宽度** | `minimal` 只请制作人（PR）；`standard` 请技术+制作（TD+PR）；`full` 四总监全上 |
| `qa.level` | **测试证据强度** | `minimal` 无测试门禁；`standard` Logic+Integration 测试必须过；`full` 加覆盖率+回归套件 |

另外 `team.size`（individual/small/studio）控制每位总监审查时带多少专家，`docs.density` 控制文档密度，`story_granularity` 控制故事拆多细——都不影响"跑不跑门禁"，只影响"门禁里看多细"。

### 3.3 配置解析链与临时覆盖

- 配置从哪读（优先级从高到低）：`project.local.yaml`（个人偏好，gitignore）→ `project.yaml` → `production/review-mode.txt`（旧版兜底）→ `modes.rigor` 展开
- 技能启动时用 `yaml-helper.sh resolve_config` 现查现读，**每次运行取新值**
- 单次覆盖：多数门禁技能接受 `--review full|lean|solo` 参数，只对本次生效。例：`/gate-check production --review full`

> 💡 工程经验：**"强度分档"是配置，不是代码**。同一套门禁，jam 项目和工作室项目共用，只是旋钮位置不同——这叫声明式强度控制（declarative rigor）。

### 深入入口

- 全部旋钮的展开关系 → [配置体系与rigor心智模型.md](file:///workspace/study-docs/workflow/配置体系与rigor心智模型.md)
- review_mode 权威规则 → [director-gates.md 的 Review Modes 节](file:///workspace/.claude/docs/director-gates.md)

---

## 4. 机制一：阶段大门 `/gate-check`（7 道门）

**实施方式：Skill 编排 + Agent 执行 + 人工批准收尾。** 这是整个体系最重型的门禁。

### 4.1 七个阶段

```
概念 Concept → 系统设计 → 技术搭建 → 预制作 → 生产 → 打磨 → 发布 Release
   (brainstorm)  (写GDD)   (架构/ADR)  (拆故事)  (做功能)  (调优)   (上线)
```

每两阶段之间一道门，门禁定义各在一个文件里（如 `references/gate-production.md`），**只读目标阶段那一行，从不全量加载**。

### 4.2 一道门怎么跑（完整调用链）

以"生产 → 打磨"为例，`/gate-check polish` 的执行链：

1. **解析参数与配置**：skill 启动时先 `resolve_config` 读出 review_mode / workflow / qa.level 等；无参数时先用 `/project-stage-detect` 的启发式**探测**当前阶段，并**向用户确认**（"Detected stage: Production. Running gate for Production → Polish. Is this correct?"）
2. **读门禁定义文件**：只读 `gate-polish.md`（full 基线 + standard/minimal 减配）
3. **产物检查（artifact checks）**：先读 `docs/consistency-failures.md`（上次跨文档审查的失败清单），再逐项查"该有的文件在不在、内容合不合格"——`NO_CHECK` 不能当 `PRESENT` 用
4. **四总监会审**：按 `workflow` 决定宽度（minimal→PR 独审；standard→TD+PR；full→CD+TD+PR+AD 并行 spawn）。**注意：主会话不读门禁定义文件，而是把定义文件路径塞进 Agent prompt，让总监智能体自己在它自己的上下文窗口里读**（省 token + 职责清晰）
5. **收集判决、取最严**：四份 verdict 按第 2 节的升级规则合并
6. **输出报告**：标准结构（required artifacts / quality checks / blockers / recommendations / verdict / accepted risks）
7. **PASS 才写阶段**：经用户批准后，**双写** `project.yaml` 的 `project.stage` 和 `production/stage.txt`（兼容还没迁移的旧 hook）
8. **关门动作**：打印下一步建议（`/next-step` 风格的小组件）

### 4.3 四位总监各审什么

| 总监 | 门禁 | 审查焦点 |
|------|------|---------|
| 创意总监 CD | CD-PHASE-GATE | 支柱（pillars）和核心幻想有没有被后续工作损害，玩家体验是否成立 |
| 技术总监 TD | TD-PHASE-GATE | 架构就绪度、引擎风险、性能预算、各阶段技术准备 |
| 制作人 PR | PR-PHASE-GATE | 范围、时间线、依赖、sprint/里程碑风险 |
| 美术总监 AD | AD-PHASE-GATE | 视觉身份、美术圣经齐不齐，资产是否够本阶段用，避免后期返工 |

### 4.4 这道门的四条铁律（都在 SKILL.md 里明文写着）

1. **verdict 是建议，人是终审**："The verdict is a recommendation — the user makes the final call. Only the stage write is bound to it"——判决只绑定"要不要写新阶段"，**从不阻止用户继续干活**（FAIL 了也可以边修 blocker 边等重跑）
2. **CONCERNS 要明确接受**：带风险过关时，用户必须明确接受列出的风险，报告会记录"accepted risks"
3. **绝不自动修复**："Never auto-fix: If required artifacts are missing, report the FAIL verdict and name the skill to run"——**为了 PASS 而制造文件，就是击败门禁本身**（这里指 AI 不许自己造缺失文件凑数）
4. **区分诊断与处方**：`/project-stage-detect` 是诊断（"我们在哪"），`/gate-check` 是处方（"能不能走"带正式判决）

### 深入入口

- 执行体全文 → [gate-check/SKILL.md](file:///workspace/.claude/skills/gate-check/SKILL.md)（7 个 phase 分在 references/ 下的 7 个文件）
- 每阶段的门禁检查清单 → [7阶段逐阶指南.md 各 Phase 节](file:///workspace/study-docs/workflow/7阶段逐阶指南.md)

---

## 5. 机制二：总监门禁体系（28 张 director gate）

**实施方式：定义外置成文件 + Skill spawn Agent + 判决记回文档头。** 这是数量最多、设计最精巧的一层。

### 5.1 命名即身份：前缀 = 执行者

| 前缀 | 角色 | 门禁数 |
|------|------|-------|
| `CD-` | 创意总监 creative-director | 6 |
| `TD-` | 技术总监 technical-director | 8 |
| `PR-` | 制作人 producer | 5 |
| `AD-` | 美术总监 art-director | 4 |
| `LP-` | 首席程序员 lead-programmer | 2 |
| `QL-` | QA 主管 qa-lead | 2 |
| `ND-` | 叙事总监 narrative-director | 1 |

### 5.2 28 张门禁全清单（每张一句话）

| Gate ID | 审什么 | 何时被触发 |
|---------|--------|-----------|
| CD-PILLARS | 支柱压力测试：定下的 3-5 条设计原则互相打架吗 | 概念阶段定完支柱后 |
| CD-GDD-ALIGN | 单份 GDD 与支柱对齐吗 | 每写完一份系统 GDD |
| CD-SYSTEMS | 系统拆分符合愿景吗 | `/map-systems` 之后 |
| CD-NARRATIVE | 剧情/世界观文档叙事一致吗 | 叙事产出时 |
| CD-PLAYTEST | 试玩报告验证了玩家体验吗 | 试玩后（垂直切片/打磨期） |
| CD-PHASE-GATE | 创意就绪度（阶段门） | 每次阶段转换 |
| TD-SYSTEM-BOUNDARY | 系统边界合理吗（写 GDD 前先定边界） | `/map-systems` 写索引前 |
| TD-FEASIBILITY | 早期概念的技术可行性 | 概念阶段（可选） |
| TD-ARCHITECTURE | 总架构文档签收 | 架构文档完成后 |
| TD-ADR | 单个 ADR 评审（Accepted 前） | 每写一个 ADR |
| TD-ENGINE-RISK | 引擎版本风险（过时 API） | 技术搭建（可选） |
| TD-PHASE-GATE | 技术就绪度（阶段门） | 每次阶段转换 |
| TD-MANIFEST | control manifest（程序员规则清单）评审 | 写 manifest 前 |
| TD-CHANGE-IMPACT | 设计变更的连带影响评估 | GDD 改动时 |
| PR-SCOPE | 范围与时间线现实吗 | 概念/系统设计阶段 |
| PR-SPRINT | 冲刺计划可行性 | 每次 `/sprint-plan` |
| PR-MILESTONE | 里程碑风险评估 | 里程碑节点 |
| PR-EPIC | Epic 结构可行性（拆故事前） | `/create-epics` 后 |
| PR-PHASE-GATE | 制作就绪度（阶段门） | 每次阶段转换 |
| AD-CONCEPT-VISUAL | 视觉身份锚点 | 概念阶段支柱锁定后 |
| AD-ART-BIBLE | 美术圣经签收（资产生产前） | `/art-bible` 完成时 |
| AD-PHASE-GATE | 视觉就绪度（阶段门） | 每次阶段转换 |
| AD-VISUAL | 美术/技术美术决策视觉一致吗 | 生产期（可选） |
| LP-FEASIBILITY | 架构实现得了吗 | 技术搭建期 |
| LP-CODE-REVIEW | 已实现故事的代码评审 | 每个故事实现完 |
| QL-STORY-READY | 验收标准可测吗 | 拆故事后、进冲刺前 |
| QL-TEST-COVERAGE | 单故事的测试覆盖 | `/story-done` 关故事时 |
| ND-CONSISTENCY | 编剧产出的叙事一致性 | 叙事团队流程中（**任何 review_mode 都跑**的唯一例外） |

### 5.3 每阶段必跑/可选门禁（Gate Coverage 表）

| 阶段 | 必跑门禁 | 可选门禁 |
|------|---------|---------|
| 概念 | CD-PILLARS、AD-CONCEPT-VISUAL | TD-FEASIBILITY、PR-SCOPE |
| 系统设计 | TD-SYSTEM-BOUNDARY、CD-SYSTEMS、PR-SCOPE、CD-GDD-ALIGN（每份 GDD） | ND-CONSISTENCY、AD-VISUAL、TD-CHANGE-IMPACT |
| 技术搭建 | TD-ARCHITECTURE、TD-ADR（每个）、TD-MANIFEST、LP-FEASIBILITY、AD-ART-BIBLE | TD-ENGINE-RISK |
| 预制作 | PR-EPIC、QL-STORY-READY（每个故事）、PR-SPRINT、PHASE-GATE 会审 | CD-PLAYTEST |
| 生产 | LP-CODE-REVIEW（每个故事）、QL-STORY-READY、PR-SPRINT（每冲刺）、QL-TEST-COVERAGE | PR-MILESTONE、AD-VISUAL、TD-CHANGE-IMPACT |
| 打磨 | CD-PLAYTEST、PR-MILESTONE | AD-VISUAL |
| 发布 | PHASE-GATE 会审 | — |

### 5.4 执行链路（谁调用谁）

关键设计：**门禁定义外置，调用者不读定义**。

```
用户跑 /sprint-plan（举例）
   │
   ├─ skill 先查 review_mode（solo→跳过记日志；lean→非阶段门也跳过；full→继续）
   │
   ├─ skill spawn producer（Agent 工具），prompt 里只给：
   │     ① gate ID: PR-SPRINT
   │     ② 定义文件路径: .claude/docs/director-gates/pr-sprint.md
   │     ③ 该门禁 Context to pass 需要的字段（冲刺计划、里程碑、团队容量…）
   │
   ├─ producer 在【自己的】上下文里读定义文件 → 读材料 → 下判决
   │
   └─ skill 收到 verdict → 按四档处理 → 把结果记到文档状态头：
        > **Producer Review (PR-SPRINT)**: APPROVED 2026-12-23
```

### 5.5 为什么要这样设计（三条工程经验）

1. **定义外置，消除漂移**：所有技能引用同一个 gate ID，prompt 不内嵌在技能里——更新一处，处处生效（skill 里写的注释原文：eliminating drift）
2. **主会话不读门禁文件**：定义在子智能体自己的上下文窗口里读——省主会话 token，职责干净
3. **结果记回文档头**：`> **[Director] Review ([GATE-ID])**: APPROVED [date]` 这种一行记录写进被审文档，**审查结果跟着产出物走**，谁打开文档谁看到它的审批状态

### 深入入口

- 总索引 → [director-gates.md](file:///workspace/.claude/docs/director-gates.md)（28 张表 + 调用模板 + 判决规则全在这）
- 单张样例 → [pr-phase-gate.md](file:///workspace/.claude/docs/director-gates/pr-phase-gate.md)
- 25 个门禁速查 → [13-术语对照表.md](file:///workspace/study-docs/13-术语对照表.md)

---

## 6. 机制三：审查技能（review skills）

**实施方式：Skill 主导，重型的内部再 spawn Agent。** 阶段门禁之外的"专项审查"，全靠这批 `/xxx` 命令。

### 6.1 审查技能分类总表

| 类别 | 技能 | 审什么 |
|------|------|--------|
| **设计文档审查** | `/design-review` | 单份设计文档：完整性、内部一致性、可实现性（交给程序员前） |
| | `/review-all-gdds` | 跨 GDD 全局审查：系统间矛盾、统治策略、经济失衡、认知过载、支柱漂移 |
| | `/consistency-check` | GDD 对照实体注册表扫跨文档冲突（grep 优先） |
| | `/content-audit` | GDD 计划的内容量 vs 实际实现了多少 |
| | `/architecture-review` | GDD 需求 ↔ ADR 追踪矩阵：缺口、ADR 冲突、引擎兼容性 |
| **故事审查** | `/story-readiness` | 故事能不能开工：验收标准清楚吗、有没有开放问题、ADR/依赖有效吗 |
| | `/story-done` | 故事能不能关闭：每条验收标准逐条对证据、偏差如实报告 |
| | `/test-evidence-review` | 测试文件与证据的质量：超出"存在性"，评估断言覆盖度 |
| **代码与资产审查** | `/code-review` | 写完的代码：编码标准、SOLID、可测试性、性能、ADR 合规 |
| | `/asset-audit` | 资产对命名规范/大小预算/格式标准，找孤儿资产 |
| | `/tech-debt` | 扫描技术债指标、维护技术债登记册 |
| | `/balance-check` | 数值平衡：公式与数据里的失衡点、退化策略 |
| **里程碑与发布审查** | `/milestone-review` | 里程碑进度：完成度、质量指标、风险、Go/No-Go 建议 |
| | `/scope-check` | 范围蔓延：当前范围 vs 原计划，量化膨胀，建议砍 |
| | `/smoke-check` | QA 交接前的关键路径冒烟门：自动套件跑不过 = 没准备好 |
| | `/regression-suite` | 测试覆盖映射 GDD 关键路径，修过的 bug 有没有回归测试 |
| | `/security-audit` | 存档篡改、作弊向量、网络攻击、数据暴露、输入校验 |
| | `/release-checklist` | 发布前清单：构建验证、平台认证要求、商店元数据、上线就绪 |
| | `/launch-checklist` | 上线就绪：全部门（代码/内容/商店/营销/社区/基建/法务）go/no-go 签字 |
| **体验审查** | `/ux-review` | UX 规格/HUD/模式库：可访问性、GDD 对齐（只读，只报告不改文件） |
| | `/playtest-report` | 试玩记录结构化成报告 |

### 6.2 故事生命周期审查链（最重要的一条线）

游戏大部分时间在生产阶段"做故事"，一个故事要过三道审查：

```
/create-stories 拆故事
     │  （QL-STORY-READY 审：验收标准可测吗）
     ↓
/story-readiness  ──READY──→  /dev-story 实现（写代码+写测试+存证据）
                                 │  （自动跑：测试证据、解析检查、运行观察、截图存证）
                                 ↓
                            /code-review ──→  /story-done 关闭
                                                 │  QL-TEST-COVERAGE 查覆盖
                                                 │  LP-CODE-REVIEW 查代码（可复用结果）
                                                 │  每条验收标准 ←→ 证据 逐条对照
                                                 │  偏差（GDD/ADR/范围）如实报告
                                                 └─→ 用户点头才标记 Complete
```

### 6.3 审查结果怎么复用：哈希回执机制

`/design-review` 用 [review-receipts.sh](file:///workspace/.claude/scripts/review-receipts.sh) 给文档算**内容指纹**，下次审查时对比：UNCHANGED（没变→复用上次结论）/ CHANGED（变了→重审）/ NEW / GONE。审查不白做，改了才重审——既省钱又保证不漏。这套机制连同"设计改了之后哪些东西过期"的回填问题，在 [回填与哈希重跑机制.md](file:///workspace/study-docs/workflow/回填与哈希重跑机制.md) 有整篇详解。

### 6.4 审查的诚实纪律（贯穿所有审查技能）

- 没数据就写 `NOT ASSESSED — NO DATA`，不许编报告（见 2.4 节）
- 检查不了的项如实标注（如没配引擎就记"Engine validation: NOT ASSESSED — no engine configured"）
- `/ux-review` 这类技能干脆**只读不写**（READ-ONLY，只报告 findings）

### 深入入口

- 逐技能规则 → [skill-rules/](file:///workspace/study-docs/workflow/skill-rules/README.md)（73 个技能的规则抽取文档）
- 测试证据规范 → [test-evidence.md 模板](file:///workspace/.claude/docs/templates/test-evidence.md)
- 15 个软件工程实践逐一讲 → [21-游戏开发流程与软件工程实践.md](file:///workspace/study-docs/21-游戏开发流程与软件工程实践.md)

---

## 7. 机制四：Hook 自动哨兵（机械守卫）

**实施方式：settings.json 注册的 shell 脚本，挂在 Claude Code 工具调用事件上自动触发。** 零判断、零打扰式的底线守卫。

### 7.1 事件 → 脚本 → 检查内容（总表）

注册处：[settings.json](file:///workspace/.claude/settings.json) 的 `hooks` 段。

| 事件 | 脚本 | 守什么 |
|------|------|--------|
| PreToolUse（Bash） | `validate-commit.sh` | commit 前：设计文档分节、JSON 数据文件、硬编码值、TODO 格式 |
| PreToolUse（Bash） | `validate-push.sh` | push/打 tag/merge/release 命令：保护分支（main/master/release/*）警告提醒构建/测试门禁 |
| PreToolUse（Write/Edit） | `validate-registry.sh` | 写注册表前：对比旧文件，删除/重编号条目、非法状态值 → 警告 |
| PreToolUse（Write/Edit） | `validate-write.sh` | 写文件前：禁止覆盖不该覆盖的文件（EPIC.md、引擎项目文件、测试 helpers、技术债册等）、配置键越界、原型文件头、字符串冻结期、子智能体写入白名单 |
| PreToolUse（Read） | `validate-read.sh` | 40KB 以上的大文档**禁止整读**，回你一份"标题→行号"目录，让你分段读 |
| PostToolUse（Write/Edit） | `validate-assets.sh` | 写后：资产 JSON 数据文件、Godot 资产命名 |
| PostToolUse（Write/Edit） | `validate-skill-change.sh` | 技能文件被改 → 提醒跑 `/skill-test` 验证 |
| SubagentStop | `validate-agent-artifact.sh` | 子智能体说"我写好了"但文件不在磁盘上 → 警告（只给人看） |
| SessionStart | `session-start.sh` | 会话开始：加载冲刺上下文、检测可恢复的检查点 |
| SessionStart | `detect-gaps.sh` | 检测缺什么：新项目建议 `/start`，有代码没文档建议 `/reverse-document` |
| SubagentStart / SubagentStop | `log-agent.sh` / `log-agent-stop.sh` | 审计链：每次 spawn 记进 `production/session-logs/agent-audit.log` |
| Stop（每轮结束） | `session-stop.sh` | 记 session log；spawn 计数写 `session-cost.md`（智能体成本记账） |
| PreCompact | `pre-compact.sh` | 压缩前记一行日志 |
| Notification | `notify.sh` | 等待授权/闲置时弹 Windows 通知 |

### 7.2 建议 vs 阻塞：一条光谱

这些哨兵绝大多数是"**警告并放行**"（warns and never blocks）——提醒人和 AI 注意，但不拦动作；真正硬拦（exit 2 阻断工具调用）的只有少数必须当场修的问题，以及读守卫。保护分支的 push 也只是警告。框架作者有意把这个默认值调得偏"建议性"：**机械脚本不替人做决定**。

### 7.3 三条设计原则（都是好工程经验）

1. **"脚本只观察，不裁决"**（scripts emit observations, never verdicts）：确定性脚本看不到 modes/overrides，让它做裁决迟早和配置打架——所以守卫脚本的输出是"磁盘上的事实"，判断留给能看全配置的 AI 和人（原文在 [context-management.md](file:///workspace/.claude/docs/context-management.md)）
2. **fail-open 的自觉**：Windows 没装 Git Bash 时，所有检查体面地全部放行 + 明确告诉你"hooks are off"——宁可漏报也不悄悄坏掉你的工作流
3. **不静默改写用户输入**：评估过 `PreToolUse updatedInput`（自动改掉不规范的 commit message）但**拒绝采用**——"silently editing the user's input contradicts the collaboration protocol: this project blocks and explains rather than acting unasked"（拦下来讲道理，而不是不问自取）
4. **审计链闭环**：`log-agent.sh` 每次 spawn 记一行 → `session-stop.sh` 按会话 ID 汇总 → `session-cost.md` 出"本次会话用了多少个智能体"账单。**审查体系自己也在被记账**

### 深入入口

- hooks 总表 → [hooks-reference.md](file:///workspace/.claude/docs/hooks-reference.md)（含"哪些事件被评估过但不采用"的决策表——很值得读）
- git 门禁细节 → [hooks-reference/ 目录](file:///workspace/.claude/docs/hooks-reference/)（pre-commit-code-quality.md、pre-push-test-gate.md 等）
- 整篇讲 hooks → [05-Hook自动化守卫.md](file:///workspace/study-docs/05-Hook自动化守卫.md)

---

## 8. 机制五：人在环（终审）

**实施方式：协议写死在 CLAUDE.md / 每个 agent 定义 / 每个技能里。** 前四种机制再严，最终拍板的永远是人。

### 8.1 五步协作协议

```
Question（提问澄清）→ Options（给选项）→ Decision（用户选）→ Draft（出草稿）→ Approval（批准写入）
```

配套的硬规则（[CLAUDE.md](file:///workspace/CLAUDE.md)）：

- **每次用 Write/Edit 前必须问**："May I write this to [filepath]?"
- **必须先给草稿或摘要**再请求批准；多文件改动要整个变更集一起批
- **没有用户指令不许 commit**
- **被跳过/被忽略的问题不算答案**：不动作，纯文本重新问，等
- 豁免范围：`active.md` 追加、智能体自己的记忆、编排技能事先指定路径的子智能体新文件（详见 [agent-memory.md](file:///workspace/.claude/rules/agent-memory.md)）

### 8.2 和门禁怎么配合

- 门禁管"**程序上必须有**"（文件在、测试过、标准达）——机器擅长
- 人管"**值不值得**"（这个风险要不要接受、这个方向对不对）——判断力
- 两种典型配合：① 阶段门禁 CONCERNS → 你明确接受风险才过（记录在案）；② 故事关闭 → 证据全齐，最后你点头才标 Complete
- 49 个 agent 定义里几乎每个都写着同样的写入审批纪律（如 producer.md、qa-lead.md）——**人在环不是口号，是每个角色的出厂设定**

### 深入入口

- 协议全文与示例 → [COLLABORATIVE-DESIGN-PRINCIPLE.md](file:///workspace/docs/COLLABORATIVE-DESIGN-PRINCIPLE.md)
- 整篇讲人在环 → [07-协作协议与人在环.md](file:///workspace/study-docs/07-协作协议与人在环.md)

---

## 9. 背后的项目管理与工程化经验（字典）

这套体系把不少行业级的**项目管理**和**软件工程**实践落地了。下面这本"字典"给小白翻译成大白话，并标注在本项目里的落点——每条现在混个脸熟即可，以后用到再回来查。

### 9.1 项目管理经验

| 名词 | 大白话 | 在本项目里 |
|------|--------|-----------|
| **Stage-Gate 流程** | 每个开发阶段出口设"门"，过门才能进下一阶段（产品开发经典方法论） | 7 阶段 × `/gate-check` |
| **Go/No-Go 决策** | 关键节点上明确地"走/不走"，不许含糊带过 | `/milestone-review`、`/launch-checklist` |
| **DoD（完成定义）** | "做完"不是感觉，是清单逐条打勾 | `/story-done` 逐条验收标准 |
| **验收标准（Acceptance Criteria）** | 开工前写好"怎么算合格"，完工照单验收 | `/create-stories` 写进故事，QL-STORY-READY 审可测性 |
| **Epic → Story → Sprint 层级** | 大块工作切成史诗，再切成能几天做完的故事，按冲刺排期 | `/create-epics` → `/create-stories` → `/sprint-plan` |
| **范围蔓延（Scope Creep）** | 不知不觉越做越多，是项目死因第一名 | `/scope-check` 量化膨胀，`/cut` 砍需求 |
| **三重约束（范围/时间/质量）** | 三者互相挤，动了哪个都要重新评估 | PR-SCOPE / PR-SPRINT 审现实性 |
| **风险登记册（Risk Register）** | 把风险写下来盯着，而不是假装没有 | `/milestone-review` 读风险登记表；[模板](file:///workspace/.claude/docs/templates/risk-register-entry.md) |
| **回顾会（Retrospective）** | 冲刺结束复盘：什么做得好/差/下次改什么 | `/retrospective` |
| **垂直切片（Vertical Slice）** | 先把"一条完整体验"薄薄做通，验证整条管线可行再放量 | `/vertical-slice` + CD-PLAYTEST |
| **技术债** | 先凑合后还账的欠债，要记账 | `/tech-debt` 维护登记册 |
| **燃尽图/速率** | 冲刺进度可视化 | `/sprint-status`、`/estimate` |

### 9.2 软件工程经验

| 名词 | 大白话 | 在本项目里 |
|------|--------|-----------|
| **单一事实源（SSOT）** | 一件事只有一个权威记录处，改一处处处生效 | `project.yaml`（配置）、三本注册表（实体/架构/TR） |
| **ADR（架构决策记录）** | 每个重要技术决策记"背景/备选/后果"，日后知为什么这么定 | `/architecture-decision` 写，TD-ADR 审，Superseded 标记推翻 |
| **Trunk-based + 保护分支** | 大家都往主干合，但主干/发布分支受保护 | `validate-push.sh` 警告 main/release/* |
| **数据驱动** | 平衡数值放数据文件，不写死在代码里 | commit 检查硬编码值 |
| **测试金字塔 + 证据** | 单元→集成→冒烟分层测，测试结果要留证据 | `qa.level` 三档、test-evidence 模板、截图存证 |
| **验证驱动（NOT ASSESSED）** | 没验证就明说，不许绿色蒙混 | 见第 2.4 节 |
| **审计追踪** | 谁在什么时候干了什么，可回查 | agent-audit.log、审查记录写进文档头 |
| **fail-open vs fail-closed** | 守卫坏了是放行还是停摆？（本框架哨兵多数 fail-open） | Windows 无 Git Bash 场景 |
| **观察与裁决分离** | 确定性工具只报事实，判断留给能看到全貌的决策者 | "scripts emit observations, never verdicts" |
| **门禁不可自动放行** | 检查者不许自己制造"通过条件" | gate-check 的 Never auto-fix 铁律 |
| **增量审查（指纹缓存）** | 没变的东西不重审，省成本 | review-receipts.sh 哈希回执 |
| **按需加载/上下文预算** | 大文档分段读，定义文件由子智能体自己读 | read guard 40KB、gate 定义下放 |
| **紧急通道也要留痕** | 热修复绕过流程，但审批和审计一样不能少 | `/hotfix`（旁路 sprint 但全程审批+审计） |
| **协作升级路径** | 两个角色意见不合，找共同上级 | [coordination-rules.md](file:///workspace/.claude/docs/coordination-rules.md) |

### 深入入口

- 15 个实践逐个展开（问题→原理）→ [21-游戏开发流程与软件工程实践.md](file:///workspace/study-docs/21-游戏开发流程与软件工程实践.md)

---

## 10. 后续学习索引（怎么逐步吸收）

### 10.1 四轮学习路径

| 轮次 | 读什么 | 达到什么状态 |
|------|--------|-------------|
| **第 1 轮（现在）** | 本篇 0–3 节 + [7阶段逐阶指南](file:///workspace/study-docs/workflow/7阶段逐阶指南.md) 的"0. 必读概念" | 建立总框架：知道有哪五种机制、verdict 四档、rigor 三档 |
| **第 2 轮** | 本篇 4–5 节 + 打开 [director-gates.md](file:///workspace/.claude/docs/director-gates.md) 数一遍 28 张判票；跑一次 `/gate-check` 看报告长什么样 | 能看懂门禁判决、知道每个阶段出口要什么 |
| **第 3 轮** | 本篇 6–8 节 + [05-Hook自动化守卫](file:///workspace/study-docs/05-Hook自动化守卫.md) + [07-协作协议与人在环](file:///workspace/study-docs/07-协作协议与人在环.md) | 理解"skill 编排、agent 判决、hook 守卫、人终审"的完整链路 |
| **第 4 轮** | 第 9 节字典 + [21-游戏开发流程与软件工程实践](file:///workspace/study-docs/21-游戏开发流程与软件工程实践.md) + 按需读下面源码清单 | 能把这套经验搬到自己的项目里 |

### 10.2 按主题的源码清单（以后深入用）

| 主题 | 关键文件 |
|------|---------|
| 门禁总纲 | [director-gates.md](file:///workspace/.claude/docs/director-gates.md)（索引/模式/判决/并行规则全在这一个文件） |
| 阶段门禁执行体 | [gate-check/SKILL.md](file:///workspace/.claude/skills/gate-check/SKILL.md) + references/ 下 7 个文件 |
| 单张门禁定义 | [.claude/docs/director-gates/ 目录](file:///workspace/.claude/docs/director-gates)（28 个文件，每张门禁一个） |
| hooks 注册与清单 | [settings.json](file:///workspace/.claude/settings.json)、[hooks-reference.md](file:///workspace/.claude/docs/hooks-reference.md) |
| git 门禁范例 | [pre-commit-code-quality.md](file:///workspace/.claude/docs/hooks-reference/pre-commit-code-quality.md)、[pre-push-test-gate.md](file:///workspace/.claude/docs/hooks-reference/pre-push-test-gate.md) |
| 人在环协议 | [COLLABORATIVE-DESIGN-PRINCIPLE.md](file:///workspace/docs/COLLABORATIVE-DESIGN-PRINCIPLE.md)、[CLAUDE.md](file:///workspace/CLAUDE.md) |
| 故事审查链 | [story-done/SKILL.md](file:///workspace/.claude/skills/story-done/SKILL.md)、[story-readiness/SKILL.md](file:///workspace/.claude/skills/story-readiness/SKILL.md) |
| 审查诚实纪律 | [code-review/SKILL.md](file:///workspace/.claude/skills/code-review/SKILL.md) 开头一节 |
| 哈希回执 | [review-receipts.sh](file:///workspace/.claude/scripts/review-receipts.sh)、[回填与哈希重跑机制.md](file:///workspace/study-docs/workflow/回填与哈希重跑机制.md) |
| 审计与成本 | [hooks-reference.md 的 Subagent cost visibility 节](file:///workspace/.claude/docs/hooks-reference.md) |
| 配置旋钮 | [config-resolution.md](file:///workspace/.claude/docs/config-resolution.md)、[配置体系与rigor心智模型.md](file:///workspace/study-docs/workflow/配置体系与rigor心智模型.md) |
| 流程总纲 | [WORKFLOW-GUIDE.md](file:///workspace/docs/WORKFLOW-GUIDE.md) |

### 10.3 配套的已有学习文档（交叉引用）

| 想深入哪块 | 读 |
|-----------|-----|
| hooks 整体 | [05-Hook自动化守卫.md](file:///workspace/study-docs/05-Hook自动化守卫.md) |
| 人在环 | [07-协作协议与人在环.md](file:///workspace/study-docs/07-协作协议与人在环.md) |
| 门禁术语速查 | [13-术语对照表.md](file:///workspace/study-docs/13-术语对照表.md) |
| 四机制怎么配合 | [14-四大机制协作工作流.md](file:///workspace/study-docs/14-四大机制协作工作流.md) |
| 工程实践详解 | [21-游戏开发流程与软件工程实践.md](file:///workspace/study-docs/21-游戏开发流程与软件工程实践.md) |
| 7 阶段逐阶细节 | [7阶段逐阶指南.md](file:///workspace/study-docs/workflow/7阶段逐阶指南.md) |
| 概念阶段的四个门禁 | [概念阶段详解.md](file:///workspace/study-docs/workflow/概念阶段详解.md) |
| 系统设计阶段的门禁 | [系统设计阶段详解.md](file:///workspace/study-docs/workflow/系统设计阶段详解.md) |
| 配置/旋钮心法 | [配置体系与rigor心智模型.md](file:///workspace/study-docs/workflow/配置体系与rigor心智模型.md) |
| 哈希重跑/回填 | [回填与哈希重跑机制.md](file:///workspace/study-docs/workflow/回填与哈希重跑机制.md) |
| 技能↔智能体全景 | [技能与智能体映射指南.md](file:///workspace/study-docs/workflow/技能与智能体映射指南.md) |

---

## 11. 小测验与动手

### 小测验（答案都在上文里）

1. `review_mode=lean` 时，28 张总监门禁里哪几张会跑？（答：只跑 4 张 PHASE-GATE；ND-CONSISTENCY 是唯一任何模式都跑的例外）
2. 四总监会审给出 READY / CONCERNS / NOT ASSESSED 三份判决，最终整体算什么？（答：CONCERNS——任何一位 CONCERNS 就把整体顶到至少 CONCERNS）
3. 为什么"NOT ASSESSED"排在"APPROVE"之下而不是之上？（答：没看等于什么都没批准；已知问题可修，未知风险什么都没验证）
4. AI 跑 `/gate-check` 发现缺一份必需文档，它应该怎么办？（答：报 FAIL、指出缺什么、点名该跑哪个技能补——绝不自己造文件凑 PASS）
5. hook 的 validate-push 发现要 push 到 main，会拦截还是放行？（答：警告提醒构建/测试门禁后放行；想硬拦可改 exit 2）

### 动手（建议亲自翻一翻）

1. 打开 [director-gates.md](file:///workspace/.claude/docs/director-gates.md)，对照 5.2 节的表数一遍 28 张门禁，挑一张（如 [pr-sprint.md](file:///workspace/.claude/docs/director-gates/pr-sprint.md)）读它的 Trigger / Context / Verdicts 结构
2. 打开 [settings.json](file:///workspace/.claude/settings.json) 的 hooks 段，对照 7.1 节的表，把"事件 → 脚本"的连线自己走一遍
3. 读 [gate-check/SKILL.md](file:///workspace/.claude/skills/gate-check/SKILL.md) 末尾的 Collaborative Protocol 一节，数一数有多少条"不许自动做"的禁令

---

*本文档为 study-docs/workflow/审核与门禁/ 目录的总索引；后续如需就某一机制写专题深挖，可直接在本目录下增加分篇文档，并回链本文。*
