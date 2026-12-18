/*
 * Mytho's Nest: Linux/X11 window helper (a GDExtension written in plain C).
 *
 * Godot can't ask the window manager for what the game's windows need
 * (technical design §7.3, found in M0 and M1 on GNOME):
 *   - the strip shows on every workspace  (_NET_WM_STATE_STICKY, _NET_WM_DESKTOP)
 *   - the strip stays out of the dock and Alt-Tab (_SKIP_TASKBAR, _SKIP_PAGER)
 *   - no window of the game takes keyboard focus unless the game asks for it:
 *     ICCCM WM_HINTS input = False. Godot sets no WM_HINTS, which X11 reads as
 *     "True", so GNOME focused the strip on every click and the Journal every
 *     time it opened. The hint must be there before a window is mapped, so the
 *     helper watches for the game's new windows and sets it as they're created
 *     (Godot destroys and recreates the Journal's window each time it opens).
 *
 * It also makes "kill", logout and Ctrl+C save first: once the strip is found,
 * SIGTERM, SIGHUP and SIGINT become a normal close request (WM_DELETE_WINDOW),
 * which the game answers by saving and quitting. A second signal, or no exit
 * within QUIT_GRACE_MS, ends the game the default way.
 *
 * GDScript reaches the helper through one Callable stored as Engine meta
 * "mythos_x11": call(x11_window_id, mode) with mode 0 = no keyboard focus,
 * 1 = take keyboard focus now, 2 = raise without focus, 3 = accept focus from
 * the next click. It returns true when the request was sent. WindowManager
 * wraps it. On GNOME Wayland, Mutter refuses mode 1 while a Wayland app has
 * focus (tested in M1), so the game uses mode 3 while the pointer is over
 * something that needs typing: the click itself then moves the focus.
 *
 * It registers no classes. When the game starts, a background thread opens its
 * own X connection and listens for new windows; it also finds the strip (title
 * STRIP_TITLE, plus Godot's " (DEBUG)" suffix) and applies the strip fixes. It
 * does nothing headless, in the editor, with --windowed, or without an X
 * display (native Wayland runs simply never see a window). libX11 is loaded
 * with dlopen, so the game still starts where it's missing.
 * Set MYTHOS_X11_DEBUG=1 to print what it does.
 *
 * Build: tools/build_native.sh (gcc only; the GDExtension header comes from
 * the Godot binary itself).
 */
#include <dlfcn.h>
#include <errno.h>
#include <poll.h>
#include <pthread.h>
#include <signal.h>
#include <stdarg.h>
#include <stdint.h>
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
/* A new window's _NET_WM_PID may arrive a moment after it is created. */
#define PID_RETRIES 50
#define PID_RETRY_MS 1
#define SOURCE_PAGER 2 /* "direct user action", as tested in M0 */
#define NET_WM_STATE_ADD 1
#define ALL_DESKTOPS 0xFFFFFFFFul
#define QUIT_GRACE_MS 5000

enum { MODE_NO_FOCUS = 0, MODE_TAKE_FOCUS = 1, MODE_RAISE = 2, MODE_ALLOW_FOCUS = 3 };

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
	__typeof__(&XSelectInput) select_input;
	__typeof__(&XPending) pending;
	__typeof__(&XNextEvent) next_event;
	__typeof__(&XConnectionNumber) connection_number;
} X11Api;

static X11Api x;
static void *libx11 = NULL;
/* The watcher thread's connection, and the main thread's (for GDScript calls). */
static Display *watch_display = NULL;
static Display *call_display = NULL;
static XErrorHandler godot_error_handler = NULL;

static GDExtensionInterfaceGetProcAddress gd_proc = NULL;
static GDExtensionClassLibraryPtr gd_library = NULL;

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
	LOAD(select_input, "XSelectInput")
	LOAD(pending, "XPending")
	LOAD(next_event, "XNextEvent")
	LOAD(connection_number, "XConnectionNumber")
#undef LOAD
	return 1;
}

/* The error handler is shared by the whole process. Errors on the helper's
 * own connections (windows vanishing while it looks at them) are ignored;
 * everything else goes to the handler that was there before (Godot's). */
