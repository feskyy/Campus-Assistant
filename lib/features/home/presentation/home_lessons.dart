import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:campus_assistant/shared/widgets/ui/ui.dart';
import 'package:flutter/material.dart';

IconData _lessonIcon(LessonType type) => switch (type) {
  LessonType.lecture => Icons.menu_book_outlined,
  LessonType.practice => Icons.edit_note_outlined,
  LessonType.lab => Icons.science_outlined,
};

class FeaturedLesson extends StatelessWidget {
  const FeaturedLesson({
    super.key,
    required this.lesson,
    required this.status,
    required this.countdown,
    required this.onDetails,
    required this.onRoute,
  });

  final Lesson lesson;
  final String status;
  final String? countdown;
  final VoidCallback onDetails, onRoute;

  @override
  Widget build(BuildContext context) {
    final t = CampusTokens.of(context), l = strings(context);
    final text = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: t.heroGradient,
        borderRadius: BorderRadius.circular(t.heroRadius),
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(t.heroRadius),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            PositionedDirectional(
              end: -t.space24,
              bottom: -t.space24,
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: t.accent.withValues(alpha: .12),
                      width: t.space8,
                    ),
                  ),
                  child: SizedBox.square(dimension: t.categoryDiameter * 2.5),
                ),
              ),
            ),
            InkWell(
              onTap: onDetails,
              child: Padding(
                padding: EdgeInsets.all(t.space16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: t.space8,
                      runSpacing: t.space4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        StatusIndicator(
                          label: status,
                          icon: _lessonIcon(lesson.type),
                          tone: CampusStatusTone.info,
                        ),
                        if (countdown != null)
                          Text(
                            countdown!,
                            style: text.bodySmall?.copyWith(color: t.text),
                          ),
                      ],
                    ),
                    SizedBox(height: t.space8),
                    Text(lesson.subject, style: text.headlineSmall),
                    SizedBox(height: t.space8),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        final info = Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${lesson.startTime}\u2013${lesson.endTime}',
                              style: text.titleMedium?.copyWith(
                                color: t.accent,
                              ),
                            ),
                            SizedBox(height: t.space4),
                            Text(
                              [
                                tr(context, lesson.typeLabel),
                                lesson.teacher,
                                '${lesson.building} \u00B7 ${l.roomLabel(lesson.room)}',
                              ].join('\n'),
                              style: text.bodySmall?.copyWith(color: t.text),
                            ),
                            SizedBox(height: t.space8),
                            PillButton(
                              label: l.routeRoom,
                              icon: Icons.near_me_outlined,
                              onPressed: onRoute,
                            ),
                          ],
                        );
                        if (constraints.maxWidth < 280 ||
                            MediaQuery.textScalerOf(context).scale(15) > 20) {
                          return info;
                        }
                        final artWidth = constraints.maxWidth >= 550
                            ? 160.0
                            : 118.0;
                        return Row(
                          children: [
                            Expanded(child: info),
                            SizedBox(width: t.space8),
                            SizedBox(
                              key: const ValueKey('home-featured-art'),
                              width: artWidth,
                              child: const FittedBox(
                                child: ClipRect(
                                  child: Align(
                                    alignment: Alignment(0, .25),
                                    widthFactor: .57,
                                    heightFactor: .80,
                                    child: Image(
                                      image: AssetImage(
                                        'assets/images/home_study.png',
                                      ),
                                      width: 384,
                                      height: 256,
                                      excludeFromSemantics: true,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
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

class HomeTimelineEntry extends StatelessWidget {
  const HomeTimelineEntry({
    super.key,
    required this.lesson,
    required this.onTap,
  });

  final Lesson lesson;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = CampusTokens.of(context), l = strings(context);
    final text = Theme.of(context).textTheme;
    final surface = switch (lesson.type) {
      LessonType.lecture => t.surface,
      LessonType.practice =>
        t.isDark
            ? t.statusSurface(CampusStatusTone.success)
            : CampusTokens.mint,
      LessonType.lab => t.isDark ? t.surface2 : CampusTokens.lavender,
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        SizedBox(
          width: MediaQuery.textScalerOf(context)
              .scale(48)
              .clamp(48.0, 76.0)
              .toDouble(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(lesson.startTime, style: text.titleSmall),
              Text(lesson.endTime, style: text.bodySmall),
            ],
          ),
        ),
        SizedBox(width: t.space8),
        Expanded(
          child: Material(
            color: surface,
            borderRadius: BorderRadius.circular(t.fieldRadius),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onTap,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: t.space16,
                  vertical: t.space8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            tr(context, lesson.typeLabel),
                            style: text.bodySmall?.copyWith(color: t.secondary),
                          ),
                          Text(lesson.subject, style: text.titleSmall),
                          Text(
                            lesson.teacher,
                            style: text.bodySmall?.copyWith(color: t.secondary),
                          ),
                          Text(
                            '${lesson.building} \u00B7 ${l.roomLabel(lesson.room)}',
                            style: text.bodySmall?.copyWith(color: t.secondary),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: t.space8),
                    Column(
                      children: [
                        Icon(
                          _lessonIcon(lesson.type),
                          color: t.accent,
                          size: t.smallIconSize,
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: t.secondary,
                          size: t.smallIconSize,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
