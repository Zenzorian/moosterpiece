# Paint the postcards of the father into art/, one for each letter, the envelope of the art school and the labels of the milk.
#   python3 render.py [rotterdam gdansk marseille lisboa lighthouse envelope labels]          needs Chrome or Edge
import base64,os,shutil,subprocess,sys,tempfile
from pathlib import Path
HERE=Path(__file__).resolve().parent
ART=HERE.parent.parent/"art"
BROWSER=next((b for b in [shutil.which("google-chrome"),shutil.which("chromium"),"/Applications/Google Chrome.app/Contents/MacOS/Google Chrome",r"C:\Program Files\Google\Chrome\Application\chrome.exe",r"C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe"] if b and os.path.exists(b)),None)
CARDS=["rotterdam","gdansk","marseille","lisboa","lighthouse","envelope","labels"]

def write(what):
    profile=tempfile.mkdtemp()
    page=subprocess.run([BROWSER,"--headless=new","--disable-gpu","--no-first-run","--allow-file-access-from-files","--user-data-dir="+profile,"--virtual-time-budget=100000","--dump-dom",HERE.joinpath("index.html").as_uri()+"?data#"+what],capture_output=True,timeout=170).stdout.decode()
    shutil.rmtree(profile,ignore_errors=True)
    start=page.index("data:image/webp;base64,")+23
    (ART/("Labels.webp" if what=="labels" else f"Postcard{what.capitalize()}.webp")).write_bytes(base64.b64decode(page[start:page.index("<",start)]))

if __name__=="__main__":
    if not BROWSER:sys.exit("No Chrome or Edge")
    for what in sys.argv[1:] or CARDS:write(what)
