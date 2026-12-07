// ignore_for_file: deprecated_member_use
import 'package:flutter/material.dart';

import '../../core/strings.dart';

import '../../theme/tokens.dart';
import '../../theme/typography.dart';
import '../../widgets/brand_background.dart';
import '../../widgets/brand_logo.dart';
import '../../widgets/panel.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.voidBlue,
      body: BrandBackground(
        child: SafeArea(
          child: Column(
            children: <Widget>[
              Align(
                alignment: Alignment.centerLeft,
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: IconButton(
                    tooltip: '返回',
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(Icons.arrow_back, size: 20),
                    color: AppColors.silver,
                  ),
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(28, 8, 28, 48),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 720),
                      child: Column(
                        children: <Widget>[
                          const BrandLogo(size: 168),
                          const SizedBox(height: 26),
                          const Text(
                            'SIGNALIS',
                            style: AppType.wordmark,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'SEE WHAT COMES NEXT.',
                            style: AppType.tagline,
                          ),
                          const SizedBox(height: 18),
                          Text(
                            AppStrings.ofContext(context).positioning,
                            style: AppType.bodyMuted.copyWith(fontSize: 15),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 28),
                          const Wrap(
                            spacing: 18,
                            runSpacing: 10,
                            alignment: WrapAlignment.center,
                            children: <Widget>[
                              _Principle('DISCOVER'),
                              _Principle('ANALYZE'),
                              _Principle('ANTICIPATE'),
                            ],
                          ),
                          const SizedBox(height: 36),
                          SignalisPanel(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                SectionHeader(
                                  title: AppStrings.ofContext(context)
                                      .aboutVersion,
                                  subtitle: 'Phase 8',
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  'SIGNALIS 1.0.0+1 · Flutter 3.50.1\n'
                                  'Logo 使用用户指定的原始蓝紫色 S 形轨道资产，未重绘、改色、裁剪或叠加。'
                                  '轨道与雷达图形仅作为界面支撑，不与 Logo 融合。',
                                  style: AppType.bodyMuted,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  '© SIGNALIS. 品牌色彩与排版用于界面与支撑表面。',
                                  style: AppType.meta,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Principle extends StatelessWidget {
  const _Principle(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: AppColors.electricViolet,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 7),
        Text(label, style: AppType.label.copyWith(color: AppColors.mutedSteel)),
      ],
    );
  }
}
