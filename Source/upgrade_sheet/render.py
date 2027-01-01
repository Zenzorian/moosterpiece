# Paint the upgrade sheet for the game into art/: the sheet with every skill in each of the four states, the map of the cells, the coin
# and the three empty pails of the gauges.
#   python3 render.py          needs Pillow and Chrome or Edge
import base64,io,os,shutil,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path
from PIL import Image
HERE=Path(__file__).resolve().parent
ART=HERE.parent.parent/"art"
BROWSER=next((b for b in [shutil.which("google-chrome"),shutil.which("chromium"),"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",r"C:\Program Files\Google\Chrome\Application\chrome.exe",r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"] if b and os.path.exists(b)),None)
SIZE=(2560,1440)
PLAIN={"coin":"SkillCoin.png","milk":"PailMilk.png","water":"PailWater.png","feed":"PailFeed.png"}

def paint(what):
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        page=subprocess.run([BROWSER,"--headless=new","--disable-gpu","--no-first-run","--allow-file-access-from-files","--user-data-dir="+profile,"--virtual-time-budget=100000","--dump-dom",HERE.joinpath("index.html").as_uri()+"?data#"+what],capture_output=True,timeout=170).stdout.decode()
    start=page.index("data:image/png;base64,")+22
    return Image.open(io.BytesIO(base64.b64decode(page[start:page.index("<",start)])))

def write(what):
    im=paint(what)
    if what=="cells":im.convert("RGB").save(ART/"SkillCells.png")
    elif what in PLAIN:im.save(ART/PLAIN[what])
    else:im.convert("RGB").resize(SIZE,Image.LANCZOS).save(ART/f"SkillSheet{what}.webp",quality=90,method=6)

if __name__=="__main__":
    if not BROWSER:sys.exit("No Chrome or Edge")
    # Two at a time: every picture is a full canvas in software.
    with ThreadPoolExecutor(2) as pool:list(pool.map(write,sys.argv[1:] or ["0","1","2","3","cells",*PLAIN]))
