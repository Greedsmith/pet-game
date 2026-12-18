/*
 * Mytho's Nest: Linux/X11 window helper (a GDExtension written in plain C).
 *
 * Godot can't ask the window manager for three things the strip needs
 * (technical design §7.3, found in M0 on GNOME):
 *   - show on every workspace       (_NET_WM_STATE_STICKY, _NET_WM_DESKTOP = all)
 *   - stay out of the dock/Alt-Tab  (_NET_WM_STATE_SKIP_TASKBAR, _SKIP_PAGER)
 *   - never take keyboard focus     (ICCCM WM_HINTS input = False; Godot sets
 *                                    no WM_HINTS, which X11 reads as "True")
 *
 * It also makes "kill", logout and Ctrl+C save first: once the strip is found,
 * SIGTERM, SIGHUP and SIGINT become a normal close request (WM_DELETE_WINDOW),
 * which the game answers by saving and quitting. A second signal, or no exit
 * within QUIT_GRACE_MS, ends the game the default way.
 *
 * It registers no classes. When the game starts, a background thread opens its
 * own X connection, waits for this process's strip window (title exactly
 * STRIP_TITLE, plus Godot's " (DEBUG)" suffix; the Journal window has its own
 * title and is left alone), sends the requests, then sleeps until a signal
 * arrives. It does nothing headless, in the editor, with --windowed, or when
 * there's no X display (native Wayland runs simply never find a window).
 * libX11 is loaded with dlopen, so the game still starts where it's missing.
 * Set MYTHOS_X11_DEBUG=1 to print what it does.
 *
 * Build: tools/build_native.sh (gcc only; the GDExtension header comes from
 * the Godot binary itself).
 */
#include <dlfcn.h>
#include <errno.h>
#include <signal.h>
#include <stdarg.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>

#include <X11/Xlib.h>
#include <X11/Xutil.h>

#include "gdextension_interface.h"

#define STRIP_TITLE "Mytho's Nest"
/* Godot appends this when the game runs from the editor binary (debug builds). */
#define STRIP_TITLE_DEBUG "Mytho's Nest (DEBUG)"
#define POLL_MS 100
#define GIVE_UP_MS 20000
#define SEARCH_DEPTH 3
#define SOURCE_PAGER 2 /* "direct user action", as tested in M0 */
#define NET_WM_STATE_ADD 1
#define ALL_DESKTOPS 0xFFFFFFFFul
#define QUIT_GRACE_MS 5000

typedef struct {
	__typeof__(&XOpenDisplay) open_display;
	__typeof__(&XCloseDisplay) close_display;
	__typeof__(&XDefaultRootWindow) default_root;
	__typeof__(&XInternAtom) intern_atom;
	__typeof__(&XQueryTree) query_tree;
	__typeof__(&XFree) free;
	__typeof__(&XGetWindowProperty) get_property;
	__typeof__(&XGetWindowAttributes) get_attributes;
	__typeof__(&XFetchName) fetch_name;
	__typeof__(&XSendEvent) send_event;
	__typeof__(&XGetWMHints) get_wm_hints;
	__typeof__(&XSetWMHints) set_wm_hints;
	__typeof__(&XAllocWMHints) alloc_wm_hints;
	__typeof__(&XFlush) flush;
	__typeof__(&XSetErrorHandler) set_error_handler;
} X11Api;

static X11Api x;
static void *libx11 = NULL;

