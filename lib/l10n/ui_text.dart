import 'package:flutter/widgets.dart';

import 'app_localizations.dart';
import 'app_localizations_ru.dart';

AppLocalizations strings(BuildContext context) =>
    AppLocalizations.of(context) ?? AppLocalizationsRu();

const firebaseStartupTimeoutMessage =
    'Firebase не отвечает. Проверьте подключение к интернету и перезапустите приложение.';

String tr(BuildContext context, String message) {
  final l10n = strings(context);
  return switch (message) {
    firebaseStartupTimeoutMessage => l10n.firebaseStartupTimeout,
    "Новости и события" => l10n.uiNewsAndEvents0,
    "Новости" => l10n.uiNews1,
    "События" => l10n.uiEvents2,
    "Найти в ленте" => l10n.uiSearchTheFeed3,
    "Избранное" => l10n.uiFavorites4,
    "Ничего не найдено" => l10n.uiNoResults5,
    "Подробности" => l10n.uiDetails6,
    "Удалить из избранного" => l10n.uiRemoveFromFavorites7,
    "В избранное" => l10n.uiAddToFavorites8,
    "В избранном" => l10n.uiSavedToFavorites9,
    "Добавить в избранное" => l10n.uiSaveToFavorites10,
    "Неделя 3: состояние" => l10n.uiWeekStateManagement11,
    "Расписание" => l10n.uiSchedule12,
    "Учебная группа" => l10n.uiStudyGroup13,
    "Свободный день" => l10n.uiFreeDay14,
    "В этот день занятий нет" => l10n.uiNoClassesOnThisDay15,
    "Каталог кампуса" => l10n.uiCampusDirectory16,
    "КОРПУСА И АУДИТОРИИ" => l10n.uiBuildingsAndRooms17,
    "Найдите свою аудиторию" => l10n.uiFindYourClassroom18,
    "Поиск по названию корпуса, этажу или номеру." =>
      l10n.uiSearchByBuildingFloorOrRoomNumber19,
    "Корпус, этаж или аудитория" => l10n.uiBuildingFloorOrRoom20,
    "Демонстрационный каталог · Google Maps появится на следующем этапе." =>
      l10n.uiDemoDirectoryGoogleMapsIsPlannedForALaterStage21,
    "Аудиторий не найдено" => l10n.uiNoClassroomsFound22,
    "Профиль" => l10n.uiProfile23,
    "Ближайшее занятие" => l10n.uiNextClass24,
    "Для выбранной группы занятий нет" => l10n.uiNoClassesForTheSelectedGroup25,
    "Быстрый доступ" => l10n.uiQuickAccess26,
    "Пары" => l10n.uiClasses27,
    "Кампус" => l10n.uiCampus28,
    "Ближайшие события" => l10n.uiUpcomingEvents29,
    "Ближайших событий нет" => l10n.uiNoUpcomingEvents30,
    "Новостей нет" => l10n.uiNoNews31,
    "Регистрация" => l10n.uiRegistration32,
    "Вход в приложение" => l10n.uiSignIn33,
    "Учебный день — в одном месте." => l10n.uiYourStudyDayInOnePlace34,
    "Имя" => l10n.uiName35,
    "Введите имя" => l10n.uiEnterYourName36,
    "Введите корректный email" => l10n.uiEnterAValidEmail37,
    "Пароль" => l10n.uiPassword38,
    "Показать пароль" => l10n.uiShowPassword39,
    "Скрыть пароль" => l10n.uiHidePassword40,
    "Минимум 6 символов" => l10n.uiAtLeastCharacters41,
    "Повторите пароль" => l10n.uiConfirmPassword42,
    "Пароли не совпадают" => l10n.uiPasswordsDoNotMatch43,
    "Создать аккаунт" => l10n.uiCreateAccount44,
    "Войти" => l10n.uiSignInNow45,
    "Уже есть аккаунт" => l10n.uiAlreadyHaveAnAccount46,
    "Войти через Google" => l10n.uiSignInWithGoogle47,
    "Восстановить пароль" => l10n.uiResetPassword48,
    "Если аккаунт существует, письмо для восстановления отправлено." =>
      l10n.uiIfTheAccountExistsAPasswordResetEmailHasBeenSent49,
    "Гость" => l10n.uiGuest50,
    "Демонстрационный режим" => l10n.uiDemoMode51,
    "Не удалось загрузить профиль Firestore" =>
      l10n.uiCouldNotLoadTheFirestoreProfile52,
    "Имя не указано" => l10n.uiNameNotSpecified53,
    "Отмена" => l10n.uiCancel54,
    "Сохранить" => l10n.uiSave55,
    "Изменить имя" => l10n.uiEditName56,
    "Учёба" => l10n.uiStudies57,
    "Выбранная группа" => l10n.uiSelectedGroup58,
    "Приложение" => l10n.uiApplication59,
    "Тема" => l10n.uiTheme60,
    "Системная" => l10n.uiSystem61,
    "Светлая" => l10n.uiLight62,
    "Тёмная" => l10n.uiDark63,
    "Push-уведомления" => l10n.uiPushNotifications64,
    "Push-уведомления недоступны" => l10n.uiPushNotificationsUnavailable65,
    "Подключение ещё не настроено" => l10n.uiConnectionIsNotConfiguredYet66,
    "Информация" => l10n.uiInformation67,
    "О приложении" => l10n.uiAbout68,
    "Расписание, новости и каталог кампуса. Демонстрационные данные отмечены отдельно." =>
      l10n.uiScheduleNewsAndCampusDirectoryDemoDataIsLabeled69,
    "Выйти из аккаунта" => l10n.uiSignOut70,
    "Завершить демонстрацию" => l10n.uiExitDemo71,
    "Не удалось обновить данные" => l10n.uiCouldNotRefreshData72,
    "Повторить" => l10n.uiRetry73,
    "Загрузка данных" => l10n.uiLoadingData74,
    "Источник данных" => l10n.uiDataSource75,
    "Понятно" => l10n.uiOk76,
    "Не найдено" => l10n.uiNotFound77,
    "Страница или запись не существует" => l10n.uiThePageOrItemDoesNotExist78,
    "На главную" => l10n.uiGoHome79,
    "Загружаем настройки…" => l10n.uiLoadingSettings80,
    "Не удалось загрузить локальные данные. Проверьте доступ к хранилищу браузера и повторите попытку." =>
      l10n.uiCouldNotLoadLocalDataCheckStorageAccessAndTryAgain81,
    "Сейчас" => l10n.uiNow82,
    'Все' => l10n.allItems,
    'гость' => l10n.guest,
    'Лекция' => l10n.lecture,
    'Практика' => l10n.practice,
    'Лабораторная' => l10n.lab,
    _ => message,
  };
}
