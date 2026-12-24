"""ScreenCaptureKit capture of one corner of the game's window, for bonhomme_haptics.py. macOS 13 or later.

UNTESTED: written for pyobjc (pip install pyobjc-framework-ScreenCaptureKit pyobjc-framework-Quartz
pyobjc-framework-CoreMedia pyobjc-framework-libdispatch) and not yet run on a Mac. If a call name is off, the error
names it; the decoder and the rest do not depend on this file.

It captures only a 96 x 96 point rectangle at the window's top-left corner (where Haptics.lua paints), at the frame
rate asked, without the cursor, and hands the two sampled pixels of each frame to feed(marker_rgb, code_rgb).
It reads pixels and nothing else: no input is sent, no other window is captured.
"""
import sys
import time

import objc
import CoreMedia
import Quartz
import ScreenCaptureKit as SCK
from Foundation import NSObject, NSRunLoop, NSDate
import dispatch

import decoder

CORNER = 96                 # points
BGRA = 1111970369           # kCVPixelFormatType_32BGRA ('BGRA')
# where the squares are, and when to look for them again: decoder.Tracker (pure Python, tested without a Mac)


def _wait(box, timeout=10.0):
    end = time.monotonic() + timeout
    while not box and time.monotonic() < end:
        NSRunLoop.currentRunLoop().runUntilDate_(NSDate.dateWithTimeIntervalSinceNow_(0.05))
    return box


def find_window(app_name):
    box = []
    SCK.SCShareableContent.getShareableContentWithCompletionHandler_(lambda content, err: box.append((content, err)))
    if not _wait(box):
        raise RuntimeError('no answer from ScreenCaptureKit (is Screen Recording allowed for this app?)')
    content, err = box[0]
    if err is not None or content is None:
        raise RuntimeError('ScreenCaptureKit refused: %s. Allow Screen Recording for the app running this, then start it again.' % err)
    wins = [w for w in content.windows()
            if w.owningApplication() is not None and w.owningApplication().applicationName() == app_name and w.isOnScreen()]
    if not wins:
        raise RuntimeError('no window of "%s" on screen' % app_name)
    return max(wins, key=lambda w: w.frame().size.width * w.frame().size.height)


class Output(NSObject):
    def initWithFeed_scale_(self, feed, scale):
        self = objc.super(Output, self).init()
        if self is None:
            return None
        self.feed, self.scale, self.track = feed, scale, decoder.Tracker()
        return self

    def stream_didOutputSampleBuffer_ofType_(self, stream, sbuf, kind):
        if kind != SCK.SCStreamOutputTypeScreen:
            return
        pb = CoreMedia.CMSampleBufferGetImageBuffer(sbuf)
        if pb is None:              # an idle frame (nothing changed): the last reading still holds
            return
        Quartz.CVPixelBufferLockBaseAddress(pb, 1)
        try:
            w, h = Quartz.CVPixelBufferGetWidth(pb), Quartz.CVPixelBufferGetHeight(pb)
            bpr = Quartz.CVPixelBufferGetBytesPerRow(pb)
            raw = Quartz.CVPixelBufferGetBaseAddress(pb).as_buffer(bpr * h)

            def get(x, y):
                i = y * bpr + x * 4
                return raw[i + 2], raw[i + 1], raw[i]          # BGRA -> RGB

            got = self.track.read(get, w, h, time.monotonic())
            if got is not None:
                self.feed(*got)
        finally:
            Quartz.CVPixelBufferUnlockBaseAddress(pb, 1)


def run(app_name, fps, feed):
    win = find_window(app_name)
    scale = 2                                                  # Retina; a 1x display reads the same, just more pixels
    filt = SCK.SCContentFilter.alloc().initWithDesktopIndependentWindow_(win)
    cfg = SCK.SCStreamConfiguration.alloc().init()
    cfg.setSourceRect_(Quartz.CGRectMake(0, 0, CORNER, CORNER))
    cfg.setWidth_(CORNER * scale)
    cfg.setHeight_(CORNER * scale)
    cfg.setMinimumFrameInterval_(CoreMedia.CMTimeMake(1, max(1, fps)))
    cfg.setPixelFormat_(BGRA)
    cfg.setShowsCursor_(False)
    cfg.setQueueDepth_(3)
    out = Output.alloc().initWithFeed_scale_(feed, scale)
    stream = SCK.SCStream.alloc().initWithFilter_configuration_delegate_(filt, cfg, None)
    queue = dispatch.dispatch_queue_create(b'bonhomme.haptics', None)
    ok, err = stream.addStreamOutput_type_sampleHandlerQueue_error_(out, SCK.SCStreamOutputTypeScreen, queue, None)
    if not ok:
        raise RuntimeError('could not add the output: %s' % err)
    started = []
    stream.startCaptureWithCompletionHandler_(lambda e: started.append(e))
    _wait(started)
    if started and started[0] is not None:
        raise RuntimeError('capture did not start: %s' % started[0])
    try:
        while True:
            NSRunLoop.currentRunLoop().runUntilDate_(NSDate.dateWithTimeIntervalSinceNow_(0.5))
    except KeyboardInterrupt:
        stream.stopCaptureWithCompletionHandler_(lambda e: None)
        print('\nstopped')
    return 0
