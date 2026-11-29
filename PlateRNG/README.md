# БЛАТНЫЕ НОМЕРА — коммерческая RNG-игра про автомобильные номера

Готовый к сборке проект для Roblox Studio: генератор номеров с шансами уровня CS:GO/CS2, коллекция, гаражи, сюжет из 7 заказов, прокачка, DataStore и монетизация.

> **Жанр:** RNG / коллекционирование / idle-прогрессия  
> **Платформа:** Roblox (PC, mobile, tablet)  
> **Язык:** Luau, без сторонних зависимостей  
> **UI:** полностью строится кодом, вручную собирать интерфейс не нужно  
> **Карта:** генерируется одним скриптом в Command Bar

---

## Что уже реализовано

| Требование | Реализация |
|---|---|
| RNG с шансами CS-уровня | 79.92% / 15.98% / 3.2% / 0.64% / 0.26%, честная математика в `Shared/Odds.luau` |
| Красивые аномалии | зеркала, круглые, триплы, одинаковые буквы, курируемые спецсерии |
| Экран выпадения | фликер, вспышка, звук, шанс `1 к 384`, цена, «новый рекорд», отдельный режим для блатных |
| Глобальные анонсы | золотой баннер на весь сервер + системное сообщение в чат |
| Инвентарь | фильтры, сортировка, продажа, продажа мусора оптом, слоты |
| Экипировка | номер над головой (BillboardGui) и на стене личного гаража |
| Гараж | `GarageTemplate` клонируется каждому игроку, сетка участков, телепорт |
| NPC и сюжет | 3 NPC, 7 квестов, диалоги, прогресс, награды, 7 локаций |
| Прокачка | скорость, удача, слоты; цены растут экспоненциально |
| DataStore | автосейв, миграция, санитизация, защита от конфликтов сессий |
| Монетизация | 4 геймпасса, 4 developer product, идемпотентные чеки |
| UI | HUD, генератор, коллекция, магазин, заказы, диалоги, настройки, обучение |
| Адаптивность | отдельная раскладка для телефонов и десктопа |

---

## Быстрый старт

### Вариант A — готовые `.rbxmx` (самый простой, для новичка)

1. Скачай и распакуй ZIP в папку без русских символов в пути, например `C:\RobloxProjects\PlateRNG`.
2. Открой Studio → **New → Baseplate**.
3. В Explorer вставь 6 файлов из `install/` через **ПКМ по сервису → Insert from File…**:
   * `ReplicatedStorage` ← `01_Shared.rbxmx`
   * `ServerScriptService` ← `02_Bootstrap.rbxmx`
   * `ServerScriptService` ← `03_Services.rbxmx`
   * `StarterPlayer/StarterPlayerScripts` ← `04_ClientBootstrap.rbxmx`
   * `StarterPlayer/StarterPlayerScripts` ← `05_Controllers.rbxmx`
   * `StarterPlayer/StarterPlayerScripts` ← `06_UI.rbxmx`
4. В Command Bar запусти [`tools/StudioSetup.luau`](tools/StudioSetup.luau).
5. Включи **Game Settings → Security → Enable Studio Access to API Services**.
6. Нажми **Play**.

Подробный разбор каждого клика — в [docs/00_BEGINNER_GUIDE.md](docs/00_BEGINNER_GUIDE.md).

### Вариант B — Rojo

