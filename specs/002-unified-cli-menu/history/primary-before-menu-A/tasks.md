---
description: "Задачи реализации 002: единый движок, CLI и панель macOS"
---

# Tasks: Единое управление через CLI и меню macOS

**Input**: `specs/002-unified-cli-menu/`.
**Prerequisites**: [plan.md](plan.md), [spec.md](spec.md), [research.md](research.md), [data-model.md](data-model.md), [contracts/cli.md](contracts/cli.md), [contracts/menu-bar.md](contracts/menu-bar.md), [quickstart.md](quickstart.md).
**Date**: 2026-12-16.
**Tests**: обязательны по FR-027. Сначала создайте проверки и подтвердите ожидаемый отказ. Затем изменяйте соответствующий компонент.
**Organization**: Setup → блокирующая основа → US1–US5 → общая приёмка. Это план, не реализация и не подтверждение выпуска.

## Format: `[ID] [P?] [Story] Description`

- `[P]` разрешает параллельную работу только внутри указанной группы после её общих предпосылок.
- `[US1]`–`[US5]` обозначают истории из `spec.md`. В исходном плане все задачи были открытыми.
- Пути отсчитываются от корня репозитория. Новые файлы прямо указаны в задачах.
- Ссылки `data-model.md:Entity.field` задают канонические ограничения. Не копируйте ограничения в новые документы.

## Path Conventions

Расширяйте существующий `macOS/LessSize.xcodeproj`; используйте Swift 5, macOS 13+, XCTest и SQLite3 из `plan.md`.
Сохраняйте существующие службы согласно R-001–006 в `research.md`. Не создавайте второй конвейер на Bash.
Файлы `Engine/`, `CLI/`, `EngineProtocol.swift`, `EngineClient.swift` и новые проверки ниже предстоит создать. Новые отчёты: `macOS/Validation/PanelAcceptance.md` и `macOS/Validation/Acceptance002.md`.

## Phase 1: Setup (Shared Infrastructure)

**Purpose**: подготовить изоляцию и цели проекта без включения обработки.

- [X] T001 Зафиксируйте исходные гарантии и расхождения R-001–006 в `macOS/Validation/Lifecycle.md`. Свяжите существующие службы с будущими проверками. Отделите регрессии Bash/001 от доказательств 002.
- [X] T002 Расширьте `macOS/LessSizeTests/Support/TestEnvironment.swift` и `macOS/LessSize/Services/ServiceInterfaces.swift`. Сначала добавьте проверки запрета внешних действий; затем подмените SMAppService, launchd, TCC, захват, процессы, часы, события и Корзину. Запретите выход из фикстур и производственные действия по умолчанию. Подготовьте разные синтетические образцы и отрицательные копии по `specs/002-unified-cli-menu/quickstart.md`.
- [X] T003 Настройте отдельные цели движка и CLI в `macOS/LessSize.xcodeproj/project.pbxproj` и `macOS/LessSize.xcodeproj/xcshareddata/xcschemes/LessSize.xcscheme`. Подключите общие файлы и тесты. До T015 используйте отключённые точки входа в `macOS/LessSize/Engine/EngineMain.swift` и `macOS/LessSize/CLI/CLIEntry.swift`.

## Phase 2: Foundational (Blocking Prerequisites)

**Purpose**: получить единственного владельца и сквозной безопасный конвейер до подключения пользовательских действий.
**CRITICAL**: T004–T015 блокируют все истории. Настоящие системные действия остаются подменами.

### Tests before implementation

- [X] T004 Напишите проверки C-001–004 в `macOS/LessSizeTests/Contracts/UnifiedProtocolTests.swift` и `macOS/LessSizeTests/StorageTests.swift`. Покройте версии, UID, права сокета, длинный путь, транзакции, повтор запроса до проверки ревизии и несовместимые схемы. Проверьте доставку статуса независимо от кодирования; окончательный замер задаёт T047.
- [X] T005 [P] Напишите проверки FR-015–017 в `macOS/LessSizeTests/SourceInspectorTests.swift`, `macOS/LessSizeTests/MediaPipelineTests.swift` и `macOS/LessSizeTests/PublicationRecoveryTests.swift`. Покройте каждый этап, изменение исходника, аудио, длительность, отсутствие уменьшения, коллизии, keep, сбой Корзины и восстановление.
- [X] T006 [P] Напишите `macOS/LessSizeTests/UnifiedLifecycleTests.swift` и `macOS/LessSizeTests/SafeEnginePipelineTests.swift`. Проверьте конкурирующих владельцев и восстановление до приёма команд. Задайте сквозной путь: запрос → очередь → проверка → публикация → учёт → перезапуск. Используйте подмены кодировщика, допуска папки и системных действий. До T012–T014 подтвердите отказ submit по C-003 через EngineClient и настоящий Unix-сокет фикстуры. Проверяйте очередь, SQLite, снимок настроек, проверки, публикацию и восстановление. Прямой вызов очереди не заменяет запрос.

### Implementation

