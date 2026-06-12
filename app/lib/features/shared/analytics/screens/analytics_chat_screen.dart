import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:provider/provider.dart';
import 'package:profexcellent/core/constants/app_constants.dart';
import 'package:profexcellent/core/widgets/prof_empty_state.dart';
import 'package:profexcellent/core/widgets/prof_snackbar.dart';
import 'package:profexcellent/features/shared/analytics/providers/analytics_provider.dart';
import 'package:profexcellent/features/shared/analytics/widgets/ai_generation_progress_widget.dart';
import 'package:profexcellent/features/auth/providers/auth_provider.dart';

class AnalyticsChatScreen extends StatefulWidget {
  const AnalyticsChatScreen({super.key});

  @override
  State<AnalyticsChatScreen> createState() => _AnalyticsChatScreenState();
}

class _AnalyticsChatScreenState extends State<AnalyticsChatScreen> {
  final TextEditingController _textCtrl = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      final schoolId = context.read<AuthProvider>().user?.schoolId ?? '';
      final prov = context.read<AnalyticsProvider>();
      await Future.wait([
        prov.loadChatMessages(schoolId),
        prov.loadPromptSuggestions(schoolId),
      ]);
    });
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prov = context.watch<AnalyticsProvider>();
    final messages = prov.chatMessages;

    return Scaffold(
      appBar: AppBar(
        title: Text('analytics.chat.title'.tr()),
      ),
      body: Column(
        children: [
          if (prov.isSendingChat)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.md,
                AppSpacing.sm,
                AppSpacing.md,
                0,
              ),
              child: AiGenerationProgressWidget(
                progress: 78,
                labelKey: 'analytics.chat.generating',
                subtitleKey: 'analytics.chat.generating_subtitle',
              ),
            ),
          if (prov.promptSuggestions.isNotEmpty)
            SizedBox(
              height: 48,
              child: ListView.separated(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                scrollDirection: Axis.horizontal,
                itemCount: prov.promptSuggestions.length,
                separatorBuilder: (_, __) => const SizedBox(width: 6),
                itemBuilder: (_, i) {
                  return ActionChip(
                    label: Text(prov.promptSuggestions[i]),
                    onPressed: () => _textCtrl.text = prov.promptSuggestions[i],
                  );
                },
              ),
            ),
          Expanded(
            child: messages.isEmpty
                ? ProfEmptyState(
                    icon: Icons.auto_awesome_outlined,
                    title: 'analytics.chat.title'.tr(),
                    subtitle: 'analytics.chat.empty'.tr(),
                  )
                : ListView.builder(
                    controller: _scrollCtrl,
                    padding: const EdgeInsets.all(AppSpacing.md),
                    itemCount: messages.length,
                    itemBuilder: (_, i) {
                      final msg = messages[i];
                      final isUser = msg.isUser;
                      final align = isUser
                          ? CrossAxisAlignment.end
                          : CrossAxisAlignment.start;
                      final bubbleColor = isUser
                          ? AppColors.primary
                          : const Color(0xFF4F46E5).withValues(alpha: 0.14);
                      final textColor = isUser
                          ? Colors.white
                          : Theme.of(context).colorScheme.onSurface;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          crossAxisAlignment: align,
                          children: [
                            Container(
                              constraints: BoxConstraints(
                                maxWidth:
                                    MediaQuery.of(context).size.width * 0.82,
                              ),
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: bubbleColor,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: isUser
                                  ? Text(
                                      msg.contentMarkdown,
                                      style: AppTextStyles.forLocale(
                                        context,
                                        color: textColor,
                                        size: 13,
                                        weight: FontWeight.w400,
                                      ),
                                    )
                                  : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 20,
                                              height: 20,
                                              decoration: const BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: Color(0xFF4F46E5),
                                              ),
                                              alignment: Alignment.center,
                                              child: const Text(
                                                '✨',
                                                style: TextStyle(fontSize: 11),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'analytics.chat.ai'.tr(),
                                              style: AppTextStyles.forLocale(
                                                context,
                                                color: const Color(0xFF4338CA),
                                                size: 11,
                                                weight: FontWeight.w700,
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 6),
                                        MarkdownBody(
                                          data: msg.contentMarkdown,
                                          selectable: true,
                                          styleSheet: MarkdownStyleSheet(
                                            p: AppTextStyles.forLocale(
                                              context,
                                              color: textColor,
                                              size: 13,
                                              weight: FontWeight.w400,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          _buildInput(context, prov),
        ],
      ),
    );
  }

  Widget _buildInput(BuildContext context, AnalyticsProvider prov) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          border: const Border(top: BorderSide(color: Color(0xFFE5E7EB))),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _textCtrl,
                minLines: 1,
                maxLines: 4,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _submit(),
                decoration: InputDecoration(
                  hintText: 'analytics.chat.placeholder'.tr(),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: Color(0xFF4F46E5),
              ),
              child: IconButton(
                onPressed: prov.isSendingChat ? null : _submit,
                icon: const Icon(Icons.send_rounded, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty) return;
    _textCtrl.clear();
    final schoolId = context.read<AuthProvider>().user?.schoolId ?? '';
    final prov = context.read<AnalyticsProvider>();
    await prov.sendChatMessage(schoolId: schoolId, message: text);
    if (!mounted) return;
    if (prov.error != null) {
      ProfSnackbar.show(
        context,
        variant: ProfSnackbarVariant.error,
        message: prov.error!.tr(),
      );
    }
    await Future.delayed(const Duration(milliseconds: 140));
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 90,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }
}
