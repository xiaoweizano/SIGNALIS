import '../../models/article.dart';
import '../../models/briefing.dart';
import '../../models/feed_source.dart';
import '../../models/repo.dart';

/// Demo intelligence used by Phase 1. Replace with repository-backed data in
/// Phase 2 (RSS) / Phase 4 (GitHub). All values are illustrative.
List<Article> seedArticles() {
  return <Article>[
    Article(
      id: 'signal-edge-multimodal',
      sourceId: 'src-arxiv',
      sourceName: 'arXiv Signal',
      title: '端侧多模态推理进入 3B 参数时代：新架构把首字延迟压到 80ms',
      summary: '一组新的稀疏路由与蒸馏组合，让 3B 级多模态模型在移动端完成图像、语音与文本联合推理，功耗接近上一代纯文本模型。',
      content:
          '过去一年，端侧模型的主要瓶颈不是参数量，而是多模态编码器带来的内存带宽与首字延迟。最新一批实验把视觉编码器压缩到原来的三分之一，并用稀疏路由只激活与当前查询相关的专家。\n\n'
          '在骁龙与 Apple Silicon 的对照测试中，3B 级模型处理一张 1024×1024 图片并回答三个问题的端到端延迟降到 80ms 左右，接近纯文本模型的表现。更关键的是，量化后的模型在中文 OCR 与图表理解任务上没有出现明显退化。\n\n'
          '这并不意味着端侧已经可以替代云端大模型。长上下文、复杂工具调用和高质量代码生成仍然需要更大的模型。但“端侧做感知与初筛、云端做深度推理”的分工正在变得清晰。',
      author: 'Signal Desk',
      publishedAt: DateTime(2026, 12, 4, 9, 10),
      category: SignalCategory.ai,
      tags: <String>['端侧', '多模态', '推理'],
      confidence: 0.94,
      momentum: 0.72,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-open-agents',
      sourceId: 'src-github',
      sourceName: 'GitHub Pulse',
      title:
          'Open coding agents match closed models on repository-level benchmarks',
      summary:
          'A new wave of open-weight coding agents is closing the gap on multi-file repository tasks, with tool use and test-driven repair driving most of the gain.',
      content:
          'Repository-level coding benchmarks have become the most credible proxy for real engineering work. The latest open-weight agents now solve a majority of multi-file tasks that required a closed model only a few months ago.\n\n'
          'The improvement is less about raw model size and more about harness design: better repository maps, tighter test loops, and cheaper retries. Several teams report that a smaller model with a disciplined repair loop beats a larger model used zero-shot.\n\n'
          'The practical implication is a shift in cost structure. Teams can run more experiments locally, keep sensitive code on-device, and reserve closed models for the hardest planning steps.',
      author: 'GitHub Pulse',
      publishedAt: DateTime(2026, 12, 4, 7, 40),
      category: SignalCategory.ai,
      tags: <String>['open-source', 'agents', 'benchmark'],
      confidence: 0.9,
      momentum: 0.64,
      language: 'en',
      isDemo: true,
    ),
    Article(
      id: 'signal-topological-qubit',
      sourceId: 'src-nature',
      sourceName: 'Nature Briefing',
      title: '拓扑量子纠错重复性达到 99.2%，但距离容错仍差一个数量级',
      summary: '多个实验室独立复现了拓扑量子比特的纠错流程，错误率稳定下降，但逻辑量子比特的寿命仍不足以支撑实用算法。',
      content:
          '拓扑量子计算一直被寄予厚望，因为它理论上对局部噪声更鲁棒。最新一轮实验把重点放在“可重复性”而不是单次最好成绩：三个独立装置在相同协议下给出了接近的结果。\n\n'
          '99.2% 的纠错重复性是一个重要里程碑，但逻辑错误率仍比实用容错阈值高出一个数量级。研究团队认为，下一步的关键是改进测量链路，而不是继续增加物理量子比特数量。\n\n'
          '对产业而言，这意味着量子优势的时间表仍需谨慎解读。短期更现实的机会在量子传感、材料模拟和专用优化，而不是通用容错计算。',
      author: 'Nature Briefing',
      publishedAt: DateTime(2026, 12, 4, 6, 20),
      category: SignalCategory.quantum,
      tags: <String>['量子纠错', '拓扑', '实验'],
      confidence: 0.88,
      momentum: 0.41,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-humanoid-night-shift',
      sourceId: 'src-ieee',
      sourceName: 'IEEE Spectrum',
      title: '通用人形机器人开始在仓储夜班承担连续 6 小时搬运',
      summary: '一家物流企业公布了连续夜班测试数据：人形机器人在混合货架环境中完成搬运与补货，人工接管率降到每班 2.3 次。',
      content:
          '人形机器人的商业化路径正在从演示走向可量化的运营指标。最新公布的数据来自一个真实仓储夜班场景，机器人需要在窄通道、混合货架和临时障碍之间完成搬运与补货。\n\n'
          '测试的亮点不是速度，而是连续运行能力：6 小时内人工接管率降到每班 2.3 次，主要剩余问题集中在软包抓取和异常货物识别。运营方表示，只有在接管率稳定低于每班 1 次后才会扩大部署。\n\n'
          '这组数据说明，具身智能的瓶颈正从“能不能做”转向“能不能稳定做”。数据闭环、远程运维和故障恢复将决定规模化速度。',
      author: 'IEEE Spectrum',
      publishedAt: DateTime(2026, 12, 3, 23, 15),
      category: SignalCategory.robotics,
      tags: <String>['人形机器人', '仓储', '运营'],
      confidence: 0.82,
      momentum: 0.55,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-reusable-upper-stage',
      sourceId: 'src-space',
      sourceName: 'Space Signal',
      title: '可重复使用上面级完成第 50 次回收，单次成本下降 38%',
      summary: '一家商业航天公司完成了上面级的第 50 次回收，复用周期缩短到 21 天，单次发射成本随之下降。',
      content:
          '上面级复用比一级回收更难，因为它需要在轨道环境中长期存活并重新点火。第 50 次回收意味着这套流程已经从试验进入稳定运营。\n\n'
          '公司公布的数据显示，复用周期从早期的 60 天缩短到 21 天，单次成本下降 38%。真正的挑战转向地面周转、检测自动化与供应链一致性。\n\n'
          '对卫星运营商而言，更低的入轨成本会改变星座补网策略；对竞争者而言，复用能力正在成为进入市场的门槛。',
      author: 'Space Signal',
      publishedAt: DateTime(2026, 12, 3, 18, 5),
      category: SignalCategory.space,
      tags: <String>['可复用', '上面级', '成本'],
      confidence: 0.8,
      momentum: 0.35,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-base-editing',
      sourceId: 'src-nature',
      sourceName: 'Nature Briefing',
      title: '碱基编辑疗法进入关键临床阶段：首批患者随访 12 个月',
      summary: '首批接受碱基编辑治疗的患者完成了 12 个月随访，关键安全性与有效性指标达到预设终点。',
      content: '碱基编辑不切断 DNA 双链，理论上能降低某些脱靶风险。最新公布的 12 个月随访数据是这一路线走向主流的关键节点。\n\n'
          '研究团队报告了稳定的编辑效率与可控的免疫反应，但长期脱靶监测仍是监管关注重点。下一个里程碑将是更大样本的随机对照试验。\n\n'
          '如果结果能够复现，碱基编辑有望在遗传病、心血管和肿瘤领域打开新的治疗窗口；成本与可及性将成为商业化阶段的核心问题。',
      author: 'Nature Briefing',
      publishedAt: DateTime(2026, 12, 3, 14, 30),
      category: SignalCategory.biotech,
      tags: <String>['碱基编辑', '临床', '基因治疗'],
      confidence: 0.86,
      momentum: 0.28,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-gaa-yield',
      sourceId: 'src-semiconductor',
      sourceName: 'Semiconductor Today',
      title: '2nm GAA 良率突破 60%，量产窗口提前一个季度',
      summary: '先进制程的良率爬坡快于预期，设备与材料供应链开始为提前到来的量产窗口做准备。',
      content: '环绕栅极晶体管是 2nm 世代的核心结构变化。良率突破 60% 意味着首批客户可以开始更激进的产品导入计划。\n\n'
          '供应链的瓶颈正在从光刻转向先进封装、供电与散热。多家设备厂商表示，订单能见度已经延伸到明年下半年。\n\n'
          '对设计公司而言，制程升级的收益不再只来自晶体管密度，更多来自封装与系统级协同。先进制程的竞争正在变成系统工程的竞争。',
      author: 'Semiconductor Today',
      publishedAt: DateTime(2026, 12, 3, 11, 45),
      category: SignalCategory.chips,
      tags: <String>['2nm', 'GAA', '良率'],
      confidence: 0.84,
      momentum: 0.47,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-pqc-migration',
      sourceId: 'src-security',
      sourceName: 'Security Desk',
      title: '后量子迁移期限逼近：企业密码资产盘点成为新瓶颈',
      summary: '监管时间表逐渐清晰，但多数企业仍缺少完整的密码资产清单，迁移工作被卡在发现阶段。',
      content:
          '后量子密码迁移的第一步不是替换算法，而是知道哪些系统在使用哪些算法。多数大型组织的密码资产分散在遗留系统、第三方服务和嵌入式设备中。\n\n'
          '安全团队报告称，资产发现阶段占用了超过一半的迁移预算。自动化扫描与供应商问卷正在成为新的基础设施。\n\n'
          '迁移窗口的紧迫性来自“先收集、后解密”的风险模型：今天被截获的加密流量，可能在量子计算成熟后被回溯破解。',
      author: 'Security Desk',
      publishedAt: DateTime(2026, 12, 2, 16, 10),
      category: SignalCategory.security,
      tags: <String>['后量子', '密码迁移', '合规'],
      confidence: 0.78,
      momentum: 0.22,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-liquid-cooling',
      sourceId: 'src-ieee',
      sourceName: 'IEEE Spectrum',
      title: '数据中心液冷从试点走向默认配置：PUE 降至 1.08',
      summary: '高密度机柜推动液冷成为新建数据中心的默认方案，运维工具与标准正在快速补齐。',
      content: '随着单机柜功率密度持续上升，传统风冷的边际收益越来越低。液冷从少数高性能计算场景走向通用数据中心。\n\n'
          '新建项目的实测 PUE 降到 1.08，显著低于风冷基线。挑战转向运维能力、泄漏检测和跨供应商兼容性。\n\n'
          '液冷不只是散热问题，它正在改变机房布局、供电架构和服务器生命周期管理。',
      author: 'IEEE Spectrum',
      publishedAt: DateTime(2026, 12, 2, 9, 0),
      category: SignalCategory.climate,
      tags: <String>['液冷', '数据中心', '能效'],
      confidence: 0.74,
      momentum: 0.18,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-robot-foundation-model',
      sourceId: 'src-github',
      sourceName: 'GitHub Pulse',
      title: '开源机器人基础模型发布：单卡可跑，支持跨形态迁移',
      summary: '一个面向机器人操作的开源基础模型支持多种机械臂与夹爪，单张消费级显卡即可完成微调。',
      content: '机器人基础模型的碎片化一直阻碍社区复现。最新发布的开源项目试图用统一的动作空间与视觉编码器覆盖多种硬件形态。\n\n'
          '项目提供了小样本微调脚本与仿真基准，单卡即可完成适配。早期用户报告了从桌面机械臂到移动操作平台的迁移效果。\n\n'
          '开源并不等于开箱即用，真实环境的传感器噪声与安全约束仍需大量工程工作；但它显著降低了研究与原型验证的门槛。',
      author: 'GitHub Pulse',
      publishedAt: DateTime(2026, 12, 2, 8, 20),
      category: SignalCategory.robotics,
      tags: <String>['机器人', '基础模型', '开源'],
      confidence: 0.89,
      momentum: 0.61,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-ssm-long-context',
      sourceId: 'src-arxiv',
      sourceName: 'arXiv Signal',
      title: '注意力机制之外：状态空间模型在长上下文任务上反超',
      summary: '新的混合状态空间架构在超长文档检索与代码库理解任务上取得领先，同时显著降低推理内存。',
      content: '长上下文一直是注意力机制的成本痛点。状态空间模型的线性复杂度提供了另一种选择，但过去在精确检索任务上表现不佳。\n\n'
          '最新工作把局部注意力与状态空间层混合，在保持线性复杂度的同时恢复了精确检索能力。基准显示，在百万级 token 的代码库理解任务上，内存占用显著下降。\n\n'
          '这类架构的工程价值可能大于榜单意义：更低的内存意味着更便宜的私有化部署与更长的上下文窗口。',
      author: 'Signal Desk',
      publishedAt: DateTime(2026, 12, 1, 17, 40),
      category: SignalCategory.ai,
      tags: <String>['SSM', '长上下文', '架构'],
      confidence: 0.81,
      momentum: 0.39,
      language: 'zh',
      isDemo: true,
    ),
    Article(
      id: 'signal-lunar-relay',
      sourceId: 'src-space',
      sourceName: 'Space Signal',
      title: '月球通信中继星座完成首次全链路测试',
      summary: '中继星座在月球背面与地球之间完成连续通信测试，为后续着陆任务提供通信基线。',
      content: '月球背面无法直接与地球通信，中继星座是解决这一问题的关键基础设施。首次全链路测试验证了轨道、天线与地面站的协同。\n\n'
          '测试覆盖了高动态多普勒补偿、断续链路恢复与多用户调度。运营团队表示，下一步将提升带宽并验证长期自主运行能力。\n\n'
          '通信基础设施的成熟会降低后续探测任务的系统复杂度，也会改变月球科研站的部署节奏。',
      author: 'Space Signal',
      publishedAt: DateTime(2026, 12, 1, 10, 5),
      category: SignalCategory.space,
      tags: <String>['月球', '中继', '通信'],
      confidence: 0.76,
      momentum: 0.12,
      language: 'zh',
      isDemo: true,
    ),
  ];
}

