#define COOP_MAP_GRID_COLS 4
#define COOP_MAP_GRID_ROWS 4
#define COOP_MAP_GRID_PER_PAGE 16

.float coop_page;
.float coop_hover_idx;
.float coop_sel_idx;
.float coop_last_click_idx;
.float coop_last_click_time;
.float coop_cache_page;
.float coop_cache_count;
.entity coop_map_grid;

string coop_map_tile_pic[COOP_MAP_GRID_PER_PAGE];
string coop_maps_page_text;
entity coop_maps_page_label;
entity coop_maps_prev_btn;
entity coop_maps_next_btn;

string(string m) coop_map_find_pic {
	string p;
	p = strcat("maps/", m);
	if (file_exists_image(p)) return p;
	p = strcat("levelshots/", m);
	if (file_exists_image(p)) return p;
	p = strcat("gfx/", m, "_mini");
	if (file_exists_image(p)) return p;
	return "gfx/m_nomap";
}

float() coop_maps_total {
	if (!map_list_init_done)
		return 0;
	return str_array_size(map_list);
}

float() coop_maps_page_count {
	float n = coop_maps_total();
	if (n <= 0) return 1;
	return ceil(n / COOP_MAP_GRID_PER_PAGE);
}

void(entity me) coop_maps_refresh_cache {
	float total = coop_maps_total();
	float pages = coop_maps_page_count();
	if (me.coop_page < 0) me.coop_page = 0;
	if (me.coop_page >= pages) me.coop_page = pages - 1;

	if (me.coop_cache_page == me.coop_page && me.coop_cache_count == total)
		return;

	me.coop_cache_page = me.coop_page;
	me.coop_cache_count = total;

	float base = me.coop_page * COOP_MAP_GRID_PER_PAGE;
	float i;
	for (i = 0; i < COOP_MAP_GRID_PER_PAGE; i++) {
		str_unzone_ifneeded(coop_map_tile_pic[i]);
		if (base + i < total) {
			string m = str_array_get(map_list, base + i);
			string p = coop_map_find_pic(m);
			if (p != "")
				precache_pic(p);
			coop_map_tile_pic[i] = str_zone_ifneeded(p);
		} else {
			coop_map_tile_pic[i] = "";
		}
	}
	if (coop_maps_page_label) {
		string lbl = (total > 0)
			? strcat("Page ", ftos(me.coop_page + 1), " / ", ftos(pages), "  (", ftos(total), " maps)")
			: "Loading maps...";
		str_unzone_ifneeded(coop_maps_page_text);
		coop_maps_page_text = str_zone_ifneeded(lbl);
		coop_maps_page_label.setText(coop_maps_page_label, coop_maps_page_text);
	}
	if (coop_maps_prev_btn)
		coop_maps_prev_btn.disabled = (me.coop_page <= 0);
	if (coop_maps_next_btn)
		coop_maps_next_btn.disabled = (me.coop_page >= pages - 1);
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
	if (idx >= coop_maps_total())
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
		if (idx == me.coop_last_click_idx && time < me.coop_last_click_time) {
			string m = str_array_get(map_list, idx);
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
	float total = coop_maps_total();
	if (total <= 0) {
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
			if (idx >= total)
				continue;

			string m = str_array_get(map_list, idx);
			string pic = coop_map_tile_pic[slot];
			float is_cur = (m == map_shortname);
			float is_sel = (idx == me.coop_sel_idx);
			float is_hov = (idx == me.coop_hover_idx);

			vector o = eX * (c * cell_w + pad_x) + eY * (r * cell_h + pad_y);
			vector sz = eX * (cell_w - pad_x * 2) + eY * (cell_h - pad_y * 2);

			gui_draw_fill(o, sz, '0.06 0.08 0.12', 0.85);

			float label_h = max(me.realFontSize_y * 1.45, sz_y * 0.20);
			vector img_o = o + '0.003 0.004 0';
			vector img_sz = eX * (sz_x - 0.006) + eY * (sz_y - label_h - 0.006);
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
				drawpic(dst_pos, pic, dst_sz, '1 1 1', gui_draw_alpha, 0);
			}

			vector bar_o = o + eY * (sz_y - label_h);
			vector bar_sz = eX * sz_x + eY * label_h;
			gui_draw_fill(bar_o, bar_sz, is_sel ? '0.15 0.35 0.55' : '0.02 0.03 0.05', 0.88);

			vector bcol = '0.25 0.30 0.38';
			float balpha = 0.7;
			if (is_sel) { bcol = '1 0.85 0.2'; balpha = 1.0; }
			else if (is_cur) { bcol = '0.25 0.9 0.45'; balpha = 0.95; }
			else if (is_hov) { bcol = '0.45 0.8 1'; balpha = 0.95; }
			float bx = 0.0025;
			float by = 0.0035;
			gui_draw_fill(o, eX * sz_x + eY * by, bcol, balpha);
			gui_draw_fill(o + eY * (sz_y - by), eX * sz_x + eY * by, bcol, balpha);
			gui_draw_fill(o, eX * bx + eY * sz_y, bcol, balpha);
			gui_draw_fill(o + eX * (sz_x - bx), eX * bx + eY * sz_y, bcol, balpha);

			string disp = (strlen(m) > 22) ? strcat(str_sub(m, 0, 20), "..") : m;
			vector tcol = is_cur ? '0.35 1 0.55' : (is_sel ? '1 0.92 0.4' : SKINCOLOR_TEXT);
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
	me.coop_hover_idx = -1;
	me.coop_sel_idx = -1;
	me.coop_last_click_idx = -1;
	me.coop_cache_page = -1;
	me.coop_cache_count = -1;
	me.classname = "NexuizCoopMapGrid";
	return me;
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
		me.TD(me, 1, 5, e = gui_rexuiz_button_make(_("< Prev Page"), '0 0 0'));
			e.onClick = coopMapsPrev_onClick;
			e.onClickEntity = grid;
			coop_maps_prev_btn = e;
		me.TD(me, 1, 14, e = gui_rexuiz_textlabel_make(0.5, _("Loading maps...")));
			coop_maps_page_label = e;
		me.TD(me, 1, 5, e = gui_rexuiz_button_make(_("Next Page >"), '0 0 0'));
			e.onClick = coopMapsNext_onClick;
			e.onClickEntity = grid;
			coop_maps_next_btn = e;
}

entity(void) gui_rexuiz_dialog_coopmaps_spawn {
	entity me = gui_rexuiz_rootdialog_spawn();
	me.fill = gui_rexuiz_dialog_coopmaps_fill;
	me.keyDown = gui_rexuiz_dialog_coopmaps_keydown;
	me.title = _("Maps (double-click to vote)");
	me.color = SKINCOLOR_DIALOG_TEAMSELECT;
	me.intendedWidth = 0.90;
	me.rows = 22;
	me.columns = 24;
	me.name = "CoopMaps";
	me.classname = "NexuizCoopMapsDialog";
	return me;
}
