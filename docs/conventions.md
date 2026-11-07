# Conventions — соглашения по коду Godot
_Версия: 3.0 · обновлено: 2026-11-08 · основание: D-001, D-003, D-023, D-027, D-040, D-041 · правки по отчётам T-001…T-023_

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
                         death_burst.gd (частицы смерти врага), enemy_sink.gd («оседание» убитого),
                         threat_warning.gd (красные предупреждения огра и босса, T-015)
  spells/                spell_caster.gd (автоатаки), manual_caster.gd (ручные), spell_slots.gd (ячейки),
                         cast_die.gd (кубик над героем), fade_ring.gd (волна), fireball_shot.gd, projectile.tscn,
                         fire_cone.gd (конус Огненных ладоней, T-018; выключены D-041),
                         grease_pool.gd (лужа Скольжения), orb_dice.gd (кубики d8 Цветного шара),
                         ice_storm_ground.gd (град и лёд Ледяной бури) — T-019;
                         web_pool.gd (Паутина), status_word.gd (слово над врагом: иммунитет, опутан,
                         парализован) — T-021
  items/                 магические предметы (T-016, D-039; выключены D-040 — см. «Выключенные предметы»): hero_items.gd (узел героя Items: предметы,
                         заряды, кнопка 4), item_chest.gd (сундук огра и опознание),
                         lightning_bolt_line.gd (молния палочки), item_ash.gd (пепел);
                         spell_scroll.gd (свитки сундука огра, T-022 — работает при выключенных предметах)
  ui/                    интерфейс боя, выбор уровня; cast_bar.gd, slot_pips.gd (кнопки и ячейки),
                         dm_roll_banner.gd (плашка Броска Мастера), boss_bar.gd (полоса босса),
                         hurt_edges.gdshader (красные края экрана), subclass_panel.gd (выбор подкласса
                         на 3 ур.), subclass_badge.gd (значок подкласса у уровня); item_panel.gd
                         (опознание и выбор предмета), item_bar.gd, item_icon.gd, charge_pips.gd (T-016);
                         spell_choice_panel.gd (выбор заклинания кнопки, T-018);
                         scroll_panel.gd (сундук со свитками: опознание и карточки «Свиток: …», T-022);
                         results_block.gd (итоги забега на экранах смерти и победы, T-023)
  main/                  … и ground.gd (узор земли и ориентиры, T-018; заменил grid.gd), shake_camera.gd (тряска), grey_world.gdshader (серый мир натуральной 20),
                         feel_director.gd (большие эффекты по уровням, F6, ограничитель тряски, T-015)
  pickups/               кристаллы опыта (сейчас лежат в enemies/, перенести при случае)
  systems/               общие системы: dice.gd (автозагрузка Dice), game_data.gd (автозагрузка Data),
                         damage_dice.gd (разбор «3x1d4+1»), dm_roll.gd (Бросок Мастера),
                         damage_stats.gd (урон забега по источникам для бота, T-014),
                         sound.gd (автозагрузка Sound: звуки, шина Sound, M),
                         tempo.gd (Tempo: режим темпа F7 и формулы рычагов, T-020),
                         run_journal.gd (RunJournal: журнал забега — runs.csv, choices.csv, T-023)
data/                  ← таблицы контента и перевод
  translations.csv
  spells.csv, enemies.csv  (этап 2–4, формат — docs/templates.md; T-021: enemies.csv + creature_type)
  dm_rolls.csv, subclasses.csv  (Бросок Мастера; подклассы, T-013)
  items.csv              (магические предметы, T-016; формат — templates.md «Магический предмет»)
  tempo.csv              (режимы темпа F7, T-020: id, swarm_interval_s, slot1_recharge_s, magnet_px, xp_level2)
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
  `cast_1`, `cast_2`, `cast_3`, `use_item`, `pause`, `toggle_language` (отладка),
  `debug_learn_spell` (отладка), `toggle_sound`, `volume_down`, `volume_up`, `toggle_shake`, `toggle_tempo`,
  `toggle_debug_overlay` (отладка, T-023).
- Клавиши назначать по **физическому коду** (physical keycode), чтобы WASD работали
  при русской раскладке на Mac.