- [X] T007 Реализуйте общие Codable-типы и транзакционные команды в `macOS/LessSize/Models/EngineProtocol.swift` и `macOS/LessSize/Models/Store.swift`. Канон: `data-model.md:Engine.revision`, `data-model.md:Engine.settings`, `data-model.md:Command.requestID`, `data-model.md:Command.expectedRevision`, `data-model.md:Command.result`. Сохраните проверку схемы и долговечность Store.
- [X] T008 Расширьте `macOS/LessSize/Services/JobQueue.swift` постоянными попытками и выбором разрешённых заданий. Канон: `data-model.md:Job.jobID`, `data-model.md:Job.origin`, `data-model.md:Job.sourceIdentity`, `data-model.md:Job.settingsSnapshot`, `data-model.md:Job.state`, `data-model.md:Job.reason`, `data-model.md:Job.queueOrder`, `data-model.md:Job.progress`. До US2 разрешайте автоматику только через изолированный подменный допуск.
- [X] T009 Расширьте `macOS/LessSize/Services/SourceInspector.swift` и `macOS/LessSize/Services/MediaPipeline.swift` проверками FR-015 и снимком исходника. Канон: `data-model.md:Job.sourceFingerprint`. Передавайте аргументы напрямую встроенным инструментам через `macOS/LessSize/Services/BundledTools.swift`; сохраните проверку зависимостей и запрет оболочки.
- [X] T010 Расширьте существующий `macOS/LessSize/Services/SafePublisher.swift`, сохранив журнал и `RENAME_EXCL`. Канон: `data-model.md:Publication.successKey`, `data-model.md:Publication.originalDisposition`, `data-model.md:Publication.inputBytes`, `data-model.md:Publication.outputBytes`, `data-model.md:Publication.evidence`, `data-model.md:Publication.linkage`. Используйте правило оригинала из снимка задания. Сохраните имена результата по C-004, включая входной MP4.
- [X] T011 Расширьте `macOS/LessSize/Services/RecoveryService.swift` и `macOS/LessSize/Services/TrashService.swift` восстановлением по журналу T010. Сверяйте фактические файлы до новых заданий. При неопределённости сохраняйте исходник; отдельно восстанавливайте подтверждённый успех и состояние Корзины. Проверьте отсутствие повторного переноса.
- [X] T012 Соберите единственный конвейер из T007–T011 в `macOS/LessSize/Engine/EngineMain.swift` и `macOS/LessSize/Engine/OwnerCoordinator.swift`. Захватывайте системную блокировку до записи SQLite. Реализуйте C-001a, ручную сессию и безопасную передачу агенту. Брокер не пишет базу; неизвестный прежний владелец блокирует запуск. Пока нет US1, используйте существующий MigrationGuard и подменные доказательства; не разрешайте настоящую передачу.
- [X] T013 Реализуйте сервер и общий снимок в `macOS/LessSize/Engine/EngineServer.swift`. Канон: `data-model.md:Engine.engineInstanceID`, `data-model.md:Engine.heartbeatAt`, `data-model.md:Engine.serviceState`, `data-model.md:Engine.queue`, `data-model.md:Engine.currentJob`, `data-model.md:Engine.latestResult`, `data-model.md:Engine.totals`. Отделите управление и доставку снимков от кодирования; соблюдайте C-001/002. Добавьте минимальный настоящий обработчик submit по C-003. Транзакционно примите ручной файл в очередь T008 со снимком настроек и запустите конвейер T012. Возвращайте снимок и итог без обхода T009–T011. Полную семантику расширяет T031.
- [X] T014 Реализуйте транспорт клиентов в `macOS/LessSize/Services/EngineClient.swift` по C-001a/002/003/004. Обработайте повтор запроса, конфликт намерения, перезапуск владельца, stale/offline и проверку неактивности без запуска. Не подменяйте недоступную автоматику ручной сессией. Добавьте изолированный вызов submit к T013 через настоящий сокет фикстуры. До T030 вызывайте типизированный EngineClient из теста без полного CLI. Не подменяйте сервер.
- [X] T015 Прогоните T004–T006 через `macOS/LessSizeTests/SafeEnginePipelineTests.swift`; сохраните результаты в `macOS/Validation/Lifecycle.md`. Подтвердите весь путь T012–T014 с настоящими Store, очередью, проверками, публикацией и восстановлением внутри фикстур. Подмените только внешние эффекты, инструменты и допуск папки. Проверьте ненулевое число тестов, сохранность файлов и отсутствие второго писателя. Используйте именно submit T006 → EngineClient T014 → Unix-сокет → обработчик T013 → конвейер T012. Не подменяйте транспорт, сервер, очередь, SQLite, проверки или публикацию. По шаблону quickstart выполните: `ROOT="$PWD"; T=$(mktemp -d /tmp/lesssize-validation.XXXXXXXX); xcodebuild -project "$ROOT/macOS/LessSize.xcodeproj" -scheme LessSize -destination 'platform=macOS' -derivedDataPath "$T/DerivedData" -resultBundlePath "$T/Results.xcresult" CODE_SIGNING_ALLOWED=NO test -only-testing:LessSizeTests/SafeEnginePipelineTests`. Отдельно выполните группы T004–T006; сохраните команды и ненулевые счётчики каждой группы.

**Checkpoint**: безопасная публикация доступна первым историям. Наличие подмен не подтверждает настоящее кодирование или поставку.

## Phase 3: User Story 1 — Установить приложение или безопасно перейти (Priority: P1)

**Goal**: самостоятельный пакет и явная безопасная передача управления без автоматического включения.
**Independent Test**: подменные чистая, Bash- и Swift-установки; работа, простой, неизвестность, отказ, конфликт и откат.
Проверяйте отсутствие второго владельца, непрерывность текущего задания и достоверный перенос. Полная установка через Finder требует US2 и T051.

