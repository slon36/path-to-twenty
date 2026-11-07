# Templates — шаблоны контента
_Версия: 2.0 · обновлено: 2026-11-07 · правки по T-002…T-021_

> Любой новый контент описывается по этим шаблонам — так документы остаются единообразными,
> а Claude Code может переносить их в данные игры без догадок.
> Поле «Откуда числа» обязательно: правило, расчёт, пример из другой игры или «стартовое, проверить».
> ID: английский, строчные буквы и подчёркивания (fire_bolt). Ключи перевода: SPELL_FIRE_BOLT_NAME.

---

## Класс (docs/classes/<id>.md)
```
ID: wizard
Название: Wizard (Маг)
Роль: одна фраза
Основная характеристика: INT
Здоровье: на 1 уровне / прирост за уровень
Стиль игры: 2–3 предложения
Стартовый заговор: <spell_id>
Подклассы: <id> — одна фраза; ×3
Уровни 1–20: таблица «уровень | что получает | откуда»
Вершина класса (20 уровень): одна особенность
Сочетания мультикласса: «+ класс → название → что даёт»
Чему учит игрока: одна фраза
Откуда числа:
Статус: черновик / в прототипе / утверждено
```

## Заклинание (строка в data/spells.csv — эту таблицу читает игра)
Колонки:
`id, name_en, name_ru, class, circle (0–9), school, trigger (auto|manual), slot_cost,
cooldown_s, damage_dice, damage_type, area (point|line|circle|cone|square), radius_px,
save (none|DEX|CON|WIS…), condition, upgrades (через ;), synergy, source (SRD|own), numbers_from, status`
- circle 0 = заговор (без ячейки).
- upgrades: до 5 ступеней, каждая — одно изменение («+1d6 урона», «радиус +20%»).
- synergy: с чем сочетается («Burning + Wind → огненный смерч»).
- slot_cost: число ячеек; damage_dice для нескольких снарядов — «3x1d4+1»
  (число снарядов берётся отсюда, не из params). Крит удваивает кубики, но не бонус +N.
- params: особые параметры через `;` в виде `ключ=значение`,
  например `teleport_px=200`, `knockback_px=150`, `homing=true`, `cantrip_scale_lvl=5`.
  T-018: конус (area `cone`) — длина в radius_px, `cone_width_ratio=1` (SRD: ширина = расстояние от героя);
  линия (area `line`) — `line_length_px=750;line_width_px=76` (T-019: 100 × 10 фт, D-041).
  T-019: квадрат (area `square`, Скольжение) — сторона в radius_px; `duration_s`, `save_every_s`, `prone_s`,
  `prone_speed`, `crowd_size`. Шар: `projectile_speed`, `leap_px`, `dice_show_s`. Кинжал: `burst_dice`,
  `burst_type` (радиус взрыва — radius_px). Буря: `cold_dice`, `ground_s`, `ground_slow`. Сфера: `later_dice`,
  `later_s`. Кнопка 3 по площади: `target_range_px`, `travel_s`.
- Ручным заклинаниям с уроном на карточках доступно только «+1 кубик урона» (T-006).
- Автоатакам вместо «+1 кубик» — «кубик крупнее» (T-014, D-034): грань кубика урона растёт
  на ступень d4 → d6 → d8 → d10 → d12; d12 — предел, после него карточка для заклинания не выпадает.
  Число кубиков и бонус +N не меняются: Magic Missile 3x1d4+1 → 3x1d6+1, Scorching Ray 3x2d6 → 3x2d8.
  Кубик не из этого ряда (например d20) не растёт. В коде — `SpellCaster.DIE_STEPS`, вид улучшения `die_size`.
- Сложение улучшений (T-005, T-014): перезарядка ×0,85 за каждое; радиус ×1,2 за каждое;
  «кубик крупнее» — ступень за каждое; «+1 кубик» (ручные) прибавляет кубик; удвоение заговора
  на 5 уровне — ещё +1 кубик сверху, грань при этом сохраняется (Fire Bolt d12 на 5 ур. → 2d12).
  Всего улучшений на заклинание — до 5, всех видов вместе.

