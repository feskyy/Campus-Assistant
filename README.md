# Campus Assistant

Campus Assistant — учебное приложение для студентов на Flutter и Dart с поддержкой Android и Web. Здесь можно посмотреть расписание своей группы, найти аудиторию, прочитать новости и записать интересующие события в избранное. Проект выполнен по теме №2 курса Flutter.

На главной показаны следующая пара, занятия на сегодня и личные задачи. Из страницы пары можно открыть нужную аудиторию на плане кампуса, перейти к дисциплине или посмотреть контакты преподавателя. Компактная карта разворачивается по кнопке: там можно приближать и перемещать план и выбирать корпуса.

Расписание, новости, события, адреса и контакты пока демонстрационные. Интеграции с информационной системой университета нет. Эти данные явно отмечены в приложении.

## Что есть в приложении

- **Главная:** следующая пара, занятия на сегодня, личные задачи, короткие превью новостей и событий.
- **Расписание:** 16 учебных групп, выбор группы, дня и недели, время и место занятия, отметка текущей пары, личные задачи выбранной даты.
- **Лента:** новости и события с обложками, поиск с задержкой 300 мс, фильтры, избранное и постепенная подгрузка карточек при прокрутке. Кнопка «Поделиться» копирует заголовок и ссылку.
- **Карта:** компактная схема с разворачиванием, список аудиторий, фильтр свободных по расписанию, этаж, вместимость и оснащение. Сведения о корпусе и аудитории открываются по нажатию. «Маршрут» открывает внешнюю карту по адресу корпуса. В Google Maps доступны маркеры, информационные окна и определение текущего местоположения.
- **Личные задачи:** создание, редактирование, дата, заметки, выполнение и удаление. На Android можно прикрепить фото, проверить наклон телефона по акселерометру и посмотреть заряд через Kotlin MethodChannel. Задачи и фото хранятся на устройстве отдельно для каждого аккаунта.
- **Профиль:** настройки темы и языка, выбранная группа, выход из аккаунта.
- **Подробные страницы:** занятие, дисциплина и преподаватель со ссылками друг на друга. У дисциплины есть программа, материалы и расписание; у преподавателя — контакты, кабинет и список предметов.

Предусмотрены светлая и тёмная темы, русский и английский интерфейс. На планшетах нижнюю навигацию заменяет боковая панель. Контент демонстрационного набора остаётся на русском при любом языке интерфейса.

## Установка и запуск

Из корня проекта установите зависимости. Рекомендованная версия проекта и CI — Flutter 3.47.7 с Dart 3.13.5. Для Web нужен Chrome. Для Android нужны Android SDK и устройство или эмулятор. Для локального REST API нужен Python 3.

### Chrome

```powershell
flutter pub get
flutter run -d chrome --dart-define-from-file=firebase-web-config.json
```

`firebase-web-config.json` — локальный файл конфигурации Firebase Web. Он передаётся при запуске и не читается приложением автоматически. Без флага `--dart-define-from-file` появится сообщение «Firebase не настроен», даже если файл лежит в проекте.

Если файла нет, скопируйте [пример конфигурации](firebase-web-config.example.json) и заполните его значениями своего проекта:

```powershell
Copy-Item firebase-web-config.example.json firebase-web-config.json
```

Для Web нужны поля `FIREBASE_API_KEY`, `FIREBASE_APP_ID`, `FIREBASE_PROJECT_ID`, `FIREBASE_SENDER_ID` и `FIREBASE_AUTH_DOMAIN`. Значения берутся из настроек вашего Web-приложения в Firebase Console. Android appId для этого запуска не подходит. В Firebase Authentication включите Email/Password и Google, добавьте `localhost` и домен публикации в Authorized domains. Реальные конфигурации Firebase, файлы окружения, служебные учётные данные и ключи подписи исключены из Git; пример содержит только заглушки.

Для Android используйте локальный `android/app/google-services.json` и параметры `firebase-config.json`; файл параметров можно подготовить скриптом `tooling/firebase-config.ps1`. Android applicationId остаётся `com.example.campus_assistant`. Service-account JSON и закрытые ключи не нужны клиентскому приложению и не должны публиковаться.

