# Conventions — соглашения по коду Godot
_Версия: 1.0 · обновлено: 2026-11-03 · основание: D-001, D-003, D-023_

> Как устроен проект, чтобы любой файл находился за секунду, а Claude Code писал единообразно.
> Значения с пометкой «стартовое» — проверим в прототипе и поправим.

## 1. Структура папок
```
project.godot
CLAUDE.md
game/                  ← всё игровое, по фичам: сцена и её скрипт рядом
  main/                  main.tscn, main.gd — точка входа
  player/                player.tscn, player.gd
  enemies/               (этап 2)
  spells/                (этап 2)
  ui/                    интерфейс боя, выбор уровня
  systems/               общие системы: dice.gd (броски d20), loaders
data/                  ← таблицы контента и перевод
  translations.csv
  spells.csv, enemies.csv  (этап 2–4, формат — docs/templates.md)
assets/
  art/  audio/  fonts/
addons/                ← сторонние дополнения (gdUnit4 и др.), версия зафиксирована
tests/                 ← тесты, повторяют структуру game/
tools/                 ← вспомогательные скрипты (импорт SRD, бот баланса)
docs/                  ← документы дизайна (главная копия, D-004)
```
Почему «по фичам», а не «scenes/ отдельно, scripts/ отдельно»: сцену и её код почти всегда
меняют вместе, так меньше прыжков между папками.

## 2. Имена
| Что | Как | Пример |
|---|---|---|
| Файлы и папки | snake_case | `fire_bolt.gd`, `main.tscn` |
| class_name | PascalCase | `class_name Player` |
| Узлы в сцене | PascalCase | `Sprite`, `HitBox`, `Camera` |
| Переменные, функции | snake_case | `move_speed`, `take_damage()` |
| Приватное | с `_` | `_velocity_cache` |
| Константы, enum-значения | UPPER_SNAKE | `MAX_LEVEL`, `State.IDLE` |
| Сигналы | глагол в прошедшем | `died`, `level_reached`, `spell_cast` |
| Ключи перевода | UPPER_SNAKE с префиксом | `UI_HINT_MOVE`, `SPELL_FIRE_BOLT_NAME` |
| ID контента | snake_case, англ. | `fire_bolt`, `goblin_archer` |

## 3. Стиль GDScript
- Статическая типизация везде: `var speed: float = 220.0`, `func roll(sides: int) -> int:`.
- Порядок в файле: `class_name` → `extends` → сигналы → enum/константы → `@export` →
  переменные → `@onready` → встроенные функции (`_ready`, `_physics_process`) → свои функции.
- Числа баланса не прятать в коде: либо `@export`, либо `data/*.csv`. В комментарии — откуда число.
- Связь между узлами: вниз — вызовом функций, вверх — сигналами. `get_parent()` и длинные
  пути `$A/B/C` не использовать.

## 4. Случайность (важно для d20 и бота баланса)
- Все броски — через одну систему `game/systems/dice.gd` с собственным `RandomNumberGenerator`.
- У забега есть seed (зерно): одинаковый seed → одинаковые броски. Это нужно, чтобы бот
  проверял баланс на одних и тех же забегах.
- `randi()` / `randf()` напрямую в игровом коде не вызывать.

## 5. Управление
- Действия в Input Map: `move_left`, `move_right`, `move_up`, `move_down`,
  `cast_1`, `cast_2`, `cast_3`, `pause`, `toggle_language` (отладка).
- Клавиши назначать по **физическому коду** (physical keycode), чтобы WASD работали
  при русской раскладке на Mac.
- Движение: стрелки и WASD, геймпад — левый стик. Диагональ не быстрее прямого движения.

## 6. Слои столкновений
| № | Слой | Кто |
|---|---|---|
| 1 | player | герой |
| 2 | enemies | враги |
| 3 | player_attacks | заклинания героя |
| 4 | enemy_attacks | снаряды врагов |
| 5 | pickups | опыт, предметы |

## 7. Экран
- Базовое разрешение 1920×1080, растяжение `canvas_items`, соотношение `expand` (стартовое;
  пересмотрим после выбора стиля, Q-05).
- Рендерер Compatibility (для веб-версии).

## 8. Производительность толпы (этап 2)
- До ~150 врагов — обычные узлы.
- Больше — враги без отдельных узлов: движение и столкновения через `PhysicsServer2D`
  или простую сетку, отрисовка через `MultiMeshInstance2D`. Решение примем по замеру
  в прототипе, отдельным заданием.

## 9. Тесты
- Фреймворк: gdUnit4 (версия, совместимая с 4.7.x; если нет — GUT, записать в отчёт).
- Тест на каждую систему с логикой: броски, урон, опыт, загрузка CSV, перевод.
- Версия: gdUnit4 **6.2.3** (поддерживает Godot 4.7.x), лежит в `addons/gdUnit4/`.
- Запуск без окна (проверено в T-001 на Godot 4.7.2 Linux). Сначала импорт, потом тесты:
  ```
  godot --headless --path . --import
  godot --headless --path . -s -d --remote-debug tcp://127.0.0.1:0 res://addons/gdUnit4/bin/GdUnitCmdTool.gd -a res://tests --ignoreHeadlessMode -c
  ```
  - `--ignoreHeadlessMode` обязателен: без него gdUnit4 в `--headless` завершается с кодом 103.
    Тесты не должны опираться на `InputEvent` — в headless они не доставляются;
    ввод имитировать через `Input.action_press()`.
  - `-d --remote-debug tcp://127.0.0.1:0` — как в `addons/gdUnit4/runtest.sh`: при ошибке
    разбора скрипта не зависает в консольном отладчике. Строка
    `ERROR: Remote Debugger: Unable to connect to host '127.0.0.1:0'` в начале — ожидаемая.
  - `-c` — не перезаписывать отчёты; отчёты пишутся в `reports/` (в git не идёт).
  - Код выхода: 0 — все тесты прошли, 100 — есть упавшие, 103 — ошибка запуска.
- Дымовой запуск главной сцены: `godot --headless --path . --quit-after 120`
  (120 кадров; в выводе не должно быть `ERROR` и `WARNING`).
- На Mac `godot` = `/Applications/Godot.app/Contents/MacOS/Godot`.
  В редакторе тесты запускаются из панели GdUnit (плагин включён в project.godot).

## 10. Git и файлы
- В репозиторий: `*.tscn`, `*.gd`, `*.tres`, `*.import`, `project.godot`, `data/`, `assets/`.
- Не в репозиторий: папка `.godot/`, экспортированные сборки, бинарники Godot.
- Окончания строк LF (`.gitattributes`).
