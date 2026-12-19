# Архитектура Less Size

## Целевая архитектура: вариант B

```mermaid
flowchart TD
  CLI[CLI] --> API[Общий локальный интерфейс]
  Menu[Меню macOS] --> API
  subgraph Engine[LessSizeEngine — один владелец обработки]
    API -->|Ручное задание| Queue[Общая очередь]
    Observer[Наблюдатель папки] -->|Новые файлы| Queue
    Queue --> Encode[Кодирование и проверка]
    Encode -->|Проверенный MP4 меньшего размера| Publish[Публикация без перезаписи]
    Publish --> Policy[Сохранить исходник или перенести в Корзину]
    Queue <--> DB[(SQLite)]
  end
```

Движок хранит в SQLite общие настройки, состояние папки, очередь и историю. Выход из меню не останавливает обработку. Запрос статуса не запускает движок. Движку не требуется работать постоянно.

## До 002: прежние реализации

На этапе T027 новый CLI ещё не работал. Его подключение показано в разделе US3. Перенос из Swift 001 заблокирован, пока не исключён повторный запуск прежнего владельца.

```mermaid
flowchart LR
  User["Пользователь"] -->|явные файлы| CLI["Bash: less_size"]
  Folder["Папка записей"] -->|наблюдение| Watcher["watch_recordings.sh"]
  Watcher -->|файлы| Process["Обработка Bash"]
  CLI --> Process
  Process -->|кодирование и проверка| Tools["HandBrakeCLI + ffprobe"]
  Tools -->|меньший проверенный MP4| Files["Файловая система"]
  Process -->|после публикации| Trash["Корзина"]
  Process --- DB["Application Support/less_size и журнал"]

  Menu001["Меню Swift 001"] --> App001["AppComposition"]
  App001 -->|наблюдение и очередь| Pipeline001["FolderWatcher / JobQueue / MediaPipeline"]
  Pipeline001 -->|публикация| Files
```

## T027: реализованная основа и незавершённые границы

```mermaid
flowchart LR
  User["Пользователь"] --> Menu["Меню / StatusPanel"]
  Menu -->|статус и команды| Client["EngineClient"]
  Client --> Socket["Локальный сокет: JSON, UID, heartbeat"]
  Socket --> Server["EngineServer"]
  Server --> Coordinator["OwnerCoordinator / SQLite Store"]
  Coordinator -->|connect, явное enable| Admission["Допуск папки"]
  Admission --> Discovery["SelectiveDiscovery"]
  Discovery --> Watcher["FolderWatcher"]
  Server -->|submit, настройки, папка| Coordinator
  Coordinator --> Queue["JobQueue.Unified"]
  Queue --> Pipeline["Safe MediaPipeline"]
  Pipeline --> Tools["HandBrakeCLI + ffprobe"]
  Tools --> Verify["Проверка результата"]
  Verify --> Publish["SafePublisher: публикация"]
  Publish --> Files["Файловая система"]
  Publish --> Trash["Корзина"]
  Coordinator --> DB["SQLite: состояние, задания, история"]

  Menu --> MigrationUI["MigrationView"]
  MigrationUI -->|запрос через helper| Migration["EngineMigration"]
  Bash["Bash и launch agent"] -.->|подтверждение и перенос| Migration
  Swift["Swift 001: state.sqlite"] -.->|проверка не пройдена: блокировка| Migration

  CLI["Новый CLI: отключённая заглушка"] -.->|недоступен| Socket
```

Новый CLI не предоставляет рабочий интерфейс. Связь с сокетом на схеме обозначает целевую границу клиента, а не доступную команду. Bash и Swift 001 показаны как источники миграции, не как параллельные владельцы обработки.


## T028–T034: US3, изолированная синтетическая проверка

Схема отражает реализованные границы и маршрутизацию; реализация проверялась только на изолированных синтетических данных. Фактическое развертывание не выполнялось.

```mermaid
flowchart LR
  CLI["CLI"] --> Broker["SessionBroker"]
  UI["UI"] --> Broker
  CLI -->|запрос или команда| Client["EngineClient"]
  UI -->|запрос или команда| Client
  CLI -.->|отдельная операция миграции| Migration["Помощник миграции"]
  UI -.->|отдельная операция миграции| Migration
  Client --> Socket["Сокет владельца Engine"]
  Broker -->|пассивный статус: не запускать| Inactive["Неактивный статус"]
  Broker -->|явная команда: нет владельца, проверка допуска| Launch["Запуск через helper"]
  Launch --> Owner["Владелец Engine"]
  Broker -->|явная команда при живом владельце| Client
  Socket --> Owner
  Owner --> Queue["Очередь заданий"]
  Owner --> SQLite["SQLite: состояние и задания"]
  Owner --> Watcher["Watcher папки"]
  Watcher --> Queue
  UI --> UILogin["Вход UI: отдельная служба"]
  Migration["Помощник миграции"] -.->|отдельная операция миграции| Legacy["Источники переноса"]
```