static int chain_x_errors(Display *display, XErrorEvent *event) {
	if (display == watch_display || display == call_display) {
		return 0;
	}
	return godot_error_handler ? godot_error_handler(display, event) : 0;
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

static void sleep_ms(long ms) {
	struct timespec ts = { ms / 1000, (ms % 1000) * 1000000L };
	nanosleep(&ts, NULL);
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
		if (match && x.get_attributes(d, w, &attrs) && attrs.map_state == IsViewable) {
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

static void send_root_message(Display *d, Window w, const char *type, long l0, long l1, long l2, long l3) {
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

static void set_input_hint(Display *d, Window w, Bool input) {
	XWMHints *hints = x.get_wm_hints(d, w);
	if (!hints) {
		hints = x.alloc_wm_hints();
	}
	if (hints) {
		hints->flags |= InputHint;
		hints->input = input;
		x.set_wm_hints(d, w, hints);
		x.free(hints);
	}
}

static void apply_strip(Display *d, Window w) {
	set_input_hint(d, w, False);
	Atom sticky = x.intern_atom(d, "_NET_WM_STATE_STICKY", False);
	Atom skip_taskbar = x.intern_atom(d, "_NET_WM_STATE_SKIP_TASKBAR", False);
	Atom skip_pager = x.intern_atom(d, "_NET_WM_STATE_SKIP_PAGER", False);
	send_root_message(d, w, "_NET_WM_STATE", NET_WM_STATE_ADD, (long)sticky, 0, SOURCE_PAGER);
	send_root_message(d, w, "_NET_WM_DESKTOP", (long)ALL_DESKTOPS, SOURCE_PAGER, 0, 0);
	send_root_message(d, w, "_NET_WM_STATE", NET_WM_STATE_ADD, (long)skip_taskbar, (long)skip_pager, SOURCE_PAGER);
	x.flush(d);
}

/* A window was just created somewhere. If it's ours, it gets "no keyboard
 * focus" before Godot maps it, so the window manager doesn't focus it. */
static void on_window_created(Display *d, Window w, Atom pid_atom, long pid) {
	for (int i = 0; i < PID_RETRIES; i++) {
		long owner = window_pid(d, w, pid_atom);
		if (owner == pid) {
			set_input_hint(d, w, False);
			x.flush(d);
			XWindowAttributes attrs;
			int mapped = x.get_attributes(d, w, &attrs) && attrs.map_state != IsUnmapped;
			debug("new window 0x%lx: no keyboard focus (%s)", (unsigned long)w, mapped ? "TOO LATE, already mapped" : "before mapping");
			return;
		}
		if (owner != -1) {
			return; /* someone else's window */
		}
		sleep_ms(PID_RETRY_MS);
	}
}

/* ---------------------------------------------------------------------------
 * Signals: the handler only writes the signal number to a pipe; the watcher
 * thread does the X11 work (Xlib isn't safe inside a signal handler).
 * ------------------------------------------------------------------------- */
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

static void install_quit_signals(void) {
	struct sigaction sa;
	memset(&sa, 0, sizeof(sa));
	sa.sa_handler = on_quit_signal;
	sa.sa_flags = SA_RESTART;
	sigemptyset(&sa.sa_mask);
	for (size_t i = 0; i < sizeof(QUIT_SIGNALS) / sizeof(QUIT_SIGNALS[0]); i++) {
		sigaction(QUIT_SIGNALS[i], &sa, NULL);
	}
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

static void quit_on_signal(Display *d, Window strip, int sig) {
	printf("MythosX11: signal %d, asking the game to save and quit\n", sig);
	fflush(stdout);
	request_close(d, strip);
	sleep_ms(QUIT_GRACE_MS);
	/* Still here: the game didn't close, so end it the way the signal meant. */
	signal(sig, SIG_DFL);
	raise(sig);
}

/* ---------------------------------------------------------------------------
 * The watcher thread
 * ------------------------------------------------------------------------- */
static void *watch_windows(void *arg) {
	(void)arg;
	Display *d = x.open_display(NULL);
	if (!d) {
		debug("can't open the X display");
		return NULL;
	}
	watch_display = d;
	Window root = x.default_root(d);
	/* New top-level windows (CreateNotify). Only the window manager may
	 * redirect them; any client can listen. */
	x.select_input(d, root, SubstructureNotifyMask);
	x.flush(d);
	Atom pid_atom = x.intern_atom(d, "_NET_WM_PID", False);
	long pid = (long)getpid();
	int xfd = x.connection_number(d);
	Window strip = 0;
	long searched_ms = 0;
	for (;;) {
		while (x.pending(d)) {
			XEvent ev;
			x.next_event(d, &ev);
			if (ev.type == CreateNotify && ev.xcreatewindow.parent == root && !ev.xcreatewindow.override_redirect) {
				on_window_created(d, ev.xcreatewindow.window, pid_atom, pid);
			}
		}
		if (!strip) {
			strip = find_strip(d, root, pid_atom, pid, SEARCH_DEPTH);
			if (strip) {
				apply_strip(d, strip);
				if (signal_pipe[0] >= 0) {
					install_quit_signals();
				}
				printf("MythosX11: strip window 0x%lx set to every workspace, no dock/Alt-Tab, no focus\n", (unsigned long)strip);
				fflush(stdout);
			} else if (searched_ms >= GIVE_UP_MS) {
				debug("no strip window after %d s; stopping", GIVE_UP_MS / 1000);
				break;
			}
		}
		struct pollfd fds[2] = { { xfd, POLLIN, 0 }, { signal_pipe[0], POLLIN, 0 } };
		int ready = poll(fds, signal_pipe[0] >= 0 ? 2 : 1, strip ? -1 : POLL_MS);
		if (!strip) {
			searched_ms += POLL_MS;
		}
		if (ready > 0 && signal_pipe[0] >= 0 && (fds[1].revents & POLLIN)) {
			unsigned char sig = 0;
			if (read(signal_pipe[0], &sig, 1) == 1 && strip) {
				quit_on_signal(d, strip, (int)sig);
			}
		}
	}
	watch_display = NULL;
	x.close_display(d);
	return NULL;
}

/* ---------------------------------------------------------------------------
 * The GDScript bridge: Engine.get_meta("mythos_x11").call(window_id, mode)
 * ------------------------------------------------------------------------- */
/* Opaque Godot values, sized generously (Variant 24, Callable 16, StringName 8). */
typedef struct {
	uint64_t data[4];
} GodotVariant;
typedef struct {
	uint64_t data[4];
} GodotCallable;
typedef struct {
	uint64_t data[2];
} GodotStringName;

static GDExtensionInterfaceVariantGetType gd_variant_get_type = NULL;
static GDExtensionInterfaceGetVariantToTypeConstructor gd_to_type = NULL;
static GDExtensionInterfaceGetVariantFromTypeConstructor gd_from_type = NULL;

/* Runs on the main thread, on its own X connection. */
static int send_focus_request(Window w, int mode) {
	if (!call_display) {
		call_display = x.open_display(NULL);
		if (!call_display) {
			return 0;
		}
	}
	Display *d = call_display;
	switch (mode) {
		case MODE_NO_FOCUS:
			set_input_hint(d, w, False);
			break;
		case MODE_TAKE_FOCUS:
			/* The hint first, then the activation, on one connection so the
			 * window manager sees them in that order. */
			set_input_hint(d, w, True);
			send_root_message(d, w, "_NET_ACTIVE_WINDOW", SOURCE_PAGER, CurrentTime, 0, 0);
			break;
		case MODE_RAISE:
			send_root_message(d, w, "_NET_RESTACK_WINDOW", SOURCE_PAGER, None, Above, 0);
			break;
		case MODE_ALLOW_FOCUS:
			set_input_hint(d, w, True);
			break;
		default:
			return 0;
	}
	x.flush(d);
	static const char *const MODE_NAMES[] = { "no keyboard focus", "take keyboard focus", "raise", "accept focus from a click" };
	debug("window 0x%lx: %s", (unsigned long)w, MODE_NAMES[mode]);
	return 1;
}

static void bridge_call(void *userdata, const GDExtensionConstVariantPtr *args, GDExtensionInt argc, GDExtensionVariantPtr r_return, GDExtensionCallError *r_error) {
	(void)userdata;
	if (argc != 2) {
		r_error->error = argc < 2 ? GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS : GDEXTENSION_CALL_ERROR_TOO_MANY_ARGUMENTS;
		r_error->expected = 2;
		return;
	}
	for (int i = 0; i < 2; i++) {
		if (gd_variant_get_type(args[i]) != GDEXTENSION_VARIANT_TYPE_INT) {
			r_error->error = GDEXTENSION_CALL_ERROR_INVALID_ARGUMENT;
			r_error->argument = i;
			r_error->expected = GDEXTENSION_VARIANT_TYPE_INT;
			return;
		}
	}
	int64_t window_id = 0;
	int64_t mode = 0;
	gd_to_type(GDEXTENSION_VARIANT_TYPE_INT)(&window_id, (GDExtensionVariantPtr)args[0]);
	gd_to_type(GDEXTENSION_VARIANT_TYPE_INT)(&mode, (GDExtensionVariantPtr)args[1]);
	GDExtensionBool sent = window_id > 0 && send_focus_request((Window)window_id, (int)mode);
	gd_from_type(GDEXTENSION_VARIANT_TYPE_BOOL)(r_return, &sent);
	r_error->error = GDEXTENSION_CALL_OK;
}

/* Engine.set_meta("mythos_x11", <Callable to bridge_call>). */
static void publish_bridge(void) {
	/* Godot hands out generic function pointers; store them like dlsym results. */
#define GD_LOAD(var, name) *(void **)(&(var)) = (void *)gd_proc(name)
	GDExtensionInterfaceCallableCustomCreate2 callable_create = NULL;
	GDExtensionInterfaceStringNameNewWithLatin1Chars string_name_new = NULL;
	GDExtensionInterfaceGlobalGetSingleton get_singleton = NULL;
	GDExtensionInterfaceVariantCall variant_call = NULL;
	GDExtensionInterfaceVariantDestroy variant_destroy = NULL;
	GDExtensionInterfaceVariantGetPtrDestructor get_destructor = NULL;
	GD_LOAD(callable_create, "callable_custom_create2");
	GD_LOAD(string_name_new, "string_name_new_with_latin1_chars");
	GD_LOAD(get_singleton, "global_get_singleton");
	GD_LOAD(variant_call, "variant_call");
	GD_LOAD(variant_destroy, "variant_destroy");
	GD_LOAD(get_destructor, "variant_get_ptr_destructor");
	GD_LOAD(gd_variant_get_type, "variant_get_type");
	GD_LOAD(gd_to_type, "get_variant_to_type_constructor");
	GD_LOAD(gd_from_type, "get_variant_from_type_constructor");
#undef GD_LOAD
	if (!callable_create || !string_name_new || !get_singleton || !variant_call || !variant_destroy || !get_destructor || !gd_variant_get_type || !gd_to_type || !gd_from_type) {
		debug("GDExtension functions missing; no bridge");
		return;
	}
	GDExtensionCallableCustomInfo2 info;
	memset(&info, 0, sizeof(info));
	info.token = gd_library;
	info.call_func = bridge_call;
	GodotCallable callable;
	callable_create(&callable, &info);

	GodotStringName engine_name, method, key;
	string_name_new(&engine_name, "Engine", 0);
	string_name_new(&method, "set_meta", 0);
	string_name_new(&key, "mythos_x11", 0);
	GDExtensionObjectPtr engine = get_singleton(&engine_name);
	if (engine) {
		GodotVariant self, key_value, callable_value, result;
		gd_from_type(GDEXTENSION_VARIANT_TYPE_OBJECT)(&self, &engine);
		gd_from_type(GDEXTENSION_VARIANT_TYPE_STRING_NAME)(&key_value, &key);
		gd_from_type(GDEXTENSION_VARIANT_TYPE_CALLABLE)(&callable_value, &callable);
		GDExtensionConstVariantPtr call_args[2] = { &key_value, &callable_value };
		GDExtensionCallError error;
		variant_call(&self, &method, call_args, 2, &result, &error);
		debug("bridge published as Engine meta \"mythos_x11\" (call error %d)", (int)error.error);
		variant_destroy(&result);
		variant_destroy(&callable_value);
		variant_destroy(&key_value);
		variant_destroy(&self);
	}
	GDExtensionPtrDestructor destroy_string_name = get_destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);
	destroy_string_name(&engine_name);
	destroy_string_name(&method);
	destroy_string_name(&key);
	get_destructor(GDEXTENSION_VARIANT_TYPE_CALLABLE)(&callable);
}

/* ---------------------------------------------------------------------------
 * GDExtension entry
 * ------------------------------------------------------------------------- */
static void on_initialize(void *userdata, GDExtensionInitializationLevel level) {
	(void)userdata;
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
	godot_error_handler = x.set_error_handler(chain_x_errors);
	if (pipe(signal_pipe) != 0) {
		signal_pipe[0] = signal_pipe[1] = -1;
	}
	publish_bridge();
	pthread_t thread;
	if (pthread_create(&thread, NULL, watch_windows, NULL) == 0) {
		pthread_detach(thread);
		debug("watching for the game's windows");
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
	gd_proc = get_proc_address;
	gd_library = library;
	init->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	init->userdata = NULL;
	init->initialize = on_initialize;
	init->deinitialize = on_deinitialize;
	return 1;
}
