#!/usr/bin/env python3
"""bonhomme_haptics: read BonhommeHUD's haptics squares from the game's window and buzz the mouse.

PROTOTYPE, 14 Dec 2026. Not yet run on a Mac or with an MX Master 4: see README.md, "What is untested".

The chain:  Haptics.lua paints a colour  ->  this program sees it (ScreenCaptureKit, 60 frames a second, only a
96 x 96 point corner of the game's window)  ->  decoder.py names the event  ->  a sink acts on it:
  log   print the event with its time (the default: no mouse, no plugin needed)
  udp   send "bhud:<event>" to 127.0.0.1:47474, where the Logi Options+ plugin in logi-plugin/ raises a haptic event

WHAT THIS PROGRAM NEVER DOES: it sends no key, no click and no mouse movement to anything, the game included. It does
not read the game's memory or files. It reads pixels of one window, which macOS allows only after you grant Screen
Recording to the app that runs it (System Settings, Privacy & Security, Screen & System Audio Recording).

usage:
  python3 bonhomme_haptics.py --selftest          # no Mac APIs: decoder and sinks on made-up frames
  python3 bonhomme_haptics.py                     # watch the game, print events (log sink)
  python3 bonhomme_haptics.py --sink udp          # watch the game, buzz through the Logi plugin
  options: --app "World of Warcraft"  --fps 60  --port 47474  --quiet-ui (drop magenta tooltip events)
Stop it with Ctrl-C. Nothing it does outlives it.
"""
import argparse
import os
import socket
import sys
import time

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decoder  # noqa: E402

PORT = 47474
MIN_GAP = {'ui': 0.10}          # seconds between two buzzes of one event; anything not named: DEFAULT_GAP
DEFAULT_GAP = 0.08
MAX_PER_SECOND = 8              # a ceiling, whatever the game sends


class LogSink:
    def __init__(self, out=sys.stdout):
        self.out = out
        self.t0 = time.monotonic()

    def send(self, event):
        self.out.write('%8.3f  %s\n' % (time.monotonic() - self.t0, event))
        self.out.flush()


class UdpSink:
    """One datagram per event to the Logi plugin on this Mac only (127.0.0.1)."""

    def __init__(self, port=PORT):
        self.addr = ('127.0.0.1', port)
        self.sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)

    def send(self, event):
        try:
            self.sock.sendto(('bhud:%s' % event).encode('ascii'), self.addr)
        except OSError as e:      # the plugin is not running: say so once in a while, never stop
            sys.stderr.write('udp: %s\n' % e)


class Bridge:
    """Decoder plus rate limits; feed() takes one captured frame's two samples."""

    def __init__(self, sink, drop=(), clock=time.monotonic):
        self.dec = decoder.Decoder()
        self.sink, self.drop, self.clock = sink, set(drop), clock
        self.last, self.recent = {}, []

    def feed(self, marker_rgb, code_rgb):
        event = self.dec.feed(marker_rgb, code_rgb)
        if not event or event in self.drop:
            return None
        now = self.clock()
        if now - self.last.get(event, -1e9) < MIN_GAP.get(event, DEFAULT_GAP):
            return None
        self.recent = [t for t in self.recent if now - t < 1.0]
        if len(self.recent) >= MAX_PER_SECOND:
            return None
        self.last[event] = now
        self.recent.append(now)
        self.sink.send(event)
        return event


def selftest():
    n = decoder.selftest()
    sent = []

    class Keep:
        def send(self, e):
            sent.append(e)

    t = [0.0]
    b = Bridge(Keep(), drop=('ui',), clock=lambda: t[0])
    cyan, black = (0, 255, 255), (0, 0, 0)
    frames = [black, (255, 0, 0), black, (255, 0, 0), black, (255, 0, 255), black, (0, 0, 255)]   # 1/60 s apart
    for c in frames:
        b.feed(cyan, c)
        t[0] += 1 / 60
    assert sent == ['enemy', 'proc'], sent          # ui dropped; the second red came 33 ms after the first, inside 80 ms
    for _ in range(40):                              # a flood: at most 8 a second get through
        b.feed(cyan, black); t[0] += 0.02
        b.feed(cyan, (255, 255, 0)); t[0] += 0.02
    assert len([e for e in sent if e == 'ally']) <= MAX_PER_SECOND * 2, sent
    print('self-test: decoder %d frames, bridge %d events, rate limits hold' % (n, len(sent)))


def main(argv=None):
    p = argparse.ArgumentParser(description=__doc__.split('\n')[0])
    p.add_argument('--selftest', action='store_true')
    p.add_argument('--sink', choices=('log', 'udp'), default='log')
    p.add_argument('--port', type=int, default=PORT)
    p.add_argument('--app', default='World of Warcraft')
    p.add_argument('--fps', type=int, default=60)
    p.add_argument('--quiet-ui', action='store_true', help='drop the magenta tooltip events')
    a = p.parse_args(argv)
    if a.selftest:
        selftest()
        return 0
    if sys.platform != 'darwin':
        sys.stderr.write('this watches a Mac screen; on another system only --selftest runs\n')
        return 2
    import capture_mac       # imported here so --selftest needs no Mac
    sink = UdpSink(a.port) if a.sink == 'udp' else LogSink()
    bridge = Bridge(sink, drop=('ui',) if a.quiet_ui else ())
    print('watching "%s" at %d frames a second, sink %s. Ctrl-C stops.' % (a.app, a.fps, a.sink))
    return capture_mac.run(a.app, a.fps, bridge.feed)


if __name__ == '__main__':
    sys.exit(main())