- Движение: стрелки и WASD, геймпад — левый стик (мёртвая зона 0.2). Диагональ не быстрее прямого движения.
- Клавиши (стартовые, проверим в прототипе):
  | Действие | Клавиатура | Почему |
  |---|---|---|
  | `cast_1`, `cast_2`, `cast_3` | 1, 2, 3 | рядом с WASD, стандарт жанра |
  | `use_item` | 4 | **выключено (D-040, T-018)**: клавиша свободна, подсказки «4 — предмет» нет. Было (T-016): Палочка молний — линия молнии, пауза 1 с |
  | выбор заклинания кнопки | 1–4 или мышь; ← / → — стихия шара | экран карточек (T-018, D-040; T-019, D-041): в начале забега — кнопка 1 (1 — Chromatic Orb, 2 — Ice Knife, 3 — Grease; на карточке шара 4 значка стихий, мышь или ← / →), на 3 ур. — кнопка 2 (T-021: 1 — Misty Step, 2 — Web, 3 — Hold Person), на 5 ур. — кнопка 3 (1 — Fireball, 2 — Lightning Bolt, 3 — Ice Storm, 4 — Vitriolic Sphere; клавиша 4 = действие `use_item`, свободное при выключенных предметах), после подкласса и до карточек уровня |
  | выбор предмета из сундука (выключено, D-040) | 1, 2 или мышь | на экране опознания после кубика: 1 — палочка, 2 — посох; на натуральной 20 любая карточка берёт оба (T-016) |
  | `pause` | Esc | привычно |
  | `play_again` | R, Enter | «ещё раз» после смерти (T-003) |
  | `toggle_dice_mode` | F2 (на Mac — fn+F2) | режим кубика на касте, отладка (T-006) |
  | выбор карточки уровня | 1, 2, 3 или мышь | во время паузы уровня клавиши заклинаний выбирают карточку (T-005) |
  | выбор подкласса | 1, 2 или мышь | на 3 уровне, до карточек уровня: 1 — Ruin, 2 — Fate (T-013) |
  | `toggle_sound` | M | выключить / включить звук (шина Sound), работает и на паузе (T-011) |
  | `volume_down`, `volume_up` | − и = (minus / equal; удержание повторяет) | громкость звука −3 / +3 дБ, от −40 до 0 дБ, по умолчанию −10 дБ; работает и на паузе (T-012) |
  | `toggle_shake` | F6 (на Mac — fn+F6) | тряска экрана вкл / выкл на сессию (сохраняется после «ещё раз», как режим кубика); надпись «Тряска экрана: вкл/выкл» 2 с. Если в системе включено «Уменьшить движение» (macOS: Универсальный доступ → Дисплей), тряски нет независимо от F6 — Godot 4.5+ `DisplayServer.accessibility_should_reduce_animation()` (T-015) |
  | `toggle_tempo` | F7 (на Mac — fn+F7) | темп игры по кругу «сейчас → быстрее → очень быстро → сейчас», сразу; плашка «Темп: …» 1,5 с (та же надпись, что у F2/F6); режим помнится до выхода из игры (переживает «ещё раз»), на экранах смерти и победы — строка «Темп: …» (T-020, §7d) |
  | `toggle_debug_overlay` | F3 (на Mac — fn+F3) | отладка (T-023): внизу слева «FPS · врагов · время забега», вкл / выкл на сессию (`Hud.debug_overlay_on`, переживает «ещё раз»); подсказки в HUD нет |
  | `toggle_language` | L | только для отладки |
  | `debug_learn_spell` | F4 | отладка: выучить следующее авто-заклинание (fire_bolt → ray_of_frost → magic_missile), до появления уровней (T-004) |

### Уровни эффектов (T-015, D-035; как уровни звука T-012)
| Уровень | События | Можно |
|---|---|---|
| 0 | попадание автоатаки (и крит) | белая вспышка врага 0,05 с, число; без звука и тряски |
| 1 | смерть врага, кристалл, урон по герою | частицы ≤ 0,3 с, «оседание», блеск; тряска 4 px только при уроне по герою ≥ 3 |
| 2 | каст, Волна грома, телепорт, уровень героя, Бросок Мастера, крит Судьбы | кольца, кубик, вспышки; без тряски |
| 3 | натуральная 20, Огненный шар (и Ледяная буря, Едкая сфера — T-019), огр, босс, победа, смерть героя | тряска (20 — 36 px, Огненный шар и стихии кнопки 3 — 30 px), замедление — только у 20 |

Правила (`game/main/feel_director.gd`): состояние меняется раньше эффекта (урон применён → сигнал →
эффект); «больших» эффектов (тряска, замедление) не больше одного — более важный уровень вытесняет
менее важный, менее важный не запускается; натуральная 20 на свои 0,4 с блокирует любые другие
большие эффекты; если за 1 с запрошено больше 3 тряски — запускается только не слабее самой сильной
из них (выше уровень = сильнее). Тряску просить только через `Main.feel.request_shake(уровень, px, с)`,
не через камеру напрямую. Эффекты героя полупрозрачнее (`player_effect_alpha` 0,7), красные
предупреждения врагов рисуются поверх них (`ThreatWarning.Z` = 7: заливка, красный край, тёмный
контур). Числа урона: небольшой случайный сдвиг (`Dice.looks_float_range`), не на герое, не больше 30
сразу — старые гаснут за 0,1 с.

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

