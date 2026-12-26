extends "res://scripts/paper_button.gd"
# The counter of frames in the corner, over the game and every menu. The settings switch it on.
const Settings=preload("res://scripts/settings.gd")

func _ready():
    process_mode=PROCESS_MODE_ALWAYS
    focus_mode=FOCUS_NONE
    mouse_filter=MOUSE_FILTER_IGNORE
    add_theme_font_size_override("font_size",20)
    # Three digits fit, so the sheet does not jump.
    custom_minimum_size.x=146.
    # Offsets, unlike a position, change sides with the language, as the money does.
    offset_left=12.
    offset_top=4.

func _process(_dt):
    visible=Settings.values.meter
    if visible:text="FPS  %d"%Engine.get_frames_per_second()
