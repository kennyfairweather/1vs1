#define COOP_MAP_GRID_COLS 5
#define COOP_MAP_GRID_ROWS 3
#define COOP_MAP_GRID_PER_PAGE 15
#define COOP_MAP_MAX_VIEW 256
#define COOP_FOLDER_MAX 9

.float coop_page;
.float coop_folder;
.float coop_hover_idx;
.float coop_sel_idx;
.float coop_last_click_idx;
.float coop_last_click_time;
.float coop_cache_page;
.float coop_cache_count;
.float coop_cache_folder;
.entity coop_map_grid;

float coop_view_count;
float coop_view_is_folder[COOP_MAP_MAX_VIEW];
float coop_view_id[COOP_MAP_MAX_VIEW]; // folder_id if folder, else map_list index
float coop_folder_counts[COOP_FOLDER_MAX + 1];
float coop_folder_first_map[COOP_FOLDER_MAX + 1];

string coop_map_tile_pic[COOP_MAP_GRID_PER_PAGE];
string coop_map_tile_label[COOP_MAP_GRID_PER_PAGE];
string coop_maps_page_text;
entity coop_maps_page_label;
entity coop_maps_back_btn;
entity coop_maps_prev_btn;
entity coop_maps_next_btn;

float(string m) coop_map_folder_of {
	float len = strlen(m);
	if (len >= 4) {
		string c0 = str_sub(m, 0, 1);
		string c1 = str_sub(m, 1, 1);
		string c2 = str_sub(m, 2, 1);
		if ((c0 == "e" || c0 == "E") && (c2 == "m" || c2 == "M")) {
			float ep = 0;
			if (c1 == "1") ep = 1;
			else if (c1 == "2") ep = 2;
			else if (c1 == "3") ep = 3;
			else if (c1 == "4") ep = 4;
			if (ep > 0) {
				if (len >= 8 && str_sub(m, len - 4, 4) == "_esb") {
					if (ep <= 4)
						return 4 + ep; // 5=StarWars 1 .. 8=StarWars 4
				} else {
					return ep; // 1=Episode 1 .. 4=Episode 4
				}
			}
		}
	}
	if (len >= 9 && str_sub(m, 0, 5) == "rub2m" && str_sub(m, len - 4, 4) == "_esb")
		return 9; // StarWars Rubicon
	return 0;
}

string(float fid) coop_folder_name {
	if (fid == 1) return "Episode 1";
	if (fid == 2) return "Episode 2";
	if (fid == 3) return "Episode 3";
	if (fid == 4) return "Episode 4";
	if (fid == 5) return "StarWars 1";
	if (fid == 6) return "StarWars 2";
	if (fid == 7) return "StarWars 3";
	if (fid == 8) return "StarWars 4";
	if (fid == 9) return "StarWars Rubicon";
	return "Maps";
}

string(string m) coop_map_find_pic {
	string p;
	p = strcat("maps/", m);
	if (file_exists_image(p)) return p;
	p = strcat("levelshots/", m);
	if (file_exists_image(p)) return p;
	p = strcat("gfx/", m, "_mini");
	if (file_exists_image(p)) return p;
	p = strcat("gfx/", m, "_radar");
	if (file_exists_image(p)) return p;
	return "gfx/m_nomap";
}

float() coop_maps_raw_total {
	if (!map_list_init_done)
		return 0;
	return str_array_size(map_list);
}

void(entity me) coop_maps_rebuild_view {
	float raw_total = coop_maps_raw_total();
	float i, f;
	for (f = 0; f <= COOP_FOLDER_MAX; f++) {
		coop_folder_counts[f] = 0;
		coop_folder_first_map[f] = -1;
	}
	for (i = 0; i < raw_total; i++) {
		string m = str_array_get(map_list, i);
		f = coop_map_folder_of(m);
		coop_folder_counts[f] = coop_folder_counts[f] + 1;
		if (coop_folder_first_map[f] < 0)
			coop_folder_first_map[f] = i;
	}

	coop_view_count = 0;
	if (me.coop_folder == 0) {
		// Folders first: Episode 1..4, then StarWars 1..3
		for (f = 1; f <= COOP_FOLDER_MAX; f++) {
			if (coop_folder_counts[f] > 0 && coop_view_count < COOP_MAP_MAX_VIEW) {
				coop_view_is_folder[coop_view_count] = 1;
				coop_view_id[coop_view_count] = f;
				coop_view_count++;
			}
		}
		// Standalone / custom Coop maps
		for (i = 0; i < raw_total && coop_view_count < COOP_MAP_MAX_VIEW; i++) {
			if (coop_map_folder_of(str_array_get(map_list, i)) == 0) {
				coop_view_is_folder[coop_view_count] = 0;
				coop_view_id[coop_view_count] = i;
				coop_view_count++;
			}
		}
	} else {
		for (i = 0; i < raw_total && coop_view_count < COOP_MAP_MAX_VIEW; i++) {
			if (coop_map_folder_of(str_array_get(map_list, i)) == me.coop_folder) {
				coop_view_is_folder[coop_view_count] = 0;
				coop_view_id[coop_view_count] = i;
				coop_view_count++;
			}
		}
	}
}