- Земля (T-018, D-040 вариант A3): поле бесконечное, узел `Ground` (game/main/ground.gd) рисует под камерой
  шахматный узор плиток 128 px со швами и редкие ориентиры (камни, трава, кости; шанс 18% на участок 256 px).
  Только рисунок: без тел и столкновений, без бросков `Dice` — всё из косметического хеша (клетка, сид забега),
  поэтому одно зерно — одна земля, а броски забега не сдвигаются. Ориентиры полупрозрачны (`landmark_alpha` 0,35),
  враги непрозрачны — угрозы читаются первыми (game-bible §8).

## 7a. Выключенные предметы (T-018, D-040)
- Предметы с кнопкой 4 выключены данными: в `data/items.csv` у всех строк `status` = `off`
  (`HeroItems.STATUS_OFF`, проверка — `HeroItems.enabled()`). Тогда сундук огра даёт свитки (T-022, §7f), клавиша 4 не занята
  (событие не перехватывается), колонки предмета и подсказки «4 — предмет» в HUD нет, бот не жмёт 4.
- Код T-016 не удалён (вернётся в Мастерской, этап 6): чтобы включить, поставить строке другой статус.
  Тесты T-016 (tests/items/items_t016_test.gd) пропускаются с причиной «D-040» (аргументы gdUnit4
  `_do_skip := true, _skip_reason := "D-040"`); при включении предметов аргументы убрать.

## 7b. Книга заклинаний (T-018, D-040)
- Варианты кнопок — `ManualCaster.BUTTON_OPTIONS` (кнопка 1: thunderwave, burning_hands; кнопка 2: misty_step (T-021: + web, hold_person);
  кнопка 3: fireball, lightning_bolt), круг кнопки — `BUTTON_CIRCLES`. Заклинания героя — `ManualCaster.button_spells`;
  до выбора на кнопке первый вариант (`BUTTON_SPELLS`). Выбор — `choose_spell(button, id)`, один раз: прежний
  вариант забывается в `SpellCaster.forget_manual` (выбор идёт до карточек своего уровня, улучшений у него нет).
- Экран выбора — `SpellChoicePanel` (как у подкласса: две карточки, имя `SPELL_<ID>_NAME`, фраза роли
  `SPELL_<ID>_ROLE`; заголовок `UI_SPELL_CHOICE_TITLE`). Порядок на уровне: подкласс → выбор заклинания → карточки.
  Кнопка открывается своим уровнем (`next_choice_button(level)`): при нескольких уровнях сразу выбор кнопки 3
  приходит с 5 уровнем, а не раньше. На «Получено: …» — `UI_REWARD_SPELL` с выбранным именем
  (награда с `"tr_args": true` переводит аргументы в `CardText.reward_line`).
- Огненные ладони: конус `radius_px` (112) по направлению движения, стоя — к ближайшему по краю врагу; полуугол
  из правила SRD (ширина = расстояние, `cone_width_ratio=1` → atan(½)); попадание — круг врага касается конуса.
  Молния: линия `line_length_px × line_width_px` (T-021: 750 × 114) через ближайшего по краю врага (линия палочки:
  `HeroItems.line_end`, `HeroItems.enemies_on_line_in`); нет врага в 750 px — каста нет, ячейка цела.
  Оба — касты: кубик каста, крит Судьбы, +2 Разрушения, карточки «+1 кубик».

## 7c. Книга заклинаний, часть 2 (T-019, D-041)
- `BUTTON_OPTIONS`: кнопка 1 — chromatic_orb, ice_knife, grease; кнопка 3 — fireball, lightning_bolt, ice_storm,
  vitriolic_sphere. Thunderwave и Burning Hands выключены: строки в spells.csv со `status` = `выключено (D-041)`,
  код оставлен, в выбор не попадают; их тесты (и синергии «Огненная волна») — пропуск `_skip_reason := "D-041"`.
- До выбора кнопки с несколькими вариантами HUD показывает «?» (`UI_CAST_UNKNOWN`, `CastBar.spell_name_shown`);
  внутри на кнопке первый вариант (`BUTTON_SPELLS`: chromatic_orb, misty_step, fireball).
- Все варианты кнопки 1 требуют врага: нет врага — `NO_TARGET`, ячейка цела (`ManualCaster.has_target`).
  T-020: у Цветного шара и Кинжала — дальность `range_px` (675 и 450 px по краю, `ManualCaster.shot_range`,
  `shot_target`): дальше — `NO_TARGET`.
