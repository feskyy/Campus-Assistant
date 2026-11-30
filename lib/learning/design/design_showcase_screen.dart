import 'package:campus_assistant/features/schedule/domain/entities/lesson.dart';
import 'package:campus_assistant/shared/widgets/lesson_card.dart';
import 'package:flutter/material.dart';
import 'package:campus_assistant/core/theme/app_theme.dart';
import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:campus_assistant/shared/widgets/ui/ui.dart' as ui;

class DesignShowcaseScreen extends StatelessWidget {
  const DesignShowcaseScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final t = CampusTokens.of(context);
    final l10n = strings(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.designTitle)),
      body: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.all(t.space16),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final wide = MediaQuery.sizeOf(context).width >= t.wideBreakpoint;
              final panelWidth = wide
                  ? (constraints.maxWidth - t.space16) / 2
                  : constraints.maxWidth;
              return Wrap(
                spacing: t.space16,
                runSpacing: t.space24,
                children: [
                  for (final theme in [AppTheme.light, AppTheme.dark])
                    SizedBox(
                      width: panelWidth,
                      child: Theme(
                        data: theme,
                        child: Builder(
                          builder: (context) {
                            final panelTokens = CampusTokens.of(context);
                            return ColoredBox(
                              color: panelTokens.background,
                              child: Padding(
                                padding: EdgeInsets.all(panelTokens.space16),
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      theme.brightness == Brightness.light
                                          ? l10n.designLight
                                          : l10n.designDark,
                                      style: panelTokens.sectionStyle,
                                    ),
                                    SizedBox(height: panelTokens.space16),
                                    const DesignComponentGallery(),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// Both the screen and the small-width tests use the complete interactive set.
class DesignComponentGallery extends StatefulWidget {
  const DesignComponentGallery({super.key});
  @override
  State<DesignComponentGallery> createState() => _DesignComponentGalleryState();
}

class _DesignComponentGalleryState extends State<DesignComponentGallery> {
  int category = 0, destination = 0;
  bool events = false, favorite = false, studyFilter = false;
  void feedback() => ScaffoldMessenger.of(context)
      .showSnackBar(SnackBar(content: Text(strings(context).designFeedback)));
  @override
  Widget build(BuildContext context) {
    final t = CampusTokens.of(context), l10n = strings(context);
    const image = AssetImage('assets/images/design_campus.jpg');
    final text = Theme.of(context).textTheme;
    Widget heading(String title) => Text(title, style: t.sectionStyle);
    final swatches = [
      ('Navy', CampusTokens.navy),
      ('Purple', CampusTokens.purple),
      ('Lavender', CampusTokens.lavender),
      ('Ice Blue', CampusTokens.iceBlue),
      ('Mint', CampusTokens.mint),
      ('Pink', CampusTokens.pink),
      ('Periwinkle', CampusTokens.periwinkle),
      ('Background', CampusTokens.light.background),
      ('Charcoal', CampusTokens.charcoal),
    ];
    final components = <Widget>[
      ui.HeroBanner(
        title: l10n.designIntro,
        subtitle: l10n.designIntroBody,
        action: ui.PillButton(
          label: l10n.designRoute,
          onPressed: feedback,
          icon: Icons.near_me_rounded,
        ),
      ),
      heading(l10n.designPalette),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space8,
        children: [
          for (final (name, color) in swatches)
            DecoratedBox(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(t.fieldRadius),
              ),
              child: Padding(
                padding: EdgeInsets.all(t.space8),
                child: Text(
                  name,
                  style: text.labelMedium?.copyWith(
                    color: color.computeLuminance() < .19
                        ? CampusTokens.light.surface
                        : CampusTokens.navy,
                  ),
                ),
              ),
            ),
        ],
      ),
      heading(l10n.designTypography),
      Text('Campus Assistant', style: text.displaySmall),
      Text('Расписание занятий', style: text.titleLarge),
      Text('Ә ә Ғ ғ Қ қ Ң ң Ө ө Ұ ұ Ү ү Һ һ І і', style: text.bodyMedium),
      heading(l10n.designCards),
      ui.CampusCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.designCardTitle, style: t.sectionStyle),
            SizedBox(height: t.space8),
            Text(l10n.designCardBody),
          ],
        ),
      ),
      LessonCard(
        lesson: Lesson(
          id: 'design-lesson',
          subject: l10n.designLesson,
          teacher: l10n.designTeacher,
          building: l10n.designPlaces,
          room: '214',
          weekday: 1,
          startMinutes: 540,
          endMinutes: 630,
        ),
        isCurrent: true,
      ),
      ui.CampusCard(
        padding: EdgeInsets.symmetric(horizontal: t.space8, vertical: t.space4),
        child: ListTile(
          leading: const Icon(Icons.check_box_outline_blank),
          title: Text(l10n.designTask),
          subtitle: Text(l10n.tasksNoDate),
        ),
      ),
      ui.CampusCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.roomLabel('214'), style: text.titleMedium),
            SizedBox(height: t.space8),
            ui.StatusIndicator(
              label: l10n.mapFree,
              icon: Icons.check_circle_outline,
              tone: CampusStatusTone.success,
            ),
          ],
        ),
      ),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space8,
        children: [
          ui.StatusIndicator(
            label: l10n.mapOccupied,
            icon: Icons.schedule,
            tone: CampusStatusTone.warning,
          ),
          ui.StatusIndicator(
            label: l10n.mapAvailabilityUnknown,
            icon: Icons.help_outline,
            tone: CampusStatusTone.neutral,
          ),
        ],
      ),
      heading(l10n.designInputs),
      TextField(
        decoration: InputDecoration(
          labelText: l10n.designSearch,
          prefixIcon: const Icon(Icons.search),
        ),
      ),
      TextField(
        decoration: InputDecoration(
          labelText: l10n.designRoom,
          errorText: l10n.designFieldError,
          errorMaxLines: 3,
        ),
      ),
      ui.SectionHeader(title: l10n.designCategories, onAll: feedback),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space16,
        children: [
          ui.CategoryChip(
            icon: Icons.school_rounded,
            label: l10n.designStudy,
            selected: category == 0,
            onTap: () => setState(() => category = 0),
          ),
          ui.CategoryChip(
            icon: Icons.event_rounded,
            label: l10n.designEvents,
            selected: category == 1,
            onTap: () => setState(() => category = 1),
          ),
          ui.CategoryChip(
            icon: Icons.apartment_rounded,
            label: l10n.designPlaces,
            selected: category == 2,
            onTap: () => setState(() => category = 2),
          ),
        ],
      ),
      ui.SectionHeader(title: l10n.designFilters, onAll: feedback),
      ui.SegmentedPill<bool>(
        options: [
          ui.SegmentOption(value: false, label: l10n.designNews),
          ui.SegmentOption(value: true, label: l10n.designEvents),
        ],
        value: events,
        onChanged: (value) => setState(() => events = value),
      ),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space8,
        children: [
          ui.PillButton(
            label: l10n.designRoute,
            icon: Icons.near_me_rounded,
            onPressed: feedback,
          ),
          ui.PillButton(
            label: l10n.designSort,
            icon: Icons.sort_rounded,
            variant: ui.PillButtonVariant.outlined,
            onPressed: feedback,
          ),
        ],
      ),
      heading(l10n.designButtons),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space8,
        children: [
          ui.PillButton(
            label: l10n.designSecondary,
            variant: ui.PillButtonVariant.secondary,
            onPressed: feedback,
          ),
          ui.PillButton(
            label: l10n.designOutline,
            variant: ui.PillButtonVariant.outlined,
            onPressed: feedback,
          ),
          ui.PillButton(
            label: l10n.designTextAction,
            variant: ui.PillButtonVariant.text,
            onPressed: feedback,
          ),
          ui.PillButton(label: l10n.designDisabled, onPressed: null),
          IconButton(
            tooltip: l10n.designShare,
            icon: const Icon(Icons.share_outlined),
            onPressed: feedback,
          ),
          FilterChip(
            label: Text(l10n.designStudy),
            selected: studyFilter,
            onSelected: (v) => setState(() => studyFilter = v),
          ),
        ],
      ),
      ClipRRect(
        borderRadius: BorderRadius.circular(t.cardRadius),
        child: ui.CampusPhoto(
          image: image,
          semanticLabel: l10n.designPhoto,
          overlays: [
            Positioned(
              top: t.space16,
              left: t.space16,
              right: t.tapExtent + t.space24,
              child: ui.PhotoBadge(label: l10n.designBadge),
            ),
            Positioned(
              top: t.space8,
              right: t.space8,
              child: ui.RoundIconButton(
                icon: Icons.share_rounded,
                tooltip: l10n.designShare,
                onPressed: feedback,
              ),
            ),
            Positioned(
              bottom: t.space8,
              left: t.space16,
              right: t.space16,
              child: Center(child: ui.FloatingMapPill(onPressed: feedback)),
            ),
          ],
        ),
      ),
      ui.SectionHeader(title: l10n.designStats, onAll: feedback),
      ui.StatTile(
        icon: Icons.groups_rounded,
        value: '120',
        label: l10n.designSeats,
      ),
      ui.StatRow(
        tiles: [
          ui.StatTile(
            icon: Icons.groups_rounded,
            value: '120',
            label: l10n.designSeats,
          ),
          ui.StatTile(
            icon: Icons.stairs_rounded,
            value: '2',
            label: l10n.designFloor,
          ),
          ui.StatTile(
            icon: Icons.schedule_rounded,
            value: '90',
            label: l10n.designDuration,
          ),
          ui.StatTile(
            icon: Icons.meeting_room_rounded,
            value: '214',
            label: l10n.designRoom,
          ),
        ],
      ),
      ui.ListingCard(
        image: image,
        badge: l10n.designBadge,
        title: l10n.designListing,
        location: l10n.designLocation,
        value: l10n.designTime,
        favorite: favorite,
        onFavorite: () => setState(() => favorite = !favorite),
        onMap: feedback,
        onTap: feedback,
      ),
      ui.SectionHeader(title: l10n.designStates, onAll: feedback),
      Wrap(
        spacing: t.space8,
        runSpacing: t.space8,
        children: [
          ui.PillButton(
            label: l10n.designDialog,
            onPressed: () {
              final theme = Theme.of(context);
              showDialog<void>(
                context: context,
                builder: (dialogContext) => Theme(
                  data: theme,
                  child: AlertDialog(
                    title: Text(l10n.designDialog),
                    content: Text(l10n.designCardBody),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(dialogContext),
                        child: Text(
                          MaterialLocalizations.of(dialogContext)
                              .closeButtonLabel,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          ui.PillButton(
            label: l10n.designSheet,
            variant: ui.PillButtonVariant.secondary,
            onPressed: () {
              final theme = Theme.of(context);
              showModalBottomSheet<void>(
                context: context,
                backgroundColor: t.surface,
                builder: (sheetContext) => Theme(
                  data: theme,
                  child: Padding(
                    padding: EdgeInsets.all(t.space24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const ui.BottomSheetHandle(),
                        SizedBox(height: t.space16),
                        Text(l10n.designSheet, style: t.sectionStyle),
                        TextButton(
                          onPressed: () => Navigator.pop(sheetContext),
                          child: Text(
                            MaterialLocalizations.of(sheetContext)
                                .closeButtonLabel,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
      Text(l10n.designLoading),
      const ui.CampusLoadingBar(value: .45),
      ui.StatusIndicator(
        label: l10n.designOffline,
        icon: Icons.cloud_off_outlined,
        tone: CampusStatusTone.warning,
      ),
      const ui.BottomSheetHandle(),
      ui.EmptyState(
        title: l10n.designEmptyTitle,
        message: l10n.designEmptyBody,
      ),
      ui.ErrorState(
        title: l10n.designErrorTitle,
        message: l10n.designErrorBody,
        onRetry: feedback,
      ),
      heading(l10n.designNavigation),
      NavigationBar(
        animationDuration: t.motionDuration(context),
        selectedIndex: destination,
        onDestinationSelected: (value) => setState(() => destination = value),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            label: l10n.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.map_outlined),
            label: l10n.designMap,
          ),
        ],
      ),
      SizedBox(
        height: t.categoryDiameter * 4,
        child: NavigationRail(
          selectedIndex: destination,
          labelType: NavigationRailLabelType.all,
          onDestinationSelected: (value) => setState(() => destination = value),
          destinations: [
            NavigationRailDestination(
              icon: const Icon(Icons.home_outlined),
              label: Text(l10n.home),
            ),
            NavigationRailDestination(
              icon: const Icon(Icons.map_outlined),
              label: Text(l10n.designMap),
            ),
          ],
        ),
      ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var index = 0; index < components.length; index++) ...[
          if (index > 0) SizedBox(height: t.space16),
          components[index],
        ],
      ],
    );
  }
}
