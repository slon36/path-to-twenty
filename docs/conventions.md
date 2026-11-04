# Conventions — соглашения по коду Godot
_Версия: 2.2 · обновлено: 2026-11-04 · основание: D-001, D-003, D-023 · правки по отчётам T-001…T-014_

> Как устроен проект, чтобы любой файл находился за секунду, а Claude Code писал единообразно.
> Значения с пометкой «стартовое» — проверим в прототипе и поправим.

## 1. Структура папок
```
project.godot
CLAUDE.md
game/                  ← всё игровое, по фичам: сцена и её скрипт рядом
  main/                  main.tscn, main.gd — точка входа
  player/                player.tscn, player.gd
  enemies/               enemy, spawner, кристаллы; bone_warden.gd, bone_totem.gd (босс и тотемы),
                         death_burst.gd (частицы смерти врага)
  spells/                spell_caster.gd (автоатаки), manual_caster.gd (ручные), spell_slots.gd (ячейки),
                         cast_die.gd (кубик над героем), fade_ring.gd (волна), fireball_shot.gd, projectile.tscn
  ui/                    интерфейс боя, выбор уровня; cast_bar.gd, slot_pips.gd (кнопки и ячейки),
                         dm_roll_banner.gd (плашка Броска Мастера), boss_bar.gd (полоса босса),
                         hurt_edges.gdshader (красные края экрана), subclass_panel.gd (выбор подкласса
                         на 3 ур.), subclass_badge.gd (значок подкласса у уровня)
  main/                  … и shake_camera.gd (тряска), grey_world.gdshader (серый мир натуральной 20)
  pickups/               кристаллы опыта (сейчас лежат в enemies/, перенести при случае)
  systems/               общие системы: dice.gd (автозагрузка Dice), game_data.gd (автозагрузка Data),
                         damage_dice.gd (разбор «3x1d4+1»), dm_roll.gd (Бросок Мастера),
                         damage_stats.gd (урон забега по источникам для бота, T-014),
                         sound.gd (автозагрузка Sound: звуки, шина Sound, M)
data/                  ← таблицы контента и перевод
  translations.csv
  spells.csv, enemies.csv  (этап 2–4, формат — docs/templates.md)
  dm_rolls.csv, subclasses.csv  (Бросок Мастера; подклассы, T-013)
assets/
  art/  audio/  fonts/   audio/ — звуки Kenney CC0 (.ogg/.wav), источник в credits.md
addons/                ← сторонние дополнения (gdUnit4), версия зафиксирована
tests/                 ← тесты, повторяют структуру game/
tools/                 ← вспомогательные скрипты (импорт SRD, бот баланса, make_sounds.gd — звуки)
default_bus_layout.tres  ← шины звука: Master и Sound (громкость — настройка
                         path_to_twenty/audio/sound_volume в project.godot, 0..1)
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
- Автозагрузки (autoload) без `class_name` с тем же именем: Godot 4.7 запрещает
  («Class hides an autoload singleton»). Пример: автозагрузка `Dice` — без `class_name Dice`.
- CSV с данными (не перевод) импортируются как `keep`, иначе Godot примет их за файлы перевода.

## 5. Управление
- Действия в Input Map: `move_left`, `move_right`, `move_up`, `move_down`,
  `cast_1`, `cast_2`, `cast_3`, `pause`, `toggle_language` (отладка),
  `debug_learn_spell` (отладка), `toggle_sound`, `volume_down`, `volume_up`.
- Клавиши назначать по **физическому коду** (physical keycode), чтобы WASD работали
  при русской раскладке на Mac.
- Движение: стрелки и WASD, геймпад — левый стик (мёртвая зона 0.2). Диагональ не быстрее прямого движения.
- Клавиши (стартовые, проверим в прототипе):
  | Действие | Клавиатура | Почему |
  |---|---|---|
  | `cast_1`, `cast_2`, `cast_3` | 1, 2, 3 | рядом с WASD, стандарт жанра |
  | `pause` | Esc | привычно |
  | `play_again` | R, Enter | «ещё раз» после смерти (T-003) |
  | `toggle_dice_mode` | F2 (на Mac — fn+F2) | режим кубика на касте, отладка (T-006) |
  | выбор карточки уровня | 1, 2, 3 или мышь | во время паузы уровня клавиши заклинаний выбирают карточку (T-005) |
  | выбор подкласса | 1, 2 или мышь | на 3 уровне, до карточек уровня: 1 — Ruin, 2 — Fate (T-013) |
  | `toggle_sound` | M | выключить / включить звук (шина Sound), работает и на паузе (T-011) |
  | `volume_down`, `volume_up` | − и = (minus / equal; удержание повторяет) | громкость звука −3 / +3 дБ, от −40 до 0 дБ, по умолчанию −10 дБ; работает и на паузе (T-012) |
  | `toggle_language` | L | только для отладки |
  | `debug_learn_spell` | F4 | отладка: выучить следующее авто-заклинание (fire_bolt → ray_of_frost → magic_missile), до появления уровней (T-004) |

## 6. Слои столкновений
| № | Слой | Кто |
|---|---|---|
| 1 | player | герой |
| 2 | enemies | враги |
| 3 | player_attacks | заклинания героя |
| 4 | enemy_attacks | снаряды врагов |
| 5 | pickups | опыт, предметы |

Маски (с кем сталкивается): герой — слой 1, маска 2 (враги); враг — слой 2, маска 1+2
(упирается в героя и в других врагов); снаряды героя — слой 3, маска 2 (только враги); кристаллы опыта — слой 5, маска 0
(сами ни с чем не сталкиваются, их ищет герой); стрелы врагов (гоблин-лучник) — слой 4, маска 1
(только герой: летят сквозь врагов, T-008). Огр во время рывка — маска 1 (проходит сквозь толпу), потом снова 1+2.
Новые слои — только с записью сюда.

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
- Длинный прогон «N секунд игры»: добавить `--fixed-fps 60` и `--quit-after N×60`
  (без окна кадры идут быстрее, и 1800 кадров без `--fixed-fps` — это ~12 с, а не 30).
- Бот-прогон: `godot --headless --path . --fixed-fps 60 --quit-after N -- --bot --seed=N`
  (бот стоит на месте и берёт первую карточку; печатает время уровней и смерти,
  строки `BOT dm roll …` с гранью и событием). Флаги --immortal, --collect-all — для замеров; --start-at=SECONDS начинает забег с этого времени
  (например `-- --start-at=320 --immortal` — босс через 10 с).
- Флаги для замеров (T-008), только вместе с ботом, обычная игра без них не меняется:
  - `--immortal` — герой не теряет здоровье (замер темпа уровней до конца забега);
  - `--collect-all` — опыт убитого врага засчитывается сразу, без кристалла (темп «идеального сбора»).
  Пример: `godot --headless --path . --fixed-fps 60 --quit-after 21600 -- --bot --immortal --collect-all --seed=1`.
  Бот печатает и появление элиты (`BOT elite ogre spawned at …`) и её смерть (`… died at … after … s`).
  - `--subclass=ruin|fate` (T-013) — какой подкласс бот берёт на 3 уровне; без флага — ruin.
    В журнале: `BOT subclass … at … s`.
  - `--auto-cast` (T-013) — бот сам кастует ручные заклинания: Thunderwave, когда враг в её круге,
    Fireball, когда есть цель, если ячейка готова. Без него бот не нажимает 1/2/3, и Fate
    (ручные касты) в замере не работает. Пример сравнения подклассов:
    `godot --headless --path . --fixed-fps 60 --quit-after 25200 -- --bot --immortal --collect-all --auto-cast --subclass=fate --seed=1`.
- Урон по источникам (T-014, `game/systems/damage_stats.gd`): в конце забега бот печатает перед `BOT end`
  ```
  BOT damage <source> <total> (<доля>%)      — по одной строке на источник
  BOT damage total <сумма> dps <сумма / секунды забега>
  BOT damage vs ogre <total>
  BOT damage vs boss <total>
  ```
  Источники по порядку: fire_bolt, ray_of_frost, shocking_grasp, magic_missile, scorching_ray, burning,
  thunderwave, fireball, synergy, other (удар без источника). Считается здоровье, которое удар
  действительно снял (без перебора на добивании; удар в щит босса — 0), поэтому сумма источников = total.
  Источник передаёт `Enemy.take_damage(amount, is_crit, style, source)` (id заклинания, `burning`,
  `synergy`), счёт — по сигналу `Enemy.damage_dealt`. Секунды для dps — от начала забега (после --start-at).
  tools/bot_summary.py печатает таблицу «damage by source» — средние по зёрнам.
- Без окна (тесты, бот, дымовой запуск) звук не отправляется в аудиосервер — только учитывается.
- **Одной командой:** `bash tools/check.sh` (импорт + тесты + дымовой запуск, ~25 с; логи в reports/).
- **Замеры:** `bash tools/bot_runs.sh МЕТКА МИНУТЫ "ЗЁРНА" [флаги]` → таблица уровней, событий и концовок
  (tools/bot_summary.py; 7 минут игры ≈ 35 с на зерно). Работает и на Mac: `GODOT=/Applications/Godot.app/Contents/MacOS/Godot bash tools/check.sh`.
- В облаке Godot ставит скрипт окружения (tools/cloud_setup.sh, кешируется ~7 дней):
  сначала проверить `~/godot/godot --version`, скачивать только если его нет.
- На Mac `godot` = `/Applications/Godot.app/Contents/MacOS/Godot`.
  В редакторе тесты запускаются из панели GdUnit (плагин включён в project.godot).

## 10. Git и файлы
- В репозиторий: `*.tscn`, `*.gd`, `*.gd.uid`, `*.tres`, `*.import`, `project.godot`, `data/`, `assets/`.
- Результат импорта перевода `data/*.translation` тоже коммитится: без него свежий клон
  при первом импорте показывает ошибки (выяснено в T-001).
- Не в репозиторий: папка `.godot/`, экспортированные сборки, бинарники Godot.
- Окончания строк LF (`.gitattributes`).
