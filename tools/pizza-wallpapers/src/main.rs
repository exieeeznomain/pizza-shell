use gtk4::gdk;
use gtk4::gdk_pixbuf;
use gtk4::glib;
use gtk4::prelude::*;
use gtk4::{
    Align, Application, ApplicationWindow, Box as GtkBox, Button, CssProvider, EventControllerKey,
    FileChooserAction, FileChooserNative, FlowBox, GestureClick, Label, Orientation, Overlay,
    Picture, Popover, ResponseType, ScrolledWindow, SearchEntry, SelectionMode,
};
use std::cell::RefCell;
use std::collections::{HashSet, VecDeque};
use std::env;
use std::fs;
use std::hash::{Hash, Hasher};
use std::path::{Path, PathBuf};
use std::process::Command;
use std::rc::Rc;
use std::sync::{mpsc, Arc, Condvar, Mutex};
use std::time::{Duration, SystemTime, UNIX_EPOCH};

const APP_ID: &str = "dev.pizzamacos.Wallpapers";

#[derive(Clone, Copy, PartialEq, Eq)]
enum FilterTab {
    All,
    Favorites,
    History,
    Video,
}

fn home_dir() -> PathBuf {
    env::var("HOME")
        .map(PathBuf::from)
        .unwrap_or_else(|_| PathBuf::from("/tmp"))
}

fn thumb_cache_dir() -> PathBuf {
    let dir = home_dir().join(".cache/pizza-wallpapers");
    let _ = fs::create_dir_all(&dir);
    dir
}

fn serp_wall_cache() -> PathBuf {
    let dir = home_dir().join(".cache/serpantinum/wallpaper");
    let _ = fs::create_dir_all(&dir);
    dir
}

fn read_wallpaper_dir() -> PathBuf {
    let settings_path = env::var_os("QS_SETTINGS")
        .filter(|path| !path.is_empty())
        .map(PathBuf::from)
        .unwrap_or_else(|| {
            let config = glib::user_config_dir();
            env::var_os("QS_CONFIG_DIR")
                .filter(|path| !path.is_empty())
                .map(PathBuf::from)
                .unwrap_or_else(|| config.join("pizza-shell"))
                .join("settings.json")
        });
    if let Ok(raw) = fs::read_to_string(&settings_path) {
        if let Ok(json) = serde_json::from_str::<serde_json::Value>(&raw) {
            if let Some(dir) = json.get("wallpaperDir").and_then(|v| v.as_str()) {
                let p = PathBuf::from(dir);
                if p.is_dir() {
                    return p;
                }
            }
        }
    }
    let fallback = home_dir().join("Pictures/Wallpapers");
    if fallback.is_dir() {
        return fallback;
    }
    home_dir().join("Pictures")
}

fn read_current_wallpaper() -> String {
    let cache = serp_wall_cache();
    if let Ok(entries) = fs::read_dir(&cache) {
        for entry in entries.flatten() {
            let name = entry.file_name().to_string_lossy().to_string();
            if name.starts_with("current_") && name.ends_with("_name") {
                if let Ok(txt) = fs::read_to_string(entry.path()) {
                    let t = txt.trim().to_string();
                    if !t.is_empty() {
                        return t;
                    }
                }
            }
        }
    }
    String::new()
}

fn read_list_file(filename: &str) -> Vec<String> {
    let p = serp_wall_cache().join(filename);
    fs::read_to_string(p)
        .unwrap_or_default()
        .lines()
        .map(|l| l.trim().to_string())
        .filter(|l| !l.is_empty())
        .collect()
}

fn write_list_file(filename: &str, items: &[String]) {
    let p = serp_wall_cache().join(filename);
    let _ = fs::write(p, items.join("\n") + "\n");
}

fn toggle_favorite(name: &str) -> bool {
    let mut favs = read_list_file("favorites.txt");
    let now_fav = if let Some(pos) = favs.iter().position(|x| x == name) {
        favs.remove(pos);
        false
    } else {
        favs.insert(0, name.to_string());
        true
    };
    write_list_file("favorites.txt", &favs);
    now_fav
}

