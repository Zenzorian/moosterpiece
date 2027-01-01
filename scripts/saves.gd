extends RefCounted
# The saved game: one file, written every minute, in the morning, on Esc and when the window closes, and read when the farm loads.
# The player comes back on the bench with empty hands and the pails in their places. What starts again by itself within seconds is
# not kept: the brushes, the cups, the way of the milk pail, the damp soil of the beds.
const VERSION=1
const EVERY=60.
# What is kept as it stands, by node. A field that an older file lacks stays as in a new game. A new per-cow array of the herd that
# cannot start anew belongs here too.
const KEEP={
    ".":["money","due","day","show_hints","retired","noon_deed","bloom","learned","rounds"],
    "Herd":["phase","distance","walk","attention","timer","clear","steps","amble","still","stall","spot","wander","ahead","trips","done","went",
        "held","clock","given","last","due","lap","noon","day_over"],
    "Milking":["dirt","milk","soil","ways","clock","pail","cloth"],
    "Painter":["paints","works","sketch"],
    "Feeding":["tubs","scoops"],
    "Story":["answers","letters","wrote","opened","choices","noons","said","over","home","last"],
}
# "" keeps nothing: the tests.
static var path=""
# The menu has asked for a new game: the farm loads without the file, which stays until the first writing.
static var anew=false
# Where a file went that could not be read.
static var broken=""

# Everything that is kept, without the objects of the engine.
static func collect(game):
    var d={skills=game.upgrades.level.keys().filter(func(k):return game.upgrades.level[k]>0),contents=game.contents,murk=game.murk}
    d.routes=game.herd.route.map(func(c):return range(c.point_count).map(func(i):return [c.get_point_position(i),c.get_point_in(i),c.get_point_out(i)]) if c else [])
    for n in KEEP:
        d[n]={}
        for k in KEEP[n]:d[n][k]=game.get_node(n).get(k)
    return d

static func sum(bytes):
    return Marshalls.raw_to_base64(bytes).md5_text()

# Writes a file by a function, the old one stays until the new one is complete. Returns whether it is.
static func swap(to,fill):
    var file=FileAccess.open(to+".new",FileAccess.WRITE)
    var kept=file!=null and fill.call(file)
    # What is written waits in memory: a full disk shows only in the size of the closed file.
    var size=file.get_position() if file else 0
    if file:file.close()
    return kept and FileAccess.get_size(to+".new")==size and DirAccess.rename_absolute(to+".new",to)==OK

# Returns whether the game is safe on the disk, the pictures of painter.gd too.
static func write(game):
    # Nothing is played yet under the opening menu.
    if not path or game.herd.grazing_only:return true
    # She signs: the file stays as it was before that, see finale.gd.
    if game.father.signing:return game.pause.kept
    var pictures=game.painter.keep()
    var raw=var_to_bytes(collect(game))
    var small=raw.compress(FileAccess.COMPRESSION_ZSTD)
    var kept=swap(path,func(file):return file.store_var([VERSION,sum(small),raw.size(),small]))
    if kept:game.painter.sweep()
    if not kept or not pictures:push_warning("The game is not saved: "+path)
    return kept and pictures

# The last complete file, or null. On Windows a crash between two steps of the renaming leaves only the new one.
static func read():
    var found=false
    for name in [path,path+".new"]:
        if not path or not FileAccess.file_exists(name):continue
        found=true
        var file=FileAccess.open(name,FileAccess.READ)
        var d=file.get_var() if file else null
        if d is Array and d.size()==4 and d[0]==VERSION and d[1]==sum(d[3]):return bytes_to_var(d[3].decompress(d[2],FileAccess.COMPRESSION_ZSTD))
    if found and DirAccess.rename_absolute(path,path+".broken")==OK:broken=path+".broken"
    return null

# The farm as it was, on top of a new one.
static func fill(game,d):
    var herd=game.herd
    for k in d.skills:if k in game.upgrades.level:game.upgrades.level[k]=1
    game.upgrades.apply()
    for n in KEEP:
        for k in KEEP[n]:if d.get(n,{}).has(k):game.get_node(n).set(k,d[n][k])
    # What a cow gives follows from the feed. In a file from before it she may hold more than that.
    game.milking.quota=game.feeding.litres()/4.
    for m in game.milking.milk:for q in 4:m[q]=minf(m[q],game.milking.quota)
    for j in d.routes.size():
        if d.routes[j].is_empty():continue
        herd.route[j]=herd.way([])
        for p in d.routes[j]:herd.route[j].add_point(p[0],p[1],p[2])
    # The hooves come along to where the cows are now, as if they had stood there for long.
    var still=herd.still
    herd.still=still.map(func(_t):return 9.)
    herd.pose(herd.clock)
    herd.still=still
    game.milking.stale.fill(true)
    game.set_level(d.contents)
    if d.murk>0.:game.cloud(d.murk)
    if game.retired:
        herd.retire()
        game.player.seat.global_transform=preload("res://scripts/stool.gd").PLACES[game.story.choices.get("stool","farm")][0]
        game.machines.build()
    # Whoever has played a day without the arrows knows the way.
    if not d["."].has("rounds") and game.day>1:game.rounds.fill(game.guide.ROUNDS)
    # A day of three rounds, saved in the pause after the first one: now this is noon.
    if not d.Herd.has("noon"):herd.noon=herd.lap==1 and herd.served()
    # From a summer without letters: the kinds of care that are bought need no letter any more.
    if not d.has("Story"):
        game.story.opened=game.upgrades.count(game.upgrades.CARE.slice(1))
        # The stool in the corner was no choice then, but there it is.
        if game.retired:game.story.choices.stool="farm"
    # Saved while the night fell. A letter that is not answered yet comes again, and so does the supper with the father: the herd ends
    # the day anew as soon as the game goes on.
    if herd.day_over and (game.story.post() or game.day==game.story.home):herd.day_over=false
    if herd.day_over:
        game.story.wake()
        game.painter.turn_in()
    game.painter.hang_all()
    game.father.show_picture()
    # The sun goes straight to its place.
    game.daylight_cycle.day=0
    game.daylight_cycle.update(0.)
