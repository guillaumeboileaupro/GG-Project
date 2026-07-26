#include <gtk/gtk.h>
#include <signal.h>
#include <sys/wait.h>

#ifndef GG_PROJECT_ROOT
#define GG_PROJECT_ROOT "."
#endif

typedef struct {
  GtkWidget *window;
  GtkWidget *status;
  GtkWidget *overall_value;
  GtkWidget *running_value;
  GtkWidget *failed_value;
  GtkWidget *docker_value;
  GtkWidget *output;
  GtkWidget *logs;
  GtkWidget *service_combo;
  GtkWidget *lines_combo;
  GtkListStore *services;
  GPtrArray *action_buttons;
  GSubprocess *process;
  guint follow_timer;
  gchar *compose_file;
  gchar *env_file;
} App;

static gchar *run_capture(const gchar *const argv[], gint *exit_code) {
  gchar *stdout_text = NULL;
  gchar *stderr_text = NULL;
  gint wait_status = 0;
  GError *error = NULL;
  g_spawn_sync(GG_PROJECT_ROOT, (gchar **)argv, NULL,
               G_SPAWN_SEARCH_PATH, NULL, NULL, &stdout_text, &stderr_text,
               &wait_status, &error);
  if (error) {
    g_free(stdout_text);
    stdout_text = g_strdup(error->message);
    g_error_free(error);
    if (exit_code) *exit_code = 1;
  } else if (exit_code) {
    *exit_code = WIFEXITED(wait_status) ? WEXITSTATUS(wait_status) : 1;
  }
  if (stderr_text && *stderr_text) {
    gchar *combined = g_strconcat(stdout_text ? stdout_text : "",
                                  stderr_text, NULL);
    g_free(stdout_text);
    stdout_text = combined;
  }
  g_free(stderr_text);
  return stdout_text ? stdout_text : g_strdup("");
}

static void set_text(GtkWidget *view, const gchar *text) {
  GtkTextBuffer *buffer = gtk_text_view_get_buffer(GTK_TEXT_VIEW(view));
  gtk_text_buffer_set_text(buffer, text ? text : "", -1);
}

static void set_actions_sensitive(App *app, gboolean sensitive) {
  for (guint index = 0; index < app->action_buttons->len; index++)
    gtk_widget_set_sensitive(g_ptr_array_index(app->action_buttons, index),
                             sensitive);
}

static gchar **compose_argv(App *app, const gchar *verb,
                            const gchar *option, const gchar *service) {
  GPtrArray *args = g_ptr_array_new();
  const gchar *base[] = {"docker", "compose", "--env-file", app->env_file,
                         "-f", app->compose_file, "--profile", "*", NULL};
  for (guint index = 0; base[index]; index++)
    g_ptr_array_add(args, (gpointer)base[index]);
  g_ptr_array_add(args, (gpointer)verb);
  if (option) g_ptr_array_add(args, (gpointer)option);
  if (service) g_ptr_array_add(args, (gpointer)service);
  g_ptr_array_add(args, NULL);
  return (gchar **)g_ptr_array_free(args, FALSE);
}

