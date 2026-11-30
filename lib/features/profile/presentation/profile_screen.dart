import 'dart:async';

import 'package:campus_assistant/core/di/auth_providers.dart';
import 'package:campus_assistant/core/domain/user_repository.dart';
import 'package:campus_assistant/shared/widgets/ui/ui.dart' as ui;
import 'package:campus_assistant/core/theme/campus_tokens.dart';
import 'package:campus_assistant/l10n/ui_text.dart';
import 'package:campus_assistant/l10n/app_localizations.dart';
import 'package:campus_assistant/core/di/firebase_providers.dart';
import 'package:campus_assistant/core/router/routes.dart';
import 'package:go_router/go_router.dart';
import 'package:campus_assistant/core/data/app_settings.dart';
import 'package:campus_assistant/core/data/auth_state.dart';
import 'package:campus_assistant/core/data/firebase_services.dart'
    show authError;
import 'package:campus_assistant/shared/widgets/page_body.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});
  @override
  ConsumerState<ProfileScreen> createState() => _ProfileState();
}

class _ProfileState extends ConsumerState<ProfileScreen> {
  bool busy = false;
  ProfileSession? _savingSession;

  Future<void> saveName(ProfileSession session, String name) async {
    final sessions = ref.read(authProfileStateProvider.notifier);
    if (!sessions.isCurrent(session)) return;
    final repository = ref.read(userRepositoryProvider);
    setState(() => _savingSession = session);
    try {
      await repository
          .updateName(
            session.uid,
            name,
            isSessionCurrent: () => sessions.isCurrent(session),
          )
          .timeout(const Duration(seconds: 10));
    } on Exception catch (error) {
      if (!mounted || !sessions.isCurrent(session)) return;
      final l = strings(context);
      final message = switch (error) {
        TimeoutException() => l.profileNameTimeout,
        ProfileNameFailure.pending => l.profileNamePending,
        ProfileNameFailure.auth => l.profileNamePartial,
        _ => l.profileNameSaveFailed,
      };
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(message)));
    } finally {
      if (mounted && identical(_savingSession, session)) {
        setState(() => _savingSession = null);
      }
    }
  }

  Future<void> perform(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(authError(error))));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(appSettingsProvider);
    final authenticated =
        ref.watch(authControllerProvider) == SessionMode.authenticated;
    final user = authenticated ? ref.watch(displayProfileProvider) : null;
    final session = authenticated ? ref.watch(profileSessionProvider) : null;
    final savingName = session != null && identical(_savingSession, session);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(AppLocalizations.of(context)!.profileTitle)),
      body: PageBody(
        maxWidth: 680,
        child: ListView(
          padding: EdgeInsets.all(CampusTokens.of(context).space16),
          children: [
            ui.CampusCard(
              padding: EdgeInsets.zero,
              child: Padding(
                padding: EdgeInsets.all(
                  CampusTokens.of(context).space16 +
                      CampusTokens.of(context).space4,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Icon(
                            Icons.person_outline_rounded,
                            size: 28,
                            color: theme.colorScheme.onPrimaryContainer,
                          ),
                        ),
                        SizedBox(width: CampusTokens.of(context).space16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                user?.displayName ?? tr(context, 'Гость'),
                                style: theme.textTheme.titleLarge,
                              ),
                              SizedBox(height: CampusTokens.of(context).space4),
                              Text(
                                user?.email ??
                                    tr(context, 'Демонстрационный режим'),
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (user != null && session != null) ...[
                      SizedBox(height: CampusTokens.of(context).space16),
                      TextButton(
                        onPressed: busy || savingName
                            ? null
                            : () async {
                                final initialName = user.displayName ?? '';
                                var draft = initialName;
                                final name = await showDialog<String>(
                                  context: context,
                                  builder: (dialogContext) => AlertDialog(
                                    title: Text(tr(dialogContext, 'Имя')),
                                    content: TextFormField(
                                      initialValue: initialName,
                                      onChanged: (value) => draft = value,
                                      maxLength: 100,
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(dialogContext),
                                        child: Text(
                                          tr(dialogContext, 'Отмена'),
                                        ),
                                      ),
                                      TextButton(
                                        onPressed: () {
                                          final value = draft.trim();
                                          if (value.isNotEmpty) {
                                            Navigator.pop(dialogContext, value);
                                          }
                                        },
                                        child: Text(
                                          tr(dialogContext, 'Сохранить'),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                                if (name != null && mounted) {
                                  await saveName(session, name);
                                }
                              },
                        child: Text(tr(context, 'Изменить имя')),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            SizedBox(
              height:
                  CampusTokens.of(context).space8 +
                  CampusTokens.of(context).space4,
            ),
            _SettingsGroup(
              title: tr(context, 'Учёба'),
              children: [
                ListTile(
                  leading: const Icon(Icons.people_outline_rounded),
                  title: Text(tr(context, 'Выбранная группа')),
                  subtitle: Text(settings.selectedGroup),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => context.goNamed(Routes.schedule),
                ),
              ],
            ),
            _SettingsGroup(
              title: tr(context, 'Приложение'),
              children: [
                ListTile(
                  leading: const Icon(Icons.contrast_rounded),
                  title: Text(tr(context, 'Тема')),
                  subtitle: ui.SegmentedPill<ThemeMode>(
                    value: settings.themeMode,
                    options: [
                      ui.SegmentOption(
                        value: ThemeMode.system,
                        label: tr(context, 'Системная'),
                      ),
                      ui.SegmentOption(
                        value: ThemeMode.light,
                        label: tr(context, 'Светлая'),
                      ),
                      ui.SegmentOption(
                        value: ThemeMode.dark,
                        label: tr(context, 'Тёмная'),
                      ),
                    ],
                    onChanged: (value) => perform(
                      () => ref
                          .read(appSettingsProvider.notifier)
                          .setThemeMode(value),
                    ),
                  ),
                ),
                const Divider(indent: 56),
                ListTile(
                  leading: const Icon(Icons.language_outlined),
                  title: Text(AppLocalizations.of(context)!.language),
                  subtitle: DropdownButton<String>(
                    isExpanded: true,
                    value: settings.localeCode,
                    items: const [
                      DropdownMenuItem(value: 'ru', child: Text('Русский')),
                      DropdownMenuItem(value: 'en', child: Text('English')),
                    ],
                    onChanged: (value) {
                      if (value != null) {
                        perform(
                          () => ref
                              .read(appSettingsProvider.notifier)
                              .setLocale(value),
                        );
                      }
                    },
                  ),
                ),
                const Divider(indent: 56),
                if (user != null && session != null && androidPushSupported)
                  SwitchListTile(
                    title: Text(tr(context, 'Push-уведомления')),
                    secondary: const Icon(Icons.notifications_none_rounded),
                    value:
                        settings.notificationsEnabled &&
                        settings.notificationsOwner == user.uid,
                    onChanged: busy
                        ? null
                        : (enabled) => perform(() async {
                            final auth = ref.read(
                              authProfileStateProvider.notifier,
                            );
                            final repository = ref.read(
                              notificationRepositoryProvider,
                            );
                            final settings = ref.read(
                              appSettingsProvider.notifier,
                            );
                            var accepting = true;
                            bool isCurrent() =>
                                accepting && auth.isCurrent(session);
                            if (enabled) {
                              await repository
                                  .enable(session, isCurrent)
                                  .timeout(
                                    const Duration(seconds: 10),
                                    onTimeout: () {
                                      accepting = false;
                                      unawaited(
                                        repository
                                            .disable(session)
                                            .catchError((Object _) {}),
                                      );
                                      throw TimeoutException(
                                        'Notification registration',
                                      );
                                    },
                                  );
                              if (isCurrent()) {
                                await settings.setNotifications(
                                  true,
                                  owner: session.uid,
                                  isCurrent: isCurrent,
                                );
                              }
                            } else {
                              final cleanup = repository.disable(session);
                              // Turn off local delivery even when cloud deletion fails.
                              await Future.wait<void>([
                                settings.setNotifications(
                                  false,
                                  owner: session.uid,
                                  isCurrent: isCurrent,
                                ),
                                cleanup.timeout(const Duration(seconds: 3)),
                              ]);
                            }
                          }),
                  )
                else
                  ListTile(
                    leading: Icon(Icons.notifications_none_rounded),
                    title: Text(tr(context, 'Push-уведомления недоступны')),
                    subtitle: Text(tr(context, 'Подключение ещё не настроено')),
                  ),
              ],
            ),
            _SettingsGroup(
              title: tr(context, 'Информация'),
              children: [
                ListTile(
                  leading: const Icon(Icons.palette_rounded),
                  title: Text(strings(context).designTitle),
                  onTap: () => context.pushNamed(Routes.design),
                ),
                ListTile(
                  title: Text(tr(context, 'Неделя 3: состояние')),
                  onTap: () => context.pushNamed(Routes.week3),
                ),
                ListTile(
                  leading: const Icon(Icons.info_outline_rounded),
                  title: Text(tr(context, 'О приложении')),
                  trailing: const Icon(Icons.chevron_right_rounded, size: 18),
                  onTap: () => showAboutDialog(
                    context: context,
                    applicationName: 'Campus Assistant',
                    applicationVersion: '1.0.0',
                    applicationIcon: Icon(
                      Icons.school_outlined,
                      color: theme.colorScheme.primary,
                    ),
                    children: [
                      Text(
                        tr(
                          context,
                          'Расписание, новости и каталог кампуса. Демонстрационные данные отмечены отдельно.',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (busy || savingName) const ui.CampusLoadingBar(),
            SizedBox(height: CampusTokens.of(context).space8),
            OutlinedButton.icon(
              icon: const Icon(Icons.logout_rounded),
              onPressed: busy
                  ? null
                  : () => perform(
                      () => ref.read(authControllerProvider.notifier).signOut(),
                    ),
              label: Text(
                authenticated
                    ? tr(context, 'Выйти из аккаунта')
                    : tr(context, 'Завершить демонстрацию'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});
  final String title;
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: CampusTokens.of(context).space16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.only(
            left: CampusTokens.of(context).space4,
            bottom: CampusTokens.of(context).space8,
          ),
          child: Text(
            title,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        ui.CampusCard(
          padding: EdgeInsets.zero,
          child: Column(children: children),
        ),
      ],
    ),
  );
}