- Цветной шар: стихия — `ManualCaster.orb_element` (`ORB_ELEMENTS`: fire, cold, lightning, acid; выбор на карточке,
  `SpellChoicePanel.element()`); снаряд (`launch_mote`, projectile_speed) летит к ближайшему по краю врагу,
  кубики d8 бросаются по одному (`orb_hit`), видны `OrbDice` 0,6 с; дубль (`has_double`) — один прыжок на ближайшего
  другого врага в `leap_px` (225, по краю) от цели, новый бросок; второй полёт не прыгает. +2 Разрушения — по стихии
  (`orb_damage`), не по колонке damage_type.
- Ледяной кинжал: 1d10 колющим цели, затем `burst_dice` (2d6) холода в radius_px (56) — цель и все рядом, DEX — половина.
  T-020: `dice_to=burst` — карточки «+1 кубик» идут во взрыв (`SpellCaster.dice_go_to_burst`, `burst_damage_for`),
  на карточке — урон взрыва (3–18 → 4–24).
- Скольжение: без кубика каста (урона нет), `GreasePool` 150 × 150 в центре `crowd_size` (5) ближайших врагов
  (T-020: не дальше `max_center_px` 100 px от героя — лужа между героем и толпой), 10 с;
  при входе и каждую секунду на луже DEX, провал — `Enemy.apply_prone(2 с, 0,5)`: скорость ×0,5, враг нарисован
  лежащим (сплюснут, темнее). Лужа не горит (`GreasePool.is_flammable() == false`).
- Ледяная буря и Едкая сфера целятся как Огненный шар (`area_target`: густая толпа в target_range_px), летят
  travel_s. Буря: 2d10 + `cold_dice` 3d6 (T-020; было 4d6), земля `ground_s` 2 с замедляет на `ground_slow` 0,5 (Slowed обновляется
  каждый тик на `ground_slow_refresh` 0,1 с). Сфера: 10d4, провалившим — `later_dice` 5d4 (T-020: числа SRD) через `later_s` 1 с
  (бросок вместе с кастом: крит и множитель грани действуют). Обе — сигнал `blast_released` (тряска 30 px, свой звук).

- Молния (T-020): линия `line_length_px × line_width_px` в самом густом из `directions` (16) направлений вокруг героя
  (первое — вправо; при равенстве — первое по кругу), где есть враг (`ManualCaster.bolt_direction`; `Vector2.ZERO` —
  ни одного врага ни на одной линии, `NO_TARGET`). Направление ищется при нажатии и снова, когда кубик показал число.

## 7d. Темп (T-020, D-041, prototype.md §4c)
- Числа — `data/tempo.csv` (по строке на режим: `now`, `fast`, `very_fast`), расчёт — tools/tempo_presets.py;
  формулы — `game/systems/tempo.gd` (`Tempo`, не автозагрузка): k = `swarm_interval_s` режима «now» / режима
  (×1, ×1,5, ×2,14); пороги опыта — 2 ур. `xp_level2`, с 3 ур. `Experience.BASE_THRESHOLDS × k`, `roundi`.
- Режим сессии — `static var Tempo.current` (по умолчанию `now`), как режим кубика F2: «ещё раз» его не сбрасывает.
- Применяет `Main.apply_tempo()`: `Spawner.set_tempo_multiplier(k)` (все интервалы потоков ÷k вместе с множителем
  Броска Мастера; уже отсчитанное ожидание ролей пересчитывается сразу, минута появления роли — нет; огр и босс —
  как были) и `Player.apply_tempo(id)`: `pickup_radius`, `Experience.set_thresholds` (если новые пороги ниже —
  недостающие уровни приходят сразу), перезарядка ячейки 1 круга. Fate хранит долю (`slot1_recharge_factor` =
  12 / 15 = 0,8): «сейчас» 12 с, «быстрее» 8 с, «очень быстро» 5,6 с.
- Лимит 150 живых остаётся; поток, упёршийся в него, — сигнал `Spawner.cap_hit`.
- Тексты: `UI_TEMPO_CHANGED` («Темп: %s»), `UI_TEMPO_NOW / _FAST / _VERY_FAST` (`Tempo.name_key`), подсказка `UI_HINT_TEMPO`.

## 7e. Книга заклинаний, часть 3: кнопка 2 (T-021, D-040, D-041, prototype.md §4b)
- `BUTTON_OPTIONS[1]` = misty_step, web, hold_person; выбор на 3 уровне — после подкласса, до карточек
  (`next_choice_button(3)`); до выбора на кнопке «?» (внутри — Misty Step). Карточки: `SPELL_<ID>_ROLE`
  (добавлен и `SPELL_MISTY_STEP_ROLE`).