## Враг (строка в data/enemies.csv — эту таблицу читает игра)
Колонки:
`id, name_en, name_ru, role (swarm|fast|ranged|tank|exploder|summoner|elite|boss|special),
hp_base, hp_growth_per_min, speed, damage, attack_pattern, ac, save_bonus,
first_minute, spawn (stream|once), teaches, xp, source (SRD|own), numbers_from, status,
creature_type (beast|humanoid|undead|giant)`
- creature_type — тип существа SRD (T-021): Удержание личности берёт только `humanoid`.
- spawn — как враг появляется: stream — поток с минуты first_minute (крыса по кривой интервала,
  остальные по 1 каждые 4 с); once — один раз ровно в first_minute (элита, босс). (T-008)
- xp — опыт за убийство (кристалл); у босса 0 — забег после него заканчивается.
- hp_base — здоровье на старте забега (0:00); здоровье = hp_base × (1 + hp_growth_per_min) ^ минуты.
  (До T-004 колонка называлась hp_at_min1 — имя было неточным.)

## Босс (docs/bosses/<id>.md)
```
ID / Название
Минута появления
Правило, которое надо разгадать: одна фраза
Фазы: 1–3, что меняется
Атаки: таблица «название | предупреждение | урон | как избежать»
Чему учит
Откуда числа
```

## Событие Броска Мастера (строка в data/dm_rolls.csv — эту таблицу читает игра)
Колонки: `face_from, face_to, id, effect, duration_s, tone`
- effect — числа эффекта через `;`, например `xp=2`, `spawn_rate=1.5`, `speed=1.2`.
- tone — bad / price / neutral / good. Название и описание — ключи DM_<ID>_NAME / DM_<ID>_DESC.

## Подкласс (строка в data/subclasses.csv — эту таблицу читает игра)
Колонки: `id, effect_params` (T-013, D-034).
- effect_params — эффекты через `;` в виде `ключ=значение`. Ключи, которые понимает игра (Player.choose_subclass):
  `fire_lightning_flat=N` — +N к урону огнём и молнией, только прямые попадания (не тики Горения, не аура);
  `cast_crit_from=N` — ручные касты критуют на N–20 (автоатаки — только 20);
  `crit_refunds_slot=true` — крит каста возвращает ячейку; `slot1_recharge_s=N` — восстановление ячейки 1 круга, с.
- Название и фраза для экрана выбора — ключи SUBCLASS_<ID>_NAME / SUBCLASS_<ID>_DESC.
- Порядок карточек на экране — Player.SUBCLASSES (1 — ruin, 2 — fate).

## Магический предмет (строка в data/items.csv — эту таблицу читает игра)
Колонки (T-016, D-039): `id, name_en, name_ru, rarity, charges_max, regain, key, damage_dice, save, dc,
area_px, source, numbers_from, status, params`.
- rarity — common / uncommon / rare / very_rare / legendary (по SRD).
- charges_max — заряды полного предмета; при опознании 1–5 — половина, округление вверх.
- regain — пополнение: `1d6@dm_roll` — +1d6 на каждом Броске Мастера; `none` — не пополняется.
- key — действие Input Map: `use_item` (нажать 4), `use_item_hold` (удержать 4, T-017).
- damage_dice — как у заклинаний (`8d6`); пусто, если урон считается иначе (посох — в params).
- save / dc — спасбросок врага и его Сл (у предмета своя Сл, не Сл героя).
- area_px — `750x38` (линия: длина × ширина) или `225` (радиус круга).
- source — `SRD 5.2.1`; numbers_from — откуда числа; status — `в прототипе` / `только данные` / `off`
  (T-018, D-040: предмет выключен; когда выключены все — нет сундука огра и клавиши 4).
- params — числа через `;` (как у заклинаний). Ключи палочки: `damage_type`, `cooldown_s` (пауза между
  нажатиями), `last_charge_break_face` (грань, на которой предмет рассыпается), `last_charge_regain_nat20`
  (заряды на 20). Посох (данные для T-017): `damage_taken`, `hold_s`, `retribution_per_charge`,
  `self_damage_faces`, `self_damage`.
- Название и фраза роли для экрана выбора — ключи ITEM_<ID>_NAME / ITEM_<ID>_DESC. Порядок карточек —
  порядок строк в items.csv.

## Предмет или реликвия
```
ID / Название (en / ru)
Редкость: Common / Uncommon / Rare / Very Rare / Legendary
Эффект: одна фраза с числами
Сочетания: с чем работает
Откуда: SRD / свой
Откуда числа
```

## Открытие (мета)
```
ID / Что открывается
Условие: проверяемое действие («победить босса Магом»)
Награда в меню: где видно
```