fn push_history(name: &str) {
    let mut hist = read_list_file("history.txt");
    hist.retain(|x| x != name);
    hist.insert(0, name.to_string());
    hist.truncate(80);
    write_list_file("history.txt", &hist);
}

fn read_matugen_accent() -> (String, bool) {
    let colors_path = home_dir().join(".local/state/serpantinum/qs_colors.json");
    let mut accent = String::from("#89b4fa");
    let mut is_light = false;
    if let Ok(raw) = fs::read_to_string(&colors_path) {
        if let Ok(json) = serde_json::from_str::<serde_json::Value>(&raw) {
            if let Some(m) = json.get("mauve").and_then(|v| v.as_str()) {
                accent = m.to_string();
            } else if let Some(p) = json.get("primary").and_then(|v| v.as_str()) {
                accent = p.to_string();
            }
            if let Some(bg) = json.get("base").and_then(|v| v.as_str()) {
                if bg.starts_with("#f") || bg.starts_with("#e") || bg.starts_with("#d") {
                    is_light = true;
                }
            }
        }
    }
    (accent, is_light)
}

fn is_video_file(path: &Path) -> bool {
    match path.extension().and_then(|e| e.to_str()).map(|s| s.to_lowercase()) {
        Some(ext) => matches!(ext.as_str(), "mp4" | "webm" | "mkv" | "mov"),
        None => false,
    }
}

fn is_media_file(path: &Path) -> bool {
    if is_video_file(path) {
        return true;
    }
    match path.extension().and_then(|e| e.to_str()).map(|s| s.to_lowercase()) {
        Some(ext) => matches!(ext.as_str(), "png" | "jpg" | "jpeg" | "webp" | "bmp"),
        None => false,
    }
}

fn collect_wallpapers(dir: &Path) -> Vec<PathBuf> {
    let mut files = Vec::new();
    if let Ok(entries) = fs::read_dir(dir) {
        for entry in entries.flatten() {
            let p = entry.path();
            if p.is_file() && is_media_file(&p) {
                files.push(p);
            }
        }
    }
    files.sort();
    files
}

fn apply_wallpaper(path: &Path) {
    let path_str = path.to_string_lossy().to_string();
    if let Some(name) = path.file_name().and_then(|n| n.to_str()) {
        push_history(name);
    }
    let bin = home_dir().join("Project/pizza-shell/bin/serpantinum");
    let _ = Command::new(bin)
        .args(["ipc", "call", "wallpaper", "setWallpaper", "all", &path_str, "fade"])
        .spawn();
}

fn cache_path_for(path: &Path) -> PathBuf {
    let mut hasher = std::collections::hash_map::DefaultHasher::new();
    path.to_string_lossy().hash(&mut hasher);
    if let Ok(meta) = fs::metadata(path) {
        meta.len().hash(&mut hasher);
    }
    thumb_cache_dir().join(format!("{:016x}.png", hasher.finish()))
}

fn decode_thumbnail(path: &Path) -> Option<(Vec<u8>, i32, i32, i32, bool)> {
    let cache_file = cache_path_for(path);
    if cache_file.is_file() {
        if let Ok(pb) = gdk_pixbuf::Pixbuf::from_file(&cache_file) {
            return Some((
                pb.read_pixel_bytes().to_vec(),
                pb.width(),
                pb.height(),
                pb.rowstride(),
                pb.has_alpha(),
            ));
        }
    }

    if is_video_file(path) {
        let _ = Command::new("ffmpeg")
            .args([
                "-y",
                "-ss",
                "00:00:01",
                "-i",
                &path.to_string_lossy(),
                "-vframes",
                "1",
                "-vf",
                "scale=260:156:force_original_aspect_ratio=increase,crop=260:156",
                &cache_file.to_string_lossy(),
            ])
            .output();
        if let Ok(pb) = gdk_pixbuf::Pixbuf::from_file(&cache_file) {
            return Some((
                pb.read_pixel_bytes().to_vec(),
                pb.width(),
                pb.height(),
                pb.rowstride(),
                pb.has_alpha(),
            ));
        }
        return None;
    }

    if let Ok(pb) = gdk_pixbuf::Pixbuf::from_file_at_scale(path, 260, 156, true) {
        let _ = pb.savev(&cache_file, "png", &[]);
        return Some((
            pb.read_pixel_bytes().to_vec(),
            pb.width(),
            pb.height(),
            pb.rowstride(),
            pb.has_alpha(),
        ));
    }
    None
}