- Спасброски врагов — `Enemy.save_against(ability, dc)` → `{"save", "saved"}`: Restrained — DEX с помехой
  (`mini(d20, d20)`), Paralyzed — STR и DEX провал без броска (save 0). Через него идут Fireball, `_save_for_half`
  (Молния, Кинжал, Буря, Сфера, Ладони), Скольжение, Паутина, Удержание; Thunderwave (CON, выключена) — как была.
  Броски не сдвигаются, пока никто не опутан: у свободного врага — тот же один d20.
- Условия в `Enemy`: `apply_restrained(с)` / `clear_restrained()` / `is_restrained()`; `apply_paralyzed(с, dc,
  каждые с)` / `end_paralysis(saved)` / `is_paralyzed()`, сигнал `paralysis_ended`. Обе — `current_speed() = 0`.
  Опутанный стоит, но атакует (касание; лучник стреляет — `GoblinArcher.hold`); парализованный стоит, не атакует,
  его часы (лук, рывок огра) ждут, как при Shocked. Вид: опутан — серые нити поверх; парализован — бледное тело
  и светло-фиолетовый контур.
- Огонь: `Enemy.take_damage(..., source, damage_type = "")` — тип из аргумента, иначе `FIRE_SOURCES` (burning,
  synergy, web_fire) или колонка damage_type заклинания-источника. Цветной шар передаёт стихию (`orb_element`),
  `_save_for_half` — `_look_type`. Огненный удар вызывает группу `Enemy.FIRE_GROUP` (`on_fire_hit(центр, радиус)`):
  паутина, которую касается круг врага, загорается. Огненный — и Палящий луч (колонка fire), не только список задания.
- Паутина — `WebPool` (как `GreasePool`): `web_size()` 150, центр — среднее 5 ближайших по краю (`web_center`, без
  предела расстояния); при входе и раз в `save_every_s` DEX у свободных; провал — Restrained до конца паутины.
  Загорелась (`ignite`) — новых спасбросков нет, опутанные держатся `burn_s` (1 с), затем `burn_dice` (2d4, один бросок
  на всех, без бонуса Разрушения и кубика каста) огнём всем внутри с источником `web_fire`, Restrained снят, паутина
  исчезает (`finished(web, burned, restrained)`). Огонь самой паутины может поджечь соседнюю.
- Удержание: цель — `hold_target`: ближайший по краю гуманоид (`creature_type` = humanoid) в `range_px` 400, ещё не
  парализованный; нет — `NO_TARGET`, ячейка цела, над ближайшим врагом `StatusWord` «иммунитет» (`UI_STATUS_IMMUNE`;
  не показывается, если гуманоид в 400 px есть, но уже парализован). Без кубика каста. Провал WIS — Paralyzed
  `paralyzed_s` 6 с, повторный WIS раз в `resave_every_s` 2 с (успех — снят).
- Электрошок по парализованному (`Enemy.takes_auto_crit()`): всегда крит — `damage.roll(true)` без броска d20, жёлтое
  число (`DamageNumber.crit_color`).
- Слова над врагом — `ManualCaster.show_word(enemy, key)` (`StatusWord`, перевод в момент рисования): «опутан»
  при каждом провале в паутине, «парализован» при провале Удержания, «иммунитет».
- Звуки — без новых файлов: Паутина — `grease`, загорание — `burning_hands`, Удержание — `teleport`.

## 7f. Стойкость нежити и свиток огра (T-022, D-040, prototype.md §4b)
- Undead Fortitude — в `Enemy.take_damage`: удар, после которого здоровья не осталось, у врага из
  `Enemy.FORTITUDE_ENEMIES` (zombie; босс — свой, без правила) вызывает `fortitude_save(amount, is_crit, source,
  damage_type)`: CON (`save_against`, бонус — колонка save_bonus, у зомби +3) против `fortitude_dc(amount)` = 5 + урон
  удара (весь урон, не остаток здоровья). Успех — здоровье 1 (`damage_dealt` сообщает снятое на самом деле), зелёная
  вспышка тела `rise_flash_seconds` 0,35 с; main показывает `StatusWord` «встаёт» (`UI_STATUS_RISES`). Без спасброска
  (`fortitude_applies` = false): `is_crit` удара (натуральная 20 автоатаки, крит каста — `doubles_dice`, Судьба 16–20,
  удар по парализованному — `takes_auto_crit`) или тип `radiant` (`Enemy.damage_type_of`: аргумент, затем
  FIRE_SOURCES, затем колонка damage_type; источников излучения в игре пока нет). Сигнал `fortitude_checked(enemy,
  amount, rolled, saved)` — на каждый смертельный удар.
