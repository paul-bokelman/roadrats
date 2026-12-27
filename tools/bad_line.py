#!/usr/bin/env python3
"""A bad internet line for the net tests: passes UDP packets on late, unevenly, and loses some.
bad_line.py <listen port> <host's port> [delay ms, one way] [jitter ms] [loss %]"""
import heapq, random, select, socket, sys, time

listen, target = int(sys.argv[1]), int(sys.argv[2])
delay, jitter, loss = (float(a) for a in (sys.argv[3:6] + ["100", "20", "5"][len(sys.argv) - 3:]))
random.seed(1)
front = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
front.bind(("127.0.0.1", listen))
guests, waiting, count = {}, [], 0          # guest's address -> the socket that speaks for them to the host


def later(sock, data, to):
    global count
    if random.random() * 100 >= loss:
        count += 1
        heapq.heappush(waiting, (time.monotonic() + (delay + random.uniform(0, jitter)) / 1000, count, sock, data, to))


while True:
    pause = max(0.0, waiting[0][0] - time.monotonic()) if waiting else 0.5
    for sock in select.select([front, *guests.values()], [], [], pause)[0]:
        try:
            data, sender = sock.recvfrom(65536)
        except OSError:
            continue
        if sock is front:
            if sender not in guests:
                guests[sender] = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
                guests[sender].bind(("127.0.0.1", 0))
            later(guests[sender], data, ("127.0.0.1", target))
        else:
            later(front, data, next(guest for guest, own in guests.items() if own is sock))
    while waiting and waiting[0][0] <= time.monotonic():
        _, _, sock, data, to = heapq.heappop(waiting)
        sock.sendto(data, to)