float() coop_maps_page_count {
	if (coop_view_count <= 0) return 1;
	return ceil(coop_view_count / COOP_MAP_GRID_PER_PAGE);
}

void(entity me) coop_maps_refresh_cache {
	float raw_total = coop_maps_raw_total();
	if (me.coop_cache_count != raw_total || me.coop_cache_folder != me.coop_folder) {
		coop_maps_rebuild_view(me);
		me.coop_cache_page = -1;
	}

	float pages = coop_maps_page_count();
	if (me.coop_page < 0) me.coop_page = 0;
	if (me.coop_page >= pages) me.coop_page = pages - 1;

	if (me.coop_cache_page == me.coop_page && me.coop_cache_count == raw_total && me.coop_cache_folder == me.coop_folder)
		return;

	me.coop_cache_page = me.coop_page;
	me.coop_cache_count = raw_total;
	me.coop_cache_folder = me.coop_folder;

	float base = me.coop_page * COOP_MAP_GRID_PER_PAGE;
	float i;
	for (i = 0; i < COOP_MAP_GRID_PER_PAGE; i++) {
		str_unzone_ifneeded(coop_map_tile_pic[i]);
		str_unzone_ifneeded(coop_map_tile_label[i]);
		if (base + i < coop_view_count) {
			float idx = base + i;
			if (coop_view_is_folder[idx]) {
				float fid = coop_view_id[idx];
				float first_m = coop_folder_first_map[fid];
				string p = (first_m >= 0) ? coop_map_find_pic(str_array_get(map_list, first_m)) : "gfx/m_nomap";
				if (p != "")
					precache_pic(p);
				coop_map_tile_pic[i] = str_zone_ifneeded(p);
				coop_map_tile_label[i] = str_zone_ifneeded(strcat(coop_folder_name(fid), " (", ftos(coop_folder_counts[fid]), ")"));
			} else {
				string m = str_array_get(map_list, coop_view_id[idx]);
				string p = coop_map_find_pic(m);
				if (p != "")
					precache_pic(p);
				coop_map_tile_pic[i] = str_zone_ifneeded(p);
				string disp = (strlen(m) > 22) ? strcat(str_sub(m, 0, 20), "..") : m;
				coop_map_tile_label[i] = str_zone_ifneeded(disp);
			}
		} else {
			coop_map_tile_pic[i] = "";
			coop_map_tile_label[i] = "";
		}
	}
	if (coop_maps_page_label) {
		string lbl;
		if (raw_total <= 0) {
			lbl = "Loading maps...";
		} else if (me.coop_folder > 0) {
			lbl = strcat(coop_folder_name(me.coop_folder), "  -  Page ", ftos(me.coop_page + 1), " / ", ftos(pages), "  (", ftos(coop_view_count), " maps)");
		} else {
			lbl = strcat("All Maps  -  Page ", ftos(me.coop_page + 1), " / ", ftos(pages), "  (", ftos(raw_total), " total)");
		}
		str_unzone_ifneeded(coop_maps_page_text);
		coop_maps_page_text = str_zone_ifneeded(lbl);
		coop_maps_page_label.setText(coop_maps_page_label, coop_maps_page_text);
	}
	if (coop_maps_back_btn)
		coop_maps_back_btn.disabled = (me.coop_folder == 0);
	if (coop_maps_prev_btn)
		coop_maps_prev_btn.disabled = (me.coop_page <= 0);
	if (coop_maps_next_btn)
		coop_maps_next_btn.disabled = (me.coop_page >= pages - 1);
}

