# NFC Business Card Studio 2.0 — исходный проект

Flutter-приложение для создания нескольких цифровых визиток, экспорта/импорта vCard, QR-кодов и записи HTTPS-ссылок на NDEF NFC-метки.

## Что реализовано в исходниках

- Несколько локальных визиток на одном устройстве.
- Редактор контактов и компании, ссылки на Telegram, Instagram, WhatsApp, LinkedIn, Facebook, TikTok, YouTube, X и VK.
- Экспорт `.vcf` (vCard 3.0), социальные URL и `X-SOCIALPROFILE` extensions.
- Импорт `.vcf` с восстановлением основных полей и поддерживаемых социальных профилей.
- QR-код с публичной ссылкой (или vCard как резервный вариант).
- HTML-профиль, который можно сохранить/разместить на HTTPS-хостинге.
- Выбор фото/логотипа из галереи и сохранение локальной копии для профиля.
- Три варианта оформления HTML-профиля: Midnight, Minimal, Gradient; цвет бренда.
- NFC: проверка доступности, чтение NDEF, запись URI, попытка обратного чтения для проверки.
- Заготовка backend на Cloudflare Worker + KV для постоянных публичных страниц `/c/<id>` и API публикации.
- GitHub Actions workflow для автоматической проверки и сборки release APK.

## Обновление 2.0.1 — исправления после аудита

- Исправлен разбор многострочных/folded vCard-строк (продолжения с пробелом или табуляцией).
- Импорт социальных профилей `X-SOCIALPROFILE` теперь разбирает параметры отдельно от имени свойства и поддерживает `TWITTER` как альтернативу `X`.
- Cloudflare Worker проверяет внешние URL и допускает только HTTP/HTTPS для ссылок профиля; телефон и email проверяются перед созданием ссылок.
- Добавлена базовая проверка JSON-объекта и ограничение размера входящего запроса до 32 КБ.
- Для публичного HTML добавлены базовые security headers и Content Security Policy.
- GitHub Actions теперь генерирует платформенные папки Android и iOS (сборка APK выполняется на Ubuntu; iOS всё равно требует macOS/Xcode для сборки IPA).

## Что важно понимать

**Это исходный код, не готовый APK.** В среде проверки Flutter/Dart SDK и Android SDK отсутствуют, поэтому здесь невозможно достоверно выполнить `flutter analyze`, `flutter test` или собрать и проверить APK. Проверка JavaScript-синтаксиса Cloudflare Worker выполняется отдельно. Для проверки и сборки используйте GitHub Actions или локальную среду с Flutter stable, Android SDK и Java 17+.

**Публичный backend — deployable starter, а не уже размещённый сервер.** Его нужно развернуть в своём Cloudflare аккаунте, создать KV namespace и задать секрет `ADMIN_TOKEN`. Для автоматической публикации непосредственно из APK нужен безопасный пользовательский вход; нельзя вшивать административный секрет в приложение. Пока приложение экспортирует автономный HTML-профиль, а полученный публичный HTTPS URL можно внести в поле профиля и записать на NFC/QR.

## Сборка Android APK

### Вариант A — GitHub Actions

1. Создайте приватный или публичный GitHub-репозиторий и загрузите содержимое проекта.
2. Перейдите в **Actions → Build Android APK → Run workflow** (или отправьте commit в `main`/`master`).
3. Workflow создаст Android-папку Flutter, установит зависимости, запустит `flutter analyze`, `flutter test` и `flutter build apk --release`.
4. Скачайте артефакт `nfc-business-card-studio-apk` из завершённого запуска.

### Вариант B — локально

```bash
flutter create --org com.nfcstudio --project-name nfc_business_card_studio --platforms android .
flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

APK будет в `build/app/outputs/flutter-apk/app-release.apk`.

## Android NFC

Объедините `platform_setup/android/AndroidManifest.xml.snippet` с `android/app/src/main/AndroidManifest.xml` внутри корневого `<manifest>`. Установите `minSdk` не ниже 24. На телефоне должен быть физический NFC-модуль и включён NFC. Для тестов используйте совместимые перезаписываемые NDEF-метки NTAG213/215/216. Приложение не разблокирует защищённые метки и не форматирует произвольные чипы.

## iOS

Для сборки iOS необходимы macOS и Xcode. Объедините ключи из `platform_setup/ios/Info.plist.snippet` с `ios/Runner/Info.plist`, включите capability **Near Field Communication Tag Reading** и entitlement `TAG` в Xcode. NFC нужно проверять на физическом совместимом iPhone; симулятор не поддерживает NFC-считывание. IPA здесь не собирался.

## Публичные страницы

Инструкция по развертыванию Cloudflare Worker и публикации тестовой визитки находится в `backend/README.md`. Не помещайте `ADMIN_TOKEN` в APK. Перед публичным коммерческим запуском настройте авторизацию пользователей, защиту от злоупотреблений, удаление данных, резервное копирование и политику конфиденциальности.

## NFC формат

На метку записывается короткий HTTPS URL, а не весь HTML и не vCard. Это наиболее совместимый вариант: телефон открывает публичную страницу; QR-код ведёт туда же. vCard передаётся отдельным `.vcf` файлом.
