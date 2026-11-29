# 00. Полный гайд для первого раза

Этот файл — для случая, когда ты впервые публикуешь игру в Roblox и не хочешь разбираться в Rojo, путях `require` и типах скриптов.

> **Сначала важное.** Окно **Publish Experience** на скриншоте заполнено правильно, но **не нажимай Next**, пока в игре нет скриптов и карты. Иначе ты опубликуешь пустой Baseplate. Сначала установи файлы (шаги 1–4), проверь игру (шаг 5), и только потом возвращайся к публикации (шаг 6).

---

## 0. Что лежит в архиве

Скачай и распакуй `PlateRNG_v1.0.zip`, например в:

```text
C:\RobloxProjects\PlateRNG\
```

Внутри:

```text
PlateRNG/
├── install/                 ← готовые файлы для вставки в Studio
│   ├── 01_Shared.rbxmx
│   ├── 02_Bootstrap.rbxmx
│   ├── 03_Services.rbxmx
│   ├── 04_ClientBootstrap.rbxmx
│   ├── 05_Controllers.rbxmx
│   ├── 06_UI.rbxmx
│   └── README_INSTALL.txt
├── src/                     ← исходники (для Rojo/ручной установки)
├── tools/
│   └── StudioSetup.luau      ← генерирует карту, NPC и гараж
├── docs/
├── README.md
└── default.project.json
```

**Не путай два Explorer:**

* **Проводник Windows** — папки на компьютере (`C:\RobloxProjects\...`).
* **Explorer в Roblox Studio** — дерево объектов игры: `Workspace`, `ReplicatedStorage`, `ServerScriptService`, `StarterPlayer`. Скрипты живут здесь.

---

## 1. Подготовка Studio

1. Открой Roblox Studio.
2. Создай **New → Baseplate**.
3. Сразу сохрани локальную копию: **File → Save to File As…** → `BlatnyeNomera.rbxl`.
4. Включи панели:
   * **View → Explorer** — дерево объектов;
   * **View → Output** — логи и ошибки;
   * **View → Command Bar** — строка для запуска `StudioSetup`.

---

## 2. Установка скриптов через `.rbxmx` (рекомендую)

`.rbxmx` — это файл модели Roblox. Внутри уже лежат папки и скрипты с правильными типами и исходным кодом. Тебе не нужно вручную создавать 31 скрипт.

### Шаг 1. ReplicatedStorage

1. В Explorer найди **ReplicatedStorage**.
2. **ПКМ → Insert from File…**
3. Выбери:
   ```text
   C:\RobloxProjects\PlateRNG\install\01_Shared.rbxmx
   ```
4. В ReplicatedStorage должна появиться папка **Shared**, а в ней 7 ModuleScript:
   `Config`, `Util`, `Signal`, `Net`, `Odds`, `PlateGenerator`, `QuestData`.

### Шаг 2. Bootstrap

1. Найди **ServerScriptService**.
2. **ПКМ → Insert from File…**
3. Выбери `02_Bootstrap.rbxmx`.
4. Внутри ServerScriptService должен появиться **Script** с именем **Bootstrap** (иконка скрипта, не папка).

### Шаг 3. Services

1. Снова **ПКМ по ServerScriptService → Insert from File…**
2. Выбери `03_Services.rbxmx`.
3. Появится папка **Services** с 10 ModuleScript:
   `DataService`, `EconomyService`, `InventoryService`, `QuestService`, `RNGService`, `MonetizationService`, `StateView`, `NPCService`, `PlotService`, `GameService`.

### Шаг 4. Клиентские скрипты

1. Разверни **StarterPlayer**.
2. Найди **StarterPlayerScripts**.
3. **ПКМ → Insert from File…** → `04_ClientBootstrap.rbxmx`.
   Появится **LocalScript** с именем **ClientBootstrap**.
4. Снова **ПКМ по StarterPlayerScripts → Insert from File…** → `05_Controllers.rbxmx`.
   Появится папка **Controllers** с `GameState` и `Effects`.
5. Снова **ПКМ по StarterPlayerScripts → Insert from File…** → `06_UI.rbxmx`.
   Появится папка **UI** с 9 модулями:
   `Theme`, `Widgets`, `UIRouter`, `Notifications`, `RollReveal`,
   `InventoryView`, `ShopView`, `QuestView`, `ScreenRoot`.

### Итог: что должно быть в Explorer