struct ThumbResult {
    gen: u64,
    idx: usize,
    data: (Vec<u8>, i32, i32, i32, bool),
}

struct WorkerState {
    gen: u64,
    queue: VecDeque<(u64, usize, PathBuf)>,
}

struct ThumbPool {
    state: Arc<(Mutex<WorkerState>, Condvar)>,
    rx: mpsc::Receiver<ThumbResult>,
}

impl ThumbPool {
    fn new() -> Self {
        let state = Arc::new((
            Mutex::new(WorkerState {
                gen: 0,
                queue: VecDeque::new(),
            }),
            Condvar::new(),
        ));
        let (tx, rx) = mpsc::channel::<ThumbResult>();

        for _ in 0..2 {
            let st = state.clone();
            let tx_w = tx.clone();
            std::thread::spawn(move || loop {
                let job = {
                    let (lock, cvar) = &*st;
                    let mut guard = lock.lock().unwrap();
                    while guard.queue.is_empty() {
                        guard = cvar.wait(guard).unwrap();
                    }
                    guard.queue.pop_front()
                };
                if let Some((gen, idx, path)) = job {
                    let cur_gen = st.0.lock().unwrap().gen;
                    if gen != cur_gen {
                        continue;
                    }
                    if let Some(data) = decode_thumbnail(&path) {
                        let _ = tx_w.send(ThumbResult { gen, idx, data });
                    }
                }
            });
        }

        Self { state, rx }
    }

    fn reset_and_enqueue(&self, jobs: Vec<(usize, PathBuf)>) -> u64 {
        let (lock, cvar) = &*self.state;
        let mut guard = lock.lock().unwrap();
        guard.gen += 1;
        let gen = guard.gen;
        guard.queue.clear();
        for (idx, p) in jobs {
            guard.queue.push_back((gen, idx, p));
        }
        cvar.notify_all();
        gen
    }
}