### Tests before implementation

- [X] T016 [P] [US1] Напишите матрицу SC-005 в `macOS/LessSizeTests/MigrationProductionTests.swift`. Покройте Bash/Swift, активность, простой, неизвестность, две установки, отказ, сбои каждого этапа и откат. Проверьте запрет нового владельца до освобождения управления, сохранность данных и границы. Проверьте обычный запуск приложения через производственную композицию с зависимостями фикстуры. До T019 подтвердите нежелательный вызов старого openStore или захват runtime.lock. После T019 требуйте отсутствие обоих. Сохраните регрессии гарантий 001 на отдельном отключённом контуре.
- [X] T017 [P] [US1] Напишите проверки первого открытия и миграции в `macOS/LessSizeTests/Contracts/OnboardingContractTests.swift`. Отдельно проверьте состав пакета и установку ссылки в `macOS/LessSizeTests/DistributionSafetyTests.swift`. До US2 подмените connect/enable; отказ не меняет установку, настройки захвата и автоматику. До T019 задайте проверки обычного запуска UI, а не только отдельных представлений. Требуйте клиентский режим без старого restore, записи SQLite, наблюдателя, конвейера и блокировки владельца. Неподключённое действие сообщает недоступность и не вызывает старый путь.

### Implementation

- [X] T018 [US1] Расширьте `macOS/LessSize/Services/MigrationGuard.swift` чтением известных признаков по C-005. Различайте вид установки и доказанное владение; не считайте наличие команды активностью. Неизвестность и недоказанная остановка новых запусков должны блокировать передачу.
- [X] T019 [US1] Расширьте `macOS/LessSize/Services/MigrationCoordinator.swift` и `macOS/LessSize/Engine/OwnerCoordinator.swift` этапами C-001a/005. Канон: `data-model.md:Engine.migration`. Реализуйте резервную копию, ожидание текущего задания, достоверный импорт, повтор и безопасный откат. Не превращайте старую историю в проверенные успехи. После отказов T016/T017 внесите минимальное переключение в `macOS/LessSize/App/AppComposition.swift`, `macOS/LessSize/App/LessSizeApp.swift` и `macOS/LessSize/App/AppLifecycle.swift`. Обычный запуск UI использует только EngineClient T014. Исключите старые restore/openStore, запись SQLite, AppInstanceLease/runtime.lock, собственный конвейер и остановку движка при выходе UI. Сохраните функции и гарантии 001 за безопасной отключённой границей с отдельными регрессионными фикстурами. Ещё не подключённые действия оставьте недоступными; запретите возврат к старому владельцу. T033/T034 завершают подключение, но не откладывают переключение.
- [X] T020 [US1] Подключите inspect/approve/rollback к `macOS/LessSize/App/MigrationView.swift` и первому открытию `macOS/LessSize/App/OnboardingView.swift`. Используйте клиентскую композицию T019 и T014; старый путь недоступен. Покажите состояние, ограничения, отдельное подтверждение и отказ. Передача не вызывает enable; до US2 оставьте выбор папки неактивным либо подменным в проверках.
- [X] T021 [US1] Настройте самостоятельный пакет в `macOS/Distribution/build-release.sh` и проверку инструментов в `macOS/LessSize/Services/BundledTools.swift`. Встройте движок и CLI по C-001. Добавьте явную установку необязательной ссылки в `macOS/LessSize/CLI/CLIInstaller.swift`. Не заменяйте существующую команду. Проверьте T016/T017; отсутствие проверенного payload блокирует поставку, но не тесты с подменами.

**Checkpoint**: компонентная миграция проверяема отдельно. Это ещё не полная приёмка US1 и не разрешение выпуска.

## Phase 4: User Story 2 — Включить только новые видео (Priority: P1)

**Goal**: проверять папку без обработки; включать новые поступления по сохранённой границе.
**Independent Test**: A/B до включения, C после него, все три формата, старая дата и перезапуск.
Дополнительно проверьте поступления во время проверки, смену папки, возврат и 20 поступлений при недоступности.

### Tests before implementation

- [X] T022 [P] [US2] Напишите `macOS/LessSizeTests/SelectiveDiscoveryTests.swift` для SC-002/003 и FR-007–012. Покройте гонку границы, неудачное включение, переименование, ссылки, подпапки, рост файла, потерю FSEvents и возврат. Подменными часами проверьте стабильность и планирование сроков SC-004; реальные измерения выполняет T048. Используйте разные положительные образцы по `specs/002-unified-cli-menu/quickstart.md`. Отдельно проверяйте копии по доказанной диагностике обнаружения.
- [X] T023 [P] [US2] Напишите проверки активации в `macOS/LessSizeTests/Contracts/FolderContractTests.swift`. Сверьте оба предупреждения, единственное действие enable, ошибки регистрации и проверку доступа самим движком. Отсутствующий или неверный вид подтверждения не меняет границу и очередь. Подмените системную регистрацию и дальнейшие UI-сценарии.

### Implementation