При восстановлении пароля проверяйте также папку «Спам»: письмо Firebase может находиться там. Для реального проекта отдельно проверяйте вход, правила доступа, Google Sign-In и push на целевой платформе.

После изменения конфигурации остановите приложение и запустите его заново. Hot reload новые параметры сборки не подхватит. В работающем терминале `r` обновляет код, `R` перезапускает приложение, `q` завершает запуск.

Для открытия основных экранов нужен вход. Гостевой кнопки в текущем интерфейсе нет; демо-сессия используется в тестах. Firebase обеспечивает авторизацию, а данные кампуса по умолчанию берутся из локального набора — запускать Python-сервер для обычного просмотра не обязательно.

### Android

После настройки локальных файлов Firebase подключите устройство или запустите эмулятор:

```powershell
flutter devices
flutter run -d <android-device-id> --dart-define-from-file=firebase-config.json
```

По умолчанию Android использует встроенный каталог. Для HTTP в debug-сборке на эмуляторе добавьте `--dart-define=CAMPUS_API_URL=http://10.0.2.2:8085`. На физическом устройстве выполните `adb -s <android-device-id> reverse tcp:8085 tcp:8085` и укажите `http://127.0.0.1:8085`.

### Google Maps и геолокация

На экране «Карта» кнопка **Открыть Google Maps** открывает карту с демонстрационными корпусами. **Моё местоположение** запрашивает доступ по нажатию. Схема кампуса и список аудиторий доступны и без ключа.

В Google Cloud включите биллинг, **Maps JavaScript API** для Chrome и **Maps SDK for Android** для Android. Создайте отдельные ключи. Для Chrome ограничьте ключ HTTP referrer, например `http://localhost:51731/*`. Для Android ограничьте ключ пакетом `com.example.campus_assistant` и SHA-1 сертификата сборки. Геолокации Chrome нужен localhost или HTTPS.

Для Chrome скопируйте `maps-config.example.json` в игнорируемый Git файл `maps-config.json` и заполните поле `GOOGLE_MAPS_API_KEY`. Для Android добавьте `GOOGLE_MAPS_API_KEY=...` в игнорируемый `android/local.properties`.

```powershell
flutter run -d chrome --web-port=51731 --dart-define-from-file=firebase-web-config.json --dart-define-from-file=maps-config.json
flutter run -d <android-device-id> --dart-define-from-file=firebase-config.json
```

### Правила Firestore

Перед проверкой облачного профиля откройте нужный проект в Firebase Console, перейдите в **Firestore Database → Rules** и сравните опубликованный текст с [firestore.rules](firestore.rules) из текущей версии приложения. При расхождении сначала проверьте локальные правила в эмуляторе, затем вставьте актуальный текст в консоль и нажмите **Publish**. Войдите под тестовым аккаунтом, измените имя, обновите страницу и проверьте поля `name` и `updatedAt` в `users/{uid}` и синхронизацию `users/{uid}/favorites`.

Правила, опубликованные 14 октября 2026 года, расходились с текущей схемой профиля. Из-за этого сохранение имени в Chrome не завершалось. **28 ноября 2026 года** актуальные правила опубликованы вручную через Firebase Console. После публикации сохранение имени и облачная синхронизация прошли ручную проверку без правок Dart-кода.

## Android release

Версия задаётся в `pubspec.yaml` как `1.0.0+2`, где `2` — номер сборки. Release подписывается upload-ключом. Для существующей карточки используйте её ключ. Если это первая публикация и ключа ещё нет, создайте его интерактивно из каталога проекта:

```powershell
keytool -genkeypair -keystore android/campus-assistant-upload.p12 -storetype PKCS12 -alias upload -keyalg RSA -keysize 2048 -validity 10000
```

Сохраните путь к ключу, тип, alias и пароли только в локальном `android/key.properties`. `storeFile` — путь относительно `android/` или абсолютный путь с прямыми слешами. Скопируйте формат из `android/key.properties.example`. Храните резервную копию ключа и пароль отдельно. Для Android Firebase используйте свои игнорируемые конфигурации по инструкции выше.

