extends SceneTree
# --resolution 1440x810 -s res://tests/language_views.gd -- [folder]
# The languages Marck Script has no letters for: the menu, the settings, the hints with the pails and the sheet of the skills. The pictures go to
# previews/language, or to the folder in it.
const Settings=preload("res://scripts/settings.gd")
var folder="res://previews/language/"
func _initialize():
    run.call_deferred()

func save(label):
    for i in 40:await process_frame
    root.get_texture().get_image().save_png(folder+label+".png")

func run():
    for a in OS.get_cmdline_user_args():folder+=a+"/"
    DirAccess.make_dir_recursive_absolute(folder)
    var farm=load("res://menu.tscn").instantiate()
    root.add_child(farm)
    for i in 3:await process_frame
    var menu=farm.get_node("Opening/Menu")
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    for code in ["zh_CN","hi","ar"]:
        Settings.put("language",code)
        await save(code+"_menu")
        menu.settings()
        await save(code+"_settings")
        farm.pause.options.hide()
    farm.free()
    farm=load("res://farm.tscn").instantiate()
    root.add_child(farm)
    farm.player.set_process_unhandled_input(false)
    await process_frame
    farm.set_process(false)
    for code in ["zh_CN","hi","ar"]:
        Settings.put("language",code)
        farm._process(0.)
        farm.hints.text="ЛКМ   Доить: держать     E   Встать     "+tr("Осталось %s л")%farm.tenth(4.5)
        await save(code+"_hints")
        # The hints and the money lie over the sheet otherwise.
        farm.hints.get_parent().hide()
        farm.upgrades.menu.show()
        farm.upgrades.menu.refresh()
        await save(code+"_skills")
        farm.upgrades.menu.hide()
        farm.hints.get_parent().show()
    quit()