- [X] T024 [US2] Расширьте `macOS/LessSize/Services/FolderAdmission.swift`, `macOS/LessSize/Services/FolderPreflight.swift` и `macOS/LessSize/Models/Store.swift`. Канон: `data-model.md:Engine.folder`, `data-model.md:Folder.folderID`, `data-model.md:Folder.baselineID`, `data-model.md:Folder.autoEnabled`, `data-model.md:Folder.paused`, `data-model.md:Folder.identity`, `data-model.md:Folder.ledger`. Реализуйте атомарное первое включение и сохранение записей прежних папок по модели.
- [X] T025 [US2] Расширьте `macOS/LessSize/Services/FolderWatcher.swift` и `macOS/LessSize/Services/JobQueue.swift` подбором по R-004. Отделите сверку метаданных от кодирования; хешируйте только кандидатов. Добавьте диагностику решения для каждого обнаруженного файла. Сохраняйте неопределённость, известные копии и неактивную очередь прежней папки; сроки проверяет T048.
- [X] T026 [US2] Реализуйте observer-session и состояния регистрации в `macOS/LessSize/Services/LoginService.swift`, `macOS/LessSize/Engine/EngineMain.swift` и `macOS/LessSize/Resources/LaunchAgents/com.lesssize.engine.plist`. Подключите агент в `macOS/LessSize.xcodeproj/project.pbxproj`. Соблюдайте C-005: системное разрешение, безопасная смена ручного владельца, восстановление после входа независимо от UI и сохранение паузы.
- [X] T027 [US2] Подключите реальные connect/enable в `macOS/LessSize/Engine/EngineServer.swift`, `macOS/LessSize/App/OnboardingView.swift` и `macOS/LessSize/App/FolderCard.swift`. Используйте клиентскую композицию T019 и T014; уберите флажок, отдельный запуск, архив и перетаскивание. Покажите предупреждение до включения и корректное действие для requiresApproval. Прогоните T022/T023 через реальные обработчики с подменами системных эффектов.

**Checkpoint**: компонентное подключение US1 теперь проверяется с настоящими обработчиками US2. Проверка точного поставляемого пакета остаётся T051.

## Phase 5: User Story 3 — Управлять одной обработкой из двух интерфейсов (Priority: P1)

**Goal**: один движок, общая история и настройки; ручные задания доступны без автоматики и при паузе.
**Independent Test**: измените настройки каждым клиентом; сравните снимки, очередь и страницы истории после перезапуска.
Проверьте ручной submit при disabled/paused, закрытие UI и безопасное отключение. Используйте синтетические файлы и системные подмены.

### Tests before implementation

- [X] T028 [P] [US3] Расширьте `macOS/LessSizeTests/Contracts/UnifiedProtocolTests.swift` проверками всех команд C-003/005. Добавьте FILE..., `--`, help без службы, JSON, stderr и коды выхода. Проверьте установленные ссылки, конфликт старой команды, разовые LESS_SIZE_* и отказ LESS_SIZE_WATCH=1.
- [X] T029 [P] [US3] Расширьте `macOS/LessSizeTests/UnifiedLifecycleTests.swift` проверками SC-007/010 и C-001a. Покройте manual при disabled/paused, разрыв клиента, паузу после рестарта, disable/uninstall и независимость службы от UI. Проверьте полную history с курсором, ошибки, суммы и настройки между клиентами.

### Implementation

- [X] T030 [US3] Реализуйте `macOS/LessSize/CLI/CommandParser.swift`, `macOS/LessSize/CLI/LegacyArguments.swift` и `macOS/LessSize/CLI/CLIEntry.swift`. Подключите T014/T019/T027 и синтаксис всех команд C-003. Для ещё отсутствующих обработчиков используйте подменный EngineClient только в тестах разбора команд. Сквозной submit использует настоящий обработчик T013 через T014/T015. Реализуйте ожидание своих заданий, help, ошибки, JSON и проверенные разовые параметры по C-005; не запускайте старый Bash.
- [X] T031 [US3] Расширьте минимальный submit T013/T015 до полной семантики C-003 и реализуйте settings и history в `macOS/LessSize/Engine/EngineServer.swift` и `macOS/LessSize/Services/JobQueue.swift`. Используйте постоянные модели T007/T008. Сохраните снимок при старте, ручной обход исключения и доступ при disabled/paused. Возвращайте полную доступную историю страницами и единые ошибки.
- [X] T032 [US3] Реализуйте pause/resume/disable и завершение перед удалением в `macOS/LessSize/Engine/EngineMain.swift`, `macOS/LessSize/Services/JobQueue.swift` и `macOS/LessSize/Services/LoginService.swift`. Снимайте регистрацию лишь после текущего задания. Сохраняйте границу, файлы, историю и ручную очередь; resume не включает отключённую папку.
- [X] T033 [US3] Завершите клиентское подключение `macOS/LessSize/App/AppComposition.swift` после переключения T019. Не возвращайте писателя SQLite или собственный конвейер. Подключите настройки, pause/resume, disable и удаление к `macOS/LessSize/App/SettingsView.swift` и `macOS/LessSize/App/StatusPanel.swift`. Обеспечьте удаление без Терминала и сохранение истории; выход UI не равен паузе.
- [X] T034 [US3] Завершите отделение жизненного цикла UI после T019 в `macOS/LessSize/App/AppLifecycle.swift` и `macOS/LessSize/App/LessSizeApp.swift`. Подключите отдельный запуск UI при входе через `macOS/LessSize/Services/LoginService.swift`. Закрытие, скрытие и quit не останавливают движок. Прогоните T028/T029 с реальными обработчиками T031–T033, включая запуск наблюдателя после входа без панели и без login UI.

