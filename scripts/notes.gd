extends HFlowContainer
# Short texts over the game, each on a sheet of its own from the paper of the buttons. A new line or five spaces begin another sheet.
const STEP=24.
var text="":
    set(value):
        if value==text:return
        text=value
        var parts=value.replace("     ","\n").split("\n",false)
        for i in maxi(parts.size(),get_child_count()):
            if i==get_child_count():
                var fresh=preload("res://scripts/paper_button.gd").new()
                fresh.focus_mode=Control.FOCUS_NONE
                fresh.mouse_filter=Control.MOUSE_FILTER_IGNORE
                add_child(fresh)
            var sheet=get_child(i)
            sheet.visible=i<parts.size()
            if not sheet.visible:continue
            sheet.text=parts[i].strip_edges()
            # Widths go in steps, so a running counter does not shake its neighbours.
            sheet.custom_minimum_size.x=ceilf(sheet.get_minimum_size().x/STEP)*STEP

func _init():
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_theme_constant_override("h_separation",12)
    add_theme_constant_override("v_separation",10)