```text
ReplicatedStorage
└── Shared (Folder)
    ├── Config
    ├── Util
    ├── Signal
    ├── Net
    ├── Odds
    ├── PlateGenerator
    └── QuestData

ServerScriptService
├── Bootstrap (Script)
└── Services (Folder)
    ├── DataService
    ├── EconomyService
    ├── InventoryService
    ├── QuestService
    ├── RNGService
    ├── MonetizationService
    ├── StateView
    ├── NPCService
    ├── PlotService
    └── GameService

StarterPlayer
└── StarterPlayerScripts
    ├── ClientBootstrap (LocalScript)
    ├── Controllers (Folder)
    │   ├── GameState
    │   └── Effects
    └── UI (Folder)
        ├── Theme
        ├── Widgets
        ├── UIRouter
        ├── Notifications
        ├── RollReveal
        ├── InventoryView
        ├── ShopView
        ├── QuestView
        └── ScreenRoot
```

Если появились имена с `(1)` — значит, ты вставил файл дважды. Удали дубликат, иначе `require` возьмёт не тот модуль.

> Если в твоей версии Studio нет пункта **Insert from File** в контекстном меню: выдели сервис и посмотри вкладку **Model** → **Insert from File**. Либо используй ручной способ в конце гайда.

---

## 3. Сгенерируй карту

1. В Studio: **View → Command Bar**.
2. Открой в блокноте/VS Code файл:
   ```text
   C:\RobloxProjects\PlateRNG\tools\StudioSetup.luau
   ```
3. Выдели **весь** код (`Ctrl+A`), скопируй (`Ctrl+C`).
4. Кликни в Command Bar, вставь (`Ctrl+V`), нажми **Enter**.
5. Подожди 2–5 секунд. В Output должно появиться:
   ```text
   [StudioSetup] Готово: лобби, 3 NPC и GarageTemplate созданы. Запускай Play.
   ```

Появятся:

* `Workspace/PlateRNG_Map` — асфальт, лобби, свет;
* `Workspace/NPCs` — Барыга, Коллекционер, Механик;
* `Workspace/Garages` — папка под гаражи игроков;
* `ReplicatedStorage/Assets/GarageTemplate` — шаблон гаража со стендом.

`StudioSetup` **удаляет** старые `PlateRNG_Map`, `Workspace/NPCs`, `Workspace/Garages` и стандартный `SpawnLocation`. Если ты уже что-то строил в этих папках — сначала сохрани копию.

---

## 4. Включи DataStore для теста

1. **Home → Game Settings** (или **File → Game Settings**).
2. Вкладка **Security**.
3. Включи **Enable Studio Access to API Services**.
4. Если пункт недоступен: опубликуй тестовую версию или включи после первой публикации. В Studio без API игра запустится в mock-режиме, но прогресс не сохранится.

---

## 5. Первый тест

1. Нажми **Play** (F5), не **Run**.
2. В Output проверь:
   ```text
   [Bootstrap] БЛАТНЫЕ НОМЕРА v1.0.0 запущен.
   [GameService] Инициализирован. Версия 1.0.0
   [ClientBootstrap] UI готов. Игрок: <твой ник>
   ```
3. Проверь по порядку:
   * нажми «Сгенерировать» 10 раз;
   * открой «Инвентарь», надень номер на голову;
   * продай 5 номеров;
   * подойди к Барыге, нажми `E`, возьми заказ;
   * продай ещё номера через его кнопку «Продать мусор»;
   * вернись и забери награду;
   * проверь «Настройки → Мой гараж»;
   * умри (Reset) — табличка над головой должна вернуться;
   * останови Play и запусти снова — деньги/коллекция/квест должны сохраниться.

Если на этом этапе что-то не работает — не публикуй. Сначала исправь по разделу «Ошибки» ниже.

---

## 6. Публикация: разбор твоего скриншота

Ты уже открыл **File → Publish to Roblox** → окно **Publish Experience**. Заполнено правильно:

| Поле | Что видно | Оценка |
|---|---|---|
| Name | `БЛАТНЫЕ НОМЕРА [RNG]` | ✅ верно, 20/50 |
| Description | 784/1000, виден конец текста | ✅ весь текст влез |
| Creator | Me | ✅ |
| Devices | Computer, Tablet, VR, Phone | ⚠️ VR лучше выключить для первого раза |
| Console | не отмечен | ✅ оставь выключенным, пока не проверишь геймпад |
| Team Create | включён | ✅ можно оставить |
| Data Sharing | включён | ⚪ необязательно; можно выключить |

**Про Description:** 784/1000 — это количество символов, а не обрезанный текст. В поле виден только конец, потому что оно прокручено. Последняя строка «Обновления и новые спецсерии — впереди.» на месте.

