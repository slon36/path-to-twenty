# Credits — источники и лицензии
_Версия: 1.4 · обновлено: 2026-11-07 · основание: D-022, D-024, D-039, D-040 · правки по T-012 (звуки Kenney), T-016 (предметы SRD), T-018, T-019, T-021 (заклинания SRD), T-022 (Undead Fortitude, Spell Scroll)_

> Каждый внешний ресурс записывается сюда в момент добавления. Отсюда собираются титры игры.
> Разрешённые лицензии: MIT, CC0, CC BY (с указанием автора). Остальное — только отдельным решением.

## Текст для титров (SRD)
Сверить дословно с разделом Legal Information в самом SRD 5.2.1 перед релизом:

> This work includes material from the System Reference Document 5.2.1 ("SRD 5.2.1") by
> Wizards of the Coast LLC, available at https://www.dndbeyond.com/srd. The SRD 5.2.1 is licensed
> under the Creative Commons Attribution 4.0 International License, available at
> https://creativecommons.org/licenses/by/4.0/legalcode.

## Таблица ресурсов
| Ресурс | Что это | Откуда | Версия | Лицензия | Где используется | Указать в титрах |
|---|---|---|---|---|---|---|
| SRD 5.2.1 | правила, заклинания, монстры | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | data/, docs/ | да, текст выше |
| SRD 5.2.1 — магические предметы | Wand of Lightning Bolts, Staff of Power, заклинание Lightning Bolt, правило Attunement (переведены в правила прототипа, prototype.md §4a) | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | data/items.csv, game/items/ (T-016) | да, текст выше |
| SRD 5.2.1 — заклинания Книги заклинаний | Burning Hands (3d6 огнём, конус 15 фт, DEX — половина), Lightning Bolt (8d6 молнией, линия 100 × 5 фт, DEX — половина); правило области Cone (prototype.md §4b) | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | data/spells.csv, game/spells/manual_caster.gd (T-018) | да, текст выше |
| SRD 5.2.1 — заклинания Книги заклинаний, часть 2 | Chromatic Orb (3d8 стихии, прыжок на дубле), Ice Knife (1d10 + взрыв 2d6 холода), Grease (лужа, Prone), Ice Storm (2d10 дробящего + 4d6 холода, трудная местность), Vitriolic Sphere (10d4 + 5d4 кислотой — у нас 8d4 + 4d4, D-041); условие Prone (prototype.md §4b) | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | data/spells.csv, game/spells/ (T-019) | да, текст выше |
| SRD 5.2.1 — заклинания Книги заклинаний, часть 3 | Web (куб 20 фт, DEX — Restrained, огонь сжигает паутину: 2d4 огнём), Hold Person (гуманоид, WIS — Paralyzed, повторный спасбросок), Misty Step; условия Restrained (помеха на DEX) и Paralyzed (провал STR и DEX, удар вплотную — крит); типы существ (Humanoid) | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | data/spells.csv, data/enemies.csv (creature_type), game/spells/web_pool.gd, game/enemies/enemy.gd (T-021) | да, текст выше |
| SRD 5.2.1 — Стойкость нежити и свиток | Zombie: Undead Fortitude (0 HP → CON против Сл 5 + урон, успех — 1 HP; не против крита и излучения); Spell Scroll (свиток заклинания — у нас награда сундука огра, меняет заклинание на кнопке, prototype.md §4b) | dndbeyond.com/srd | 5.2.1 | CC BY 4.0 | game/enemies/enemy.gd, game/items/spell_scroll.gd, game/ui/scroll_panel.gd (T-022) | да, текст выше |
| Godot Engine | движок | godotengine.org | 4.7.2 | MIT | весь проект | да (лицензия Godot) |
| Kenney — Impact Sounds | 9 звуков: смерть врага, урон по герою, бросок кубика, Волна грома, натуральная 20, Огненный шар, огр, босс, смерть героя (файлы: impact_soft_medium_000, impact_punch_medium_000, impact_wood_light_002, impact_punch_heavy_002, impact_bell_heavy_001, impact_soft_heavy_000, impact_wood_heavy_000, impact_bell_heavy_000, impact_punch_heavy_000) | автор Kenney (kenney.nl/assets/impact-sounds); kenney.nl из облака закрыт (403), взято с зеркала github.com/Boyquotes/kenney-impact-sounds-for-godot, коммит 999dd16, файлы .ogg без изменений (T-012) | 1.0 | CC0 1.0 | assets/audio/*.ogg, game/systems/sound.gd; T-016: файлы thunderwave.ogg и enemy_death.ogg повторно — молния палочки (выше тоном) и палочка рассыпается (ниже тоном), новых файлов нет; T-018: thunderwave.ogg — и заклинание Молния, fireball.ogg выше тоном — Огненные ладони; T-019: fireball.ogg — Цветной шар (выше) и Едкая сфера (ниже), enemy_death.ogg выше — Ледяной кинжал, thunderwave.ogg ниже — Ледяная буря; новых файлов нет | по желанию (CC0 не требует; Kenney просит упомянуть) |
| Kenney — Interface Sounds | 5 звуков (T-019: teleport.wav ниже тоном — и Скольжение): подбор кристалла (glass_002), телепорт (maximize_006), уровень (confirmation_002), Бросок Мастера (bong_001), победа (confirmation_004) | автор Kenney (kenney.nl/assets/interface-sounds); взято с зеркала github.com/Calinou/kenney-interface-sounds (Hugo Locurcio), коммит 4596a49, файлы .wav без изменений; лицензия Kenney — assets/audio/LICENSE_kenney.txt (T-012) | 1.0 | CC0 1.0 | assets/audio/*.wav, game/systems/sound.gd | по желанию (CC0 не требует; Kenney просит упомянуть) |
| gdUnit4 | автотесты (только разработка) | github.com/godot-gdunit-labs/gdUnit4, тег v6.2.3 (коммит f2e4f86) | 6.2.3 | MIT | addons/gdUnit4, tests/ | нет (в сборку игры не входит) |

## Кандидаты (ещё не добавлены, проверить на 4.7.2)
| Ресурс | Зачем | Лицензия |
|---|---|---|
| Phantom Camera | камера, тряска | MIT |
| Kenney.nl | спрайты, интерфейс (звуки уже добавлены, T-012) | CC0 |
| game-icons.net | иконки заклинаний | CC BY 3.0 |
| Google Fonts (с кириллицей) | шрифты | OFL |

## Убрано
| Ресурс | Что было | Когда и почему |
|---|---|---|
| gdfxr 2.1 (MIT, © 2022 Haoyu Qiu, github.com/timothyqiu/gdfxr) | генерация звуков .sfxr, addons/gdfxr | T-012: звуки заменены на Kenney, дополнение удалено (его скрипт давал SCRIPT ERROR при импорте) |
| Свои звуки (15 шт., tools/make_sounds.gd) | assets/audio/*.sfxr | T-012: заменены на Kenney |
