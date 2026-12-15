use gtk4::gdk;
use gtk4::gdk_pixbuf;
use gtk4::glib;
use gtk4::prelude::*;
use gtk4::{
    Align, Application, ApplicationWindow, Box as GtkBox, Button, CssProvider, EventControllerKey,
    FlowBox, FlowBoxChild, Label, Orientation, Overlay, Picture, ScrolledWindow, SearchEntry,
    SelectionMode, FileChooserNative, FileChooserAction, ResponseType,
};
use std::cell::RefCell;
use std::env;
use std::fs;
use std::path::{Path, PathBuf};
use std::process::Command;
use std::rc::Rc;

const APP_ID: &str = "dev.pizzamacos.Wallpapers";

fn home_dir() -> PathBuf {
    env::var("HOME").map(PathBuf::from).unwrap_or_else(|_| PathBuf::from("/tmp"))
}

fn read_wallpaper_dir() -> PathBuf {
    let settings_path = home_dir().join(".config/serpantinum/settings.json");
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
    let cache = home_dir().join(".cache/serpantinum/wallpaper");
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

fn is_image_file(path: &Path) -> bool {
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
            if p.is_file() && is_image_file(&p) {
                files.push(p);
            }
        }
    }
    files.sort();
    files
}

fn apply_wallpaper(path: &Path) {
    let path_str = path.to_string_lossy().to_string();
    let bin = home_dir().join("Project/pizza-shell/bin/serpantinum");
    let _ = Command::new(bin)
        .args(["ipc", "call", "wallpaper", "setWallpaper", "all", &path_str, "fade"])
        .spawn();
}