```powershell
Remove-Item Env:DEBUG -ErrorAction SilentlyContinue
flutter build apk --release --obfuscate --split-debug-info=build/release/symbols/apk --dart-define-from-file=firebase-config.json
flutter build appbundle --release --obfuscate --split-debug-info=build/release/symbols/appbundle --dart-define-from-file=firebase-config.json
apksigner verify --verbose --print-certs build/app/outputs/flutter-apk/app-release.apk
adb install build/app/outputs/flutter-apk/app-release.apk
```

Запускайте release-команды последовательно со стандартным этапом Pub. Flutter пересоздаёт реестр Android-плагинов для release без тестовых зависимостей. Если `keytool` или `apksigner` отсутствуют в PATH, запустите их из каталога `bin` вашего JDK и раздела `build-tools` Android SDK соответственно. APK доступен в `build/app/outputs/flutter-apk/app-release.apk`, AAB — в `build/app/outputs/bundle/release/app-release.aab`. Папки символов содержат файлы для расшифровки стеков соответствующей сборки.

Android Crashlytics включается флагом `--dart-define=CRASHLYTICS_ENABLED=true` для согласованной release-сборки с Firebase. По умолчанию сбор отчётов выключен. Загрузку символов Dart и проверку доставки выполняйте только после согласования с владельцем проекта. Для символов Flutter используйте [инструкцию Crashlytics](https://firebase.google.com/docs/crashlytics/flutter/get-deobfuscated-reports).

[Материалы и инструкции для публикации](docs/release/store-listing.md).

## Запуск с локальным API

Сервер написан на стандартной библиотеке Python и отдаёт тот же демонстрационный набор, что используется внутри приложения.

В первом терминале:

```powershell
python backend/server.py --host 127.0.0.1 --port 8085
```

Во втором:

```powershell
flutter run -d chrome --web-port=51731 --dart-define-from-file=firebase-web-config.json --dart-define=CAMPUS_API_URL=http://127.0.0.1:8085
```

Сервер предоставляет `/schedule`, `/news`, `/events`, `/subjects`, `/teachers`, `/buildings`, `/groups` и `/health`. Демонстрационные данные находятся в [backend/campus_demo.json](backend/campus_demo.json), реализация маршрутов — в [backend/server.py](backend/server.py).

## Устройство проекта

```text
lib/
  core/       настройки, контроллеры, репозитории, DI, маршруты и тема
  features/   экраны и доменные сущности отдельных разделов
  shared/     общие виджеты, CampusImage и компоненты дизайн-системы
  learning/   учебные примеры управления состоянием и витрина компонентов
  l10n/       локализация ru/en
backend/      демонстрационный REST API и его тесты
assets/       шрифты и изображения
test/        модульные, виджетные и REST-тесты
integration_test/ сквозные тесты на Android
tooling/     генераторы данных и проверки Firebase Rules
docs/sketches/ эскизы экранов
docs/release/  материалы релиза и публикации
```

Основное состояние хранится в Riverpod: данные кампуса, авторизация, настройки и избранное. Репозитории подставляются через провайдеры; в тестах вместо Firebase и внешних приложений используются fake-реализации. Provider оставлен для локального состояния ленты: вкладки, категории и поискового запроса.

```mermaid
flowchart TD
  Screens[Экраны] --> Controllers[Riverpod-контроллеры]
  Screens --> Filters[Provider: фильтры ленты]
  Controllers --> Repositories[Интерфейсы репозиториев]
  DI[Riverpod DI] --> Repositories
  Repositories --> API[Dio / REST API]
  Repositories --> Firebase[Firebase Auth / Firestore / FCM]
  Repositories --> Hive[Hive CE: кэш и избранное]
  Controllers --> Preferences[SharedPreferences: настройки]
```

GoRouter управляет вкладками, параметрами экранов и перенаправлением на вход. Сетевые обложки используют cached_network_image и подстановку при ошибке. Модели сериализуются через json_serializable. Сгенерированные `.g.dart` находятся рядом с исходниками. Dio преобразует ошибки соединения, тайм-ауты, ответы сервера и ошибки разбора в отдельные типы исключений.

### Авторизация и хранение данных

`AuthRepository` предоставляет методы входа и выхода, текущего пользователя и поток его изменений. `FirebaseAuthRepository` преобразует пользователя Firebase в доменную модель `UserProfile` с UID, именем и email. `authProfileProvider` восстанавливает профиль до первого события потока и сохраняет последнее подтверждённое значение во время загрузки или временной ошибки. `authUserIdProvider` отслеживает только UID. `HomeScreen` и `AuthController` работают через эти провайдеры без прямой зависимости от Firebase SDK.

- **На устройстве:** Hive CE хранит кэш данных кампуса, личные задачи по аккаунтам и локальную копию избранного. SharedPreferences хранит тему, язык и настройки уведомлений. Выбранная группа входит в снимок пользователя в Hive. Старые ключи кэша и избранного переносятся в Hive при запуске. Для сохранённых ответов API показывается дата данных. Личные задачи и кэш данных кампуса остаются на устройстве.
- **Firebase Authentication:** отвечает за вход и сессию пользователя. Имя профиля обновляется в Firebase Auth и Firestore.
- **Cloud Firestore:** хранит облачный профиль, выбранную группу и избранное аккаунта. Изменения группы и избранного применяются локально, затем синхронизируются по UID с учётом времени обновления и повторных попыток.

### Управление состоянием

| Подход | Плюсы | Минусы | Где применять |
|---|---|---|---|
| setState | Мало кода, удобно для простого экрана | Состояние привязано к виджету | Небольшое локальное состояние |
| InheritedWidget | Передаёт данные потомкам без дополнительного пакета | Владение состоянием и обновления нужно организовать вручную | Общие данные внутри поддерева |
| Provider | Удобно наблюдать ChangeNotifier | Асинхронные состояния требуют дополнительного кода | Вкладки, фильтры и другие элементы одного экрана |
| Riverpod | Подмена зависимостей в тестах, работа с асинхронными данными | Нужно разобраться в провайдерах и их жизненном цикле | Данные и настройки, общие для нескольких экранов |

Riverpod выбран потому, что расписание, профиль и избранное используются в разных разделах, а источники данных нужно заменять в тестах. Три варианта одного примера «избранное» доступны через «Профиль → Информация → Неделя 3: состояние».

## Проверки

```powershell
$dartFiles = @(git ls-files -- '*.dart'; git ls-files --others --exclude-standard -- '*.dart')
dart format --output=none --set-exit-if-changed @dartFiles
flutter analyze
flutter test
python -m unittest discover -s backend -p "test_*.py"
```

Обычный `flutter test` пропускает один тест реального HTTP API, потому что без `CAMPUS_TEST_API` тест не получает адрес сервера. Чтобы выполнить его, запустите Python backend по инструкции выше, затем из корня проекта выполните:

```powershell
flutter test --reporter expanded --coverage --dart-define=CAMPUS_TEST_API=http://127.0.0.1:8085
```

Для Firestore Emulator нужны Node.js, npm и JDK. В VERIFY-03 использовался JDK 25 из Android Studio. Если в `PATH` стоит старая Java, задайте `JAVA_HOME` и добавьте `$env:JAVA_HOME\bin` в начало `PATH` текущего терминала. На порту `8080` должно быть свободно. Из корня проекта выполните:

```powershell
cd tooling
npm.cmd ci
npm.cmd run rules
```

Команда запускает локальный эмулятор Firestore для проекта `demo-campus-assistant` и выполняет [штатные проверки правил](tooling/rules.test.mjs).

После изменения моделей или ARB-файлов:

```powershell
dart run build_runner build
flutter gen-l10n
```

### Подтверждённые результаты

| Проверка | Результат |
|---|---|
| Анализ Flutter | `No issues found!` |
| Flutter-тесты с локальным REST API | 200 прошли, 0 пропущено, 0 упало |
| Покрытие строк | 83,13% (4799 из 5773) |
| Python backend | 14 тестов прошли |
| Android integration tests | 2 сценария прошли на эмуляторе API 37.0 на неделе 13 |
| GitHub Actions | [Успешный запуск для ce95e9c](https://github.com/feskyy/Campus-Assistant/actions/runs/46284448348), доступны debug APK и LCOV |

Проверки Firestore от 28 ноября 2026 года: 27 штатных тестов, 19 проверок во временном сценарии и 11 ручных шагов в Chrome после публикации правил. Это историческая проверка облачной части.

### Сквозные тесты и покрытие

Запустите Android-эмулятор или подключите телефон, найдите его идентификатор через `flutter devices` и выполните:

```powershell
flutter test integration_test -d <android-device-id>
```

Сценарии открывают интерфейс Campus Assistant, включают демо-сессию через контроллер и используют каталог из приложения и отдельное хранилище в памяти. Firebase для них не требуется.

При запуске Flutter-тестов с флагом `--coverage` отчёт сохраняется в `coverage/lcov.info`. Покрытие строк рассчитывается как сумма `LH` (выполненные строки), делённая на сумму `LF` (строки в отчёте). В CI этот файл доступен как `campus-assistant-coverage`. Сквозные тесты на Android запускаются отдельно.

### CI в GitHub Actions

[Campus Assistant CI](.github/workflows/ci.yml) запускается на каждый push и pull request. Runner использует Flutter 3.47.7, проверяет форматирование и анализ, запускает Python-тесты и полный Flutter-набор с локальным демонстрационным API. После успешных проверок он собирает Android debug APK. В GitHub откройте **Actions → Campus Assistant CI → нужный запуск → Artifacts** и скачайте `campus-assistant-debug-apk`. Артефакт хранится 7 дней.

GitHub Secrets для этого workflow не нужны. APK проверяет debug-сборку с ключом отладочной подписи runner. Для проверки Firebase-входа и Google Maps соберите приложение локально со своей конфигурацией по инструкциям выше.

## Ограничения

Схема кампуса нарисована внутри Flutter. Координаты корпусов на Google Maps демонстрационные. Расчёт маршрута между аудиториями не подключён. Расписание повторяется по недельному шаблону; переключение недели меняет даты. Изображения — авторские демонстрационные иллюстрации. Email преподавателей и адреса корпусов относятся к учебному набору.

Для реального Firebase-проекта нужно проверить правила Firestore, разрешённые домены авторизации и ограничения API-ключа. Значения конфигурации не приводятся в README. Порядок локальной настройки приведён выше.

- Подписанный APK 1.0.0+2 установлен и открыл экран входа на эмуляторе. Firebase-вход с release-сертификатом, доставка FCM, Google Maps с ключом и нативные функции на физическом Android требуют ручной проверки. Доставка Crashlytics не проверялась.
- **E08** — операции Firebase могут оставаться в ожидании. При сохранении имени интерфейс ждёт завершения операций Firestore и Firebase Auth.
- **E09** — выпадающий список языка на экране профиля может вызвать `RenderFlex overflow` при экстремально малой ширине окна.
- Избранное и группа хранятся в снимке по UID. FIX-07 и FIX-07.1 покрывают переключения аккаунтов и сбои локального хранилища тестами.

## Документация

- [Демонстрационные данные API](backend/campus_demo.json)
- [Пример конфигурации Firebase Web](firebase-web-config.example.json)
- [Эскизы экранов](docs/sketches/README.md)
- [Реестр изображений](assets/images/manifest.json), [авторство](CREDITS.md)
- [Дизайн-система и токены](lib/core/theme/campus_tokens.dart)

При выборе функций рассматривались [TUM Campus App](https://github.com/TUM-Dev/campus_flutter), [Atılım Schedule](https://www.atilim.edu.tr/atilim-schedule_base/header_en.php) и [приложение Nazareth University](https://naz.teamdynamix.com/TDClient/2774/Portal/KB/ArticleDet?ID=151350): поиск аудиторий, расписание, новости и события. Код этих проектов не использовался.
