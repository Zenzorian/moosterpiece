# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Движок

Проект на **Godot 4.8** (Forward+, Metal на Mac), не на Unity: правила про Unity из глобального CLAUDE.md здесь не действуют. Язык скриптов — GDScript. Бинарник: `/Applications/Godot.app/Contents/MacOS/Godot`. Пока сцена открыта в редакторе Godot, не правьте `farm.tscn` и `project.godot` вручную: редактор перезапишет их при сохранении.

Концепт игры: `Moosterpiece концепт.pdf` (у пользователя в Downloads). Решения по открытым вопросам концепта записаны в `DECISIONS.md`, план разработки в `PLAN.md`, ход работы в `PROGRESS.md`.

## Команды

Все команды запускаются из корня проекта.

```sh
GODOT=/Applications/Godot.app/Contents/MacOS/Godot
"$GODOT" --headless --import                                 # после свежего клона или новых ассетов
"$GODOT" --headless --fixed-fps 60 -s res://tests/check.gd   # главный тест геймплея, ~5 с, код выхода 1 при ошибках
"$GODOT" --resolution 1440x810 -s res://tests/views.gd       # снимки в previews/*.png, нужен графический режим
"$GODOT" -s res://tests/vegetation.gd
"$GODOT" --resolution 1440x810 -s res://tests/performance.gd # FPS у помоста, на лугу и во дворе
sh tools/launcher.sh                                         # пересобрать builds/Moosterpiece.app
```

Тест — это скрипт `extends SceneTree`, запускается через `-s` и сам вызывает `quit()`. Отдельный тест запускается как отдельный файл. Новые проверки механик добавляйте как такие же скрипты в `tests/`, по образцу `tests/check.gd`: инстанцировать `farm.tscn`, отключить `_process` у узлов и вызывать методы напрямую с фиксированным `dt`.

Скрипты в `tools/` и `Source/*.py` **перезаписывают** ресурсы в `meshes/`, `art/`, `courtyard.scn`, `landscape.scn`. Без прямой просьбы их не запускайте. Полный список с порядком запуска есть в README, раздел «Повторная генерация».

## Архитектура

Одна сцена `farm.tscn` (корень `Moosterpiece`, скрипт `scripts/game.gd`). Скрипты находят узлы по жёстко заданным путям, а в именах узлов встречается `·`: `Platform/1 · Hand milking`, `Platform/2 · Machine bay`…`4 · Machine bay`, `Platform/Stool and pails`, `Platform/Wash pail`, `Details/Cooling tank`, `Details/Hand pump and stone basin`, `Details/Water trough`, `Garden/*`, `Herd/Heifer1..7`, `Player/Eyes`. Если переименовать узел в сцене, сломается скрипт.

- `scripts/game.gd` (корень): ведро для мойки (`Fill` EMPTY/FRESH/MUDDY), полив трёх клумб, капли, строка подсказок внизу экрана. `interact(use)` объединяет подсказку и действие: при `use=false` возвращает текст подсказки, при `use=true` выполняет действие. Клавиша R вызывает `interact(true)`.
- `scripts/player.gd`: `CharacterBody3D`, ходьба, ступенька крыльца в `travel()`, посадка на табурет (`seated`, передаётся в `herd.seated`) и на скамью (`resting`). Клавиши обрабатываются в `_input` через `physical_keycode`: E — сесть или встать, F — следующая корова, R — `interact`, H — подсказки.
- `scripts/herd.gd`: 7 коров движутся по одному пути. Положение коровы задаёт `distance[j]`: расстояние вдоль пути от ручного слота, где `0` и есть табурет. Путь строит `sample_path`: трап поля, помост, трап коровника, разворот задом в стойло `stalls[j]`. `at_stool` — индекс коровы на ручном слоте или `-1`. `advance(dt, call_next)` двигает очередь, `pose(time)` расставляет тела и процедурно анимирует 24 кости. Сейчас стадо проходит один раз и останавливается в стойлах, а кругового движения из концепта ещё нет.
- Окрас коров: материал узла `Hide` и `shaders/hide.gdshader`. Свет, ветер и дымка: `shaders/meadow.gdshader`. Мазки поверх кадра: `Canvas/Paper grain` с `shaders/canvas.gdshader`.

Координаты: X на восток, Z на юг, 1 единица = 1 м. Помост на высоте 0,428 м, слоты дойки на нём при z=−5,9 и x=−8,39 / −5,89 / −3,39 / −0,89. Табурет стоит на земле в точке (−8,73, 0, −4,62), сидящий игрок смотрит на −Z, на корову. Резервуар `Cooling tank` находится в (−11,25, 0, 6,25), в 12,5 м от табурета.

## Стиль кода

Существующий GDScript написан плотно: отступ 4 пробела, нет пробелов вокруг `=` и операторов, литералы вида `.5` и `1.`, имена переменных короткие. Новый код пишите в том же стиле. Комментарии в коде на английском, игровые тексты и документы на русском.
