# Credits — источники и лицензии
_Версия: 1.0 · обновлено: 2026-11-03 · основание: D-022, D-024_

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
| Godot Engine | движок | godotengine.org | 4.7.2 | MIT | весь проект | да (лицензия Godot) |
| gdfxr | генерация звуков в духе sfxr: импорт `.sfxr` → AudioStreamWAV, панель редактора | github.com/timothyqiu/gdfxr, тег 2.1 (коммит 8823532); проверено на Godot 4.7.2 (T-011) | 2.1 | MIT (© 2022 Haoyu Qiu) | addons/gdfxr, assets/audio/*.sfxr | да (лицензия MIT) |
| Звуки игры (15 шт.) | свои, сгенерированы скриптом tools/make_sounds.gd через gdfxr; файлов из интернета нет | этот репозиторий (T-011) | — | свои | assets/audio/*.sfxr, game/systems/sound.gd | нет |
| gdUnit4 | автотесты (только разработка) | github.com/godot-gdunit-labs/gdUnit4, тег v6.2.3 (коммит f2e4f86) | 6.2.3 | MIT | addons/gdUnit4, tests/ | нет (в сборку игры не входит) |

## Кандидаты (ещё не добавлены, проверить на 4.7.2)
| Ресурс | Зачем | Лицензия |
|---|---|---|
| Phantom Camera | камера, тряска | MIT |
| Kenney.nl | спрайты, интерфейс, звуки | CC0 |
| game-icons.net | иконки заклинаний | CC BY 3.0 |
| Google Fonts (с кириллицей) | шрифты | OFL |
