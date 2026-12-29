# FileRecall v0.6.0-beta.1 — 课程交付工程与验收记录

日期：2026-12-28。状态：功能冻结候选；Windows 实机验收、合并与发行待完成。本记录不把自动化测试等同于实机验收，也不把合成数据库成绩当作真实磁盘或 UI 的端到端性能。

## 1. 需求范围与验收追踪

项目解决“记得某个文件的线索，但忘了文件位置或来源”的问题。最早的 Chrome 扩展与 Windows MVP 需求见 [Issue #15](https://github.com/afarii/FileRecall/issues/15)，以下为最终候选的可核验范围。

| ID | 需求 | 实现位置/方式 | 验收证据 |
| --- | --- | --- | --- |
| R1 | 下载事件、历史导入、来源候选和人工更正 | background.js、context-matcher、download-record-store、history-import | Chrome 110 项回归；实机 A3 |
| R2 | 本地文件索引与重启复用 | indexer、monitor、ntfs-worker、ntfs-catalog、C# NTFS 助手；SQLite | indexer/monitor/NTFS 回归；A1、A2 |
| R3 | 文件名/路径/拼音和多关键词统一检索 | search-service、search-worker、filename-search、search-relevance、unified-search | 搜索回归、50 万合成记录基准；A4 |
| R4 | 可靠、可解释的来源记忆 | Chrome Native Messaging；motw-memory、ntfs-provenance；人工确认与未知状态 | 下载同步/来源记忆/MOTW 测试；A3、A5 |
| R5 | 缺失文件历史、移动与回收站还原 | 文件身份与历史记录、recycle-restore、Windows Shell | 迁移/身份/回收站回归；A5、A6 |
| R6 | 隐私与用户授权 | 本地 SQLite、独立正文授权、来源采集开关/删除 | 来源隐私与索引清理测试；A7 |
| R7 | 离线正文语义与自然语言找回 | smart-query、smart-recovery、E5、本地 worker | 智能找回条件、语义范围、降级测试；A8 |
| R8 | 可安装、可测试、可维护 | Windows Actions、NSIS、托盘、更新通道 | 构建及打包 host 测试；A1、A9 |

超出范围：已覆盖磁盘扇区恢复、源站保证可访问、跨卷文件的无条件身份关联、云同步、任意自然语言指令、签名发行，以及本版不再支持的主动 Motrix/aria2 RPC 同步。已有导入历史保留。

## 2. 体系结构与设计决策

~~~mermaid
flowchart LR
  C[Chrome extension] -->|Native Messaging| N[Native host]
  N --> D[(Download evidence DB)]
  UI[React renderer] <-->|Preload IPC| M[Electron main]
  M <--> W[Search workers]
  M <--> T[NTFS service and worker]
  T <-->|MFT / USN| H[C# NTFS helper]
  T --> I[(NTFS index)]
  T --> S[(MOTW and source memory)]
  M <--> L[Authorized directory monitor]
  L --> F[(File metadata and text DB)]
  D --> W
  I --> W
  S --> W
  F --> W
  W <--> A[Optional local semantic matching]
  M -->|Explicit verified restore| R[Windows Shell]
~~~

- **索引与事实分离：** NTFS 主索引提供文件名和路径，授权目录 SQLite 保存细粒度历史与正文；同步下载事件、来源认定和 MOTW 观察分别持久化。匹配同路径并不是身份确认。
- **响应性：** MFT/USN、普通 SQLite 检索、下载历史及深度搜索由后台服务与工作线程处理。增量更新不应遮挡已有结果；普通即时检索不走 AI 模型。
- **来源证据：** Chrome 事件关联及人工纠正与可修改的 MOTW 线索分开；证据不足时保留候选或未知状态；缺失文件通过来源链接尝试找回，不自动下载。
- **AI：** 中文规则解析得到主题、时间、域名、类型、收藏和状态等结构化条件；候选集合有上限，模型仅补充符合范围的本地正文。来源和时间依据不会被模型猜测。
- **隐私：** 经 UAC 的 NTFS 文件名索引可能包含普通用户无权读取正文的名称/路径。正文读权限由操作系统及用户授权限定。MOTW 采集可暂停和清除；程序不替用户绕过 Windows 文件权限。

详细实现入口见 [桌面开发说明](../desktop/README.md)。

## 3. 版本演进与冻结依据

| 版本系列 | 交付重点 |
| --- | --- |
| 0.1–0.3 | Chrome 下载生命周期、来源上下文、持久化、历史搜索、导入与人工来源标注 |
| 0.4.0–0.4.5 | Electron 桌面端、目录监控、浏览器同步、离线语义、NTFS/USN、MOTW 及预览安装包 |
| 0.4.6–0.4.8 | 拼音、NTFS 增量和主索引、性能隔离、统一 UI 与缓存复用 |
| 0.5.0-beta.1 | 统一历史和找回，源历史异步检索 |
| 0.5.0-beta.2 | 多词文件名相关性与有界候选召回（PR #20） |
| 0.5.0-beta.3–6 | 身份绑定、自动来源记忆、隐私控制、回收站还原及稳定性修复 |
| 0.6.0-beta.1 | 显式自然语言找回，本地语义补充，保持普通检索路径（PR #21） |

原始 [v0.4.5 阶段记录](file-recall-v0.4.5-engineering.md) 保留作为历史，不代表本版当前行为。

冻结功能基线：69ee3b8347127fc0a24c1bcd39159fc804ebad46（[PR #21](https://github.com/afarii/FileRecall/pull/21)）。它建立在 [PR #20](https://github.com/afarii/FileRecall/pull/20) 的 09004ac83333f1922053de58db422669d5a195c0 上。发布收尾分支只允许验收驱动的阻断缺陷修复及文档、测试、构建变更；不追加新功能。

## 4. 自动化质量与性能证据

[PR #21 Windows CI run 46130624677](https://github.com/afarii/FileRecall/actions/runs/46130624677)，2026-11-28，基线 SHA 如上：

| 项目 | 结果 |
| --- | --- |
| Chrome 扩展回归 | 110 通过、0 失败 |
| 桌面 unit test | 87 通过、0 失败、1 跳过（需要打包 host） |
| 打包后 Chrome Native Messaging host | 4 通过、0 失败，其中包含打包环境专用测试 |
| TypeScript、Vite、C# host、NSIS x64 | 构建通过 |
| NTFS 合成性能基准 | 通过 |
| Windows 真实设备安装、UAC、操作闭环 | 本基线未核验，见下一节 |

[PR #20 Windows CI run 45953046504](https://github.com/afarii/FileRecall/actions/runs/45953046504) 同样成功。当前收尾提交需重新运行 CI；上述记录是历史基线证据，不提前宣称新提交通过。收尾首轮 CI [52296452210](https://github.com/afarii/FileRecall/actions/runs/52296452210) 已通过功能回归、性能基准、打包及打包 host 测试，但 beta 版本默认更新频道导致 latest.yml 缺失；因此显式固定 generic 更新频道为 latest（既有 desktop-preview 约定），并增加安装包 SHA-512 与元数据一致性校验。修复后需重跑 CI。

合成基准：node desktop/bench/ntfs-catalog.mjs；500,000 条合成记录，不含真实个人文件名。Windows CI 日志：

| 指标 | P95 |
| --- | ---: |
| 宽泛前缀 | 2.161 ms |
| 高频前缀 | 3.101 ms |
| 拼音 | 0.980 ms |
| 无命中 | 0.227 ms |
| 多词无命中 | 1.501 ms |
| 路径前缀 | 1.500 ms |
| 深度子串 | 39.131 ms |

合成数据库构建 5936.2 ms，70.78 MiB。环境为 CI 的合成 NTFS catalog 查询，不含真实 MFT 枚举、磁盘 IO、IPC、完整 UI 渲染或模型推理端到端时间。真实设备冷启动、磁盘规模、CPU/内存开销待另行测量。

## 5. Windows 实机验收（待执行）

使用专用 Windows 测试用户/测试目录和非敏感样本。不要为试验删除私人文件或清除真实个人数据库。全部用例初始均为待验收，应记录版本、提交、安装包 SHA-256、平台、结果与匿名证据；失败的阻断用例须修复后重新测试。

| ID | 操作 | 期望 | 状态 |
| --- | --- | --- | --- |
| A1 | 从候选 CI 安装；使用旧版测试数据覆盖升级 | 启动成功；授权、收藏、历史仍可读 | 待验收 |
| A2 | UAC 授权/取消/重试，首次索引，重启；创建和重命名测试文件 | 缓存可复用、USN 新结果可见；不误报不可访问文件 | 待验收 |
| A3 | Chrome 加载同提交扩展，下载测试文件并同步两次 | 记录不重复；正确保留来源/未知状态 | 待验收 |
| A4 | 中文、英文、sy pdf / pdf sy、多词与拼音检索 | 正常响应；关键词及词序行为符合需求；可定位文件 | 待验收 |
| A5 | 确认来源；同卷移动/改名；旧路径放不同测试文件；删除后按站点搜 | 核验身份；旧证据不错误转移；历史可检索 | 待验收 |
| A6 | 移入回收站后还原；另建原路径同名冲突 | 核验后还原；冲突时不主动覆盖；失败提示明确 | 待验收 |
| A7 | 暂停/清除测试来源记忆及授权正文索引 | 控制生效；磁盘文件与独立 Chrome 记录保留 | 待验收 |
| A8 | AI 找回：上周下载 PDF、GitHub 资料、收藏；不装模型测试，再选择模型补充 | 时间证据清晰；元数据查询无需模型；可选补充限于授权正文 | 待验收 |
| A9 | 关闭至托盘、热键恢复、完全退出、再次启动 | 窗口恢复、退出不挂起、数据保留 | 待验收 |

A1–A9 任一关键功能阻断、数据损坏、隐私越权或安装失败，均暂停发行；无关紧要的美观问题可记入后续迭代。

## 6. 发布清单

- [ ] 核对 PR #20 和 #21 的目标分支及确认顺序；不得丢弃依赖分支提交。
- [ ] 收尾提交与最终 main CI 成功，并核对构建对应 SHA。
- [ ] 执行 A1–A9 的实机验收；确认剩余限制和未签名提示。
- [ ] 固定版本标签及最终源码 SHA；生成同一构建的 NSIS installer、block map、latest.yml、Chrome ZIP 和 SHA-256 清单。
- [ ] 正式发布需维护者授权。若更新 desktop-preview，先上传对应版本 exe/blockmap，再更新 latest.yml；保留旧安装包。不得发布尚未验收的候选。
- [ ] 在 Issue #15 中记录最终验收，不把测试未执行的验收项勾选为通过。
- [ ] 课程报告按教师模板补充作者/分工、需求建模、设计图、测试证据与非敏感截图。不得编造姓名、测试结果或用户评价。

## 7. 发布说明草案（待批准）

FileRecall Desktop v0.6.0-beta.1：统一搜索、来源关联与本地 AI 找回候选版。本版保留 v0.5 的文件名/拼音多词检索、MFT/USN 索引与来源历史能力，在显式 AI 模式下支持中文自然语言的相对时间、来源网站、文件类型、状态和收藏条件，并可按授权范围使用本地正文语义匹配辅助找回。不引入云端文件服务。独立 Motrix/aria2 连接已移除，历史记录保留。

Windows 10/11 x64，安装包未签名，需验证与源码提交对应的校验和。来源记忆受证据可获得性、文件身份和权限限制；不可将其当作数据恢复工具。

## 8. 2026-12-28 Windows 验收结果与阻断处置

验收对象为 CI 52296974148、commit 3531e70；该次 CI 确实通过全部构建及校验，生成桌面与扩展 artifact。随后独立实机验收结论为 **NO-GO**；该提交不得宣称已经实机验收或发布。

| 验收项 | 实测结论 |
| --- | --- |
| A1 | FAIL：旧安装卸载步骤退出 2；绕行解包/运行副本不等于覆盖升级。 |
| A2 | BLOCKED：UAC 未完成，USN 未测；授权目录监控局部通过，但默认文件名检索漏召回。 |
| A3 | PASS：Chrome 来源捕获及两次同步幂等。 |
| A4 | FAIL：已有 NTFS 缓存而助手未连接时，本地授权文件名/拼音/多词组合漏召回。 |
| A5 | BLOCKED：Chrome 来源确认及改名、身份替换通过；删除后找回和 Windows 来源链未验。 |
| A6 | BLOCKED：无受信 Windows 来源身份，未进行回收站还原。 |
| A7 | BLOCKED：正文清除与重建通过；Windows 来源记忆为空，不能证明非空数据清除。 |
| A8 | PASS（质量保留）：结构化及限定范围的语义补充正常，相关性偏宽。 |
| A9 | PASS（运行副本）：热键/退出/重启数据保留；安装路径启动仍未验证。 |

测试隔离事故：首次 Chrome Native Messaging 写入了真实用户数据库中的一条合成记录。测试者移除了该条记录，完整性检查通过；数据库未恢复到原字节级哈希和原伴随文件状态。其余个人数据基线核对一致。这是测试隔离失误，不是已确认软件缺陷。后续测试使用专用 Windows 用户或 VM，不得再操作真实个人注册表或数据库。

修复候选处置：缓存/部分建立的 NTFS 索引不再声明权威覆盖授权目录；保留本地文件名回退与辅助正文/历史检索，并增加同盘缓存断连/索引未完成回归。A1 根因仍未确认，增加隔离 GitHub-hosted Windows 新安装、旧公开版本覆盖升级和同版本重装 smoke test；自动化结果不能替代用户机器交互式安装和旧配置验证。修复后必须重新验收 A1、A2、A4、A5、A6、A7，回归 A3/A8/A9，方可解除 NO-GO。