### Что нажать

1. Если ты ещё не установил скрипты и карту: **Cancel**. Вернись в Studio, сделай шаги 2–5.
2. После успешного теста: снова **File → Publish to Roblox**.
3. Проверь:
   * **Name** — `БЛАТНЫЕ НОМЕРА [RNG]`;
   * **Description** — готовый текст;
   * **Creator** — ты (или группа, если публикуешь от группы);
   * **Devices**:
     * Computer ✅
     * Phone ✅
     * Tablet ✅
     * VR ❌ (для первого релиза, пока не проверил интерфейс в VR)
     * Console ❌ (пока не проверил геймпад)
4. Нажми **Next**.
5. На следующем экране будет финальная публикация. Если это **первая** публикация — создаётся новая Experience. Не выбирай **Update existing experience**, если не хочешь перезаписать другую игру.
6. Нажми **Publish / Create Experience** и дождись обработки.

**Team Create** можно оставить включённым: Studio будет сохранять облачную копию. Если работаешь один и не хочешь синхронизацию — выключи, но тогда чаще жми `Ctrl+S`.

**Data Sharing** не влияет на игру. Это разрешение Roblox использовать данные твоего Experience для обучения ИИ. Хочешь — выключи.

---

## 7. После публикации

1. Открой страницу игры в Creator Dashboard / Roblox.
2. Загрузи иконку и thumbnails (что рисовать — в `docs/05_PUBLISH_CHECKLIST.md`).
3. Проверь игру с другого аккаунта и с телефона.
4. Помни: **ID пассов и продуктов пока 0**. Пока их не заменишь, кнопки магазина будут выдавать «ID не настроен». Это нормально для теста; для публикации настрой товары.
5. Звуки тоже `0` — игра работает без них, но для фидбека добавь ID в `Config.Client.Sounds`.

---

## 8. Если `.rbxmx` не сработал: ручная установка

Это запасной путь. Он дольше — 31 скрипт, но полностью контролируемый.

### Правила

* Создавай объекты **внутри Roblox Studio**, а не в Проводнике Windows.
* `ModuleScript` — код-модуль, сам не запускается.
* `Script` — серверный запускаемый скрипт. Такой только **Bootstrap**.
* `LocalScript` — клиентский запускаемый скрипт. Такой только **ClientBootstrap**.
* Имена папок и скриптов должны совпадать **точно**.

### Что создать

**ReplicatedStorage → папка `Shared`**, внутри 7 **ModuleScript**:

| Имя | Файл-источник |
|---|---|
| Config | `src/ReplicatedStorage/Shared/Config.luau` |
| Util | `src/ReplicatedStorage/Shared/Util.luau` |
| Signal | `src/ReplicatedStorage/Shared/Signal.luau` |
| Net | `src/ReplicatedStorage/Shared/Net.luau` |
| Odds | `src/ReplicatedStorage/Shared/Odds.luau` |
| PlateGenerator | `src/ReplicatedStorage/Shared/PlateGenerator.luau` |
| QuestData | `src/ReplicatedStorage/Shared/QuestData.luau` |

**ServerScriptService**:

| Имя | Тип | Файл-источник |
|---|---|---|
| Bootstrap | **Script** | `src/ServerScriptService/Bootstrap.server.luau` |
| Services (папка) | Folder | — |
| Services/DataService | ModuleScript | `src/ServerScriptService/Services/DataService.luau` |
| Services/EconomyService | ModuleScript | `.../EconomyService.luau` |
| Services/InventoryService | ModuleScript | `.../InventoryService.luau` |
| Services/QuestService | ModuleScript | `.../QuestService.luau` |
| Services/RNGService | ModuleScript | `.../RNGService.luau` |
| Services/MonetizationService | ModuleScript | `.../MonetizationService.luau` |
| Services/StateView | ModuleScript | `.../StateView.luau` |
| Services/NPCService | ModuleScript | `.../NPCService.luau` |
| Services/PlotService | ModuleScript | `.../PlotService.luau` |
| Services/GameService | ModuleScript | `.../GameService.luau` |

**StarterPlayer → StarterPlayerScripts**:

| Имя | Тип | Файл-источник |
|---|---|---|
| ClientBootstrap | **LocalScript** | `src/StarterPlayer/StarterPlayerScripts/ClientBootstrap.client.luau` |
| Controllers (папка) | Folder | — |
| Controllers/GameState | ModuleScript | `.../Controllers/GameState.luau` |
| Controllers/Effects | ModuleScript | `.../Controllers/Effects.luau` |
| UI (папка) | Folder | — |
| UI/Theme | ModuleScript | `.../UI/Theme.luau` |
| UI/Widgets | ModuleScript | `.../UI/Widgets.luau` |
| UI/UIRouter | ModuleScript | `.../UI/UIRouter.luau` |
| UI/Notifications | ModuleScript | `.../UI/Notifications.luau` |
| UI/RollReveal | ModuleScript | `.../UI/RollReveal.luau` |
| UI/InventoryView | ModuleScript | `.../UI/InventoryView.luau` |
| UI/ShopView | ModuleScript | `.../UI/ShopView.luau` |
| UI/QuestView | ModuleScript | `.../UI/QuestView.luau` |
| UI/ScreenRoot | ModuleScript | `.../UI/ScreenRoot.luau` |

### Как вставлять код

1. ПКМ по папке → **Insert Object → ModuleScript** (или Script/LocalScript).
2. Переименуй объект в точное имя.
3. Дважды кликни по нему — откроется редактор.
4. Выдели всё (`Ctrl+A`), удали шаблон.
5. Открой соответствующий `.luau` в блокноте, скопируй **весь** код, вставь, сохрани (`Ctrl+S`).
6. Повтори для всех 31 файла.

**Не создавай вручную:**

* `ReplicatedStorage/Assets` — создаст `StudioSetup`;
* `Workspace/NPCs` — создаст `StudioSetup`;
* `Workspace/Garages` — создаст `PlotService`;
* `ReplicatedStorage/RNG_Remotes` — создаст сервер при запуске.

---

## 9. Ошибки и что делать

| Симптом | Причина | Решение |
|---|---|---|
| В Output нет `[Bootstrap]` | Bootstrap не Script или лежит не в ServerScriptService | Удали и вставь `02_Bootstrap.rbxmx` правильное место |
| Бесконечная загрузка | Ошибка серверного скрипта, remotes не создались | Смотри красные ошибки в Output; проверь `Bootstrap`, `Services`, `Shared` |
| UI не появился | `ClientBootstrap` не LocalScript или не в StarterPlayerScripts | Вставь `04_ClientBootstrap.rbxmx` заново |
| `DataStore ... 403` | API Services выключен | Game Settings → Security → Enable Studio Access to API Services |
| Прогресс не сохраняется в Studio | mock-режим без API | Включи API; в опубликованной игре DataStore работает сам |
| Нет NPC | Не запущен `StudioSetup` или удалён `Workspace/NPCs` | Запусти `StudioSetup` в Command Bar |
| «Гараж не настроен» | Нет `Assets/GarageTemplate` | Запусти `StudioSetup` |
| Кнопки магазина пишут «ID не настроен» | ID пассов/продуктов = 0 | Создай товары и вставь ID в `Config.luau` |
| Нет звука | `Config.Client.Sounds` = 0 | Вставь ID звуков |
| Название игры не изменилось | менял только `Config.Meta.GameName` | Название Experience меняется в Publish/Game Settings/Creator Dashboard |
| Сломался порядок папок | вставка не в тот сервис | Удали неверную папку и вставь `.rbxmx` в правильный сервис |

---

## 10. Что менять после первого запуска

* `Config.luau` — шансы, цены, ID, тексты обучения.
* `QuestData.luau` — квесты, NPC, диалоги.
* `Config.Client.Sounds` — звуки.
* `Config.Gamepasses` / `Config.Products` — монетизация.
* `ScreenRoot.luau` / `Theme.luau` — внешний вид UI.

Обновления: открывай сохранённый `.rbxl`, меняй скрипты, снова **File → Publish to Roblox**. DataStore и прогресс игроков сохраняются между публикациями.

---

## 11. Мини-чек-лист перед Next

- [ ] В Explorer есть `Shared`, `Bootstrap`, `Services`, `ClientBootstrap`, `Controllers`, `UI`.
- [ ] Нет папок с `(1)`.
- [ ] `StudioSetup` выполнен, есть `PlateRNG_Map`, `NPCs`, `GarageTemplate`.
- [ ] API Services включён.
- [ ] Play: генератор крутится, номер продаётся, квест берётся.
- [ ] Выход/вход: прогресс сохраняется.
- [ ] В Output нет красных ошибок.
- [ ] Name: `БЛАТНЫЕ НОМЕРА [RNG]`.
- [ ] Description вставлен.
- [ ] VR/Console выключены, если не тестировал.

После этого можно нажимать **Next** и публиковать.
