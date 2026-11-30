# Материалы для публикации Campus Assistant

- Название: Campus Assistant
- Краткое описание: Учебное расписание, задачи и карта кампуса в одном приложении.
- Категория: Образование
- Версия: 1.0.0, номер сборки 2
- Android application ID: `com.example.campus_assistant`

## Полное описание

Планируйте учебный день в Campus Assistant. Выберите учебную группу, посмотрите занятия и занятость аудиторий по расписанию, добавьте личные задачи и сохраните интересные новости и мероприятия. На Android можно прикрепить фото к задаче. Встроенная схема кампуса и сохранённые данные доступны при отсутствии связи с API.

Каталог кампуса, новости, события, расписание и координаты демонстрационные. Для облачного профиля и синхронизации используется Firebase. Интерактивная Google Maps зависит от настроек ключа для платформы и разрешения на определение местоположения.

## Файлы

- [Иконка Google Play](play-icon.png), 512 × 512.
- [Промографика](feature-graphic.png), 1024 × 500.
- [Политика конфиденциальности](privacy-policy.md).
- Скриншоты 1080 × 1920, снятые на Android-эмуляторе с демонстрационной сессией:
  [Главная](screenshots/01-home.png), [Расписание](screenshots/02-schedule.png),
  [Лента](screenshots/03-feed.png), [Карта](screenshots/04-map.png),
  [Профиль](screenshots/05-profile.png).

## Перед выдачей тестировщикам

1. Сохраните резервную копию upload-ключа и пароля в безопасных местах. Файлы символов храните рядом с артефактами конкретной версии.
2. В Firebase App Distribution выберите соответствующее Android-приложение, загрузите подписанный APK и укажите тестировщиков. Для раздачи AAB через App Distribution потребуется связь приложения Firebase с Google Play.
3. В Play Console создайте или откройте приложение с соответствующим ID, настройте Play App Signing, перейдите в **Testing → Internal testing**, загрузите подписанный AAB и добавьте тестировщиков. Проверьте доступность application ID и правила аккаунта. Если ID потребуется изменить, согласованно обновите регистрацию Android-приложения в Firebase и ограничения ключей. Для Google Sign-In и Android Maps зарегистрируйте SHA сертификата фактической сборки, для Google Play — сертификата App Signing.
4. Перед публичным релизом укажите контакт владельца, разместите политику и страницу запроса удаления аккаунта, реализуйте доступ пользователя к удалению аккаунта из приложения, заполните Play Data safety и проверьте актуальные требования Play Console.
5. Для iOS потребуются Apple Developer Account, Bundle ID, подпись и сборка на macOS. Затем создайте запись в App Store Connect, отправьте сборку через Xcode, заполните карточку и данные о конфиденциальности, проверьте в TestFlight и отправьте на ревью.

- [Раздача APK в Firebase App Distribution](https://firebase.google.com/docs/app-distribution/android/distribute-console)
- [Раздача AAB через Play и Firebase](https://firebase.google.com/docs/app-distribution/android/distribute-console?apptype=aab)
- [Требования Google Play к графике](https://support.google.com/googleplay/android-developer/answer/9866151)
- [Публикация в App Store](https://developer.apple.com/help/app-store-connect/manage-your-apps-availability/overview-of-publishing-your-app-on-the-app-store/)
- [Тестовые треки Google Play](https://support.google.com/googleplay/android-developer/answer/9845334)
- [Требования Google Play к удалению аккаунта](https://support.google.com/googleplay/android-developer/answer/13327111)
