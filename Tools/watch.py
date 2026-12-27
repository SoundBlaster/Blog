"""Optional foreground watcher. Each rebuild runs the same TB5 preflight as ./blog serve."""
import subprocess
import time
from pathlib import Path

def state():
    files = [Path("Package.swift"), Path("Tools/live.js")]
    for root in ("Sources", "Content", "Public", "Preview"):
        files.extend(Path(root).rglob("*"))
    return {f:f.stat().st_mtime_ns for f in files if f.is_file() and not f.name.startswith(".")}

print("Слежу за изменениями. Ctrl+C завершит наблюдение и оставит Nginx запущенным.",flush=True)
try:
    previous = state()
    while True:
        time.sleep(1)
        current = state()
        if current != previous:
            previous = current
            subprocess.run(["./blog", "build", "--preview"],check=False)
except KeyboardInterrupt:
    pass