fn build_css(accent: &str, is_light: bool) -> String {
    let (win_bg, seg_bg, text_fg, input_bg, border_col, pop_bg) = if is_light {
        (
            "rgba(244, 245, 248, 0.90)",
            "rgba(0, 0, 0, 0.06)",
            "#1d1d1f",
            "rgba(0, 0, 0, 0.06)",
            "rgba(0, 0, 0, 0.10)",
            "rgba(250, 250, 252, 0.96)",
        )
    } else {
        (
            "rgba(20, 21, 25, 0.88)",
            "rgba(255, 255, 255, 0.07)",
            "#f5f5f7",
            "rgba(255, 255, 255, 0.08)",
            "rgba(255, 255, 255, 0.12)",
            "rgba(32, 34, 40, 0.96)",
        )
    };

    format!(
        r#"
        window.pizza-win {{
            background-color: {win_bg};
            border-radius: 22px;
            border: 1px solid {border_col};
            color: {text_fg};
            font-family: "Google Sans", "SF Pro Display", "Inter", sans-serif;
        }}
        .mac-header {{
            padding: 14px 18px 12px 18px;
        }}
        .seg-box {{
            background: {seg_bg};
            border-radius: 99px;
            padding: 3px;
        }}
        button.seg-btn {{
            background: transparent;
            color: {text_fg};
            border: none;
            box-shadow: none;
            border-radius: 99px;
            padding: 5px 14px;
            font-size: 12px;
            font-weight: 600;
            min-height: 26px;
        }}
        button.seg-btn:hover {{
            background: alpha({text_fg}, 0.08);
        }}
        button.seg-btn.tab-active {{
            background: {accent};
            color: #111318;
        }}
        entry.mac-search {{
            background: {input_bg};
            color: {text_fg};
            border-radius: 99px;
            border: 1px solid {border_col};
            padding: 2px 12px;
            min-height: 30px;
            font-size: 12px;
            box-shadow: none;
        }}
        button.mac-pill {{
            background: {input_bg};
            color: {text_fg};
            border-radius: 99px;
            border: 1px solid {border_col};
            padding: 5px 14px;
            font-size: 12px;
            font-weight: 600;
            min-height: 28px;
            box-shadow: none;
        }}
        button.mac-pill:hover {{
            background: alpha({accent}, 0.20);
            border-color: {accent};
        }}
        button.wall-card {{
            background: transparent;
            border-radius: 14px;
            border: 2px solid transparent;
            padding: 0;
            box-shadow: none;
        }}
        button.wall-card:hover {{
            border-color: alpha({accent}, 0.85);
        }}
        button.wall-card.active {{
            border-color: {accent};
        }}
        .wall-img {{
            border-radius: 12px;
            border: 1px solid {border_col};
        }}
        .wall-name {{
            background: linear-gradient(to top, rgba(0,0,0,0.72), transparent);
            color: #ffffff;
            font-size: 11px;
            font-weight: 600;
            padding: 14px 10px 7px 10px;
            border-bottom-left-radius: 12px;
            border-bottom-right-radius: 12px;
            opacity: 0;
            transition: opacity 140ms ease;
        }}
        button.wall-card:hover .wall-name {{
            opacity: 1;
        }}
        .wall-badge {{
            background: {accent};
            color: #111318;
            font-size: 10px;
            font-weight: 700;
            border-radius: 99px;
            padding: 2px 7px;
            margin: 7px;
        }}
        popover.mac-pop > contents {{
            background: {pop_bg};
            border: 1px solid {border_col};
            border-radius: 14px;
            padding: 6px;
        }}
        button.pop-item {{
            background: transparent;
            color: {text_fg};
            border: none;
            box-shadow: none;
            border-radius: 9px;
            padding: 7px 12px;
            font-size: 12px;
            font-weight: 500;
        }}
        button.pop-item:hover {{
            background: {accent};
            color: #111318;
        }}
        "#
    )
}

struct AppCtx {
    dir: PathBuf,
    tab: FilterTab,
    query: String,
    current_name: String,
    visible_paths: Vec<PathBuf>,
    pictures: Vec<glib::WeakRef<Picture>>,
    active_gen: u64,
}