1. Установи [Rojo CLI](https://rojo.space/) и плагин Rojo для Studio.
2. В папке `PlateRNG` выполни:
   ```bash
   rojo serve default.project.json
   ```
3. В Studio нажми **Rojo → Connect**. Скрипты появятся в Explorer.
4. В Command Bar вставь и запусти [`tools/StudioSetup.luau`](tools/StudioSetup.luau) — создастся лобби, NPC и шаблон гаража.
5. Включи **Game Settings → Security → Enable Studio Access to API Services**.
6. Нажми **Play**. В консоли должны появиться `[Bootstrap] ... запущен` и `[GameService] Инициализирован`.

### Вариант C — вручную

Создай в Explorer папки и скрипты по схеме ниже, затем скопируй код из соответствующих файлов. Тип скрипта важен.

```text
ReplicatedStorage
└── Shared (Folder)
    ├── Config (ModuleScript)              ← src/ReplicatedStorage/Shared/Config.luau
    ├── Util (ModuleScript)
    ├── Signal (ModuleScript)
    ├── Net (ModuleScript)
    ├── Odds (ModuleScript)
    ├── PlateGenerator (ModuleScript)
    └── QuestData (ModuleScript)

ServerScriptService
├── Bootstrap (Script)                     ← src/ServerScriptService/Bootstrap.server.luau
└── Services (Folder)
    ├── DataService (ModuleScript)
    ├── EconomyService (ModuleScript)
    ├── InventoryService (ModuleScript)
    ├── QuestService (ModuleScript)
    ├── RNGService (ModuleScript)
    ├── MonetizationService (ModuleScript)
    ├── StateView (ModuleScript)
    ├── NPCService (ModuleScript)
    ├── PlotService (ModuleScript)
    └── GameService (ModuleScript)

StarterPlayer
└── StarterPlayerScripts
    ├── ClientBootstrap (LocalScript)      ← src/.../ClientBootstrap.client.luau
    ├── Controllers (Folder)
    │   ├── GameState (ModuleScript)
    │   └── Effects (ModuleScript)
    └── UI (Folder)
        ├── Theme (ModuleScript)
        ├── Widgets (ModuleScript)
        ├── UIRouter (ModuleScript)
        ├── Notifications (ModuleScript)
        ├── RollReveal (ModuleScript)
        ├── InventoryView (ModuleScript)
        ├── ShopView (ModuleScript)
        ├── QuestView (ModuleScript)
        └── ScreenRoot (ModuleScript)

ReplicatedStorage/Assets (Folder) — создаётся StudioSetup
Workspace/NPCs (Folder)           — создаётся StudioSetup
Workspace/Garages (Folder)        — создаётся PlotService при старте
```

После этого выполни шаги 4–6 из варианта B.

---

## Первый запуск: что проверить

1. **Генератор.** Нажми «Сгенерировать» 5–10 раз. Должны появляться номера с разными редкостями, шанс и цена.
2. **Инвентарь.** Открой «Инвентарь», выбери номер, повесь на голову и на стену, продай другой номер.
3. **NPC.** Подойди к Скупому Барыге, нажми `E`, возьми заказ, продай 5 номеров, вернись и забери награду.
4. **Сохранение.** Включи API Services, поиграй, выйди и зайди снова — деньги, коллекция и квест должны сохраниться. В Studio без API Services включается mock-режим: игра работает, но не сохраняется.
5. **Гараж.** «Настройки → Мой гараж» или кнопка «Гараж» на телефоне. На стене должен быть номер.
6. **Монетизация.** Пока ID = 0, покупки не открываются и сервер пишет предупреждение — это нормально до настройки товаров.

---

## Заменить ID монетизации

Все заглушки лежат в [`Config.luau`](src/ReplicatedStorage/Shared/Config.luau), поля `id = 0`.

| Товар | Ключ Config | Цена на витрине | Что делает |
|---|---|---:|---|
| VIP | `Config.Gamepasses.vip.id` | 399 R$ | x2 деньги, VIP-бейдж и золотой чип |
| Удача x2 | `Config.Gamepasses.luck.id` | 499 R$ | множитель удачи x2 |
| Быстрая крутка | `Config.Gamepasses.fast.id` | 249 R$ | результат без анимации ожидания |
| Авто-продажа | `Config.Gamepasses.autosell.id` | 349 R$ | авто-продажа обычных/зеркальных |
| Зелье мега-удачи | `Config.Products.mega_luck.id` | 199 R$ | 15 мин: +2 удачи, заметно выше шанс блатных |
| Пачка налички | `Config.Products.cash_small.id` | 49 R$ | 5 000 монет |
| Чемодан | `Config.Products.cash_medium.id` | 199 R$ | 50 000 монет |
| Инкассаторский мешок | `Config.Products.cash_large.id` | 399 R$ | 500 000 монет |

После создания товаров в Creator Dashboard вставь реальные ID, опубликуй и проверь покупку на тестовом аккаунте (в Studio developer products не списывают реальные Robux, но и чек может не прийти без публикации).

Подробно: [`docs/04_MONETIZATION.md`](docs/04_MONETIZATION.md).

---

## Управление

| Действие | Клавиша |
|---|---|
| Прокрутить | `Space` или `Enter` |
| Закрыть экран выпадения / модалку | `Space`, клик по фону или `X` |
| Поговорить с NPC | `E` (ProximityPrompt) |
| Открыть разделы | кнопки HUD (ПК) / мобильное меню (телефон) |

---

## Где что менять

| Что | Файл |
|---|---|
| Шансы, цены, награды, ID, тексты обучения | `Shared/Config.luau` |
| Квесты, NPC, диалоги | `Shared/QuestData.luau` |
| Формула удачи и веса | `Shared/Odds.luau` |
| Внешний вид номеров | `Shared/PlateGenerator.luau` |
| Экономика и кулдауны | `ServerScriptService/Services/EconomyService.luau` |
| Логика прокрутки | `ServerScriptService/Services/RNGService.luau` + `GameService.luau` |
| Сохранения | `ServerScriptService/Services/DataService.luau` |
| Гаражи и табличка над головой | `ServerScriptService/Services/PlotService.luau` |
| Цвета и шрифты UI | `StarterPlayerScripts/UI/Theme.luau` |
| Тексты интерфейса | `ScreenRoot.luau`, `ShopView.luau`, `QuestView.luau` |
| Звуки | `Config.Client.Sounds` (ID из Creator Store) |

---

## Важные ограничения

* **Звуки не вложены**: в `Config.Client.Sounds` стоят нули. Вставь свои ID — код безопасно пропускает нулевые значения.
* **DataStore**: реализована базовая защита от конфликтов сессий, но для масштаба 1000+ онлайн рекомендуется перейти на `ProfileStore`/`ProfileService` с полноценной блокировкой.
* **Гараж** — это отдельный шаблон в `ReplicatedStorage/Assets/GarageTemplate`. Если его удалить, фича отключится, а номер можно будет повесить только над головой.
* **Глобальный чат** использует `TextChatService:DisplaySystemMessage` на клиенте. Если в проекте отключён новый чат, баннер всё равно показывается, а сообщение в чат может не появиться.
* **Аналитика, ежедневные награды, лидерборд, трейд и лимитированные ивенты** не входят в v1.0; это дорожная карта в `docs/02_GAME_DESIGN.md`.
* **Правила Roblox**: игра не продаёт случайные номера за Robux. Покупки — детерминированные (валюта, пассы, тайм-баффы). Не добавляй лутбоксы за Robux без проверки актуальной политики платформы.

---

## Документация

| Документ | О чём |
|---|---|
| [`docs/00_BEGINNER_GUIDE.md`](docs/00_BEGINNER_GUIDE.md) | полный гайд для первого раза: `.rbxmx`, StudioSetup, публикация, ошибки |
| [`docs/01_STUDIO_SETUP.md`](docs/01_STUDIO_SETUP.md) | пошаговая сборка, Explorer, API Services, публикация, траблшутинг |
| [`docs/02_GAME_DESIGN.md`](docs/02_GAME_DESIGN.md) | игровой цикл, квесты, локации, retention, roadmap |
| [`docs/03_ODDS_AND_ECONOMY.md`](docs/03_ODDS_AND_ECONOMY.md) | точная математика шансов, удача, цены, EV, время прогрессии |
| [`docs/04_MONETIZATION.md`](docs/04_MONETIZATION.md) | пассы, продукты, цены, воронка, тестирование покупок |
| [`docs/05_PUBLISH_CHECKLIST.md`](docs/05_PUBLISH_CHECKLIST.md) | иконка, описание, релиз, QA, soft launch, KPI |

---

## Структура репозитория

```text
PlateRNG/
├── README.md
├── default.project.json
├── docs/
├── install/                 ← 6 файлов .rbxmx для вставки в Studio
├── src/
│   ├── ReplicatedStorage/Shared/
│   ├── ServerScriptService/
│   └── StarterPlayer/StarterPlayerScripts/
└── tools/
    └── StudioSetup.luau
```

Проект можно установить через готовые `.rbxmx`, синхронизировать Rojo или копировать вручную. Все 31 Luau-файл проверены парсером на синтаксис; дальнейшая проверка — только в Roblox Studio (Play/Play Solo).