static void refresh_services(App *app) {
  gint docker_code = 0;
  const gchar *docker_args[] = {"docker", "version", NULL};
  gchar *docker_output = run_capture(docker_args, &docker_code);
  g_free(docker_output);

  gchar **config_args = compose_argv(app, "config", "--services", NULL);
  gint config_code = 0;
  gchar *configured = run_capture((const gchar *const *)config_args,
                                  &config_code);
  g_free(config_args);

  const gchar *format =
      "{{.Service}}\t{{.Name}}\t{{.State}}\t{{.Health}}\t{{.Publishers}}";
  gchar **ps_args = compose_argv(app, "ps", "--all", NULL);
  guint length = g_strv_length(ps_args);
  ps_args = g_realloc_n(ps_args, length + 2, sizeof(gchar *));
  ps_args[length] = (gchar *)"--format";
  ps_args[length + 1] = (gchar *)format;
  ps_args = g_realloc_n(ps_args, length + 3, sizeof(gchar *));
  ps_args[length + 2] = NULL;
  gint ps_code = 0;
  gchar *runtime = run_capture((const gchar *const *)ps_args, &ps_code);
  g_free(ps_args);

  gtk_list_store_clear(app->services);
  GHashTable *seen = g_hash_table_new_full(g_str_hash, g_str_equal, g_free, NULL);
  gint running = 0, failed = 0;
  gchar **runtime_lines = g_strsplit(runtime, "\n", -1);
  for (guint index = 0; runtime_lines[index]; index++) {
    if (!*runtime_lines[index]) continue;
    gchar **fields = g_strsplit(runtime_lines[index], "\t", 5);
    if (g_strv_length(fields) >= 3) {
      GtkTreeIter row;
      const gchar *health = fields[3] && *fields[3] ? fields[3] : "—";
      const gchar *ports = fields[4] && *fields[4] ? fields[4] : "—";
      gtk_list_store_append(app->services, &row);
      gtk_list_store_set(app->services, &row, 0, fields[0], 1, fields[1],
                         2, fields[2], 3, health, 4, ports, -1);
      g_hash_table_add(seen, g_strdup(fields[0]));
      if (g_strcmp0(fields[2], "running") == 0) running++;
      if (g_strcmp0(fields[2], "exited") == 0 ||
          g_strcmp0(fields[2], "dead") == 0 ||
          g_strcmp0(health, "unhealthy") == 0) failed++;
    }
    g_strfreev(fields);
  }

  gtk_combo_box_text_remove_all(GTK_COMBO_BOX_TEXT(app->service_combo));
  gchar **names = g_strsplit(configured, "\n", -1);
  for (guint index = 0; names[index]; index++) {
    if (!*names[index]) continue;
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app->service_combo),
                                   names[index]);
    if (!g_hash_table_contains(seen, names[index])) {
      GtkTreeIter row;
      gtk_list_store_append(app->services, &row);
      gtk_list_store_set(app->services, &row, 0, names[index], 1, "—",
                         2, "absent", 3, "—", 4, "—", -1);
    }
  }
  gtk_combo_box_set_active(GTK_COMBO_BOX(app->service_combo), 0);

  guint total = gtk_tree_model_iter_n_children(GTK_TREE_MODEL(app->services),
                                                NULL);
  const gchar *overall = running == 0 ? "arrêté" :
      running == (gint)total ? "démarré" : "partiellement démarré";
  gchar *status = g_strdup_printf(
      "Docker : %s    •    GG-Project : %s    •    %d actif(s)    •    "
      "%d en erreur    •    %s",
      docker_code == 0 && ps_code == 0 ? "actif" : "indisponible",
      overall, running, failed, g_date_time_format(g_date_time_new_now_local(),
                                                   "%H:%M:%S"));
  gtk_label_set_text(GTK_LABEL(app->status), status);
  gtk_label_set_text(GTK_LABEL(app->overall_value), overall);
  gchar *running_text = g_strdup_printf("%d", running);
  gchar *failed_text = g_strdup_printf("%d", failed);
  gtk_label_set_text(GTK_LABEL(app->running_value), running_text);
  gtk_label_set_text(GTK_LABEL(app->failed_value), failed_text);
  gtk_label_set_text(GTK_LABEL(app->docker_value),
                     docker_code == 0 && ps_code == 0 ? "Actif" : "Indisponible");
  g_free(running_text);
  g_free(failed_text);
  g_free(status);
  if (config_code != 0 || ps_code != 0)
    set_text(app->output, runtime);

  g_strfreev(names);
  g_strfreev(runtime_lines);
  g_hash_table_destroy(seen);
  g_free(configured);
  g_free(runtime);
}

static void process_done(GObject *source, GAsyncResult *result,
                         gpointer user_data) {
  App *app = user_data;
  gchar *stdout_text = NULL;
  gchar *stderr_text = NULL;
  GError *error = NULL;
  g_subprocess_communicate_utf8_finish(G_SUBPROCESS(source), result,
                                      &stdout_text, &stderr_text, &error);
  gchar *combined = error ? g_strdup(error->message) :
      g_strconcat(stdout_text ? stdout_text : "",
                  stderr_text ? stderr_text : "", NULL);
  set_text(app->output, combined);
  g_free(combined);
  g_free(stdout_text);
  g_free(stderr_text);
  if (error) g_error_free(error);
  g_clear_object(&app->process);
  set_actions_sensitive(app, TRUE);
  refresh_services(app);
}