- Сундук огра снова падает (`Main.drop_chest`), опознание — как в T-016 (`ItemChest.identify`). При выключенных
  предметах `_open_chest_now` открывает `Hud.scroll_panel` (`ScrollPanel extends ItemPanel`): свитки —
  `SpellScroll.offers(caster)` (варианты открытых кнопок, которых нет в `button_spells`; кнопка 3 — с 5 ур., кнопка 2 —
  с 3 ур.) и `SpellScroll.draw` (2 разных через `Dice`). 1–5 — свиток наугад (`Dice` при открытии, `random_index`;
  вторая карточка бледная, любая карточка или 1 / 2 берёт случайный); 6–19 — выбор; 20 — выбор,
  `SpellSlots.refill_all()` и золотой мир после выбора. Нечего предложить — сундук пустой, игра идёт.
- Замена — `ManualCaster.replace_spell(button, id)`: старое заклинание забывается со своими улучшениями карточек
  (`SpellCaster.forget_manual`), новое учится без них; ячейки не меняются; HUD — `CastBar.refresh()`.
- Тексты: `UI_SCROLL_NAME` («Свиток: %s»), `UI_SCROLL_BUTTON`, `UI_SCROLL_REPLACES` («заменит заклинание на кнопке
  %d: %s»), `UI_IDENTIFY_SCROLL_HALF / _FULL / _BOTH`, `UI_SCROLL_HINT`, `UI_SCROLL_RANDOM_HINT`.
- T-023: улучшения кнопки («+1 кубик», `SpellCaster.UPGRADE_DICE`) при замене переходят к новому заклинанию
  (`replace_spell`; у Кинжала — во взрыв, как карточки). Заклинание без урона (Скольжение, Туманный шаг, Паутина,
  Удержание) их взять не может — кнопка хранит их (`ManualCaster.held_dice(button)`) до следующего заклинания с уроном
  на ней. Свиток Цветного шара — 4 значка стихий, как на карточке 1 ур.: ← / → или мышь (`ScrollPanel.element()`,
  общие `SpellChoicePanel.make_element_row / paint_element_icons / element_after`); бот берёт `--orb-element`.

## 7g. Журнал забега и экран итогов (T-023, D-027, prototype.md §9)
- `RunJournal` (game/systems/run_journal.gd) — один на забег, держит `Main.journal`. Файлы — в `user://`:
  на Mac `~/Library/Application Support/Godot/app_userdata/Path to Twenty/`, на Linux
  `~/.local/share/godot/app_userdata/Path to Twenty/` (`RunJournal.user_folder()`), в веб-версии — хранилище браузера.
- Пишут только настоящая игра и бот: `Main.journal_enabled` = сцена — главная (родитель — корень дерева, не тест)
  и (бот или не `--headless`); дымовой запуск и тесты не пишут. Тесты включают журнал сами в свою папку
  (`main.journal.folder`, `main.journal_enabled = true`).
- CSV: запятая, первая строка — заголовок (пишется, когда файла нет), поле с запятой, кавычкой или переводом строки —
  в кавычках, кавычки удваиваются (`RunJournal.csv_field`). Списки внутри поля — через `; ` (`LIST_SEPARATOR`).
- `runs.csv` — строка на забег, пишется один раз, когда сцена уходит из дерева (`Main.write_journal` в `_exit_tree`:
  «ещё раз», закрыли окно, конец прогона бота). Колонки:
  | Колонка | Что |
  |---|---|
  | date | местные дата и время начала забега `ГГГГ-ММ-ДД ЧЧ:ММ:СС` |
  | duration_s | время забега по часам игры (как на экране), с |
  | outcome | `death` / `victory` / `quit` (окно закрыли или прогон бота кончился до смерти и победы) |
  | level, subclass | уровень героя, подкласс (`ruin`, `fate`, пусто) |
  | key1, key2, key3 | заклинание кнопки (`chromatic_orb:fire` — со стихией); пусто — кнопка не открыта |
  | tempo, dice_mode | режимы забега по порядку включения через `+` (`now+fast`, `up_only+both_ways`) |
  | nat20_total, nat20_cast, nat20_dm_roll, nat20_chest | натуральные 20: всего, на касте, на Броске Мастера, на опознании сундука |
  | ogre_killed_s, boss_killed_s | время первого убитого огра и победы над боссом, с; пусто — не было |
  | hp_lost_total, hp_lost_top3 | потеряно здоровья всего и топ-3 источника `goblin_archer:12; zombie:8` (с `--immortal` — сколько потерял бы) |
  | replay_after_s | секунд от экрана итогов до «ещё раз»; пусто — окно закрыли (или итогов не было) |
  | overkill_total, overkill_by_source | перебор урона на добивающих ударах: сумма и все источники `fire_bolt:120; …` |
  | min_fps | наименьший FPS забега после первых 2 с реального времени (`FPS_WARMUP_SECONDS`); у бота без окна — тысячи, смысла нет |
  | seed, bot | зерно забега; 1 — прогон бота |
