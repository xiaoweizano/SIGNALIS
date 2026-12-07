import '../../models/article.dart';

/// Rule-based classifier: keyword hits per category with a small tie-break on
/// source name. The AI classifier can replace this behind the same interface.
class RuleClassifier {
  const RuleClassifier();

  static const Map<SignalCategory, List<String>> _keywords =
      <SignalCategory, List<String>>{
    SignalCategory.ai: <String>[
      'ai',
      'llm',
      'language model',
      'transformer',
      'agent',
      'multimodal',
      '大模型',
      '人工智能',
      '智能体',
      '多模态',
      '推理',
      '机器学习',
      '深度学习',
    ],
    SignalCategory.quantum: <String>[
      'quantum',
      'qubit',
      '量子',
      '拓扑量子',
      '量子纠错',
      '量子计算',
    ],
    SignalCategory.robotics: <String>[
      'robot',
      'robotics',
      'humanoid',
      'embodied',
      '机器人',
      '人形',
      '具身智能',
      '机械臂',
    ],
    SignalCategory.space: <String>[
      'rocket',
      'launch',
      'satellite',
      'lunar',
      'orbit',
      '航天',
      '火箭',
      '卫星',
      '月球',
      '发射',
    ],
    SignalCategory.biotech: <String>[
      'gene',
      'crispr',
      'clinical',
      'biotech',
      'therapy',
      '基因',
      '临床',
      '生物',
      '疗法',
      '碱基编辑',
    ],
    SignalCategory.energy: <String>[
      'battery',
      'solar',
      'hydrogen',
      'grid',
      'energy',
      '电池',
      '光伏',
      '氢能',
      '储能',
      '能源',
    ],
    SignalCategory.chips: <String>[
      'chip',
      'semiconductor',
      'tsmc',
      '2nm',
      'gaa',
      'fab',
      'silicon',
      'gpu',
      'cpu',
      'risc-v',
      'spice',
      'circuit',
      '芯片',
      '半导体',
      '制程',
      '良率',
      '晶圆',
    ],
    SignalCategory.security: <String>[
      'security',
      'vulnerability',
      'malware',
      'post-quantum',
      'encryption',
      'pqc',
      'sha-1',
      'signature',
      'cryptography',
      'ssh',
      'tls',
      'openssl',
      '安全',
      '漏洞',
      '攻击',
      '加密',
      '后量子',
      '密码',
    ],
    SignalCategory.climate: <String>[
      'climate',
      'carbon',
      'emission',
      'cooling',
      'sustainability',
      '气候',
      '碳',
      '排放',
      '液冷',
      '节能',
    ],
  };

  SignalCategory classify({
    required String title,
    String body = '',
    List<String> tags = const <String>[],
    String sourceName = '',
  }) {
    final String haystack =
        '${title.toLowerCase()} ${body.toLowerCase()} ${tags.join(' ').toLowerCase()} ${sourceName.toLowerCase()}';
    SignalCategory best = SignalCategory.other;
    int bestHits = 0;
    for (final MapEntry<SignalCategory, List<String>> entry
        in _keywords.entries) {
      int hits = 0;
      for (final String keyword in entry.value) {
        if (haystack.contains(keyword)) {
          hits += keyword.length >= 3 ? 2 : 1;
        }
      }
      if (hits > bestHits) {
        bestHits = hits;
        best = entry.key;
      }
    }
    return bestHits == 0 ? SignalCategory.other : best;
  }

  List<String> extractTags(String title) {
    final List<String> tags = <String>[];
    for (final MapEntry<SignalCategory, List<String>> entry
        in _keywords.entries) {
      for (final String keyword in entry.value) {
        if (keyword.length >= 2 && title.toLowerCase().contains(keyword)) {
          tags.add(keyword);
        }
      }
    }
    return tags.toSet().take(5).toList();
  }
}
