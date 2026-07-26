#include <gtk/gtk.h>
#include <webkit2/webkit2.h>

#ifndef GG_PROJECT_ROOT
#define GG_PROJECT_ROOT "."
#endif

typedef struct {
  GtkWidget *window;
  GSubprocess *server;
} App;

static void stop_server(App *app) {
  if (app->server) {
    g_subprocess_force_exit(app->server);
    g_subprocess_wait(app->server, NULL, NULL);
  }
  g_clear_object(&app->server);
}

static void on_destroy(GtkWidget *widget, gpointer user_data) {
  (void)widget;
  App *app = user_data;
  stop_server(app);
  gtk_main_quit();
}

static gboolean on_web_close(WebKitWebView *view, gpointer user_data) {
  (void)view;
  App *app = user_data;
  gtk_widget_destroy(app->window);
  return TRUE;
}

static gchar *start_local_server(App *app, gboolean production, GError **error) {
  gchar *server_path = g_build_filename(
      GG_PROJECT_ROOT, "scripts", "desktop", "local-launcher", "server.mjs",
      NULL);
  const gchar *arguments[] = {"node", server_path, NULL};
  GSubprocessLauncher *launcher = g_subprocess_launcher_new(
      G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_PIPE);
  g_subprocess_launcher_set_cwd(launcher, GG_PROJECT_ROOT);
  g_subprocess_launcher_setenv(launcher, "GG_LAUNCHER_MODE",
                               production ? "prod" : "local", TRUE);
  app->server = g_subprocess_launcher_spawnv(launcher, arguments, error);
  g_object_unref(launcher);
  g_free(server_path);
  if (!app->server) return NULL;

  GInputStream *stdout_stream = g_subprocess_get_stdout_pipe(app->server);
  GDataInputStream *lines = g_data_input_stream_new(stdout_stream);
  gsize length = 0;
  gchar *url = g_data_input_stream_read_line(lines, &length, NULL, error);
  g_object_unref(lines);
  if (!url || !g_str_has_prefix(url, "http://127.0.0.1:")) {
    g_free(url);
    g_set_error_literal(error, G_IO_ERROR, G_IO_ERROR_FAILED,
                        "Le serveur local n'a pas fourni d'URL valide.");
    stop_server(app);
    return NULL;
  }
  return url;
}

int main(int argc, char **argv) {
  gboolean production = argc > 1 && g_strcmp0(argv[1], "--prod") == 0;
  g_set_prgname(production ? "GGProjectProd" : "GGProjectLocal");
  gtk_init(&argc, &argv);
  App app = {0};
  GError *error = NULL;
  gchar *url = start_local_server(&app, production, &error);
  if (!url) {
    GtkWidget *dialog = gtk_message_dialog_new(
        NULL, GTK_DIALOG_MODAL, GTK_MESSAGE_ERROR, GTK_BUTTONS_CLOSE,
        "GG-Project %s ne peut pas démarrer :\n%s",
        production ? "Prod" : "Local",
        error ? error->message : "erreur inconnue");
    gtk_dialog_run(GTK_DIALOG(dialog));
    gtk_widget_destroy(dialog);
    if (error) g_error_free(error);
    return 1;
  }

  app.window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  gtk_window_set_title(GTK_WINDOW(app.window),
                       production ? "GG-Project Prod" : "GG-Project Local");
  gtk_window_set_default_size(GTK_WINDOW(app.window), 1100, 780);
  gtk_window_set_position(GTK_WINDOW(app.window), GTK_WIN_POS_CENTER);
  gtk_window_set_resizable(GTK_WINDOW(app.window), TRUE);
  gchar *icon = g_build_filename(
      GG_PROJECT_ROOT, "scripts", "desktop", "local-launcher",
      production ? "logo-prod.svg" : "logo-local.svg", NULL);
  gtk_window_set_icon_from_file(GTK_WINDOW(app.window), icon, NULL);
  g_free(icon);

  GtkWidget *web_view = webkit_web_view_new();
  WebKitSettings *settings =
      webkit_web_view_get_settings(WEBKIT_WEB_VIEW(web_view));
  webkit_settings_set_enable_developer_extras(settings, FALSE);
  webkit_settings_set_enable_html5_local_storage(settings, FALSE);
  webkit_settings_set_enable_page_cache(settings, FALSE);
  gtk_container_add(GTK_CONTAINER(app.window), web_view);
  g_signal_connect(app.window, "destroy", G_CALLBACK(on_destroy), &app);
  g_signal_connect(web_view, "close", G_CALLBACK(on_web_close), &app);
  webkit_web_view_load_uri(WEBKIT_WEB_VIEW(web_view), url);
  g_free(url);

  gtk_widget_show_all(app.window);
  gtk_main();
  stop_server(&app);
  return 0;
}