- `choices.csv` — строка на каждый выбор, пишется сразу (закрытое окно её не теряет). Колонки: `run_date` (= date забега),
  `time_s`, `level`, `kind` (`card` — карточка уровня, `subclass`, `spell` — заклинание кнопки, `scroll`), `offered`
  (предложено по порядку карточек), `taken`, `bot`. Записи: карточка `fire_bolt:new`, `fireball:dice` (как в `BOT level`);
  заклинание `ice_knife`, `chromatic_orb:cold`; свиток `3:lightning_bolt` (кнопка 1–3); подкласс `ruin`.
- Урон по источникам (`DamageStats`) считается теперь в каждом забеге (экран итогов), перебор — `DamageStats.add_overkill`:
  удар, после которого здоровья не осталось, минус снятое (`Enemy.damaged` → `Enemy.damage_dealt`).
- Урон по герою по источникам: `Player.take_damage(amount, source)` — id врага (касание — `enemy_id`, стрела —
  `EnemyArrow.source_id`, рывок огра, удар босса); без источника — `other` (`Player.UNKNOWN_SOURCE`);
  `Player.hp_lost_by_source`.
- Экран итогов — `ResultsBlock` над кнопкой «ещё раз» на обеих панелях (`Hud.show_game_over(с, summary)`,
  `show_victory(с, ур., summary)`, сводка — `Main.run_summary()`): слева уровень (только на смерти — у победы своя
  строка), подкласс, кнопки 1–3, натуральные 20 (касты · Бросок Мастера · сундук), режим кубика, кто ранил больше всех;
  справа «Ваш урон» — 5 источников с долей. Строка темпа — прежняя (T-020). Простой вид чисел (D-030).
- Имена источников — `ResultsBlock.source_name_key`: заклинание `SPELL_<ID>_NAME`, враг `ENEMY_<ID>_NAME`, иначе
  `UI_SOURCE_<ID>` (burning, synergy, web_fire, item_wand, bone_totem, other).