List<FeedSource> seedSources() {
  return <FeedSource>[
    FeedSource(
      id: 'src-arxiv',
      name: 'arXiv Signal',
      url: 'https://arxiv.org/rss/cs.AI',
      kind: SourceKind.rss,
      category: 'AI 与模型',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: DateTime(2026, 12, 4, 9, 30),
      articlesToday: 6,
    ),
    FeedSource(
      id: 'src-github',
      name: 'GitHub Pulse',
      url: 'https://github.com/trending',
      kind: SourceKind.rss,
      category: '开源生态',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: DateTime(2026, 12, 4, 9, 20),
      articlesToday: 4,
    ),
    FeedSource(
      id: 'src-nature',
      name: 'Nature Briefing',
      url: 'https://www.nature.com/nature.rss',
      kind: SourceKind.rss,
      category: '科研',
      enabled: true,
      health: SourceHealth.degraded,
      lastFetchedAt: DateTime(2026, 12, 4, 8, 10),
      articlesToday: 2,
      error: '最近一次同步耗时 38s，超过阈值',
    ),
    FeedSource(
      id: 'src-ieee',
      name: 'IEEE Spectrum',
      url: 'https://spectrum.ieee.org/feeds/feed.rss',
      kind: SourceKind.rss,
      category: '工程',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: DateTime(2026, 12, 4, 8, 55),
      articlesToday: 3,
    ),
    FeedSource(
      id: 'src-space',
      name: 'Space Signal',
      url: 'https://example.com/space/atom.xml',
      kind: SourceKind.atom,
      category: '航天',
      enabled: true,
      health: SourceHealth.offline,
      lastFetchedAt: DateTime(2026, 12, 3, 22, 40),
      articlesToday: 0,
      error: 'TLS handshake timeout（演示数据）',
    ),
    FeedSource(
      id: 'src-semiconductor',
      name: 'Semiconductor Today',
      url: 'https://www.semiconductor-today.com/rss.xml',
      kind: SourceKind.rss,
      category: '半导体',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: DateTime(2026, 12, 4, 8, 5),
      articlesToday: 2,
    ),
    FeedSource(
      id: 'src-security',
      name: 'Security Desk',
      url: 'https://example.com/security/rss.xml',
      kind: SourceKind.rss,
      category: '安全',
      enabled: true,
      health: SourceHealth.online,
      lastFetchedAt: DateTime(2026, 12, 4, 7, 50),
      articlesToday: 1,
    ),
  ];
}