void(entity me, float fid) coop_maps_set_folder {
	if (fid != me.coop_folder) {
		me.coop_folder = fid;
		me.coop_page = 0;
		me.coop_hover_idx = -1;
		me.coop_sel_idx = -1;
		me.coop_last_click_idx = -1;
		coop_maps_refresh_cache(me);
	}
}

void(entity me, float p) coop_maps_set_page {
	float pages = coop_maps_page_count();
	if (p < 0) p = 0;
	if (p >= pages) p = pages - 1;
	if (p != me.coop_page) {
		me.coop_page = p;
		me.coop_hover_idx = -1;
		me.coop_sel_idx = -1;
		me.coop_last_click_idx = -1;
		coop_maps_refresh_cache(me);
	}
}

void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_coopmapgrid_resize {
	me.origin = absOrigin;
	me.size = absSize;
	me.realFontSize_y = (me.fontSize * 0.85) / absSize_y;
	me.realFontSize_x = (me.fontSize * 0.85) / absSize_x;
}

float(entity me, vector pos) coop_map_grid_hit {
	if (pos_x < 0 || pos_x >= 1 || pos_y < 0 || pos_y >= 1)
		return -1;
	float c = floor(pos_x * COOP_MAP_GRID_COLS);
	float r = floor(pos_y * COOP_MAP_GRID_ROWS);
	if (c < 0 || c >= COOP_MAP_GRID_COLS || r < 0 || r >= COOP_MAP_GRID_ROWS)
		return -1;
	float idx = me.coop_page * COOP_MAP_GRID_PER_PAGE + r * COOP_MAP_GRID_COLS + c;
	if (idx >= coop_view_count)
		return -1;
	return idx;
}

float(entity me, vector pos) gui_rexuiz_coopmapgrid_mousemove {
	me.coop_hover_idx = coop_map_grid_hit(me, pos);
	return 1;
}

float(entity me, vector pos) gui_rexuiz_coopmapgrid_mousepress {
	float idx = coop_map_grid_hit(me, pos);
	me.coop_sel_idx = idx;
	if (idx >= 0) {
		if (coop_view_is_folder[idx]) {
			// Single click opens folder immediately
			coop_maps_set_folder(me, coop_view_id[idx]);
			return 1;
		}
		if (idx == me.coop_last_click_idx && time < me.coop_last_click_time) {
			string m = str_array_get(map_list, coop_view_id[idx]);
			if (m != "" && m != map_shortname) {
				localcmd(strcat("cmd vote call gotomap ", m, ";"));
				gui_hide();
				gui_hide();
			}
			me.coop_last_click_idx = -1;
			return 1;
		}
		me.coop_last_click_idx = idx;
		me.coop_last_click_time = time + 0.45;
	}
	return 1;
}

float(entity me, float scan, float ascii, float shift) gui_rexuiz_coopmapgrid_keydown {
	if (scan == VM_K_BACKSPACE && me.coop_folder > 0) {
		coop_maps_set_folder(me, 0);
		return 1;
	}
	if (scan == VM_K_LEFTARROW || scan == VM_K_PGUP || scan == VM_K_MWHEELUP) {
		coop_maps_set_page(me, me.coop_page - 1);
		return 1;
	}
	if (scan == VM_K_RIGHTARROW || scan == VM_K_PGDN || scan == VM_K_MWHEELDOWN) {
		coop_maps_set_page(me, me.coop_page + 1);
		return 1;
	}
	return 0;
}

