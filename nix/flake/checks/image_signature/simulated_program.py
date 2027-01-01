import os
import pathlib
import signal
import sys
import time

root = pathlib.Path(os.environ["RACE_DIRECTORY"])
program = pathlib.Path(sys.argv[0]).name
arguments = sys.argv[1:]


def record(*words):
    with (root / "journal").open("a") as journal:
        journal.write(" ".join(words) + "\n")


def take_answer(machine, directory="answers"):
    path = root / directory / machine
    while not path.exists():
        time.sleep(0.02)
    answer = path.read_text().strip()
    path.unlink()
    return answer


def answer_agent():
    socket = pathlib.Path(arguments[arguments.index("--raw-socket") + 1])
    remote = socket.parent.parent.name == "gnupg-remote"
    machine = socket.parent.name if remote else "local"

    def close_window(received_signal, frame):
        record("closed", machine)
        sys.exit(1)

    for request in arguments:
        if request.startswith("GET_PASSPHRASE "):
            signal.signal(signal.SIGTERM, close_window)
            record("window", machine, *request.split()[3:])
            answer = take_answer(machine)
            print(answer if answer.startswith("ERR") else f"D {answer}\nOK")
        elif request.startswith("GET_CONFIRMATION "):
            signal.signal(signal.SIGTERM, close_window)
            record("insertion", machine, *request.split()[1:])
            print(take_answer(machine, "buttons"))
        elif request == "GETINFO version":
            if not (root / "cards" / machine).exists():
                sys.exit(2)
            print("D 2.4.9\nOK")
        elif request == "GETINFO scd_running":
            occupied = (root / "occupied" / machine).exists()
            print("OK" if occupied else "ERR 67109115 Not found <GPG Agent>")
        elif request == "SCD GETINFO card_list":
            for serial in (root / "cards" / machine).read_text().split():
                print(f"S SERIALNO D276000124010000000F{serial}0000")
            print("OK")
        elif request == "SCD KILLSCD":
            record("release", machine)
            (root / "occupied" / machine).unlink(missing_ok=True)
            print("OK")
        elif request.startswith("OPTION "):
            print("OK")


if program == "setpriv":
    words = [word for word in arguments if not word.startswith("--re")]
    if "--clear-groups" in words and os.geteuid() != 0:
        sys.exit("setpriv: setgroups failed: Operation not permitted")
    words = [word for word in words if word != "--clear-groups"]
    os.execvp(words[0], words)
elif program == "yubico-piv-tool":
    print("PIN tries left:\t2")
else:
    answer_agent()
