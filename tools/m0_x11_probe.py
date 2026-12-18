#!/usr/bin/env python3
"""M0 helper: reports the X11 input (click) region of a window.

Godot's DisplayServer.window_set_mouse_passthrough() sets an XShape *input*
region on X11. This reads it back from the X server, so we know clicks really
pass through the empty parts of the strip.

Usage: m0_x11_probe.py <window-id> [x,y ...] [--sticky] [--skip-taskbar]
Points are in window pixels; each is reported as CLICKS or PASSES.
--sticky asks the window manager to show the window on every workspace
(_NET_WM_STATE_STICKY plus _NET_WM_DESKTOP = all), the way a pager would.
--skip-taskbar asks to leave the window out of the dock and Alt-Tab.
Godot can't do either itself; M0 uses them to check that GNOME accepts them.
"""
import ctypes
import ctypes.util
import sys

SHAPE_INPUT = 2


CLIENT_MESSAGE = 33
SUBSTRUCTURE_NOTIFY = 1 << 19
SUBSTRUCTURE_REDIRECT = 1 << 20
ALL_DESKTOPS = 0xFFFFFFFF


class XClientMessageEvent(ctypes.Structure):
    _fields_ = [
        ("type", ctypes.c_int),
        ("serial", ctypes.c_ulong),
        ("send_event", ctypes.c_int),
        ("display", ctypes.c_void_p),
        ("window", ctypes.c_ulong),
        ("message_type", ctypes.c_ulong),
        ("format", ctypes.c_int),
        ("data", ctypes.c_long * 5),
    ]


class XEvent(ctypes.Union):
    _fields_ = [("xclient", XClientMessageEvent), ("pad", ctypes.c_long * 24)]


def send_wm_message(x11, display, window, name, values):
    root = x11.XDefaultRootWindow(display)
    event = XEvent()
    event.xclient.type = CLIENT_MESSAGE
    event.xclient.send_event = 1
    event.xclient.display = display
    event.xclient.window = window
    event.xclient.message_type = x11.XInternAtom(display, name.encode(), 0)
    event.xclient.format = 32
    for i, v in enumerate(values):
        event.xclient.data[i] = v
    x11.XSendEvent(display, root, 0, SUBSTRUCTURE_NOTIFY | SUBSTRUCTURE_REDIRECT, ctypes.byref(event))


class XRectangle(ctypes.Structure):
    _fields_ = [
        ("x", ctypes.c_short),
        ("y", ctypes.c_short),
        ("width", ctypes.c_ushort),
        ("height", ctypes.c_ushort),
    ]


def main() -> int:
    if len(sys.argv) < 2:
        print(__doc__)
        return 2
    window = int(sys.argv[1], 0)
    flags = [a for a in sys.argv[2:] if a.startswith("--")]
    sticky = "--sticky" in flags
    skip_taskbar = "--skip-taskbar" in flags
    points = [tuple(int(v) for v in p.split(",")) for p in sys.argv[2:] if not p.startswith("--")]

    x11 = ctypes.CDLL(ctypes.util.find_library("X11") or "libX11.so.6")
    xext = ctypes.CDLL(ctypes.util.find_library("Xext") or "libXext.so.6")
    x11.XOpenDisplay.restype = ctypes.c_void_p
    x11.XOpenDisplay.argtypes = [ctypes.c_char_p]
    x11.XCloseDisplay.argtypes = [ctypes.c_void_p]
    x11.XFree.argtypes = [ctypes.c_void_p]
    x11.XDefaultRootWindow.restype = ctypes.c_ulong
    x11.XDefaultRootWindow.argtypes = [ctypes.c_void_p]
    x11.XInternAtom.restype = ctypes.c_ulong
    x11.XInternAtom.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_int]
    x11.XSendEvent.argtypes = [ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int, ctypes.c_long, ctypes.c_void_p]
    x11.XFlush.argtypes = [ctypes.c_void_p]
    xext.XShapeGetRectangles.restype = ctypes.POINTER(XRectangle)
    xext.XShapeGetRectangles.argtypes = [
        ctypes.c_void_p, ctypes.c_ulong, ctypes.c_int,
        ctypes.POINTER(ctypes.c_int), ctypes.POINTER(ctypes.c_int),
    ]

    display = x11.XOpenDisplay(None)
    if not display:
        print("input_region error=cannot-open-display")
        return 1
    if sticky:
        sticky_atom = x11.XInternAtom(display, b"_NET_WM_STATE_STICKY", 0)
        send_wm_message(x11, display, window, "_NET_WM_STATE", [1, sticky_atom, 0, 2, 0])
        send_wm_message(x11, display, window, "_NET_WM_DESKTOP", [ALL_DESKTOPS, 2, 0, 0, 0])
        x11.XFlush(display)
        print("sticky requested")
    if skip_taskbar:
        taskbar = x11.XInternAtom(display, b"_NET_WM_STATE_SKIP_TASKBAR", 0)
        pager = x11.XInternAtom(display, b"_NET_WM_STATE_SKIP_PAGER", 0)
        send_wm_message(x11, display, window, "_NET_WM_STATE", [1, taskbar, pager, 2, 0])
        x11.XFlush(display)
        print("skip-taskbar requested")
    count = ctypes.c_int(0)
    ordering = ctypes.c_int(0)
    rects_ptr = xext.XShapeGetRectangles(display, window, SHAPE_INPUT, ctypes.byref(count), ctypes.byref(ordering))
    rects = [(rects_ptr[i].x, rects_ptr[i].y, rects_ptr[i].width, rects_ptr[i].height) for i in range(count.value)]
    if rects_ptr:
        x11.XFree(rects_ptr)
    x11.XCloseDisplay(display)

    area = sum(w * h for _, _, w, h in rects)
    if rects:
        x0 = min(x for x, _, _, _ in rects)
        y0 = min(y for _, y, _, _ in rects)
        x1 = max(x + w for x, _, w, _ in rects)
        y1 = max(y + h for _, y, _, h in rects)
        print(f"input_region rectangles={len(rects)} area_px={area} bounds={x0},{y0}..{x1},{y1}")
    else:
        print("input_region rectangles=0 (no clicks reach the window)")
    for px, py in points:
        inside = any(x <= px < x + w and y <= py < y + h for x, y, w, h in rects)
        print(f"point {px},{py} {'CLICKS' if inside else 'PASSES'}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
