# Moosterpiece

Медитативная игра от первого лица про дойку коров. Концепт: `docs/concept.pdf`, схема двора: `docs/yard_scheme.webp`.

- **Файл решений: `docs/DECISIONS.md`.** Что сделано и что дальше: `PROGRESS.md`.
- Движок: Godot 4.8 (Forward+). Модели, текстуры, рельеф и облака генерируются скриптами из `tools/` в Blender 5.3.
- Оси во всех скриптах: x восток, y вверх, z юг, ноль в центре двора, единица = 1 метр.

## Где что лежит

- `scenes/farm.tscn`: главная сцена. Правится в редакторе, скриптами не перезаписывается.
- `assets/`: результат работы `tools/`. Руками не править: следующая генерация всё затрёт.
- `tools/layout.py`: размеры и координаты со схемы. Предметы в `farm.tscn` стоят по тем же числам, поэтому при сдвиге менять оба места.
- `scripts/import_model.gd`: при импорте назначает материалы из `materials/` по имени и строит коллизию рельефа.
- `scripts/meadow_layer.gd`: ковёр травы и цветов вокруг камеры.

## Команды (Mac, из корня проекта)

```bash
G=/Applications/Godot.app/Contents/MacOS/Godot
B() { /Applications/Blender.app/Contents/MacOS/Blender -b --factory-startup --python "$@"; }

# пересобрать ассеты; после -- можно назвать только нужные
B tools/textures.py -- wood stone
B tools/sky.py
B tools/world.py            # части: maps scatter terrain
B tools/models.py -- house barn
$G --headless --path . --import

# проверки
$G --headless --path . --script res://tests/layout_check.gd
$G --headless --fixed-fps 60 --path . --script res://tests/walk_check.gd
$G --path . --resolution 1920x1080 --script res://tests/shots.gd -- house gate   # без имён: все 22 вида, результат в shots/
```

После правок моделей или рельефа запускать обе проверки, после правок картинки смотреть снимки.
Перед `--import` из консоли закрыть проект в редакторе.
