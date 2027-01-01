import os
import pathlib
import sys
import time

root = pathlib.Path(os.environ["INSERTION_DIRECTORY"])


def record(text):
    with (root / "journal").open("a") as journal:
        journal.write(f"pinentry {os.getpid()} {text}\n")


def take_reply(request):
    path = root / f"reply-{request}"
    while not path.exists():
        time.sleep(0.02)
    reply = path.read_text()
    path.unlink()
    return reply


print("OK ready", flush=True)
for line in sys.stdin:
    request = line.rstrip("\n")
    if request.startswith(("SETDESC", "GETPIN", "CONFIRM", "MESSAGE")):
        record(request)
    if request in ("GETPIN", "CONFIRM"):
        print(take_reply(request), flush=True)
    else:
        print("OK", flush=True)
    if request == "BYE":
        break