**Checkpoint**: оба интерфейса управляют единым состоянием. Поведение значка и физическая доступность ещё требуют US5 и общей приёмки.

## Phase 6: User Story 4 — Получить проверенный результат без потери исходника (Priority: P1)

**Goal**: довести общую основу безопасности до пользовательских ошибок, повтора и сверки результатов.
**Independent Test**: вызовите одну и ту же матрицу аварий через UI и CLI; сравните файлы, историю и суммы.
Десять повторных обнаружений, восстановленные исходники и копии результатов не создают новых успехов.

### Tests before implementation

- [ ] T035 [P] [US4] Расширьте `macOS/LessSizeTests/PublicationRecoveryTests.swift` сквозной матрицей SC-006 через сервер и оба клиента. Проверьте сбои всех этапов, питание, конкурирующие submit, коллизии MOV/M4V/MP4, десять обнаружений и повтор восстановления. Сравните исходники, чужие результаты и уникальные суммы.
- [ ] T036 [P] [US4] Напишите проверки retry и отображения в `macOS/LessSizeTests/Contracts/ResultContractTests.swift`. Покройте NOT_SMALLER, SOURCE_CHANGED, NAME_COLLISION, VALIDATION_FAILED и TRASH_FAILED. Поздняя ошибка не стирает последний успех; retry после исправления создаёт связанную попытку без повторной публикации.

### Implementation

- [ ] T037 [US4] Подключите явный retry и защиту неизменного пропуска к `macOS/LessSize/Engine/EngineServer.swift` и `macOS/LessSize/Services/JobQueue.swift`. Используйте восстановление T011 до повторного допуска. Не обходите дедупликацию новым requestID; неопределённая публикация требует сверки, а не нового кодирования.
- [ ] T038 [US4] Подключите причины, безопасные действия и отдельный сбой Корзины к `macOS/LessSize/App/StatusPanel.swift` и `macOS/LessSize/CLI/CLIEntry.swift`. Используйте единый снимок и retryable, без выдуманного успеха. В панели оставьте только последний результат и суммы; полный просмотр остаётся в CLI.
- [ ] T039 [US4] Прогоните T035/T036 и T005 через `macOS/LessSizeTests/SafeEnginePipelineTests.swift`. Сохраните матрицу файлов, хешей, ключей успеха и итогов в `macOS/Validation/CLI.md`. Подтвердите все P1-гарантии публикации до любой демонстрации обработки. Настоящее кодирование проверяет T049, а не подменный кодировщик.

## Phase 7: User Story 5 — Понимать состояние из короткой панели (Priority: P2)

**Goal**: короткая доступная панель, достоверный значок и независимые редкие настройки.
**Independent Test**: подайте все снимки через подменный транспорт; проверьте UI без работающего наблюдателя.
Сверьте формы, подсказки, имена, ошибку, таймеры, скрытие и повторное открытие. Отдельная физическая приёмка находится в T050.

### Tests before implementation

- [ ] T040 [P] [US5] Напишите проверки SC-008 в `macOS/LessSizeTests/StatusItemTests.swift` и `macOS/LessSizeTests/Contracts/PanelContractTests.swift`. Покройте формы и подсказки, приоритет ошибки, stale без значка, длинные имена, неизвестный процент и уменьшение движения. Проверьте таймер успеха без продления повторным снимком и малую галочку при следующем задании.
- [ ] T041 [P] [US5] Расширьте `macOS/LessSizeTests/PanelLifecycleTests.swift`, `macOS/LessSizeTests/RedirectRegressionTests.swift` и `macOS/LessSizeTests/Contracts/SettingsContractTests.swift`. Проверьте скрытие, Spotlight, сохранённую ошибку, независимый login UI, согласие на оба вида захвата и условный откат. Добавьте клавиатуру, VoiceOver и размеры 280/390 pt.

### Implementation

- [ ] T042 [US5] Перестройте `macOS/LessSize/App/StatusPanel.swift`, `macOS/LessSize/App/FolderCard.swift` и `macOS/LessSize/App/SettingsView.swift` по `specs/002-unified-cli-menu/contracts/menu-bar.md`. Подключите реальные обработчики T027/T033/T038. Покажите профили с пояснениями, Finder, ручную работу при disabled/paused, имя, очередь, последний успех и суммы. Не добавляйте экран истории или архив.
- [ ] T043 [US5] Реализуйте формы, подсказки и таймеры в `macOS/LessSize/App/StatusItemController.swift`. Используйте свежесть T014 и подтверждение публикации, а не конец кодирования. Соблюдайте таблицу приоритетов контракта панели; дайте VoiceOver тот же смысл. Сохраните различия без цвета и при уменьшении движения.
- [ ] T044 [US5] Подключите скрытие и восстановление Spotlight в `macOS/LessSize/App/AppLifecycle.swift` и `macOS/LessSize/App/AppComposition.swift`. Верните панель, значок и ошибку из актуального состояния. Обновляйте свежесть даже без значка; не обещайте наблюдение по старому снимку. Свяжите «Дополнительно» с независимым login UI из T034.
- [ ] T045 [US5] Подключите отдельное согласие и условный откат захвата в `macOS/LessSize/Services/RedirectService.swift` и `macOS/LessSize/App/SettingsView.swift`. Сохраните составные настройки через модель T007. Выбор папки и установка не меняют захват; отмена до подтверждения ничего не меняет. Проверьте неизвестное прежнее значение и внешнее изменение.
- [ ] T046 [US5] Доведите фокус, VoiceOver, контраст и геометрию в `macOS/LessSize/App/StatusPanel.swift` и `macOS/LessSize/App/StatusItemController.swift`. Прогоните T040/T041: полные имена, доступные действия, возврат фокуса, вырез и прокрутка одной панели. Не считайте автоматические проверки заменой T050.