- Тексты: `UI_RESULTS_LEVEL / _SUBCLASS / _NONE / _BUTTON / _SPELL_ELEMENT / _NAT20 / _NAT20_PARTS / _HURT_BY /
  _HURT_SOURCE / _DAMAGE / _DAMAGE_LINE`, `UI_SOURCE_*`, `UI_DEBUG_OVERLAY` («FPS %d · врагов %d · %s»).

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
    T-018: Burning Hands — когда враг касается её конуса (бот стоит: конус к ближайшему врагу).
    T-019: Lightning Bolt — когда на линии 3+ врага (`Main.bot_line_min_hits`); Grease и Ice Storm — 5+ врагов
    в зоне (`Main.bot_zone_min_hits`); Chromatic Orb, Ice Knife, Fireball, Vitriolic Sphere — по готовности
    (есть цель). T-020: Lightning Bolt — 3+ на линии самого густого направления; Grease — 3+ врага в 150 px
    от героя (`Main.bot_grease_min_near`, `bot_grease_near_px`); Ice Storm — по-прежнему 5+ в зоне.
  - `--key2=misty_step|web|hold_person` (T-021) — кнопка 2 на 3 ур. (без флага — misty_step); в `BOT start` — `key2=…`.
    С --auto-cast: Web — когда в квадрате, который она накроет, 3+ врага (`Main.bot_web_min_hits`); Hold Person —
    когда есть цель (`hold_target`); Misty Step бот по-прежнему не жмёт. Строки журнала:
    ```
    BOT web restrained N burned|expired at T s     — паутина исчезла: N — сколько врагов она опутала; сгорела или истекла
    BOT hold target <enemy_id> result paralyzed|saved|immune at T s
    ```
    tools/bot_summary.py сворачивает их в раздел «-- button 2 --» (по зерну: паутины, сгоревшие, опутанные; удержания по итогам).
  - `--key1=chromatic_orb|ice_knife|grease`, `--key3=fireball|lightning_bolt|ice_storm|vitriolic_sphere`
    (T-018, T-019) — какое заклинание бот берёт на экране выбора кнопки 1 (в начале забега) и кнопки 3 (5 ур.);
    без флага — первый вариант. `--orb-element=fire|cold|lightning|acid` (T-019) — стихия шара, без флага fire.
    В журнале: `BOT spell choice key K <id> [element E] at T s`; `BOT orb leap at T s` — каждый прыжок шара;
    перед `BOT end` — `BOT hp lost total X` (`Player.hp_lost_total`: с `--immortal` — сколько герой потерял бы).
    tools/bot_summary.py печатает среднее «hp lost» и прыжки шара по зёрнам. Пример сравнения наборов:
    `bash tools/bot_runs.sh bh_lb 7 "1 2 3 4 5 6 7 8" --immortal --collect-all --auto-cast --key1=burning_hands --key3=lightning_bolt`.
  - `--tempo=now|fast|very_fast` (T-020) — режим темпа бота (без флага — текущий, по умолчанию `now`); в `BOT start`
    — `tempo=…`. Строки журнала:
    ```
    BOT cap hit at T s                       — поток упёрся в 150 живых (не чаще раза в 10 с)
    BOT tempo set <id> at T s                — F7 во время забега (бот сам не жмёт)
    BOT tempo kills per min X casts per min Y longest quiet Z s   — перед BOT end
    ```
    Убийства — все враги, кроме тотемов босса; касты — ручные (кнопки 1–3); тишина — время забега без убийства,
    каста, уровня и Броска Мастера (текущая тишина в конце тоже считается). tools/bot_summary.py печатает раздел
    «-- tempo --»: средние по зёрнам и сколько зёрен упёрлись в лимит (с первой секундой).
    Пример: `bash tools/bot_runs.sh tempo_fast 7 "1 2 3 4 5 6 7 8" --immortal --collect-all --auto-cast --tempo=fast`.
  - T-022: при сундуке бот берёт первый свиток (на 1–5 — случайный). Строки журнала:
    ```
    BOT scroll roll N key K old -> new at T s           — N — грань опознания, K — кнопка 1–3
    BOT fortitude saved|failed dmg D at T s             — смертельный удар по зомби: спасбросок прошёл / нет
    BOT fortitude skipped crit dmg D at T s             — смертельный крит (или излучение): без спасброска
    ```
    tools/bot_summary.py сворачивает `fortitude` в раздел «-- zombie fortitude --» (по зерну: смертельных ударов,
    встал, %, провалы, криты, средний урон; итог по всем зёрнам).
  - T-023: журнал забега (§7g) пишется и в боте (колонка `bot` = 1). Строки журнала перед `BOT end`:
    ```
    BOT journal <полный путь runs.csv>                 — строка забега записана
    BOT overkill total X <source>:<N> …                — перебор урона по источникам, больше — первым
    ```
    tools/bot_summary.py печатает раздел «-- overkill --» (средние по зёрнам) и путь журнала в конце.
    `BOT scroll roll …` для шара — со стихией: `… -> chromatic_orb:fire`.
- Урон по источникам (T-014, `game/systems/damage_stats.gd`): в конце забега бот печатает перед `BOT end`
  ```
  BOT damage <source> <total> (<доля>%)      — по одной строке на источник
  BOT damage total <сумма> dps <сумма / секунды забега>
  BOT damage vs ogre <total>
  BOT damage vs boss <total>
  ```
  Источники по порядку: fire_bolt, ray_of_frost, shocking_grasp, magic_missile, scorching_ray, burning,
  thunderwave, burning_hands, chromatic_orb, ice_knife (T-019), fireball, lightning_bolt (T-018), ice_storm,
  vitriolic_sphere (T-019), web_fire (горящая Паутина, T-021), synergy, item_wand (Палочка молний, T-016), other (удар без источника). Считается здоровье, которое удар
  действительно снял (без перебора на добивании; удар в щит босса — 0), поэтому сумма источников = total.
  Источник передаёт `Enemy.take_damage(amount, is_crit, style, source)` (id заклинания, `burning`,
  `synergy`), счёт — по сигналу `Enemy.damage_dealt`. Секунды для dps — от начала забега (после --start-at).
  tools/bot_summary.py печатает таблицу «damage by source» — средние по зёрнам.
- Предметы (T-016; **выключены D-040** — сундук со свитками (T-022), бот 4 не жмёт, строк `BOT chest/item` нет): при `--bot` бот сразу забирает сундук огра (он стоит на месте), выбирает предмет
  флагом `--item=wand|power` (без флага — палочка) и жмёт 4, когда на линии палочки 3+ врага
  (`Main.bot_bolt_min_hits`). Строки журнала:
  ```
  BOT chest roll N result half|full|both at T s
  BOT item chosen <id> charges C/MAX at T s
  BOT item wand bolt hits K at T s
  BOT item regain <id> +N now C at T s        — Бросок Мастера или 20 последнего заряда
  BOT item last charge roll N <id> at T s
  BOT item crumbled <id> at T s
  ```
  tools/bot_summary.py сворачивает строки `bolt` и `regain` в раздел «-- items --» (по зерну: выстрелы,
  попадания, средние попадания, пополненные заряды).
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
