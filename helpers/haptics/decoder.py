"""Decode BonhommeHUD's haptics signal squares (addons/BonhommeHUD/Haptics.lua) from screen pixels.

Pure Python, no Mac needed: the capture (capture_mac.py) hands this module RGB pixels, and this module says which
event, if any, just started. Kept apart so it can be tested anywhere (tests/test_bonhommehud_haptics.py runs it
against the codes the Lua file defines).

The signal, as Haptics.lua draws it in the top-left corner of the game's screen:
  [ MARKER ][ CODE ]   two squares side by side, each 2 to 16 physical pixels
  MARKER  cyan (0, 255, 255) while the module is on; absent means "no signal here" (module off, UI hidden, loading)
  CODE    black when idle; for ~0.1 s one of the colours below, all-or-nothing per channel
An event is a change of the code to a non-black colour (black -> red, or yellow replacing green). The game puts black
between two pulses of the same colour, so a held colour is never read twice.
"""

CODES = {                 # (r, g, b) bits -> event name; must match CODES in Haptics.lua (the test checks it)
    (1, 0, 0): 'enemy',
    (0, 1, 0): 'friend',
    (1, 0, 1): 'ui',
    (1, 1, 0): 'ally',
    (0, 0, 1): 'proc',
    (1, 1, 1): 'test',
}
MARKER = (0, 1, 1)
HI, LO = 160, 95          # a channel above HI is 1, under LO is 0, between is unreadable (a blend, an edge)


def bits(rgb):
    """(r, g, b) in 0..255 -> (0|1, 0|1, 0|1), or None when a channel is between LO and HI."""
    out = []
    for c in rgb[:3]:
        if c >= HI:
            out.append(1)
        elif c <= LO:
            out.append(0)
        else:
            return None
    return tuple(out)


def find_marker(get, width, height, limit=96):
    """Search the top-left limit x limit pixels for the marker. get(x, y) -> (r, g, b).
    Returns (x, y, side): the marker's top-left pixel and its side in pixels, or None.
    Windowed games put a title bar above the content, so the marker is searched for, not assumed at (0, 0)."""
    for y in range(min(limit, height)):
        for x in range(min(limit, width)):
            if bits(get(x, y)) == MARKER:
                side = 1
                while x + side < width and bits(get(x + side, y)) == MARKER:
                    side += 1
                if side >= 2 and fits((x, y, side), width, height):
                    return x, y, side
    return None


def fits(at, width, height):
    """True when both squares of a marker at (x, y, side) lie inside a width x height picture, so sample() can read
    them. A run of cyan pixels of the game itself at the picture's right or bottom edge is not a marker: the code
    square beside it would be outside the picture."""
    x, y, side = at
    return x >= 0 and y >= 0 and x + 2 * side <= width and y + side <= height


class Decoder:
    """Feed one sample per captured frame; returns the event name when a new one starts, else None."""

    def __init__(self):
        self.prev = None          # the code read on the last good frame, or None

    def feed(self, marker_rgb, code_rgb):
        if bits(marker_rgb) != MARKER:
            self.prev = None      # no signal: forget, so the first code after it counts
            return None
        b = bits(code_rgb)
        if b is None:
            return None           # mid-blend: wait for the next frame, keep prev
        if b == (0, 0, 0):
            self.prev = b
            return None
        event = CODES.get(b)
        if event is None:         # cyan in the code square is not a code
            return None
        fired = event if b != self.prev else None
        self.prev = b
        return fired


def sample(get, at):
    """The centre pixel of the marker and of the code square, from find_marker's (x, y, side)."""
    x, y, side = at
    c = side // 2
    return get(x + c, y + c), get(x + side + c, y + c)


RELOCATE_EVERY = 2.0      # seconds between two searches for the marker while none is found


class Tracker:
    """Where the squares are in the captured picture: found once, kept between frames, and looked for again as soon
    as what is read there stops looking like the squares. Pure Python so it is tested without a Mac; capture_mac.py
    hands it each frame."""

    def __init__(self, every=RELOCATE_EVERY):
        self.at, self.lost_at, self.every = None, None, every

    def read(self, get, width, height, now):
        """One captured frame -> (marker_rgb, code_rgb) for Decoder.feed, or None when this frame is left alone
        (no marker, and the last search was under `every` seconds ago)."""
        if self.at is not None and not fits(self.at, width, height):
            self.at, self.lost_at = None, None                 # the picture changed size: search again now
        if self.at is None:
            if self.lost_at is not None and now - self.lost_at < self.every:
                return None
            self.at = find_marker(get, width, height, limit=min(width, height))
            if self.at is None:
                self.lost_at = now
                return (0, 0, 0), (0, 0, 0)                     # no marker: the decoder resets
        m, c = sample(get, self.at)
        if bits(m) != MARKER or bits(c) == MARKER:
            # Moved or gone, or grown: after "/bhud haptics size 8" both remembered points lie inside the larger
            # marker, the marker still reads cyan and the code reads cyan for good. Cyan is never a code, so a cyan
            # code sample means the remembered size is stale. Search again on the next frame.
            self.at, self.lost_at = None, None
        return m, c


def selftest():
    d = Decoder()
    cyan, black, red, green, yellow = (0, 255, 255), (0, 0, 0), (255, 0, 0), (0, 255, 0), (255, 255, 0)
    seq = [(cyan, black, None), (cyan, red, 'enemy'), (cyan, red, None), (cyan, (128, 0, 0), None), (cyan, black, None),
           (cyan, red, 'enemy'), (cyan, yellow, 'ally'), ((0, 0, 0), green, None), (cyan, green, 'friend')]
    for m, c, want in seq:
        got = d.feed(m, c)
        assert got == want, (m, c, got, want)
    return len(seq)


if __name__ == '__main__':
    print('decoder self-test: %d frames ok' % selftest())