## Phase 8: Polish & Cross-Cutting Concerns

**Purpose**: подтвердить измеримые результаты, отделить разработку от выпуска и закрыть полную приёмку.

- [ ] T047 Напишите до настройки производительности `macOS/LessSizeTests/UnifiedPerformanceTests.swift`. Задайте три измерения SC-004 монотонными часами и метками транзакций/отрисовки обоих клиентов. Подготовьте 1000 разных синтетических файлов и активное кодирование; храните исходные отметки и максимумы. Подменные часы проверяют логику, но не подтверждают сроки.
- [ ] T048 Прогоните T047 на одноразовой macOS с настоящим кодированием; сохраните доказательства в `macOS/Validation/Benchmarks.md`. Подтвердите статус ≤2 с, очередь ≤10 с после стабильности и подбор 1000 файлов ≤30 с. Проверьте потерянные события и отсутствие повторного хеширования неизменных файлов. При превышении исправьте `macOS/LessSize/Services/FolderWatcher.swift` или `macOS/LessSize/Engine/EngineServer.swift`; повторите всю матрицу.
- [ ] T049 Проведите настоящую сквозную приёмку P1 по `specs/002-unified-cli-menu/quickstart.md`; запишите результаты в `macOS/Validation/CLI.md` и `macOS/Validation/Lifecycle.md`. Используйте одноразовую macOS и разные синтетические исходники. Подтвердите публикации по истории, форматы, 20 пропусков, паузу после рестарта, миграцию и одинаковое состояние клиентов. Для отрицательных копий приложите диагностику фактического обнаружения и неизменные суммы.
- [ ] T050 Проведите физическую приёмку панели; сохраните протокол в `macOS/Validation/PanelAcceptance.md`. Измерьте успех 3 ±0,5 с, потерю готовности ≤5 с и Spotlight ≤2 с, включая скрытый значок. Проверьте VoiceOver, клавиатуру, контраст, уменьшение движения, 280/390 pt и экран с вырезом. Пять участников должны найти папку, паузу и результат за ≤30 с на каждое действие; нужны пять успешных результатов.
- [ ] T051 Подготовьте отдельный авторизованный выпуск по `macOS/Distribution/RELEASE.md`; расширьте его доказательствами целей движка и CLI. Требуйте проверенные payload обеих архитектур, лицензии/GPL, подписи, нотариализацию и staple точного пакета. На чистых Intel/Apple Silicon Mac с quarantine проверьте его через Finder без сети, Терминала, Rosetta и внешней настройки. Первое включение должно сохранять A/B и создавать проверенный меньший MP4 только из нового видео. Запишите хеш пакета, macOS, архитектуру, системные разрешения и 100% успешных прогонов. Без ресурсов отметьте блокировку, не имитируйте выпуск.
- [ ] T052 Сверьте FR-001–027 и каждое SC-001–010 с результатами T015–T051 в `macOS/Validation/Acceptance002.md`. Проверьте ненулевые XCTest-группы из quickstart и отсутствие неподтверждённых пропусков. Обновите `README.md` границами CLI-совместимости, help, установки ссылки, login, удаления и сохранения истории. Оставьте выпуск заблокированным при любой непройденной P1-гарантии или обязательной приёмке.

## Dependencies & Execution Order

### Phase Dependencies

Основной порядок: T001 → T002 → T003 → основа T004–T015 → US1 → US2 → US3 → US4 → US5 → T047–T052.
Все ссылки на номера в заданиях относятся к уже доступным зависимостям либо явно обозначают будущую приёмку.
Упоминание T049–T051 не требует выполнять их для компонентного шага.

| Блок | Исполнимый порядок |
|---|---|
| Основа | T004/T005/T006 после T003; затем T007 → T008 → T009 → T010 → T011 → T012 → T013 → T014 → T015 |
| US1 | T016/T017 после T015; затем T018 → T019 → T020 → T021 |
| US2 | T022/T023 после T021; затем T024 → T025 → T026 → T027 |
| US3 | T028/T029 после T027; затем T030 → T031 → T032 → T033 → T034 |
| US4 | T035/T036 после T034; затем T037 → T038 → T039 |
| US5 | T040/T041 после T039; затем T042 → T043 → T044 → T045 → T046 |
| Приёмка | T047 → T048 → T049 → T050 → T051 → T052 после T046 |

### User Story Dependencies

- Компонентные проверки US1 независимы от US2: connect/enable остаются безопасными подменами.
- Полный сценарий установки US1 использует US2; подтвердите его только в T049/T051.
- US2 проверяет наблюдение без полного CLI; используйте прямой тестовый клиент общего протокола.
- US3 завершает команды после минимального submit T013/T014 и клиентского запуска UI T019. Полную безопасность он наследует от T015, не от будущей US4.
- US4 расширяет сквозные аварийные проверки и пользовательский retry. Она не откладывает безопасную публикацию первых историй.
- US5 использует общий снимок; отдельные состояния проверяйте без настоящего наблюдателя.

