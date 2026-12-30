#include <wpe/webkit.h>
#include <glib-unix.h>
#include <signal.h>
#include <stdlib.h>

static gboolean stop_loop(gpointer data)
{
    g_main_loop_quit(data);
    return G_SOURCE_CONTINUE;
}

static gboolean load_failed(WebKitWebView *view, WebKitLoadEvent event,
    const gchar *uri, GError *error, gpointer data)
{
    (void)view; (void)event; (void)uri; (void)data;
    g_printerr("Navigation failed: %s\n", error->message);
    return FALSE;
}

int main(int argc, char **argv)
{
    if (argc != 2 || !(g_str_has_prefix(argv[1], "https://") ||
        g_str_has_prefix(argv[1], "http://") ||
        g_str_has_prefix(argv[1], "file://"))) {
        g_printerr("Usage: fire4nix-wpe URL\n");
        return EXIT_FAILURE;
    }
    g_setenv("WPE_PLATFORM", "wayland", FALSE);
    GMainLoop *loop = g_main_loop_new(NULL, FALSE);
    WebKitWebView *view = WEBKIT_WEB_VIEW(g_object_new(WEBKIT_TYPE_WEB_VIEW, NULL));
    if (!view) {
        g_main_loop_unref(loop);
        return EXIT_FAILURE;
    }
    g_object_ref_sink(view);
    g_signal_connect(view, "load-failed", G_CALLBACK(load_failed), NULL);
    guint term = g_unix_signal_add(SIGTERM, stop_loop, loop);
    guint intr = g_unix_signal_add(SIGINT, stop_loop, loop);
    webkit_web_view_load_uri(view, argv[1]);
    g_main_loop_run(loop);
    g_source_remove(term);
    g_source_remove(intr);
    g_object_unref(view);
    g_main_loop_unref(loop);
    return EXIT_SUCCESS;
}
