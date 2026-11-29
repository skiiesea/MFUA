# 01. Сборка в Roblox Studio

Пошаговая инструкция от пустого place до опубликованной игры.

---

## 0. Что понадобится

* Roblox Studio (последняя версия).
* Аккаунт Roblox с правом публикации.
* Для варианта с Rojo — [Rojo CLI](https://rojo.space/) и плагин **Rojo** из Creator Store.
* 10–30 минут на первый запуск.

Проект не содержит готового `.rbxl`-файла: карта генерируется скриптом. Скрипты можно вставить готовыми `.rbxmx`, синхронизировать Rojo или скопировать вручную.

### Самый простой путь для новичка

В папке `install/` лежат 6 файлов `.rbxmx`. Их нужно вставить через **ПКМ по сервису → Insert from File…**:

| Куда вставлять | Файл |
|---|---|
| `ReplicatedStorage` | `install/01_Shared.rbxmx` |
| `ServerScriptService` | `install/02_Bootstrap.rbxmx` |
| `ServerScriptService` | `install/03_Services.rbxmx` |
| `StarterPlayer/StarterPlayerScripts` | `install/04_ClientBootstrap.rbxmx` |
| `StarterPlayer/StarterPlayerScripts` | `install/05_Controllers.rbxmx` |
| `StarterPlayer/StarterPlayerScripts` | `install/06_UI.rbxmx` |

Подробный гайд с каждым кликом и разбором окна публикации — в [`docs/00_BEGINNER_GUIDE.md`](00_BEGINNER_GUIDE.md).

---

## 1. Создай place

1. Открой Roblox Studio → **New** → **Baseplate**.
2. Сохрани файл: **File → Save to File As…** → `BlatnyeNomera.rbxl`.
3. Назови place, например `БЛАТНЫЕ НОМЕРА [RNG]`.

Стандартный Baseplate можно оставить: сгенерированная карта перекроет его асфальтом. Если Baseplate мешает, удали его.

---

## 2. Установи скрипты

### Вариант A. Rojo

В папке `PlateRNG`:

```bash
rojo serve default.project.json
```

В Studio:

1. Установи плагин **Rojo** (Creator Store → Rojo by rojo-rbx).
2. Открой вкладку **Rojo** → **Connect**.
3. Убедись, что в Explorer появились:
   * `ReplicatedStorage/Shared` (7 ModuleScript),
   * `ServerScriptService/Bootstrap` (Script) и `Services` (10 ModuleScript),
   * `StarterPlayer/StarterPlayerScripts/ClientBootstrap` (LocalScript), `Controllers` (2), `UI` (9).

Можно собрать place-файл заранее:

```bash
rojo build default.project.json -o BlatnyeNomera.rbxlx
```

Открой `.rbxlx` в Studio, но **не запускай Play** до шага 3 (карты ещё нет).

### Вариант B. Вручную

Создай папки и скрипты по таблице. Имена должны совпадать: код использует `require(script.Parent.Имя)`.

| Куда | Тип | Имя | Файл-источник |
|---|---|---|---|
| ReplicatedStorage/Shared | Folder | `Shared` | — |
| ReplicatedStorage/Shared | ModuleScript | `Config` | `src/ReplicatedStorage/Shared/Config.luau` |
| ReplicatedStorage/Shared | ModuleScript | `Util` | `.../Util.luau` |
| ReplicatedStorage/Shared | ModuleScript | `Signal` | `.../Signal.luau` |
| ReplicatedStorage/Shared | ModuleScript | `Net` | `.../Net.luau` |
| ReplicatedStorage/Shared | ModuleScript | `Odds` | `.../Odds.luau` |
| ReplicatedStorage/Shared | ModuleScript | `PlateGenerator` | `.../PlateGenerator.luau` |
| ReplicatedStorage/Shared | ModuleScript | `QuestData` | `.../QuestData.luau` |
| ServerScriptService | Script | `Bootstrap` | `src/ServerScriptService/Bootstrap.server.luau` |
| ServerScriptService/Services | Folder | `Services` | — |
| ServerScriptService/Services | ModuleScript | `DataService` | `Services/DataService.luau` |
| ServerScriptService/Services | ModuleScript | `EconomyService` | `Services/EconomyService.luau` |
| ServerScriptService/Services | ModuleScript | `InventoryService` | `Services/InventoryService.luau` |
| ServerScriptService/Services | ModuleScript | `QuestService` | `Services/QuestService.luau` |
| ServerScriptService/Services | ModuleScript | `RNGService` | `Services/RNGService.luau` |
| ServerScriptService/Services | ModuleScript | `MonetizationService` | `Services/MonetizationService.luau` |
| ServerScriptService/Services | ModuleScript | `StateView` | `Services/StateView.luau` |
| ServerScriptService/Services | ModuleScript | `NPCService` | `Services/NPCService.luau` |
| ServerScriptService/Services | ModuleScript | `PlotService` | `Services/PlotService.luau` |
| ServerScriptService/Services | ModuleScript | `GameService` | `Services/GameService.luau` |
| StarterPlayer/StarterPlayerScripts | LocalScript | `ClientBootstrap` | `ClientBootstrap.client.luau` |
| StarterPlayer/StarterPlayerScripts/Controllers | Folder | `Controllers` | — |
| StarterPlayer/StarterPlayerScripts/Controllers | ModuleScript | `GameState` | `Controllers/GameState.luau` |
| StarterPlayer/StarterPlayerScripts/Controllers | ModuleScript | `Effects` | `Controllers/Effects.luau` |
| StarterPlayer/StarterPlayerScripts/UI | Folder | `UI` | — |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `Theme` | `UI/Theme.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `Widgets` | `UI/Widgets.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `UIRouter` | `UI/UIRouter.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `Notifications` | `UI/Notifications.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `RollReveal` | `UI/RollReveal.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `InventoryView` | `UI/InventoryView.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `ShopView` | `UI/ShopView.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `QuestView` | `UI/QuestView.luau` |
| StarterPlayer/StarterPlayerScripts/UI | ModuleScript | `ScreenRoot` | `UI/ScreenRoot.luau` |

Вставляй код без изменений: комментарии и `--!`-директивы не обязательны, но структура `script.Parent` должна сохраниться.

---

## 3. Сгенерируй карту

1. Открой **View → Command Bar**.
2. Открой `tools/StudioSetup.luau`, скопируй **весь** файл.
3. Вставь в Command Bar и нажми Enter.

Скрипт удалит и создаст заново:

* `Workspace/PlateRNG_Map` — асфальт, лобби, неон, вывеска;
* `Workspace/NPCs` — три NPC с ProximityPrompt;
* `Workspace/Garages` — папка для личных гаражей;
* `ReplicatedStorage/Assets/GarageTemplate` — шаблон гаража со стендом;
* настройки `Lighting` (вечер, неон, Bloom, Atmosphere).

> Скрипт идемпотентен, но **удаляет** `PlateRNG_Map`, `Workspace/NPCs`, `Workspace/Garages` и стандартный `SpawnLocation` Baseplate. Если ты уже что-то построил в этих папках — сохрани копию или измени имена в начале скрипта.

Проверь, что появились:

```text
Workspace
├── PlateRNG_Map
├── NPCs
│   ├── baryga
│   ├── collector
│   └── mechanic
└── Garages
ReplicatedStorage
└── Assets
    └── GarageTemplate
```

---

## 4. Включи DataStore

1. **Game Settings** (вкладка Home или File → Game Settings).
2. **Security → Enable Studio Access to API Services** — ON.
3. Опубликуй place (можно приватно), иначе API может быть недоступен.

Если API выключен, `DataService` в Studio переходит в **mock-режим**: игра запускается, но прогресс не сохраняется. В логе будет предупреждение — это ожидаемо.

> Для публичной игры DataStore работает и без этой настройки (она только для Studio). Но тестировать сохранения нужно именно с ней.

---

## 5. Первый Playtest

Нажми **Play** (F5), не **Run**.

Ожидаемые сообщения в Output:

```text
[Bootstrap] БЛАТНЫЕ НОМЕРА v1.0.0 запущен.
[GameService] Инициализирован. Версия 1.0.0
[ClientBootstrap] UI готов. Игрок: <ник>
```

Если видишь ошибки — см. траблшутинг ниже.

### Сценарий проверки (10 минут)

1. Крути генератор 10 раз. Каждый результат должен показывать редкость, шанс, цену.
2. Открой инвентарь, повесь номер на голову. Табличка должна появиться над персонажем.
3. Продай 5 номеров. Прогресс квеста «Первая сделка» должен вырасти.
4. Поговори с Барыгой (`E`), возьми заказ, вернись после продаж, забери награду.
5. Проверь, что открылся «Гараж 2.0» (зона в HUD/шапке генератора).
6. Открой магазин: цены улучшений, шансы, кнопки. Купи скорость за 1500 (стартовых 250 не хватит — продай номера).
7. Настройки → «Мой гараж». Ты должен телепортироваться к своему гаражу; на стене — номер, если повесил.
8. Выйди и зайди снова (при включённом API). Деньги/коллекция/квест должны сохраниться.
9. Убей персонажа (Reset). Табличка над головой должна восстановиться.
10. Открой игру на телефоне (или уменьши окно Studio): мобильное меню и кнопки не должны перекрывать друг друга и управление.

### Быстрый сброс прогресса

В Studio удали ключ DataStore через **Game Settings → Data Stores** или временно смени `Config.Meta.DataStoreScope` (например, на `"dev2"`). Не делай это на live-сервере.

---

## 6. Публикация

1. **File → Publish to Roblox**.
2. Название: `БЛАТНЫЕ НОМЕРА [RNG]` (до 50 символов).
3. Описание — шаблон в `docs/05_PUBLISH_CHECKLIST.md`.
4. **Game Settings**:
   * Genre: **Simulation** (или Adventure);
   * Max Players: **12–30** для социального эффекта анонсов;
   * Playability: **Public**;
   * Avatar: стандартные правила, если нет причин менять.
5. Загрузи иконку 512×512 и 3–5 thumbnails 1920×1080.
6. Проверь игру с второго аккаунта: покупки, DataStore, чат-анонсы.

Не публикуй игру с ID = 0 в надежде, что «кнопки просто не работают»: сервер вернёт понятное предупреждение, но витрина будет выглядеть недоделанной.

---

## 7. Настрой монетизацию

### Game Passes

1. Creator Dashboard → **Creations** → выбери место → **Monetization → Passes**.
2. Создай 4 пасса:

| Название | Цена | Иконка |
|---|---:|---|
| VIP | 399 R$ | корона/золото |
| Удача x2 | 499 R$ | клевер/цифра 2 |
| Быстрая крутка | 249 R$ | молния |
| Авто-продажа | 349 R$ | тележка/монета |

3. Для каждого нажми **Sales → Enable**, скопируй **ID** (число из URL/карточки).
4. Вставь ID в `Config.luau`:

```lua
vip = { id = 123456789, ... },
luck = { id = 123456790, ... },
fast = { id = 123456791, ... },
autosell = { id = 123456792, ... },
```

### Developer Products

**Monetization → Developer Products** → создай 4 товара:

| Ключ | Название | Цена | Награда |
|---|---|---:|---|
| `mega_luck` | Зелье мега-удачи | 199 R$ | 15 мин буста |
| `cash_small` | Пачка налички | 49 R$ | 5 000 |
| `cash_medium` | Чемодан налички | 199 R$ | 50 000 |
| `cash_large` | Инкассаторский мешок | 399 R$ | 500 000 |

Вставь ID в `Config.Products`. **Цены в Config — только для витрины**; реальную цену задаёт Roblox. Держи их синхронными.

### Проверка покупок

* В Studio developer product может не вызвать чек без публикации.
* Проверяй на опубликованном тестовом place со второго аккаунта.
* После покупки проверь Output: не должно быть `ProcessReceipt` ошибок; деньги/буст применяются, повторный чек не дублирует награду.
* Если чек не обрабатывается, `ProcessReceipt` возвращает `NotProcessedYet`; Roblox повторит позже. Смотри warning с product ID.

---

## 8. Добавь звуки (опционально, но сильно улучшает фидбек)

1. Найди звуки в Creator Store (короткий клик, whoosh, «дзынь» редкости, фанфары).
2. Скопируй **Asset ID** (число).
3. В `Config.Client.Sounds` замени нули:

```lua
Sounds = {
    click = 123456789,
    roll = 123456790,
    buy = 123456791,
    error = 123456792,
    equip = 123456793,
    quest = 123456794,
    announce = 123456795,
    reveal = {
        common = 123456796,
        neat = 123456797,
        digits = 123456798,
        letters = 123456799,
        blat = 123456800,
    },
}
```

Звук `0` = «не проигрывать». Это безопасно для всех платформ.

---

## 9. Кастомизация

### NPC

* NPCService ищет модели в `Workspace/NPCs` по именам `baryga`, `collector`, `mechanic`.
* Модель может быть любой: Rig, статуя, манекен. Важно:
  * есть `PrimaryPart` или хотя бы одна `BasePart`;
  * есть `ProximityPrompt` (или NPCService создаст его сам);
  * имя модели совпадает.
* Имена, роли и диалоги — в `QuestData.luau`.

### Гаражи

* Шаблон: `ReplicatedStorage/Assets/GarageTemplate`.
* PlotService ищет деталь `Display` (регистронезависимо? **нет**, имя точное) и вешает на неё BillboardGui.
* `Model.PrimaryPart` лучше указать `Base`: от него считается позиция.
* Сетка участков: `Config.Plots.Origin`, `Columns`, `Spacing`, `MaxSlots`.

### Шансы и экономика

* `Config.Rarities` — веса и цены.
* `Config.Luck` и `luckFactor` — кривая удачи.
* `Config.Upgrades` — стоимость и эффект.
* `Config.Zones` — бонусы локаций.
* После изменения весов пересчитай витрину: она считается динамически из `Odds.ComputeWeights`.

---

## 10. Траблшутинг

| Симптом | Причина | Решение |
|---|---|---|
| `Remote event ... not found`, клиент висит на загрузке | `Bootstrap` не создал Remotes: ошибка в серверном скрипте | Проверь Output сервера, `ServerScriptService/Bootstrap`, порядок `require` |
| `DataStore ... 403` / «Не удалось загрузить сохранение» | API Services выключен или place не опубликован | Включи API, опубликуй; в Studio допустим mock-режим |
| NPC не реагирует | Нет `Workspace/NPCs`, неверное имя модели или prompt | Запусти StudioSetup, проверь имена и `ProximityPrompt` |
| «Гараж не настроен» | Нет `GarageTemplate` или детали `Display` | Запусти StudioSetup, проверь `ReplicatedStorage/Assets` |
| Номер не появляется на стене | BillboardGui не создался / нет свободного слота | Проверь `Display`, `MaxSlots`, Output `[PlotService]` |
| Покупка не выдаётся | ID = 0, неверный ID, товар не активен | Сверь ID, включи продажу, проверь Output |
| Геймпасс не активируется | ID неверный или пасс не продаётся | Сверь ID и Sales, перезайди |
| UI не появился | Ошибка в LocalScript/модуле | Output клиента, проверь пути `script.Parent`, имя `ScreenGui` |
| Прогресс не сохраняется | mock-режим или ошибка записи | API Services, лог `[DataService]` |
| Персонаж падает/не спавнится | Удалён SpawnLocation или карта не сгенерирована | StudioSetup, проверь `Workspace/PlateRNG_Map/Lobby` |
| Табличка над головой пропала после респавна | CharacterAdded не отработал | Проверь `GameService.OnCharacterAdded`, задержку 0.4 c |
| Два одинаковых имени NPC/табличек | Старый пользовательский BillboardGui | Удали дубликат, NPCService создаёт `NpcNameplate` |
| Тексты выходят за карточки на телефоне | Кастомный шрифт/длинный перевод | Уменьши TextSize в вьюхе или сократи текст |

---

## 11. Рабочий процесс обновлений

1. Меняй код в `src/`, Rojo синхронизирует в Studio.
2. Не запускай StudioSetup без необходимости: он пересоздаёт карту и NPC.
3. Перед публикацией:
   * проверь Output на ошибки;
   * прогони тест-чеклист из `docs/05_PUBLISH_CHECKLIST.md`;
   * опубликуй в тестовый place, проверь покупки;
   * только потом обновляй основной experience.
4. Версию игры меняй в `Config.Meta.Version` и в описании патча.

Готово. Дальше — баланс, контент и маркетинг; техническая база уже собрана.