### Within Each User Story

Создайте тесты до изменения соответствующего поведения. Подтвердите отказ по ожидаемой причине, а не случайную ошибку сборки.
Для нового API сначала добавьте минимальный отключённый каркас; он не должен запускать обработку.
Тесты T006/T016/T017 включают новый путь только внутри фикстур через внедрение зависимостей.
Подтвердите отказ поведения до T012–T014/T019; отсутствие API или ошибка сборки не доказывают TDD.
После реализации повторите проверки истории и предыдущие регрессии. Новые исправления сначала сопровождайте отдельной воспроизводящей проверкой.
T047 предшествует настройке производительности; функциональные проверки SC-004 уже задают T004/T022/T040.

### Parallel Opportunities / Parallel Example per User Story

Пары ниже работают только после общей предпосылки. Записи в общие производственные файлы выполняйте последовательно.

| История | Предпосылка | Пример независимых файлов |
|---|---|---|
| US1 | T015 | T016: `macOS/LessSizeTests/MigrationProductionTests.swift`; T017: `macOS/LessSizeTests/Contracts/OnboardingContractTests.swift` |
| US2 | T021 | T022: `macOS/LessSizeTests/SelectiveDiscoveryTests.swift`; T023: `macOS/LessSizeTests/Contracts/FolderContractTests.swift` |
| US3 | T027 | T028: `macOS/LessSizeTests/Contracts/UnifiedProtocolTests.swift`; T029: `macOS/LessSizeTests/UnifiedLifecycleTests.swift` |
| US4 | T034 | T035: `macOS/LessSizeTests/PublicationRecoveryTests.swift`; T036: `macOS/LessSizeTests/Contracts/ResultContractTests.swift` |
| US5 | T039 | T040: `macOS/LessSizeTests/StatusItemTests.swift`; T041: `macOS/LessSizeTests/PanelLifecycleTests.swift` |

В основе T004/T005/T006 затрагивают разные файлы. T005/T006 имеют `[P]`; запускайте их вместе с T004 после T003.

## Implementation Strategy

### MVP First

Внутренний компонентный MVP: T001–T027, безопасная основа и установка с подключением только новых видео.
Это демонстрация с изоляцией, не поставка. Нельзя выпускать продукт после одной US1.
Минимальный кандидат поставки включает все P1: US1–US4 и их общую основу.
Обязательные требования панели и приёмки также блокируют выпуск: завершите US5 и T047–T052.

### Incremental Delivery

Сначала проверяйте компоненты с подменами, затем реальные UI/CLI-обработчики, затем настоящие инструменты на одноразовой macOS.
Неподписанная dev-сборка не подтверждает ServiceManagement, Gatekeeper, SC-001 или физическую доступность.
T051 описывает будущий отдельный авторизованный процесс. Этот список не даёт разрешения на сеть, подпись или выпуск.

## Traceability

### Functional Requirements

| Требования | Реализация и проверки |
|---|---|
| FR-001 | T003, T009, T021, T051 |
| FR-002 | T006–T007, T012–T017, T019, T029–T034 |
| FR-003 | T008, T028–T031 |
| FR-004 | T016, T018, T020 |
| FR-005–006 | T016, T019–T020, T049 |
| FR-007–009 | T022–T024, T027 |
| FR-010–012 | T022, T024–T027, T049 |
| FR-013 | T008, T024, T029, T032–T034 |
| FR-014 | T026, T029, T032–T034, T044 |
| FR-015–017 | T005–T015, T035–T039, T049 |
| FR-018–019 | T007–T008, T027, T031, T040–T042 |
| FR-020–021 | T013–T014, T040, T043–T044, T048, T050 |
| FR-022–023 | T010, T013, T029, T031, T035–T039, T042 |
| FR-024 | T026, T034, T041, T044 |
| FR-025 | T002, T017, T041, T045 |
| FR-026 | T040–T043, T046, T050 |
| FR-027 | T002, T004–T006, тестовые пары историй, T047–T052 |

### Success Criteria: отдельные доказательства

Каждое SC требует собственных материалов. Номер в таблице требований не заменяет результат проверки.

| SC | Проверка и обязательное доказательство |
|---|---|
| SC-001 | T051: точный выпускной пакет на обеих архитектурах; Finder, offline, quarantine, новое видео, проверка MP4; 100% прогонов |
| SC-002 | T022/T049: A/B неизменны после рестарта, C имеет одно автоматическое задание; MOV/MP4/M4V, старая дата, граничные поступления |
| SC-003 | T022/T049: перечень 20 разных поступлений при паузе/недоступности и итог каждого; исключения не меняются |
| SC-004 | T047/T048: исходные монотонные отметки обоих клиентов, очереди и подбора 1000 файлов; максимумы под настоящим кодированием |
| SC-005 | T016/T049: интервалы владения, непрерывное старое задание, журнал переноса/отката, сохранённые настройки и история без дублей |
| SC-006 | T005/T035/T039/T049: хеши исходников/чужих результатов, доказательства FR-015 каждого успеха, неизменные суммы после десяти обнаружений |
| SC-007 | T029/T034/T049: порядок стартов после паузы/рестарта, наблюдение при закрытом UI, завершение текущего до unregister |
| SC-008 | T040/T046/T050: формы и VoiceOver каждого состояния, измеренные 3 ±0,5 с и ≤5 с, отсутствие ложного процента |
| SC-009 | T050: пять участников, время каждого из трёх действий ≤30 с, клавиатура, снимки 280/390 pt и экрана с вырезом |
| SC-010 | T029/T049/T050: постраничная история, настройки, очередь и суммы обоих клиентов; повторное открытие Spotlight ≤2 с |

