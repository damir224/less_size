# Implementation Plan: Единое управление через CLI и меню macOS

**Branch**: `не создаётся`; идентификатор функции: `002-unified-cli-menu` | **Date**: 2026-12-16 | **Spec**: [spec.md](spec.md)
**Input**: `specs/002-unified-cli-menu/spec.md`

## Summary

Один Swift-движок внутри приложения выполняет ручные и автоматические задания. Панель и необязательный CLI обращаются к нему через общий протокол.
Сохраняем настоящую логику проверки и публикации. Старый Bash не становится вторым обработчиком.
Phase 1 завершена: [модель](data-model.md), [CLI](contracts/cli.md), [панель](contracts/menu-bar.md), [проверка](quickstart.md).
Решения Phase 0 приведены в [research.md](research.md). Реализация и проверка поставки ещё не выполнены.

## Technical Context

**Language/Version**: Swift, режим языка 5; macOS SDK через полный Xcode.
**Primary Dependencies**: SwiftUI, AppKit, ServiceManagement, FSEvents, SQLite3, CryptoKit; встроенные HandBrakeCLI и ffprobe.
**Storage**: `~/Library/Application Support/LessSize/state.sqlite`; единственный писатель — движок; рядом `runtime.lock` и `control.sock`.
**Testing**: XCTest в `macOS/LessSizeTests`; старые `tests/regression.sh`, `tests/smoke.sh` проверяют Bash, не новый протокол.
**Target Platform**: macOS 13+, отдельные нативные сборки arm64 и x86_64; без Rosetta и сети.
**Project Type**: настольное приложение, встроенный движок, встроенный необязательный CLI.
**Performance Goals**: SC-004 — статус ≤2 с, очередь ≤10 с после стабильности, подбор 1000 файлов ≤30 с.
**Constraints**: пять секунд стабильности; одна обработка; статус доступен во время кодирования; готовность исчезает при потере связи ≤5 с.
**Scale/Scope**: одна учётная запись, одна активная локальная папка; постоянные записи прежних папок и полная история.

## Constitution Check

Проверка после проектирования Phase 1: PASS для проекта решений; исключений из v1.0.0 нет.
- I: всё локально; ручной запуск не включает наблюдение; согласия на передачу, наблюдение и настройки разделены.
- II: ошибка сохраняет исходник; Корзина допустима только после успеха; режим сохранения оригинала входит в снимок задания.
- III: проверяем MP4, аудиодорожки, длительность ±0,5 с, неизменность исходника и строгое уменьшение; публикация без перезаписи.
- IV: один владелец, постоянные исключения, идемпотентные команды, восстановление публикаций до приёма новых заданий.
- V: успех означает публикацию; ошибка Корзины отдельна; размеры не означают свободное место; процент требует достоверных данных.
- Operational Constraints: удаление сохраняет записи и историю; изменение захвата требует отдельного согласия и условного отката.
- Development Workflow: только изолированные фикстуры и подмены системных действий; один временный HOME не обеспечивает изоляцию.
Проверены модель, оба контракта и quickstart: требования I–V и Operational Constraints соблюдены.
Границы согласий, единственный писатель и сохранность остаются обязательными условиями реализации. Приёмка и выпуск не подтверждены.

## Project Structure

### Documentation (this feature)

```text
specs/002-unified-cli-menu/
├── plan.md, research.md                 # результаты планирования и исследования
├── data-model.md                        # Phase 1: сущности, поля, переходы
├── contracts/menu-bar.md                # Phase 1: панель и состояния связи
├── contracts/cli.md                     # Phase 1: команды и транспорт
├── quickstart.md                        # Phase 1: изолированная приёмка SC-001–010
└── tasks.md                             # задачи реализации и приёмки
```

### Source Code (repository root)

```text
macOS/LessSize/App/                      # существующая панель; AppComposition станет клиентом
macOS/LessSize/Models/Store.swift         # существующие транзакции; расширение схемы
macOS/LessSize/Models/EngineProtocol.swift # план: общий Codable-протокол клиентов
macOS/LessSize/Engine/                    # план: EngineMain, EngineServer, OwnerCoordinator
macOS/LessSize/CLI/                      # план: CLIEntry, CommandParser, LegacyArguments
macOS/LessSize/Services/                 # переиспользование и расширение существующих служб
macOS/LessSize/Resources/LaunchAgents/com.lesssize.engine.plist # план: BundleProgram
macOS/LessSizeTests/                     # существующие регрессии и новые изолированные проверки
macOS/LessSizeTests/Contracts/UnifiedProtocolTests.swift       # план: CLI/UI и версии
macOS/LessSizeTests/UnifiedLifecycleTests.swift                # план: владелец, выход, передача
macOS/LessSizeTests/SelectiveDiscoveryTests.swift              # план: границы, пропуски, SC-002–004
macOS/LessSizeTests/UnifiedPerformanceTests.swift              # план: сроки при активной обработке
macOS/Distribution/{build-release.sh,RELEASE.md}               # существующие ограничения поставки
```

**Structure Decision**: расширяем существующий Xcode-проект отдельными целями движка и CLI; не вводим второй конвейер.
Сохраняем `SourceInspector`, `MediaPipeline`, `SafePublisher`, `RecoveryService`, `JobQueue`, `Store`; устраняем расхождения, указанные в исследовании.
Панель сохраняет короткое окно, VoiceOver, клавиатуру и восстановление через Spotlight. Архив и перетаскивание исключены.

## Complexity Tracking

Нарушений конституции нет. Дополнительные процессы нужны для независимого времени жизни интерфейса и единственного владельца обработки.
