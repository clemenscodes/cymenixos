import socket
import struct
import sys
import time

EPOCH_DIFFERENCE = 2208988800
start_time = int(sys.argv[1]) + EPOCH_DIFFERENCE
start_uptime = time.monotonic()


def timestamp():
    seconds = start_time + time.monotonic() - start_uptime
    return struct.pack("!II", int(seconds), int(seconds % 1 * 2**32))


server = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
server.bind(("10.9.0.1", 123))
while True:
    request, client = server.recvfrom(512)
    arrival = timestamp()
    header = struct.pack("!BBbbII4s", 0x24, 1, request[2], -20, 0, 0, b"TEST")
    server.sendto(header + arrival + request[40:48] + arrival + timestamp(), client)