List<Repo> seedRepos() {
  return <Repo>[
    Repo(
      id: 'repo-transformers',
      fullName: 'huggingface/transformers',
      description:
          'State-of-the-art machine learning models for text, vision and audio.',
      url: 'https://github.com/huggingface/transformers',
      language: 'Python',
      topics: <String>['nlp', 'transformers', 'pytorch'],
      stars: 158420,
      forks: 32110,
      growthPercent: 6.2,
      followed: true,
      starHistory: <double>[
        150200,
        151300,
        152100,
        153000,
        155200,
        156400,
        158420
      ],
    ),
    Repo(
      id: 'repo-ollama',
      fullName: 'ollama/ollama',
      description: 'Get up and running with large language models locally.',
      url: 'https://github.com/ollama/ollama',
      language: 'Go',
      topics: <String>['llm', 'local', 'inference'],
      stars: 98400,
      forks: 7600,
      growthPercent: 12.8,
      followed: true,
      starHistory: <double>[87200, 89100, 90700, 92300, 94100, 96200, 98400],
    ),
    Repo(
      id: 'repo-dify',
      fullName: 'langgenius/dify',
      description:
          'Production-ready platform for agentic workflow development.',
      url: 'https://github.com/langgenius/dify',
      language: 'TypeScript',
      topics: <String>['agents', 'rag', 'llmops'],
      stars: 61200,
      forks: 9200,
      growthPercent: 15.1,
      followed: true,
      starHistory: <double>[52100, 53800, 55100, 56700, 58200, 59800, 61200],
    ),
    Repo(
      id: 'repo-autogen',
      fullName: 'microsoft/autogen',
      description: 'A programming framework for agentic AI.',
      url: 'https://github.com/microsoft/autogen',
      language: 'Python',
      topics: <String>['agents', 'multi-agent', 'llm'],
      stars: 52400,
      forks: 8200,
      growthPercent: 9.4,
      followed: false,
      starHistory: <double>[47800, 48500, 49100, 49900, 50600, 51500, 52400],
    ),
    Repo(
      id: 'repo-llama-cpp',
      fullName: 'ggml-org/llama.cpp',
      description: 'LLM inference in C/C++ with minimal dependencies.',
      url: 'https://github.com/ggml-org/llama.cpp',
      language: 'C++',
      topics: <String>['inference', 'quantization', 'cpp'],
      stars: 84200,
      forks: 12900,
      growthPercent: 4.8,
      followed: false,
      starHistory: <double>[80300, 81100, 81700, 82300, 82900, 83600, 84200],
    ),
    Repo(
      id: 'repo-mcp-servers',
      fullName: 'modelcontextprotocol/servers',
      description: 'Reference servers for the Model Context Protocol.',
      url: 'https://github.com/modelcontextprotocol/servers',
      language: 'TypeScript',
      topics: <String>['mcp', 'tools', 'protocol'],
      stars: 32600,
      forks: 3100,
      growthPercent: 31.2,
      followed: false,
      starHistory: <double>[24800, 25900, 27100, 28600, 29900, 31200, 32600],
    ),
  ];
}

List<Briefing> seedBriefings() => <Briefing>[];