static void run_action(GtkButton *button, gpointer user_data) {
  App *app = user_data;
  const gchar *target = g_object_get_data(G_OBJECT(button), "target");
  if (g_strcmp0(target, "down") == 0) {
    GtkWidget *dialog = gtk_message_dialog_new(
        GTK_WINDOW(app->window), GTK_DIALOG_MODAL, GTK_MESSAGE_WARNING,
        GTK_BUTTONS_YES_NO, "Arrêter les services GG-Project ?");
    gint answer = gtk_dialog_run(GTK_DIALOG(dialog));
    gtk_widget_destroy(dialog);
    if (answer != GTK_RESPONSE_YES) return;
  }
  const gchar *args[] = {"make", target, NULL};
  gchar *shown = g_strdup_printf("$ make %s\n\nCommande en cours…", target);
  set_text(app->output, shown);
  g_free(shown);
  set_actions_sensitive(app, FALSE);
  GError *error = NULL;
  GSubprocessLauncher *launcher = g_subprocess_launcher_new(
      G_SUBPROCESS_FLAGS_STDOUT_PIPE | G_SUBPROCESS_FLAGS_STDERR_PIPE);
  g_subprocess_launcher_set_cwd(launcher, GG_PROJECT_ROOT);
  app->process = g_subprocess_launcher_spawnv(launcher, args, &error);
  g_object_unref(launcher);
  if (error) {
    set_text(app->output, error->message);
    g_error_free(error);
    set_actions_sensitive(app, TRUE);
    return;
  }
  g_subprocess_communicate_utf8_async(app->process, NULL, NULL,
                                      process_done, app);
}

static void refresh_clicked(GtkButton *button, gpointer user_data) {
  (void)button;
  refresh_services(user_data);
}

static void refresh_logs(App *app) {
  gchar *service = gtk_combo_box_text_get_active_text(
      GTK_COMBO_BOX_TEXT(app->service_combo));
  gchar *lines = gtk_combo_box_text_get_active_text(
      GTK_COMBO_BOX_TEXT(app->lines_combo));
  if (!service) return;
  gchar *tail = g_strdup_printf("--tail=%s", lines ? lines : "200");
  gchar **args = compose_argv(app, "logs", tail, service);
  gint code = 0;
  gchar *output = run_capture((const gchar *const *)args, &code);
  set_text(app->logs, output);
  g_free(args);
  g_free(output);
  g_free(tail);
  g_free(service);
  g_free(lines);
}

static void logs_clicked(GtkButton *button, gpointer user_data) {
  (void)button;
  refresh_logs(user_data);
}

static gboolean follow_tick(gpointer user_data) {
  refresh_logs(user_data);
  return G_SOURCE_CONTINUE;
}

static void follow_clicked(GtkButton *button, gpointer user_data) {
  (void)button;
  App *app = user_data;
  if (!app->follow_timer)
    app->follow_timer = g_timeout_add_seconds(2, follow_tick, app);
  refresh_logs(app);
}

static void stop_follow(GtkButton *button, gpointer user_data) {
  (void)button;
  App *app = user_data;
  if (app->follow_timer) {
    g_source_remove(app->follow_timer);
    app->follow_timer = 0;
  }
}

static GtkWidget *scroll_text(GtkWidget **view) {
  GtkWidget *scroll = gtk_scrolled_window_new(NULL, NULL);
  *view = gtk_text_view_new();
  gtk_text_view_set_editable(GTK_TEXT_VIEW(*view), FALSE);
  gtk_text_view_set_monospace(GTK_TEXT_VIEW(*view), TRUE);
  gtk_text_view_set_wrap_mode(GTK_TEXT_VIEW(*view), GTK_WRAP_WORD_CHAR);
  gtk_container_add(GTK_CONTAINER(scroll), *view);
  return scroll;
}

static GtkWidget *button_new(App *app, const gchar *label,
                             const gchar *target, const gchar *style) {
  GtkWidget *button = gtk_button_new_with_label(label);
  gtk_style_context_add_class(gtk_widget_get_style_context(button), style);
  g_object_set_data(G_OBJECT(button), "target", (gpointer)target);
  g_signal_connect(button, "clicked", G_CALLBACK(run_action), app);
  g_ptr_array_add(app->action_buttons, button);
  return button;
}

