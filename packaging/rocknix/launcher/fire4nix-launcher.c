// SPDX-License-Identifier: MIT
/*
 * Fire4Nix minimal WPEPlatform launcher.
 *
 * Build against the WPE WebKit 2.54+ API:
 *   pkg-config --cflags --libs wpe-webkit-2.0
 *
 * The ROCKNIX package profile selects Wayland at runtime. Browser chrome,
 * tabs and navigation UI will be layered on after the engine bring-up passes.
 */

#include <signal.h>
#include <stdlib.h>

#include <glib-unix.h>
#include <wpe/webkit.h>
#include <wpe/wpe-platform.h>

static gboolean
on_unix_signal(gpointer user_data)
{
    GMainLoop *loop = user_data;
    g_main_loop_quit(loop);
    return G_SOURCE_REMOVE;
}

static void
on_view_closed(WPEView *view, gpointer user_data)
{
    GMainLoop *loop = user_data;
    (void)view;
    g_main_loop_quit(loop);
}

static gboolean
on_load_failed(WebKitWebView *view,
               WebKitLoadEvent load_event,
               const gchar *failing_uri,
               GError *error,
               gpointer user_data)
{
    (void)view;
    (void)load_event;
    (void)user_data;
    g_printerr("Fire4Nix: failed to load %s: %s\n",
               failing_uri ? failing_uri : "(unknown URI)",
               error ? error->message : "unknown error");
    return FALSE;
}

static gchar *
normalize_uri(const gchar *input)
{
    gchar *scheme;

    if (!input || !*input)
        return g_strdup("https://wpewebkit.org/");

    scheme = g_uri_parse_scheme(input);
    if (scheme) {
        g_free(scheme);
        return g_strdup(input);
    }

    return g_strdup_printf("https://%s", input);
}

int
main(int argc, char **argv)
{
    gchar *uri;
    WPEToplevel *toplevel;
    WebKitWebView *web_view;
    WPEView *wpe_view;
    GMainLoop *loop;

    /* This first package is built for Wayland and staged under /storage. */
    g_setenv("WPE_PLATFORM", "wayland", TRUE);
    if (!g_getenv("WEBKIT_EXEC_PATH"))
        g_setenv("WEBKIT_EXEC_PATH", "/storage/Fire4Nix/libexec", FALSE);
    if (!g_getenv("GIO_EXTRA_MODULES"))
        g_setenv("GIO_EXTRA_MODULES", "/storage/Fire4Nix/lib/gio/modules", FALSE);

    uri = normalize_uri(argc > 1 ? argv[1] : NULL);

    /* Let WPEPlatform create and connect its built-in Wayland display. */
    web_view = WEBKIT_WEB_VIEW(g_object_new(WEBKIT_TYPE_WEB_VIEW, NULL));
    if (!web_view) {
        g_printerr("Fire4Nix: could not create WebKitWebView.\n");
        g_free(uri);
        return EXIT_FAILURE;
    }

    loop = g_main_loop_new(NULL, FALSE);
    wpe_view = webkit_web_view_get_wpe_view(web_view);
    if (!wpe_view) {
        g_printerr("Fire4Nix: WPEPlatform did not create a view. "
                   "Check WAYLAND_DISPLAY and the Sway session.\n");
        g_main_loop_unref(loop);
        g_object_unref(web_view);
        g_free(uri);
        return EXIT_FAILURE;
    }

    g_signal_connect(wpe_view, "closed",
                     G_CALLBACK(on_view_closed), loop);
    toplevel = wpe_view_get_toplevel(wpe_view);
    if (toplevel) {
        wpe_toplevel_set_title(toplevel, "Fire4Nix");
        wpe_toplevel_fullscreen(toplevel);
    }
    g_signal_connect(web_view, "load-failed",
                     G_CALLBACK(on_load_failed), NULL);

    g_unix_signal_add(SIGINT, on_unix_signal, loop);
    g_unix_signal_add(SIGTERM, on_unix_signal, loop);

    g_print("Fire4Nix: WPEPlatform Wayland launcher starting: %s\n", uri);
    webkit_web_view_load_uri(web_view, uri);
    g_free(uri);

    g_main_loop_run(loop);

    g_object_unref(web_view);
    g_main_loop_unref(loop);
    return EXIT_SUCCESS;
}