fn populate_grid(
    flow: &FlowBox,
    ctx: &Rc<RefCell<AppCtx>>,
    pool: &Rc<ThumbPool>,
) {
    while let Some(child) = flow.first_child() {
        flow.remove(&child);
    }

    let (dir, tab, q, cur_name) = {
        let c = ctx.borrow();
        (c.dir.clone(), c.tab, c.query.trim().to_lowercase(), c.current_name.clone())
    };

    let favs: HashSet<String> = read_list_file("favorites.txt").into_iter().collect();
    let hist = read_list_file("history.txt");
    let hist_set: HashSet<String> = hist.iter().cloned().collect();

    let mut files = collect_wallpapers(&dir);
    if tab == FilterTab::History {
        let mut ordered = Vec::new();
        for h in &hist {
            if let Some(found) = files.iter().find(|p| p.file_name().and_then(|n| n.to_str()) == Some(h.as_str())) {
                ordered.push(found.clone());
            }
        }
        files = ordered;
    }

    let mut filtered = Vec::new();
    for path in files {
        let fname = path.file_name().and_then(|n| n.to_str()).unwrap_or("").to_string();
        if !q.is_empty() && !fname.to_lowercase().contains(&q) {
            continue;
        }
        match tab {
            FilterTab::All => {}
            FilterTab::Favorites => {
                if !favs.contains(&fname) {
                    continue;
                }
            }
            FilterTab::History => {
                if !hist_set.contains(&fname) {
                    continue;
                }
            }
            FilterTab::Video => {
                if !is_video_file(&path) {
                    continue;
                }
            }
        }
        filtered.push(path);
    }

    let mut pics = Vec::with_capacity(filtered.len());
    let mut jobs = Vec::with_capacity(filtered.len());

    for (idx, path) in filtered.iter().enumerate() {
        let fname = path.file_name().and_then(|n| n.to_str()).unwrap_or("").to_string();
        let is_active = !cur_name.is_empty() && (fname == cur_name || path.to_string_lossy() == cur_name);
        let is_fav = favs.contains(&fname);

        let btn = Button::new();
        btn.add_css_class("wall-card");
        if is_active {
            btn.add_css_class("active");
        }
        btn.set_size_request(206, 124);
        btn.set_cursor_from_name(Some("pointer"));

        let overlay = Overlay::new();
        overlay.set_size_request(202, 120);
        overlay.set_overflow(gtk4::Overflow::Hidden);
        overlay.add_css_class("wall-img");

        let pic = Picture::new();
        pic.set_size_request(202, 120);
        pic.set_keep_aspect_ratio(false);
        pic.set_can_shrink(true);
        overlay.set_child(Some(&pic));

        let short_name = path.file_stem().and_then(|s| s.to_str()).unwrap_or(&fname).to_string();
        let label_txt = if is_video_file(path) {
            format!("▶ {}", short_name)
        } else {
            short_name
        };
        let lbl = Label::new(Some(&label_txt));
        lbl.add_css_class("wall-name");
        lbl.set_halign(Align::Fill);
        lbl.set_valign(Align::End);
        lbl.set_xalign(0.0);
        lbl.set_ellipsize(gtk4::pango::EllipsizeMode::End);
        overlay.add_overlay(&lbl);

        if is_active {
            let badge = Label::new(Some("✓"));
            badge.add_css_class("wall-badge");
            badge.set_halign(Align::End);
            badge.set_valign(Align::Start);
            overlay.add_overlay(&badge);
        }

        btn.set_child(Some(&overlay));

        // Left-click: apply wallpaper
        let path_click = path.clone();
        let ctx_c = ctx.clone();
        let flow_c = flow.downgrade();
        let pool_c = pool.clone();
        btn.connect_clicked(move |_| {
            apply_wallpaper(&path_click);
            ctx_c.borrow_mut().current_name = path_click
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or("")
                .to_string();
            if let Some(f) = flow_c.upgrade() {
                populate_grid(&f, &ctx_c, &pool_c);
            }
        });

        // Right-click context menu: Apply, Add/Remove Favorite, Delete
        let rclick = GestureClick::new();
        rclick.set_button(3);
        let btn_w = btn.downgrade();
        let path_r = path.clone();
        let fname_r = fname.clone();
        let ctx_r = ctx.clone();
        let flow_r = flow.downgrade();
        let pool_r = pool.clone();
        rclick.connect_pressed(move |_, _, x, y| {
            let Some(anchor_btn) = btn_w.upgrade() else { return };
            let pop = Popover::new();
            pop.add_css_class("mac-pop");
            pop.set_has_arrow(false);
            pop.set_parent(&anchor_btn);
            pop.set_pointing_to(Some(&gdk::Rectangle::new(x as i32, y as i32, 1, 1)));

            let menu_box = GtkBox::new(Orientation::Vertical, 2);

            let act_apply = Button::with_label("Применить");
            act_apply.add_css_class("pop-item");
            let p_ap = path_r.clone();
            let c_ap = ctx_r.clone();
            let f_ap = flow_r.clone();
            let pl_ap = pool_r.clone();
            let pop_ap = pop.downgrade();
            act_apply.connect_clicked(move |_| {
                if let Some(p) = pop_ap.upgrade() {
                    p.popdown();
                }
                apply_wallpaper(&p_ap);
                c_ap.borrow_mut().current_name = p_ap
                    .file_name()
                    .and_then(|n| n.to_str())
                    .unwrap_or("")
                    .to_string();
                if let Some(f) = f_ap.upgrade() {
                    populate_grid(&f, &c_ap, &pl_ap);
                }
            });

            let fav_lbl = if is_fav { "Убрать из избранного" } else { "В избранное" };
            let act_fav = Button::with_label(fav_lbl);
            act_fav.add_css_class("pop-item");
            let fn_fv = fname_r.clone();
            let c_fv = ctx_r.clone();
            let f_fv = flow_r.clone();
            let pl_fv = pool_r.clone();
            let pop_fv = pop.downgrade();
            act_fav.connect_clicked(move |_| {
                if let Some(p) = pop_fv.upgrade() {
                    p.popdown();
                }
                toggle_favorite(&fn_fv);
                if let Some(f) = f_fv.upgrade() {
                    populate_grid(&f, &c_fv, &pl_fv);
                }
            });

            let act_del = Button::with_label("Удалить файл");
            act_del.add_css_class("pop-item");
            let p_dl = path_r.clone();
            let c_dl = ctx_r.clone();
            let f_dl = flow_r.clone();
            let pl_dl = pool_r.clone();
            let pop_dl = pop.downgrade();
            act_del.connect_clicked(move |_| {
                if let Some(p) = pop_dl.upgrade() {
                    p.popdown();
                }
                let _ = fs::remove_file(&p_dl);
                if let Some(f) = f_dl.upgrade() {
                    populate_grid(&f, &c_dl, &pl_dl);
                }
            });

            menu_box.append(&act_apply);
            menu_box.append(&act_fav);
            menu_box.append(&act_del);
            pop.set_child(Some(&menu_box));
            pop.popup();
        });
        btn.add_controller(rclick);

        pics.push(pic.downgrade());
        jobs.push((idx, path.clone()));
        flow.insert(&btn, -1);
    }

    let gen = pool.reset_and_enqueue(jobs);
    let mut c = ctx.borrow_mut();
    c.visible_paths = filtered;
    c.pictures = pics;
    c.active_gen = gen;
}