void(entity me) gui_rexuiz_coopmapgrid_draw {
	coop_maps_refresh_cache(me);
	if (coop_maps_raw_total() <= 0) {
		gui_draw_text('0.42 0.48 0', _("Loading maps..."), me.realFontSize, SKINCOLOR_TEXT, SKINALPHA_TEXT, 0);
		return;
	}

	float cell_w = 1.0 / COOP_MAP_GRID_COLS;
	float cell_h = 1.0 / COOP_MAP_GRID_ROWS;
	float pad_x = 0.008;
	float pad_y = 0.012;
	float base = me.coop_page * COOP_MAP_GRID_PER_PAGE;
	float r, c, slot, idx;

	for (r = 0; r < COOP_MAP_GRID_ROWS; r++) {
		for (c = 0; c < COOP_MAP_GRID_COLS; c++) {
			slot = r * COOP_MAP_GRID_COLS + c;
			idx = base + slot;
			if (idx >= coop_view_count)
				continue;

			float is_dir = coop_view_is_folder[idx];
			string pic = coop_map_tile_pic[slot];
			string disp = coop_map_tile_label[slot];
			float is_cur = 0;
			if (!is_dir)
				is_cur = (str_array_get(map_list, coop_view_id[idx]) == map_shortname);
			float is_sel = (idx == me.coop_sel_idx);
			float is_hov = (idx == me.coop_hover_idx);

			vector o = eX * (c * cell_w + pad_x) + eY * (r * cell_h + pad_y);
			vector sz = eX * (cell_w - pad_x * 2) + eY * (cell_h - pad_y * 2);

			// Folder tab notch along top-left for folder tiles
			float top_off = 0;
			vector dir_col = '0.88 0.68 0.22'; // Gold for Episode 1..4
			if (is_dir) {
				if (coop_view_id[idx] >= 5)
					dir_col = '0.25 0.78 1.0'; // Cyan-blue for StarWars 1..3
				float tab_h = sz_y * 0.11;
				gui_draw_fill(o, eX * (sz_x * 0.42) + eY * tab_h, dir_col, 0.85);
				top_off = tab_h;
			}

			vector body_o = o + eY * top_off;
			vector body_sz = eX * sz_x + eY * (sz_y - top_off);
			gui_draw_fill(body_o, body_sz, is_dir ? '0.07 0.10 0.15' : '0.06 0.08 0.12', 0.88);

			float label_h = max(me.realFontSize_y * 1.45, body_sz_y * 0.22);
			vector img_o = body_o + '0.003 0.004 0';
			vector img_sz = eX * (body_sz_x - 0.006) + eY * (body_sz_y - label_h - 0.006);
			if (pic != "") {
				vector dst_pos = gui_box_to_global(img_o, gui_draw_shift, gui_draw_scale);
				vector dst_sz = gui_box_to_global_size(img_sz, gui_draw_scale);
				vector isz = drawgetimagesize(pic);
				if (isz_x > 0 && isz_y > 0 && dst_sz_x > 0 && dst_sz_y > 0) {
					float img_aspect = isz_x / isz_y;
					float box_aspect = dst_sz_x / dst_sz_y;
					if (img_aspect > box_aspect) {
						float new_h = dst_sz_x / img_aspect;
						dst_pos_y += (dst_sz_y - new_h) * 0.5;
						dst_sz_y = new_h;
					} else {
						float new_w = dst_sz_y * img_aspect;
						dst_pos_x += (dst_sz_x - new_w) * 0.5;
						dst_sz_x = new_w;
					}
				}
				drawpic(dst_pos, pic, dst_sz, '1 1 1', gui_draw_alpha * (is_dir ? 0.85 : 1.0), 0);
			}

			vector bar_o = body_o + eY * (body_sz_y - label_h);
			vector bar_sz = eX * body_sz_x + eY * label_h;
			gui_draw_fill(bar_o, bar_sz, is_sel ? '0.15 0.35 0.55' : (is_dir ? '0.04 0.07 0.12' : '0.02 0.03 0.05'), 0.92);

			vector bcol = is_dir ? dir_col : '0.25 0.30 0.38';
			float balpha = is_dir ? 0.9 : 0.7;
			if (is_sel) { bcol = '1 0.85 0.2'; balpha = 1.0; }
			else if (is_cur) { bcol = '0.25 0.9 0.45'; balpha = 0.95; }
			else if (is_hov) { bcol = '0.55 0.9 1'; balpha = 1.0; }
			float bx = 0.0025;
			float by = 0.0035;
			gui_draw_fill(body_o, eX * body_sz_x + eY * by, bcol, balpha);
			gui_draw_fill(body_o + eY * (body_sz_y - by), eX * body_sz_x + eY * by, bcol, balpha);
			gui_draw_fill(body_o, eX * bx + eY * body_sz_y, bcol, balpha);
			gui_draw_fill(body_o + eX * (body_sz_x - bx), eX * bx + eY * body_sz_y, bcol, balpha);

			vector tcol = is_dir ? dir_col : (is_cur ? '0.35 1 0.55' : (is_sel ? '1 0.92 0.4' : SKINCOLOR_TEXT));
			vector to = bar_o + eX * 0.008 + eY * ((label_h - me.realFontSize_y) * 0.5);
			gui_draw_text(to, disp, me.realFontSize, tcol, 1, 0);
		}
	}
}

