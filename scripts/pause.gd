extends Control
# The menu on Esc: the game stands still under it, only the music goes on. The keys and the settings are sheets of their own over it.
const Paper=preload("res://scripts/paper_button.gd")
const Saves=preload("res://scripts/saves.gd")
const SURE="Точно выйти?"
const LOST="Сохранить игру не удалось.\nПроверьте, есть ли место на диске"
var controls=preload("res://scripts/controls.gd").new()
var options=preload("res://scripts/options.gd").new()
var shade=ColorRect.new()
var row=VBoxContainer.new()
var note=Label.new()
var buttons=[]
# Opening this menu saves the game. If that failed, leaving asks a second time.
var kept=true
# The button that opened a sheet gets the focus back.
var last

func _ready():
    process_mode=PROCESS_MODE_ALWAYS
    set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    mouse_filter=MOUSE_FILTER_IGNORE
    shade.color=Color("3a2018",.55)
    add_child(shade)
    shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    row.add_theme_constant_override("separation",22)
    row.custom_minimum_size.x=360.
    add_child(row)
    row.set_anchors_and_offsets_preset(PRESET_CENTER)
    row.grow_horizontal=GROW_DIRECTION_BOTH
    row.grow_vertical=GROW_DIRECTION_BOTH
    for b in [["Продолжить",toggle],["Настройки",options.show],["Клавиши",controls.show],["В главное меню",home],["Выйти из игры",leave]]:
        var sheet=Paper.new()
        sheet.text=b[0]
        sheet.add_theme_font_size_override("font_size",36)
        sheet.add_theme_color_override("font_focus_color",Color("ae3924"))
        sheet.pressed.connect(b[1])
        row.add_child(sheet)
        buttons.append(sheet)
    note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    note.add_theme_font_size_override("font_size",26)
    note.add_theme_color_override("font_color",Color("fff0c8"))
    row.add_child(note)
    for sheet in [controls,options]:
        add_child(sheet)
        sheet.visibility_changed.connect(cover)
    open(false)

func open(on):
    shade.visible=on
    row.visible=on
    if on:buttons[0].grab_focus()

func toggle():
    var on=not shade.visible
    get_node("../..").sound.cue("Away")
    if on:
        kept=Saves.write(get_node("../.."))
        note.text="Игра сохранена" if kept else LOST
        buttons[3].text="В главное меню"
        buttons[4].text="Выйти из игры"
    open(on)
    get_tree().paused=on
    get_node("../..").hints.get_parent().visible=not on
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED

# The opening menu shows the settings without the rest of this menu.
func cover():
    if not shade.visible:return
    var free=not controls.visible and not options.visible
    if not free:last=get_viewport().gui_get_focus_owner()
    row.visible=free
    if free and last:last.grab_focus()

# Whether the player may go: the game is saved, or this is the second press.
func sure(button):
    if kept or button.text==SURE:return true
    button.text=SURE
    return false

func leave():
    if sure(buttons[4]):get_tree().quit()

# The farm loads again from the file, under the opening menu.
func home():
    if not sure(buttons[3]):return
    get_tree().paused=false
    get_tree().reload_current_scene()

func _input(event):
    if not shade.visible or controls.visible or options.visible:return
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_ESCAPE:
        get_viewport().set_input_as_handled()
        toggle()