## Notes / Constitution Check

Конституция v1.0.0: план соответствует I–V и Operational Constraints; исключений нет.
T002 обеспечивает изоляцию; временный HOME сам по себе её не доказывает.
T005–T015 блокируют небезопасную обработку; T018–T020 защищают прежнюю установку; T024–T027 разделяют передачу и включение.
T016/T017 проверяют обычный запуск; T019 исключает второго владельца до T020/T027.
T029–T039 проверяют повторяемость и честный учёт; T041/T045 защищают настройки macOS.
Настоящие системные эффекты допустимы только на одноразовой тестовой macOS по quickstart.
Не используйте реальные записи, службу, настройки и Корзину рабочей учётной записи. Не очищайте Корзину.
Не меняйте документы 001. Не считайте отсутствующие инструменты, участников, машины или материалы успешным пропуском.

## Validation Evidence

Статическая проверка этого списка: 52 открытые задачи; уникальные последовательные T001–T052.
Распределение: Setup — 3; основа — 12; US1 — 6; US2 — 6; US3 — 7; US4 — 5; US5 — 7; приёмка — 6.
Отметка `[P]`: 12 задач. Каждая строка задачи содержит точный путь; каждая строка истории содержит метку US.
Все 35 полей модели явно указаны в задачах реализации T007–T010, T013, T019 и T024.
FR-001–027 и SC-001–010 покрыты таблицами; каждое SC дополнительно задаёт проверку и наблюдаемое доказательство.
Зависимости идут вперёд по порядку исполнения; исключены только явно названные ссылки на будущую приёмку.
Шесть параллельных групп не пересекаются по файлам.
T006 предшествует submit T012–T014 и его сквозной проверке T015.
T016/T017 предшествуют переключению запуска T019; T020/T027 используют только клиентский путь.
T031 и T033/T034 расширяют готовую основу.
Продуктовые тесты и приёмка этим шагом не выполнялись.


### uxUS110 — T016–T021 integration (2026-12-16)

Transferred 30 scoped files from staged `dev`: 23 changed files and 7 new files.
All destination preimages matched `phase3.manifest`. SHA256 and file modes matched the source after transfer and after testing.
Evidence root: `/private/var/folders/2n/023lwn6115x2qt88bm0r31lr0000gn/T/less-fleet-ceZ7Gm/unified10`.
Input/output hashes and modes: `uxUS110-transfer.log`. Checkout XCTest log: `uxUS110-full.log`.
Full isolated `LessSizeTests` run: 465 tests, 0 failures, 0 expected failures, 0 skipped tests. Xcode reported `TEST SUCCEEDED`.
The XCTest launch guard prevents production app startup. Fixtures replace system operations and use synthetic data.
Swift 001 relaunch admission remains unknown and blocks transfer. The system adapter has mock-only validation.
Verified tool payloads are unavailable. Payload validation and release remain blocked. This run provides no production acceptance.
Generated Xcode files and staged task changes were excluded. The staged task file was not changed.
Constitution v1.0.0: this integration used isolated fixtures and preserved user data, settings, and unrelated work. No exceptions were required.
Тесты T022/T023 написаны: 497 тестов, 31 отказ утверждений (16 активации INVALID_ARGUMENT, 15 отключённого обнаружения); посторонних отказов нет. Приёмка US2 не подтверждена.


### Validation Evidence — Fleet less-b8b115 (2026-12-16)

Изолированные синтетические проверки: RED 497/31, затем 499/499; объединённый итог — 502 пройдены, отказов, пропусков и XFAIL нет. Обнаружение: 22 проверки, включая замену корня и поступление до фиксации границы. Активация папки: 15 проверок, включая переподключение, подтверждение и повтор запроса. Журнал: `~/LessSize-evidence-b8b115/finalrun/test.log`. Хеши совпали с целевым репозиторием. В ранних наборах отмечено 8 предупреждений SQLite unlink и предупреждения CoreDevice. Реальное выполнение не проверялось. Это подтверждает только синтетическую реализацию T024–T027, не US3 и не приёмку. Реальный вход, таймер передачи, observer и UI не доказаны. Миграция Swift 001 и выпуск payload остаются заблокированы.


### Fleet less-b8b115 — проверка T028–T034 (16.12.2026)

T028–T034 отмечены как реализация, интегрированная в рабочее дерево. Подтверждены 29 Swift SHA-256; 552 теста пройдены, `TEST SUCCEEDED`. Журнал: `~/LessSize-evidence-b8b115/final3/test.log`; в нём 7 предупреждений SQLite unlink. Проверки синтетические и изолированные.

Это не подтверждает реальную приёмку, проверку payload, вход в систему, UI, миграцию, установщик или запуск службы. Swift 001 и выпуск остаются заблокированы. CLI retry engine относится к T037; следующая задача — T035.