entity(void) gui_rexuiz_coopmapgrid_make {
	entity me = gui_item_spawn();
	me.draw = gui_rexuiz_coopmapgrid_draw;
	me.resizeNotify = gui_rexuiz_coopmapgrid_resize;
	me.mouseMove = gui_rexuiz_coopmapgrid_mousemove;
	me.mousePress = gui_rexuiz_coopmapgrid_mousepress;
	me.keyDown = gui_rexuiz_coopmapgrid_keydown;
	me.focusable = 1;
	me.fontSize = SKINFONTSIZE_NORMAL;
	me.realFontSize = '0 0 0';
	me.coop_page = 0;
	me.coop_folder = 0;
	me.coop_hover_idx = -1;
	me.coop_sel_idx = -1;
	me.coop_last_click_idx = -1;
	me.coop_cache_page = -1;
	me.coop_cache_count = -1;
	me.coop_cache_folder = -1;
	me.classname = "NexuizCoopMapGrid";
	return me;
}

void(entity btn, entity grid) coopMapsBack_onClick {
	if (grid) coop_maps_set_folder(grid, 0);
}

void(entity btn, entity grid) coopMapsPrev_onClick {
	if (grid) coop_maps_set_page(grid, grid.coop_page - 1);
}

void(entity btn, entity grid) coopMapsNext_onClick {
	if (grid) coop_maps_set_page(grid, grid.coop_page + 1);
}

float(entity me, float key, float ascii, float shift) gui_dialog_key_down;

float(entity me, float scan, float ascii, float shift) gui_rexuiz_dialog_coopmaps_keydown {
	if (me.coop_map_grid) {
		if (scan == VM_K_BACKSPACE && me.coop_map_grid.coop_folder > 0) {
			coop_maps_set_folder(me.coop_map_grid, 0);
			return 1;
		}
		if (scan == VM_K_LEFTARROW || scan == VM_K_PGUP || scan == VM_K_MWHEELUP) {
			coop_maps_set_page(me.coop_map_grid, me.coop_map_grid.coop_page - 1);
			return 1;
		}
		if (scan == VM_K_RIGHTARROW || scan == VM_K_PGDN || scan == VM_K_MWHEELDOWN) {
			coop_maps_set_page(me.coop_map_grid, me.coop_map_grid.coop_page + 1);
			return 1;
		}
	}
	return gui_dialog_key_down(me, scan, ascii, shift);
}

void(entity me) gui_rexuiz_dialog_coopmaps_fill {
	entity e, grid;
	me.gotoRC(me, 0, 0);
		me.TD(me, 20.6, me.columns, grid = gui_rexuiz_coopmapgrid_make());
		me.coop_map_grid = grid;
	me.gotoRC(me, 21, 0);
		me.TD(me, 1, 4, e = gui_rexuiz_button_make(_("< Folders"), '0 0 0'));
			e.onClick = coopMapsBack_onClick;
			e.onClickEntity = grid;
			coop_maps_back_btn = e;
		me.TD(me, 1, 4, e = gui_rexuiz_button_make(_("< Prev"), '0 0 0'));
			e.onClick = coopMapsPrev_onClick;
			e.onClickEntity = grid;
			coop_maps_prev_btn = e;
		me.TD(me, 1, 12, e = gui_rexuiz_textlabel_make(0.5, _("Loading maps...")));
			coop_maps_page_label = e;
		me.TD(me, 1, 4, e = gui_rexuiz_button_make(_("Next >"), '0 0 0'));
			e.onClick = coopMapsNext_onClick;
			e.onClickEntity = grid;
			coop_maps_next_btn = e;
}

entity(void) gui_rexuiz_dialog_coopmaps_spawn {
	entity me = gui_rexuiz_rootdialog_spawn();
	me.fill = gui_rexuiz_dialog_coopmaps_fill;
	me.keyDown = gui_rexuiz_dialog_coopmaps_keydown;
	me.title = _("Maps (click folder / double-click map to vote)");
	me.color = SKINCOLOR_DIALOG_TEAMSELECT;
	me.intendedWidth = 0.90;
	me.rows = 22;
	me.columns = 24;
	me.name = "CoopMaps";
	me.classname = "NexuizCoopMapsDialog";
	return me;
}
