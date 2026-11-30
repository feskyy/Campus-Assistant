import 'package:campus_assistant/shared/widgets/ui/ui.dart' as ui;
import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:campus_assistant/core/data/campus_state.dart';
import 'package:campus_assistant/core/domain/campus_data.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class DataView extends ConsumerWidget {
  const DataView({super.key, required this.builder});
  final Widget Function(CampusData) builder;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final child = ref
        .watch(campusDataProvider)
        .when(
          data: builder,
          loading: () => const _LoadingSkeleton(),
          error: (error, stack) => Center(
            child: SingleChildScrollView(
              child: ui.ErrorState(
                title: tr(context, 'Не удалось обновить данные'),
                message: error.toString(),
                onRetry: () => ref.read(campusDataProvider.notifier).refresh(),
              ),
            ),
          ),
        );
    return AnimatedSwitcher(
      duration: CampusTokens.of(context).motionDuration(context),
      child: child,
    );
  }
}

class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();
  @override
  Widget build(BuildContext context) {
    final t = CampusTokens.of(context);
    return Semantics(
      label: tr(context, 'Загрузка данных'),
      child: ExcludeSemantics(
        child: ListView(
          padding: EdgeInsets.all(t.space16),
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(bottom: t.space16),
                child: ui.CampusCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AspectRatio(
                        aspectRatio: 16 / 10,
                        child: ColoredBox(color: t.surface2),
                      ),
                      Padding(
                        padding: EdgeInsets.all(t.space16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final factor in [0.8, 0.6])
                              Padding(
                                padding: EdgeInsets.only(bottom: t.space8),
                                child: FractionallySizedBox(
                                  widthFactor: factor,
                                  child: ColoredBox(
                                    color: t.surface2,
                                    child: SizedBox(height: t.space16),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class SourceNotice extends StatelessWidget {
  const SourceNotice({super.key, required this.data});
  final CampusData data;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l = strings(context);
    final cached = data.origin.isCached;
    final tokens = CampusTokens.of(context);
    final description = switch (data.origin) {
      CampusDataOrigin.bundledDemo => l.sourceBundledDemo,
      CampusDataOrigin.demoApi => l.sourceDemoApi,
      CampusDataOrigin.api => l.sourceApi,
      CampusDataOrigin.cachedDemoApi => l.sourceCachedDemoApi,
      CampusDataOrigin.cachedApi => l.sourceCachedApi,
    };
    final label = switch (data.origin) {
      CampusDataOrigin.bundledDemo ||
      CampusDataOrigin.demoApi => l.sourceDemoLabel,
      CampusDataOrigin.cachedDemoApi => l.sourceCachedDemoLabel,
      CampusDataOrigin.api || CampusDataOrigin.cachedApi => description,
    };
    final cachedDate =
        data.cachedAt?.toLocal().toString().split('.').first ?? l.unknownDate;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: tokens.space8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                cached
                    ? Icons.offline_bolt_outlined
                    : Icons.info_outline_rounded,
                size: tokens.smallIconSize,
                color: cached ? tokens.warning : tokens.info,
              ),
              SizedBox(width: tokens.space8),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              IconButton(
                tooltip: tr(context, 'Источник данных'),
                icon: Icon(Icons.more_horiz, size: tokens.smallIconSize),
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: Text(tr(context, 'Источник данных')),
                    content: Text(description),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(tr(context, 'Понятно')),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          if (cached)
            Text(
              data.refreshFailed
                  ? l.offline(cachedDate)
                  : l.cachedDate(cachedDate),
            ),
          if (data.refreshFailed)
            Text(
              l.sourceRefreshFailed,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.error),
            ),
        ],
      ),
    );
  }
}

Future<void> toggleFavorite(
  BuildContext context,
  WidgetRef ref,
  String kind,
  String id,
) async {
  try {
    await ref.read(favoritesProvider.notifier).toggle(kind, id);
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}

Future<void> saveSetting(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (error) {
    if (context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error.toString())));
    }
  }
}