static void on_destroy(GtkWidget *widget, gpointer user_data) {
  (void)widget;
  App *app = user_data;
  if (app->follow_timer) g_source_remove(app->follow_timer);
  if (app->process) g_subprocess_force_exit(app->process);
  gtk_main_quit();
}

static GtkWidget *card_new(const gchar *eyebrow, const gchar *heading,
                           GtkWidget *content) {
  GtkWidget *card = gtk_box_new(GTK_ORIENTATION_VERTICAL, 12);
  gtk_style_context_add_class(gtk_widget_get_style_context(card), "card");
  GtkWidget *title = gtk_label_new(NULL);
  gchar *markup = g_strdup_printf(
      "<span size='small' weight='bold' color='#48bbb4'>%s</span>\n"
      "<span size='large' weight='bold'>%s</span>", eyebrow, heading);
  gtk_label_set_markup(GTK_LABEL(title), markup);
  gtk_label_set_xalign(GTK_LABEL(title), 0);
  g_free(markup);
  gtk_box_pack_start(GTK_BOX(card), title, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(card), content, TRUE, TRUE, 0);
  return card;
}

static GtkWidget *metric_new(const gchar *label, GtkWidget **value) {
  GtkWidget *metric = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
  gtk_style_context_add_class(gtk_widget_get_style_context(metric), "metric");
  GtkWidget *caption = gtk_label_new(NULL);
  gchar *markup = g_strdup_printf(
      "<span size='small' weight='bold' color='#9db0cf'>%s</span>", label);
  gtk_label_set_markup(GTK_LABEL(caption), markup);
  gtk_label_set_xalign(GTK_LABEL(caption), 0);
  g_free(markup);
  *value = gtk_label_new("—");
  gtk_label_set_xalign(GTK_LABEL(*value), 0);
  gtk_style_context_add_class(gtk_widget_get_style_context(*value),
                              "metric-value");
  gtk_box_pack_start(GTK_BOX(metric), caption, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(metric), *value, FALSE, FALSE, 0);
  return metric;
}

static void change_page(GtkButton *button, gpointer user_data) {
  GtkStack *stack = user_data;
  const gchar *page = g_object_get_data(G_OBJECT(button), "page");
  gtk_stack_set_visible_child_name(stack, page);
}

static GtkWidget *nav_button(GtkStack *stack, const gchar *label,
                             const gchar *page) {
  GtkWidget *button = gtk_button_new_with_label(label);
  gtk_style_context_add_class(gtk_widget_get_style_context(button), "nav");
  g_object_set_data(G_OBJECT(button), "page", (gpointer)page);
  g_signal_connect(button, "clicked", G_CALLBACK(change_page), stack);
  return button;
}

