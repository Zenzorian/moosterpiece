extends HFlowContainer
# Short texts over the game, each on a sheet of its own from the paper of the buttons. A new line or five spaces begin another sheet.
# The sheets translate their texts themselves, only a text with a number in it comes translated.
# A sheet that begins with one of the MARKS of scripts/bindings.gd and three spaces shows the key of that action as a drawing.
const Bindings=preload("res://scripts/bindings.gd")
const STEP=24.
var stamp=0
# The key of the sheet that begins with this gets a red ring. Set it before the text.
var due="":
    set(value):
        if value!=due:stamp=-1
        due=value
var text="":
    set(value):
        if value==text and stamp==Bindings.stamp:return
        text=value
        stamp=Bindings.stamp
        var parts=value.replace("     ","\n").split("\n",false)
        var were=get_children().filter(func(c):return c.visible).size()
        if parts.size()>were and is_visible_in_tree():get_tree().call_group("cues","cue","Slip")
        for i in maxi(parts.size(),get_child_count()):
            if i==get_child_count():
                var fresh=preload("res://scripts/paper_button.gd").new()
                fresh.focus_mode=Control.FOCUS_NONE
                fresh.mouse_filter=Control.MOUSE_FILTER_IGNORE
                add_child(fresh)
            var sheet=get_child(i)
            sheet.visible=i<parts.size()
            if not sheet.visible:continue
            var bits=parts[i].strip_edges().split("   ",true,1)
            var keyed=bits.size()>1 and bits[0] in Bindings.MARKS
            sheet.key=Bindings.key(Bindings.MARKS[bits[0]]) if keyed else ""
            sheet.text=bits[1] if keyed else parts[i].strip_edges()
            sheet.due=due!="" and parts[i].strip_edges().begins_with(due)
            sheet.custom_minimum_size.x=0.
            if keyed:continue
            # Widths go in steps, so a running counter does not shake its neighbours.
            sheet.custom_minimum_size.x=ceilf(sheet.get_minimum_size().x/STEP)*STEP

# The widths belong to the old language.
func _notification(what):
    if what==NOTIFICATION_TRANSLATION_CHANGED:stamp=-1

func _init():
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_theme_constant_override("h_separation",12)
    add_theme_constant_override("v_separation",10)