fn run_json_mode(dir: &Path) {
    let favs: HashSet<String> = read_list_file("favorites.txt").into_iter().collect();
    let files = collect_wallpapers(dir);
    let mut items = Vec::with_capacity(files.len());
    for p in &files {
        let name = p.file_name().and_then(|n| n.to_str()).unwrap_or("").to_string();
        let stem = p.file_stem().and_then(|n| n.to_str()).unwrap_or(&name).to_string();
        let cache_file = cache_path_for(p);
        if !cache_file.is_file() {
            let _ = decode_thumbnail(p);
        }
        let obj = serde_json::json!({
            "name": name,
            "stem": stem,
            "path": p.to_string_lossy(),
            "thumb": if cache_file.is_file() { format!("file://{}", cache_file.to_string_lossy()) } else { format!("file://{}", p.to_string_lossy()) },
            "isVideo": is_video_file(p),
            "isFav": favs.contains(&name),
        });
        items.push(obj);
    }
    println!("{}", serde_json::Value::Array(items));
}

fn main() {
    let args: Vec<String> = env::args().collect();
    if args.iter().any(|a| a == "--json") {
        let dir = args
            .iter()
            .skip(1)
            .find(|a| !a.starts_with("--"))
            .map(PathBuf::from)
            .unwrap_or_else(read_wallpaper_dir);
        run_json_mode(&dir);
        return;
    }
    let app = Application::builder().application_id(APP_ID).build();

    app.connect_activate(|app| {
        let (accent, is_light) = read_matugen_accent();
        let css = CssProvider::new();
        css.load_from_data(&build_css(&accent, is_light));
        if let Some(display) = gdk::Display::default() {
            gtk4::style_context_add_provider_for_display(
                &display,
                &css,
                gtk4::STYLE_PROVIDER_PRIORITY_APPLICATION,
            );
        }

        let win = ApplicationWindow::builder()
            .application(app)
            .title("Обои · Pizza Shell")
            .default_width(920)
            .default_height(540)
            .decorated(false)
            .build();
        win.add_css_class("pizza-win");

        let root_box = GtkBox::new(Orientation::Vertical, 0);

        // Clean macOS Header (no traffic-light buttons; Esc closes)
        let header = GtkBox::new(Orientation::Horizontal, 10);
        header.add_css_class("mac-header");

        let seg_box = GtkBox::new(Orientation::Horizontal, 2);
        seg_box.add_css_class("seg-box");

        let tab_all = Button::with_label("Все");
        tab_all.add_css_class("seg-btn");
        tab_all.add_css_class("tab-active");
        let tab_fav = Button::with_label("Избранное");
        tab_fav.add_css_class("seg-btn");
        let tab_hist = Button::with_label("История");
        tab_hist.add_css_class("seg-btn");
        let tab_vid = Button::with_label("Видео");
        tab_vid.add_css_class("seg-btn");

        seg_box.append(&tab_all);
        seg_box.append(&tab_fav);
        seg_box.append(&tab_hist);
        seg_box.append(&tab_vid);

        let spacer = GtkBox::new(Orientation::Horizontal, 0);
        spacer.set_hexpand(true);

        let search = SearchEntry::new();
        search.add_css_class("mac-search");
        search.set_placeholder_text(Some("Поиск..."));
        search.set_width_request(190);
        search.set_valign(Align::Center);

        let rand_btn = Button::with_label("Случайные");
        rand_btn.add_css_class("mac-pill");
        rand_btn.set_valign(Align::Center);

        let folder_btn = Button::with_label("Папка");
        folder_btn.add_css_class("mac-pill");
        folder_btn.set_valign(Align::Center);

        header.append(&seg_box);
        header.append(&spacer);
        header.append(&search);
        header.append(&rand_btn);
        header.append(&folder_btn);

        // Scrollable Grid
        let scroll = ScrolledWindow::new();
        scroll.set_vexpand(true);
        scroll.set_hexpand(true);

        let flow = FlowBox::new();
        flow.set_valign(Align::Start);
        flow.set_max_children_per_line(6);
        flow.set_min_children_per_line(2);
        flow.set_column_spacing(12);
        flow.set_row_spacing(12);
        flow.set_margin_top(6);
        flow.set_margin_bottom(16);
        flow.set_margin_start(18);
        flow.set_margin_end(18);
        flow.set_selection_mode(SelectionMode::None);
        scroll.set_child(Some(&flow));

        let ctx = Rc::new(RefCell::new(AppCtx {
            dir: read_wallpaper_dir(),
            tab: FilterTab::All,
            query: String::new(),
            current_name: read_current_wallpaper(),
            visible_paths: Vec::new(),
            pictures: Vec::new(),
            active_gen: 0,
        }));
        let pool = Rc::new(ThumbPool::new());

        let ctx_t = ctx.clone();
        let pool_t = pool.clone();
        glib::timeout_add_local(Duration::from_millis(30), move || {
            let mut processed = 0;
            while processed < 8 {
                match pool_t.rx.try_recv() {
                    Ok(res) => {
                        processed += 1;
                        let c = ctx_t.borrow();
                        if res.gen != c.active_gen {
                            continue;
                        }
                        if let Some(weak_pic) = c.pictures.get(res.idx) {
                            if let Some(pic) = weak_pic.upgrade() {
                                let (bytes, w, h, stride, has_alpha) = res.data;
                                let gbytes = glib::Bytes::from_owned(bytes);
                                let pb = gdk_pixbuf::Pixbuf::from_bytes(
                                    &gbytes,
                                    gdk_pixbuf::Colorspace::Rgb,
                                    has_alpha,
                                    8,
                                    w,
                                    h,
                                    stride,
                                );
                                let tex = gdk::Texture::for_pixbuf(&pb);
                                pic.set_paintable(Some(&tex));
                            }
                        }
                    }
                    Err(_) => break,
                }
            }
            glib::ControlFlow::Continue
        });

        populate_grid(&flow, &ctx, &pool);

        // Filter tab handlers
        let all_tabs = [
            (tab_all.clone(), FilterTab::All),
            (tab_fav.clone(), FilterTab::Favorites),
            (tab_hist.clone(), FilterTab::History),
            (tab_vid.clone(), FilterTab::Video),
        ];
        for (btn, target_tab) in &all_tabs {
            let btn_list: Vec<Button> = all_tabs.iter().map(|(b, _)| b.clone()).collect();
            let t = *target_tab;
            let flow_r = flow.downgrade();
            let ctx_r = ctx.clone();
            let pool_r = pool.clone();
            btn.connect_clicked(move |clicked| {
                for b in &btn_list {
                    b.remove_css_class("tab-active");
                }
                clicked.add_css_class("tab-active");
                ctx_r.borrow_mut().tab = t;
                if let Some(f) = flow_r.upgrade() {
                    populate_grid(&f, &ctx_r, &pool_r);
                }
            });
        }

        // Search
        let flow_s = flow.downgrade();
        let ctx_s = ctx.clone();
        let pool_s = pool.clone();
        search.connect_search_changed(move |se| {
            ctx_s.borrow_mut().query = se.text().to_string();
            if let Some(f) = flow_s.upgrade() {
                populate_grid(&f, &ctx_s, &pool_s);
            }
        });

        // Random
        let flow_rnd = flow.downgrade();
        let ctx_rnd = ctx.clone();
        let pool_rnd = pool.clone();
        rand_btn.connect_clicked(move |_| {
            let chosen = {
                let c = ctx_rnd.borrow();
                if c.visible_paths.is_empty() {
                    None
                } else {
                    let nanos = SystemTime::now()
                        .duration_since(UNIX_EPOCH)
                        .map(|d| d.subsec_nanos() as usize)
                        .unwrap_or(0);
                    Some(c.visible_paths[nanos % c.visible_paths.len()].clone())
                }
            };
            if let Some(p) = chosen {
                apply_wallpaper(&p);
                ctx_rnd.borrow_mut().current_name = p
                    .file_name()
                    .and_then(|n| n.to_str())
                    .unwrap_or("")
                    .to_string();
                if let Some(f) = flow_rnd.upgrade() {
                    populate_grid(&f, &ctx_rnd, &pool_rnd);
                }
            }
        });

        // Folder chooser
        let win_f = win.downgrade();
        let flow_f = flow.downgrade();
        let ctx_f = ctx.clone();
        let pool_f = pool.clone();
        folder_btn.connect_clicked(move |_| {
            if let Some(w) = win_f.upgrade() {
                let dialog = FileChooserNative::new(
                    Some("Выберите папку с обоями"),
                    Some(&w),
                    FileChooserAction::SelectFolder,
                    Some("Выбрать"),
                    Some("Отмена"),
                );
                let flow_cb = flow_f.clone();
                let ctx_cb = ctx_f.clone();
                let pool_cb = pool_f.clone();
                dialog.connect_response(move |d, resp| {
                    if resp == ResponseType::Accept {
                        if let Some(p) = d.file().and_then(|f| f.path()) {
                            ctx_cb.borrow_mut().dir = p;
                            if let Some(f) = flow_cb.upgrade() {
                                populate_grid(&f, &ctx_cb, &pool_cb);
                            }
                        }
                    }
                    d.destroy();
                });
                dialog.show();
            }
        });

        // Esc to close (Capture phase so SearchEntry/ScrolledWindow cannot swallow Esc)
        let key_ctrl = EventControllerKey::new();
        key_ctrl.set_propagation_phase(gtk4::PropagationPhase::Capture);
        let win_k = win.downgrade();
        key_ctrl.connect_key_pressed(move |_, key, _, _| {
            if key == gdk::Key::Escape {
                if let Some(w) = win_k.upgrade() {
                    w.close();
                }
                return glib::Propagation::Stop;
            }
            glib::Propagation::Proceed
        });
        win.add_controller(key_ctrl);

        root_box.append(&header);
        root_box.append(&scroll);
        win.set_child(Some(&root_box));
        win.present();
    });

    app.run();
}