int main(int argc, char **argv) {
  gtk_init(&argc, &argv);
  App app = {0};
  app.action_buttons = g_ptr_array_new();
  app.compose_file = g_build_filename(GG_PROJECT_ROOT, "GG-Infra",
                                      "docker-compose.local.yml", NULL);
  if (!g_file_test(app.compose_file, G_FILE_TEST_EXISTS)) {
    g_free(app.compose_file);
    app.compose_file = g_build_filename(GG_PROJECT_ROOT, "GG-Infra",
                                        "docker-compose.yml", NULL);
  }
  app.env_file = g_build_filename(GG_PROJECT_ROOT, "GG-Infra",
                                  ".env.local", NULL);
  if (!g_file_test(app.env_file, G_FILE_TEST_EXISTS)) {
    g_free(app.env_file);
    app.env_file = g_build_filename(GG_PROJECT_ROOT, "GG-Infra", ".env", NULL);
  }

  GtkCssProvider *css = gtk_css_provider_new();
  gtk_css_provider_load_from_data(css,
      "*{font-family:'Segoe UI',sans-serif;font-size:14px;color:#e7eefc}"
      "window,.content{background:#0f172a}"
      ".sidebar{background:#0b1424;border-right:1px solid #1f314b;padding:18px}"
      ".brand{padding:4px 2px 26px 2px}"
      ".nav{background:transparent;color:#9db0cf;border:0;border-radius:10px;"
      "padding:12px 14px}"
      ".nav:hover,.nav:focus{background:#15253b;color:#e7eefc;"
      "border-left:3px solid #48bbb4}"
      ".header{padding:4px 0 14px 0}"
      ".card,.metric{background:#111d2f;border:1px solid #1f314b;"
      "border-radius:16px;padding:18px}"
      ".metric-value{font-size:22px;font-weight:bold}"
      "button{background:#15253b;color:#b9d3ff;border:1px solid #1f314b;"
      "border-radius:10px;padding:9px 13px}"
      "button:hover{background:#1a2c45}"
      "button.primary{background:#48bbb4;color:#0f172a;font-weight:bold;"
      "border-color:#48bbb4}"
      "button.danger{color:#f87171;border-color:#f87171}"
      "treeview,textview{background:#111d2f;color:#e7eefc;border:0}"
      "treeview:selected{background:#306875}"
      "treeview header button{background:#15253b;color:#9db0cf;"
      "font-weight:bold;border:0}"
      ".status{background:#15253b;color:#9db0cf;padding:10px;"
      "border-radius:10px}"
      "combobox button,combobox entry{background:#15253b;color:#e7eefc}", -1,
      NULL);
  gtk_style_context_add_provider_for_screen(
      gdk_screen_get_default(), GTK_STYLE_PROVIDER(css),
      GTK_STYLE_PROVIDER_PRIORITY_APPLICATION);

  app.window = gtk_window_new(GTK_WINDOW_TOPLEVEL);
  gtk_window_set_title(GTK_WINDOW(app.window), "GG-Project Local");
  gtk_window_set_default_size(GTK_WINDOW(app.window), 1100, 780);
  gtk_window_set_position(GTK_WINDOW(app.window), GTK_WIN_POS_CENTER);
  gchar *icon = g_build_filename(GG_PROJECT_ROOT, "scripts", "desktop",
                                 "local-launcher", "logo-local.svg", NULL);
  gtk_window_set_icon_from_file(GTK_WINDOW(app.window), icon, NULL);
  g_free(icon);
  g_signal_connect(app.window, "destroy", G_CALLBACK(on_destroy), &app);

  GtkWidget *root = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
  gtk_container_add(GTK_CONTAINER(app.window), root);

  GtkWidget *sidebar = gtk_box_new(GTK_ORIENTATION_VERTICAL, 8);
  gtk_widget_set_size_request(sidebar, 225, -1);
  gtk_style_context_add_class(gtk_widget_get_style_context(sidebar), "sidebar");
  gtk_box_pack_start(GTK_BOX(root), sidebar, FALSE, FALSE, 0);
  GtkWidget *brand = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 10);
  gtk_style_context_add_class(gtk_widget_get_style_context(brand), "brand");
  gchar *brand_path = g_build_filename(
      GG_PROJECT_ROOT, "GG-Front", "src", "assets", "logo-gg-project.svg", NULL);
  GdkPixbuf *brand_pixbuf = gdk_pixbuf_new_from_file_at_scale(
      brand_path, 56, 44, TRUE, NULL);
  GtkWidget *brand_image = gtk_image_new_from_pixbuf(brand_pixbuf);
  if (brand_pixbuf) g_object_unref(brand_pixbuf);
  g_free(brand_path);
  GtkWidget *brand_text = gtk_label_new(NULL);
  gtk_label_set_markup(GTK_LABEL(brand_text),
      "<span size='large' weight='bold'>GG-Project</span>\n"
      "<span size='small' weight='bold' color='#48bbb4'>LOCAL</span>");
  gtk_label_set_xalign(GTK_LABEL(brand_text), 0);
  gtk_box_pack_start(GTK_BOX(brand), brand_image, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(brand), brand_text, TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(sidebar), brand, FALSE, FALSE, 0);

  GtkWidget *stack = gtk_stack_new();
  gtk_stack_set_transition_type(GTK_STACK(stack),
                                GTK_STACK_TRANSITION_TYPE_CROSSFADE);
  gtk_box_pack_start(GTK_BOX(sidebar),
      nav_button(GTK_STACK(stack), "Vue d’ensemble", "dashboard"),
      FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(sidebar),
      nav_button(GTK_STACK(stack), "Journaux", "logs"), FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(sidebar),
      nav_button(GTK_STACK(stack), "Outils", "tools"), FALSE, FALSE, 0);

  GtkWidget *content = gtk_box_new(GTK_ORIENTATION_VERTICAL, 14);
  gtk_container_set_border_width(GTK_CONTAINER(content), 28);
  gtk_style_context_add_class(gtk_widget_get_style_context(content), "content");
  gtk_box_pack_start(GTK_BOX(root), content, TRUE, TRUE, 0);
  GtkWidget *header = gtk_box_new(GTK_ORIENTATION_VERTICAL, 2);
  gtk_style_context_add_class(gtk_widget_get_style_context(header), "header");
  GtkWidget *control = gtk_label_new(NULL);
  gtk_label_set_markup(GTK_LABEL(control),
      "<span size='small' weight='bold' color='#48bbb4'>CONTROL CENTER</span>");
  gtk_label_set_xalign(GTK_LABEL(control), 0);
  GtkWidget *hello = gtk_label_new(NULL);
  gtk_label_set_markup(GTK_LABEL(hello),
      "<span size='xx-large' weight='bold'>Bonjour Guillaume.</span>");
  gtk_label_set_xalign(GTK_LABEL(hello), 0);
  gtk_box_pack_start(GTK_BOX(header), control, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(header), hello, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(content), header, FALSE, FALSE, 0);

  app.status = gtk_label_new("Actualisation…");
  gtk_label_set_xalign(GTK_LABEL(app.status), 0);
  gtk_style_context_add_class(gtk_widget_get_style_context(app.status),
                              "status");
  gtk_box_pack_start(GTK_BOX(content), app.status, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(content), stack, TRUE, TRUE, 0);

  GtkWidget *dashboard_scroll = gtk_scrolled_window_new(NULL, NULL);
  GtkWidget *dashboard = gtk_box_new(GTK_ORIENTATION_VERTICAL, 16);
  gtk_container_set_border_width(GTK_CONTAINER(dashboard), 2);
  gtk_container_add(GTK_CONTAINER(dashboard_scroll), dashboard);
  gtk_stack_add_named(GTK_STACK(stack), dashboard_scroll, "dashboard");

  GtkWidget *metrics = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 14);
  gtk_box_set_homogeneous(GTK_BOX(metrics), TRUE);
  gtk_box_pack_start(GTK_BOX(metrics),
      metric_new("ÉTAT GLOBAL", &app.overall_value), TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(metrics),
      metric_new("CONTENEURS ACTIFS", &app.running_value), TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(metrics),
      metric_new("SERVICES EN ERREUR", &app.failed_value), TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(metrics),
      metric_new("DOCKER", &app.docker_value), TRUE, TRUE, 0);
  gtk_box_pack_start(GTK_BOX(dashboard), metrics, FALSE, FALSE, 0);

  GtkWidget *actions = gtk_flow_box_new();
  gtk_flow_box_set_selection_mode(GTK_FLOW_BOX(actions), GTK_SELECTION_NONE);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions),
      button_new(&app, "Démarrer", "up", "primary"), -1);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions),
      button_new(&app, "Démarrer avec le frontend", "up-front", "primary"), -1);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions),
      button_new(&app, "Ouvrir GG-Project", "open-local-app", "secondary"), -1);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions),
      button_new(&app, "Diagnostic", "doctor", "secondary"), -1);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions),
      button_new(&app, "Arrêter", "down", "danger"), -1);
  GtkWidget *refresh = gtk_button_new_with_label("Actualiser");
  g_signal_connect(refresh, "clicked", G_CALLBACK(refresh_clicked), &app);
  gtk_flow_box_insert(GTK_FLOW_BOX(actions), refresh, -1);
  gtk_box_pack_start(GTK_BOX(dashboard),
      card_new("ACTIONS", "Piloter GG-Project", actions), FALSE, FALSE, 0);

  app.services = gtk_list_store_new(5, G_TYPE_STRING, G_TYPE_STRING,
                                    G_TYPE_STRING, G_TYPE_STRING, G_TYPE_STRING);
  GtkWidget *tree = gtk_tree_view_new_with_model(GTK_TREE_MODEL(app.services));
  const gchar *columns[] = {"Service", "Conteneur", "État", "Santé", "Ports"};
  for (gint index = 0; index < 5; index++) {
    GtkCellRenderer *renderer = gtk_cell_renderer_text_new();
    gtk_tree_view_append_column(GTK_TREE_VIEW(tree),
        gtk_tree_view_column_new_with_attributes(columns[index], renderer,
                                                 "text", index, NULL));
  }
  GtkWidget *tree_scroll = gtk_scrolled_window_new(NULL, NULL);
  gtk_widget_set_size_request(tree_scroll, -1, 300);
  gtk_container_add(GTK_CONTAINER(tree_scroll), tree);
  gtk_box_pack_start(GTK_BOX(dashboard),
      card_new("INFRASTRUCTURE", "Services et ports", tree_scroll),
      TRUE, TRUE, 0);
  GtkWidget *output_scroll = scroll_text(&app.output);
  gtk_widget_set_size_request(output_scroll, -1, 150);
  gtk_box_pack_start(GTK_BOX(dashboard),
      card_new("DERNIÈRE COMMANDE", "Résultat", output_scroll),
      FALSE, TRUE, 0);

  GtkWidget *logs_page = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
  gtk_container_set_border_width(GTK_CONTAINER(logs_page), 2);
  GtkWidget *logs_tools = gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 8);
  app.service_combo = gtk_combo_box_text_new();
  app.lines_combo = gtk_combo_box_text_new();
  const gchar *counts[] = {"50", "100", "200", "500", "1000", NULL};
  for (guint index = 0; counts[index]; index++)
    gtk_combo_box_text_append_text(GTK_COMBO_BOX_TEXT(app.lines_combo),
                                   counts[index]);
  gtk_combo_box_set_active(GTK_COMBO_BOX(app.lines_combo), 2);
  gtk_box_pack_start(GTK_BOX(logs_tools), app.service_combo, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(logs_tools), app.lines_combo, FALSE, FALSE, 0);
  GtkWidget *logs_refresh = gtk_button_new_with_label("Actualiser");
  GtkWidget *follow = gtk_button_new_with_label("Suivre");
  GtkWidget *stop = gtk_button_new_with_label("Arrêter le suivi");
  g_signal_connect(logs_refresh, "clicked", G_CALLBACK(logs_clicked), &app);
  g_signal_connect(follow, "clicked", G_CALLBACK(follow_clicked), &app);
  g_signal_connect(stop, "clicked", G_CALLBACK(stop_follow), &app);
  gtk_box_pack_start(GTK_BOX(logs_tools), logs_refresh, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(logs_tools), follow, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(logs_tools), stop, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(logs_page), logs_tools, FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(logs_page), scroll_text(&app.logs), TRUE, TRUE, 0);
  gtk_stack_add_named(GTK_STACK(stack),
      card_new("JOURNAUX", "Logs des services", logs_page), "logs");

  GtkWidget *tools_page = gtk_box_new(GTK_ORIENTATION_VERTICAL, 10);
  gtk_container_set_border_width(GTK_CONTAINER(tools_page), 2);
  gtk_box_pack_start(GTK_BOX(tools_page),
      button_new(&app, "Diagnostic", "doctor", "secondary"), FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(tools_page),
      button_new(&app, "Audit de sécurité", "security-audit", "secondary"),
      FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(tools_page),
      button_new(&app, "Audit d’environnement", "env-audit", "secondary"),
      FALSE, FALSE, 0);
  gtk_box_pack_start(GTK_BOX(tools_page),
      button_new(&app, "Environnement API", "print-api-env", "secondary"),
      FALSE, FALSE, 0);
  gtk_stack_add_named(GTK_STACK(stack),
      card_new("MAINTENANCE", "Outils du projet", tools_page), "tools");
  gtk_stack_set_visible_child_name(GTK_STACK(stack), "dashboard");

  gtk_widget_show_all(app.window);
  refresh_services(&app);
  gtk_main();
  g_clear_object(&app.process);
  g_object_unref(app.services);
  g_object_unref(css);
  g_ptr_array_free(app.action_buttons, TRUE);
  g_free(app.compose_file);
  g_free(app.env_file);
  return 0;
}