static void debug(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
static void debug(const char *fmt, ...) {
	const char *on = getenv("MYTHOS_X11_DEBUG");
	if (!on || on[0] != '1') {
		return;
	}
	va_list args;
	va_start(args, fmt);
	fputs("MythosX11 debug: ", stdout);
	vprintf(fmt, args);
	fputc('\n', stdout);
	fflush(stdout);
	va_end(args);
}

static int load_x11(void) {
	libx11 = dlopen("libX11.so.6", RTLD_LAZY | RTLD_LOCAL);
	if (!libx11) {
		return 0;
	}
#define LOAD(field, name)                                  \
	*(void **)(&x.field) = dlsym(libx11, name);            \
	if (!x.field) {                                        \
		return 0;                                          \
	}
	LOAD(open_display, "XOpenDisplay")
	LOAD(close_display, "XCloseDisplay")
	LOAD(default_root, "XDefaultRootWindow")
	LOAD(intern_atom, "XInternAtom")
	LOAD(query_tree, "XQueryTree")
	LOAD(free, "XFree")
	LOAD(get_property, "XGetWindowProperty")
	LOAD(get_attributes, "XGetWindowAttributes")
	LOAD(fetch_name, "XFetchName")
	LOAD(send_event, "XSendEvent")
	LOAD(get_wm_hints, "XGetWMHints")
	LOAD(set_wm_hints, "XSetWMHints")
	LOAD(alloc_wm_hints, "XAllocWMHints")
	LOAD(flush, "XFlush")
	LOAD(set_error_handler, "XSetErrorHandler")
#undef LOAD
	return 1;
}

/* Windows can disappear while we look at them; ignore those errors. */
static int ignore_x_errors(Display *display, XErrorEvent *event) {
	(void)display;
	(void)event;
	return 0;
}

static int has_arg(const char *wanted) {
	FILE *f = fopen("/proc/self/cmdline", "rb");
	if (!f) {
		return 0;
	}
	char buf[8192];
	size_t n = fread(buf, 1, sizeof(buf) - 1, f);
	fclose(f);
	buf[n] = '\0';
	for (size_t i = 0; i < n; i += strlen(buf + i) + 1) {
		if (strcmp(buf + i, wanted) == 0) {
			return 1;
		}
	}
	return 0;
}

static long window_pid(Display *d, Window w, Atom pid_atom) {
	Atom type;
	int format;
	unsigned long count, after;
	unsigned char *data = NULL;
	long pid = -1;
	if (x.get_property(d, w, pid_atom, 0, 1, False, AnyPropertyType, &type, &format, &count, &after, &data) == Success && data) {
		if (count == 1 && format == 32) {
			pid = (long)*(unsigned long *)data;
		}
		x.free(data);
	}
	return pid;
}

static Window find_strip(Display *d, Window w, Atom pid_atom, long pid, int depth) {
	if (window_pid(d, w, pid_atom) == pid) {
		char *name = NULL;
		int match = x.fetch_name(d, w, &name) && name && (strcmp(name, STRIP_TITLE) == 0 || strcmp(name, STRIP_TITLE_DEBUG) == 0);
		if (name) {
			x.free(name);
		}
		XWindowAttributes attrs;
		int viewable = x.get_attributes(d, w, &attrs) && attrs.map_state == IsViewable;
		debug("window 0x%lx is ours: title %s, %s", (unsigned long)w, match ? "matches" : "differs", viewable ? "viewable" : "not viewable");
		if (match && viewable) {
			return w;
		}
	}
	if (depth <= 0) {
		return 0;
	}
	Window root, parent, *children = NULL;
	unsigned int count = 0;
	Window found = 0;
	if (x.query_tree(d, w, &root, &parent, &children, &count)) {
		for (unsigned int i = 0; i < count && !found; i++) {
			found = find_strip(d, children[i], pid_atom, pid, depth - 1);
		}
		if (children) {
			x.free(children);
		}
	}
	return found;
}

static void send_wm_message(Display *d, Window w, const char *type, long l0, long l1, long l2, long l3) {
	XEvent ev;
	memset(&ev, 0, sizeof(ev));
	ev.xclient.type = ClientMessage;
	ev.xclient.send_event = True;
	ev.xclient.display = d;
	ev.xclient.window = w;
	ev.xclient.message_type = x.intern_atom(d, type, False);
	ev.xclient.format = 32;
	ev.xclient.data.l[0] = l0;
	ev.xclient.data.l[1] = l1;
	ev.xclient.data.l[2] = l2;
	ev.xclient.data.l[3] = l3;
	x.send_event(d, x.default_root(d), False, SubstructureNotifyMask | SubstructureRedirectMask, &ev);
}

static void apply(Display *d, Window w) {
	XWMHints *hints = x.get_wm_hints(d, w);
	if (!hints) {
		hints = x.alloc_wm_hints();
	}
	if (hints) {
		hints->flags |= InputHint;
		hints->input = False;
		x.set_wm_hints(d, w, hints);
		x.free(hints);
	}
	Atom sticky = x.intern_atom(d, "_NET_WM_STATE_STICKY", False);
	Atom skip_taskbar = x.intern_atom(d, "_NET_WM_STATE_SKIP_TASKBAR", False);
	Atom skip_pager = x.intern_atom(d, "_NET_WM_STATE_SKIP_PAGER", False);
	send_wm_message(d, w, "_NET_WM_STATE", NET_WM_STATE_ADD, (long)sticky, 0, SOURCE_PAGER);
	send_wm_message(d, w, "_NET_WM_DESKTOP", (long)ALL_DESKTOPS, SOURCE_PAGER, 0, 0);
	send_wm_message(d, w, "_NET_WM_STATE", NET_WM_STATE_ADD, (long)skip_taskbar, (long)skip_pager, SOURCE_PAGER);
	x.flush(d);
}

static void sleep_ms(long ms) {
	struct timespec ts = { ms / 1000, (ms % 1000) * 1000000L };
	nanosleep(&ts, NULL);
}

/* Signals: the handler only writes the signal number to a pipe; the watcher
 * thread does the X11 work (Xlib isn't safe inside a signal handler). */
static const int QUIT_SIGNALS[] = { SIGTERM, SIGHUP, SIGINT };
static int signal_pipe[2] = { -1, -1 };
static volatile sig_atomic_t quit_signals_seen = 0;

static void on_quit_signal(int sig) {
	int saved_errno = errno;
	quit_signals_seen++;
	if (quit_signals_seen > 1) {
		signal(sig, SIG_DFL);
		raise(sig);
		return;
	}
	unsigned char byte = (unsigned char)sig;
	ssize_t written = write(signal_pipe[1], &byte, 1);
	(void)written;
	errno = saved_errno;
}

static int install_quit_signals(void) {
	if (pipe(signal_pipe) != 0) {
		return 0;
	}
	struct sigaction sa;
	memset(&sa, 0, sizeof(sa));
	sa.sa_handler = on_quit_signal;
	sa.sa_flags = SA_RESTART;
	sigemptyset(&sa.sa_mask);
	for (size_t i = 0; i < sizeof(QUIT_SIGNALS) / sizeof(QUIT_SIGNALS[0]); i++) {
		sigaction(QUIT_SIGNALS[i], &sa, NULL);
	}
	return 1;
}

/* The same message a window's close button sends. */
static void request_close(Display *d, Window w) {
	XEvent ev;
	memset(&ev, 0, sizeof(ev));
	ev.xclient.type = ClientMessage;
	ev.xclient.send_event = True;
	ev.xclient.display = d;
	ev.xclient.window = w;
	ev.xclient.message_type = x.intern_atom(d, "WM_PROTOCOLS", False);
	ev.xclient.format = 32;
	ev.xclient.data.l[0] = (long)x.intern_atom(d, "WM_DELETE_WINDOW", False);
	ev.xclient.data.l[1] = CurrentTime;
	x.send_event(d, w, False, NoEventMask, &ev);
	x.flush(d);
}

static void wait_for_quit_signal(Display *d, Window w) {
	if (!install_quit_signals()) {
		debug("no pipe; signals keep their default behaviour");
		return;
	}
	unsigned char sig = 0;
	ssize_t got;
	do {
		got = read(signal_pipe[0], &sig, 1);
	} while (got < 0 && errno == EINTR);
	if (got != 1) {
		return;
	}
	printf("MythosX11: signal %d, asking the game to save and quit\n", (int)sig);
	fflush(stdout);
	request_close(d, w);
	sleep_ms(QUIT_GRACE_MS);
	/* Still here: the game didn't close, so end it the way the signal meant. */
	signal(sig, SIG_DFL);
	raise(sig);
}

static void *watch_for_strip(void *arg) {
	(void)arg;
	Display *d = x.open_display(NULL);
	if (!d) {
		debug("can't open the X display");
		return NULL;
	}
	/* The error handler is shared by the whole process: ignore errors from
	 * windows vanishing mid-search, then give Godot its own handler back. */
	XErrorHandler godot_handler = x.set_error_handler(ignore_x_errors);
	Atom pid_atom = x.intern_atom(d, "_NET_WM_PID", False);
	long pid = (long)getpid();
	Window strip = 0;
	for (long waited = 0; waited < GIVE_UP_MS && !strip; waited += POLL_MS) {
		strip = find_strip(d, x.default_root(d), pid_atom, pid, SEARCH_DEPTH);
		if (!strip) {
			sleep_ms(POLL_MS);
		}
	}
	if (strip) {
		apply(d, strip);
		printf("MythosX11: strip window 0x%lx set to every workspace, no dock/Alt-Tab, no focus\n", (unsigned long)strip);
		fflush(stdout);
	}
	x.set_error_handler(godot_handler);
	if (strip) {
		wait_for_quit_signal(d, strip);
	}
	debug("watcher finished");
	x.close_display(d);
	return NULL;
}

static void on_initialize(void *userdata, GDExtensionInitializationLevel level) {
	(void)userdata;
	debug("initialize level %d", (int)level);
	if (level != GDEXTENSION_INITIALIZATION_SCENE) {
		return;
	}
	if (!getenv("DISPLAY") || has_arg("--headless") || has_arg("--windowed") || has_arg("--editor") || has_arg("-e")) {
		debug("not needed here (no DISPLAY, headless, windowed or editor)");
		return;
	}
	if (!load_x11()) {
		debug("libX11 not available");
		return;
	}
	debug("watching for the strip window");
	pthread_t thread;
	if (pthread_create(&thread, NULL, watch_for_strip, NULL) == 0) {
		pthread_detach(thread);
	}
}

static void on_deinitialize(void *userdata, GDExtensionInitializationLevel level) {
	(void)userdata;
	(void)level;
}

__attribute__((visibility("default"))) GDExtensionBool mythos_x11_init(
		GDExtensionInterfaceGetProcAddress get_proc_address,
		GDExtensionClassLibraryPtr library,
		GDExtensionInitialization *init) {
	(void)get_proc_address;
	(void)library;
	debug("loaded");
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	init->userdata = NULL;
	init->initialize = on_initialize;
	init->deinitialize = on_deinitialize;
	return 1;
}
