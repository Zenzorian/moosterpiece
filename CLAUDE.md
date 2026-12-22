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

Папка `MooTest/` — отдельный проект Godot, исходная вторая локация для сравнения (`"$GODOT" --path MooTest`). Код основной игры её не использует.

## Архитектура

Одна сцена `farm.tscn` (корень `Moosterpiece`, скрипт `scripts/game.gd`). Скрипты находят узлы по жёстко заданным путям, а в именах узлов встречается `·`: `Platform/1 · Hand milking`, `Platform/2 · Machine bay`…`4 · Machine bay`, `Platform/Stool and pails`, `Platform/Wash pail`, `Details/Cooling tank`, `Details/Hand pump and stone basin`, `Details/Water trough`, `Garden/*`, `Herd/Heifer1..7`, `Player/Eyes`. Если переименовать узел в сцене, сломается скрипт.

- `scripts/game.gd` (корень): ведро для мойки (`Fill` EMPTY/FRESH/MUDDY), полив трёх клумб, капли, строка подсказок внизу экрана, время суток `daylight(t)` (солнце `Sun` и параметр `grade` у `Canvas/Paper grain`). `interact(use)` объединяет подсказку и действие: при `use=false` возвращает текст подсказки, при `use=true` выполняет действие. Клавиша R вызывает `interact(true)`.
- `scripts/player.gd`: `CharacterBody3D`, ходьба, ступенька крыльца в `travel()`, посадка на табурет (`seated`, передаётся в `herd.seated`) и на скамью (`resting`). Клавиши обрабатываются в `_input` через `physical_keycode`: E — сесть или встать, F — следующая корова, R — `interact`, H — подсказки.
- `scripts/herd.gd`: день стада из трёх кругов (`LAPS`). Фаза коровы `phase[j]`: `MEADOW` (пасётся на лугу), `IN` (идёт к стойлу), `STALL`, `OUT` (возвращается через сад). На фазе `IN` положение задаёт `distance[j]`: расстояние от ручного слота, где `0` и есть табурет. Этот путь строит `sample_path`: прогон, трап поля, помост, трап коровника, разворот задом в стойло `stalls[j]`. Подход с луга и путь обратно задают кривые `route[j]`. `ENTRY` (−29; −6,2) — начало прямого участка тропы к западным воротам, `EXIT` (12,5; −5,75) — проём восточного торца. `halt[k]` включает остановку на слоте k, `held[k]` — корова на слоте, `at_stool` равен `held[0]`. `stops(j,k)` распределяет коров: первыми заполняются дальние слоты. `retire()` закрывает ручной слот. `advance(dt, call_next)` двигает стадо, `progress()` даёт долю дня 0..1, сигналы `returned(j)` и `day_ended`. `pose(time)` ставит копыта на рельеф (`ground`) и процедурно анимирует 24 кости.
- `scripts/milking.gd`: грязь и молоко всех коров, тряпка, ручная дойка, струи и молоко в ведре. `advance(dt)` раскрывает руки и переводит их на дальнюю пару, `show_state(dt)` рисует. `tip(j,q)` — где сейчас конец соска: те же числа усадки и вытяжки записаны в `shaders/hide.gdshader`, меняйте их вместе. `slot()` — слот, у которого работает игрок. `pail` и `capacity` — общий запас молока: ведро, потом лоток.
- `scripts/upgrades.gd`: уровни веток `level`, цены, меню на Tab. `apply()` раздаёт эффекты в `milking`, `herd` и `machines`.
- `scripts/machines.gd`: автомойки, доильные аппараты, лоток и датчик. `advance(dt)` обслуживает коров из `herd.held`, `state(k)` даёт цвет лампы и подсказку, `build()` пересобирает модели после покупки.
- `scripts/hands.gd`: руки игрока у сосков, узел `Milking/Hands`. Модель `meshes/hand.glb` из `Source/hands.py`, левая рука — отражённая правая.
- `scripts/stool.gd`: сцена, в которой табурет ставят в угол. Создаётся в `game.stow()`, после неё `game.retired=true`.
- Риг коровы: суставы и веса считает `Source/herd.py` (`joint`, `LIMBS`, `skin`), суставы едут в метаданных `joints` сетки `meshes/hazel.res`, `herd.gd` ставит их в `fit()`; места костей в `farm.tscn` не используются. Кости `Fore*` и `Hind*` — это предплечье и голень, их верхний сустав код водит вокруг лопатки и бедра (`Limb`). Шаг: `steps[j]` в шагах, `amble[j]` — размер шага, `Hoof` помнит след копыта в мире, `tread()` ведёт копыто, `limb()` сгибает ногу. `pose()` хранит состояние, поэтому вызывайте её каждый кадр после `advance()`. Проверка — `tests/rig.gd`.
- Окрас коров: материал узла `Hide` и `shaders/hide.gdshader`. Свет, ветер и дымка: `shaders/meadow.gdshader`. Мазки поверх кадра: `Canvas/Paper grain` с `shaders/canvas.gdshader`.

Координаты: X на восток, Z на юг, 1 единица = 1 м. Помост на высоте 0,56 м, слоты дойки на нём при z=−5,9 и x=−8,39 / −5,89 / −3,39 / −0,89. Табурет стоит на земле в точке (−8,73, 0, −4,62), глаза сидящего игрока в точке `LEAN`, взгляд на `UDDER` (`player.gd`). Резервуар `Cooling tank` находится в (−16,25, 0, 11,25), колонка в (−6,7, 0, 11,5), корыто в (−5,05, 0, 11,5). Планировка двора описана в README, раздел «Участок».

## Стиль кода

Существующий GDScript написан плотно: отступ 4 пробела, нет пробелов вокруг `=` и операторов, литералы вида `.5` и `1.`, имена переменных короткие. Новый код пишите в том же стиле. Комментарии в коде на английском, игровые тексты и документы на русском.