fn build_css(accent: &str, is_light: bool) -> String {
    let (win_bg, card_bg, text_fg, sub_fg, input_bg, border_col) = if is_light {
        (
            "rgba(245, 246, 248, 0.92)",
            "rgba(255, 255, 255, 0.72)",
            "#1d1d1f",
            "rgba(29, 29, 31, 0.62)",
            "rgba(0, 0, 0, 0.06)",
            "rgba(0, 0, 0, 0.12)",
        )
    } else {
        (
            "rgba(24, 25, 29, 0.92)",
            "rgba(38, 40, 46, 0.72)",
            "#f5f5f7",
            "rgba(245, 245, 247, 0.62)",
            "rgba(255, 255, 255, 0.09)",
            "rgba(255, 255, 255, 0.14)",
        )
    };

    format!(
        r#"
        window.pizza-win {{
            background-color: {win_bg};
            border-radius: 20px;
            border: 1px solid {border_col};
            color: {text_fg};
            font-family: "Google Sans", "SF Pro Display", "Inter", sans-serif;
        }}
        .mac-header {{
            padding: 14px 18px 10px 18px;
            border-bottom: 1px solid {border_col};
        }}
        .mac-title {{
            font-size: 15px;
            font-weight: 700;
            color: {text_fg};
        }}
        .mac-sub {{
            font-size: 11px;
            color: {sub_fg};
        }}
        .tl-btn {{
            min-width: 13px;
            min-height: 13px;
            padding: 0;
            border-radius: 99px;
            border: none;
            box-shadow: none;
        }}
        .tl-close {{ background: #ff5f57; }}
        .tl-min {{ background: #febc2e; }}
        .tl-max {{ background: #28c840; }}
        entry.mac-search {{
            background: {input_bg};
            color: {text_fg};
            border-radius: 16px;
            border: 1px solid {border_col};
            padding: 4px 12px;
            min-height: 32px;
        }}
        button.mac-pill {{
            background: {input_bg};
            color: {text_fg};
            border-radius: 16px;
            border: 1px solid {border_col};
            padding: 6px 14px;
            font-size: 12px;
            font-weight: 600;
        }}
        button.mac-pill:hover {{
            background: alpha({accent}, 0.22);
            border-color: {accent};
        }}
        .wall-card {{
            background: {card_bg};
            border-radius: 16px;
            border: 2px solid transparent;
            padding: 0;
            transition: all 140ms ease;
        }}
        .wall-card:hover {{
            border-color: alpha({accent}, 0.75);
        }}
        .wall-card.active {{
            border-color: {accent};
        }}
        .wall-img {{
            border-radius: 14px;
        }}
        .wall-name {{
            background: linear-gradient(to top, rgba(0,0,0,0.72), transparent);
            color: #ffffff;
            font-size: 11px;
            font-weight: 600;
            padding: 16px 10px 8px 10px;
            border-bottom-left-radius: 14px;
            border-bottom-right-radius: 14px;
        }}
        .wall-badge {{
            background: {accent};
            color: #111318;
            font-size: 10px;
            font-weight: 700;
            border-radius: 99px;
            padding: 2px 8px;
            margin: 8px;
        }}
        "#
    )
}

fn populate_grid(
    flow: &FlowBox,
    dir: &Path,
    query: &str,
    current_name: Rc<RefCell<String>>,
) {
    while let Some(child) = flow.first_child() {
        flow.remove(&child);
    }

    let q = query.trim().to_lowercase();
    let files = collect_wallpapers(dir);

    for path in files {
        let fname = path
            .file_name()
            .and_then(|n| n.to_str())
            .unwrap_or("")
            .to_string();
        if !q.is_empty() && !fname.to_lowercase().contains(&q) {
            continue;
        }

        let is_active = {
            let cur = current_name.borrow();
            !cur.is_empty() && (fname == *cur || path.to_string_lossy() == *cur)
        };

        let btn = Button::new();
        btn.add_css_class("wall-card");
        if is_active {
            btn.add_css_class("active");
        }
        btn.set_size_request(224, 134);
        btn.set_cursor_from_name(Some("pointer"));

        let overlay = Overlay::new();
        overlay.set_size_request(220, 130);
        overlay.set_overflow(gtk4::Overflow::Hidden);
        overlay.add_css_class("wall-img");

        let pic = Picture::new();
        pic.set_size_request(220, 130);
        pic.set_keep_aspect_ratio(false);
        pic.set_can_shrink(true);

        // Load scaled thumbnail quickly in background thread (send raw RGBA/RGB bytes)
        let (tx, rx) = std::sync::mpsc::channel::<Option<(Vec<u8>, i32, i32, i32, bool)>>();
        let p_clone = path.clone();
        std::thread::spawn(move || {
            let data = gdk_pixbuf::Pixbuf::from_file_at_scale(&p_clone, 320, 200, true)
                .ok()
                .map(|pb| {
                    let bytes = pb.read_pixel_bytes().to_vec();
                    (bytes, pb.width(), pb.height(), pb.rowstride(), pb.has_alpha())
                });
            let _ = tx.send(data);
        });
        let pic_weak = pic.downgrade();
        glib::timeout_add_local(std::time::Duration::from_millis(16), move || {
            match rx.try_recv() {
                Ok(data_opt) => {
                    if let (Some(pic_up), Some((bytes, w, h, stride, has_alpha))) = (pic_weak.upgrade(), data_opt) {
                        let gbytes = glib::Bytes::from_owned(bytes);
                        let pb = gdk_pixbuf::Pixbuf::from_bytes(&gbytes, gdk_pixbuf::Colorspace::Rgb, has_alpha, 8, w, h, stride);
                        let tex = gdk::Texture::for_pixbuf(&pb);
                        pic_up.set_paintable(Some(&tex));
                    }
                    glib::ControlFlow::Break
                }
                Err(std::sync::mpsc::TryRecvError::Empty) => glib::ControlFlow::Continue,
                Err(std::sync::mpsc::TryRecvError::Disconnected) => glib::ControlFlow::Break,
            }
        });

        overlay.set_child(Some(&pic));

        let short_name = path
            .file_stem()
            .and_then(|s| s.to_str())
            .unwrap_or(&fname)
            .to_string();
        let lbl = Label::new(Some(&short_name));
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

        let path_click = path.clone();
        let cur_ref = current_name.clone();
        let flow_weak = flow.downgrade();
        let dir_clone = dir.to_path_buf();
        let q_clone = query.to_string();
        btn.connect_clicked(move |_| {
            apply_wallpaper(&path_click);
            *cur_ref.borrow_mut() = path_click
                .file_name()
                .and_then(|n| n.to_str())
                .unwrap_or("")
                .to_string();
            if let Some(f) = flow_weak.upgrade() {
                let mut child = f.first_child();
                while let Some(c) = child {
                    if let Some(fb_child) = c.downcast_ref::<FlowBoxChild>() {
                        if let Some(b) = fb_child.child().and_then(|w| w.downcast::<Button>().ok()) {
                            b.remove_css_class("active");
                        }
                    }
                    child = c.next_sibling();
                }
            }
            let _ = (&dir_clone, &q_clone);
        });

        flow.insert(&btn, -1);
    }
}

fn main() {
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
            .default_width(960)
            .default_height(600)
            .decorated(false)
            .build();
        win.add_css_class("pizza-win");

        let root_box = GtkBox::new(Orientation::Vertical, 0);

        // macOS Header
        let header = GtkBox::new(Orientation::Horizontal, 12);
        header.add_css_class("mac-header");

        let tl_box = GtkBox::new(Orientation::Horizontal, 8);
        tl_box.set_valign(Align::Center);
        let btn_close = Button::new();
        btn_close.add_css_class("tl-btn");
        btn_close.add_css_class("tl-close");
        let win_c = win.downgrade();
        btn_close.connect_clicked(move |_| {
            if let Some(w) = win_c.upgrade() {
                w.close();
            }
        });
        let btn_min = Button::new();
        btn_min.add_css_class("tl-btn");
        btn_min.add_css_class("tl-min");
        let win_m = win.downgrade();
        btn_min.connect_clicked(move |_| {
            if let Some(w) = win_m.upgrade() {
                w.minimize();
            }
        });
        let btn_max = Button::new();
        btn_max.add_css_class("tl-btn");
        btn_max.add_css_class("tl-max");
        let win_x = win.downgrade();
        btn_max.connect_clicked(move |_| {
            if let Some(w) = win_x.upgrade() {
                if w.is_maximized() {
                    w.unmaximize();
                } else {
                    w.maximize();
                }
            }
        });
        tl_box.append(&btn_close);
        tl_box.append(&btn_min);
        tl_box.append(&btn_max);

        let title_box = GtkBox::new(Orientation::Vertical, 1);
        title_box.set_valign(Align::Center);
        let title_lbl = Label::new(Some("Обои · Pizza Shell"));
        title_lbl.add_css_class("mac-title");
        title_lbl.set_xalign(0.0);

        let current_dir = Rc::new(RefCell::new(read_wallpaper_dir()));
        let sub_lbl = Label::new(Some(&current_dir.borrow().to_string_lossy()));
        sub_lbl.add_css_class("mac-sub");
        sub_lbl.set_xalign(0.0);
        sub_lbl.set_ellipsize(gtk4::pango::EllipsizeMode::Middle);

        title_box.append(&title_lbl);
        title_box.append(&sub_lbl);

        let spacer = GtkBox::new(Orientation::Horizontal, 0);
        spacer.set_hexpand(true);

        let search = SearchEntry::new();
        search.add_css_class("mac-search");
        search.set_placeholder_text(Some("Поиск обоев..."));
        search.set_width_request(220);
        search.set_valign(Align::Center);

        let folder_btn = Button::with_label("Папка");
        folder_btn.add_css_class("mac-pill");
        folder_btn.set_valign(Align::Center);

        header.append(&tl_box);
        header.append(&title_box);
        header.append(&spacer);
        header.append(&search);
        header.append(&folder_btn);

        // Scrollable Grid
        let scroll = ScrolledWindow::new();
        scroll.set_vexpand(true);
        scroll.set_hexpand(true);

        let flow = FlowBox::new();
        flow.set_valign(Align::Start);
        flow.set_max_children_per_line(6);
        flow.set_min_children_per_line(2);
        flow.set_column_spacing(14);
        flow.set_row_spacing(14);
        flow.set_margin_top(16);
        flow.set_margin_bottom(18);
        flow.set_margin_start(18);
        flow.set_margin_end(18);
        flow.set_selection_mode(SelectionMode::None);

        scroll.set_child(Some(&flow));

        let current_name = Rc::new(RefCell::new(read_current_wallpaper()));
        populate_grid(&flow, &current_dir.borrow(), "", current_name.clone());

        let flow_s = flow.downgrade();
        let dir_s = current_dir.clone();
        let cur_s = current_name.clone();
        search.connect_search_changed(move |se| {
            if let Some(f) = flow_s.upgrade() {
                populate_grid(&f, &dir_s.borrow(), &se.text(), cur_s.clone());
            }
        });

        let win_f = win.downgrade();
        let flow_f = flow.downgrade();
        let dir_f = current_dir.clone();
        let cur_f = current_name.clone();
        let sub_f = sub_lbl.downgrade();
        let search_f = search.downgrade();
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
                let dir_cb = dir_f.clone();
                let cur_cb = cur_f.clone();
                let sub_cb = sub_f.clone();
                let search_cb = search_f.clone();
                dialog.connect_response(move |d, resp| {
                    if resp == ResponseType::Accept {
                        if let Some(p) = d.file().and_then(|f| f.path()) {
                            *dir_cb.borrow_mut() = p.clone();
                            if let Some(s) = sub_cb.upgrade() {
                                s.set_text(&p.to_string_lossy());
                            }
                            let q = search_cb.upgrade().map(|se| se.text().to_string()).unwrap_or_default();
                            if let Some(f) = flow_cb.upgrade() {
                                populate_grid(&f, &p, &q, cur_cb.clone());
                            }
                        }
                    }
                    d.destroy();
                });
                dialog.show();
            }
        });

        // Esc to close
        let key_ctrl = EventControllerKey::new();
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
