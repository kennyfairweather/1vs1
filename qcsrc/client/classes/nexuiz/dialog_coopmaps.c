#ifdef INTERFACE
CLASS(NexuizCoopMapGrid) EXTENDS(Item)
	METHOD(NexuizCoopMapGrid, draw, void(entity))
	METHOD(NexuizCoopMapGrid, resizeNotify, void(entity, vector, vector, vector, vector))
	METHOD(NexuizCoopMapGrid, mouseMove, float(entity, vector))
	METHOD(NexuizCoopMapGrid, mousePress, float(entity, vector))
	METHOD(NexuizCoopMapGrid, keyDown, float(entity, float, float, float))
	METHOD(NexuizCoopMapGrid, setPage, void(entity, float))
	ATTRIB(NexuizCoopMapGrid, focusable, float, 1)
	ATTRIB(NexuizCoopMapGrid, fontSize, float, SKINFONTSIZE_NORMAL)
	ATTRIB(NexuizCoopMapGrid, realFontSize, vector, '0 0 0')
	ATTRIB(NexuizCoopMapGrid, page, float, 0)
	ATTRIB(NexuizCoopMapGrid, hoverIdx, float, -1)
	ATTRIB(NexuizCoopMapGrid, selectedIdx, float, -1)
	ATTRIB(NexuizCoopMapGrid, lastClickIdx, float, -1)
	ATTRIB(NexuizCoopMapGrid, lastClickTime, float, 0)
	ATTRIB(NexuizCoopMapGrid, cachePage, float, -1)
	ATTRIB(NexuizCoopMapGrid, cacheCount, float, -1)
ENDCLASS(NexuizCoopMapGrid)
entity makeNexuizCoopMapGrid();

CLASS(NexuizCoopMapsDialog) EXTENDS(NexuizRootDialog)
	METHOD(NexuizCoopMapsDialog, fill, void(entity))
	METHOD(NexuizCoopMapsDialog, keyDown, float(entity, float, float, float))
	ATTRIB(NexuizCoopMapsDialog, title, string, _("Maps (double-click to vote)"))
	ATTRIB(NexuizCoopMapsDialog, color, vector, SKINCOLOR_DIALOG_TEAMSELECT)
	ATTRIB(NexuizCoopMapsDialog, intendedWidth, float, 0.90)
	ATTRIB(NexuizCoopMapsDialog, rows, float, 22)
	ATTRIB(NexuizCoopMapsDialog, columns, float, 24)
	ATTRIB(NexuizCoopMapsDialog, name, string, "CoopMaps")
	ATTRIB(NexuizCoopMapsDialog, mapGrid, entity, NULL)
ENDCLASS(NexuizCoopMapsDialog)
#endif

#ifdef IMPLEMENTATION
#define COOP_MAP_GRID_COLS 4
#define COOP_MAP_GRID_ROWS 4
#define COOP_MAP_GRID_PER_PAGE 16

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
	return buf_getsize(map_list);
}

float() coop_maps_page_count {
	float n = coop_maps_total();
	if (n <= 0) return 1;
	return ceil(n / COOP_MAP_GRID_PER_PAGE);
}

void(entity me) coop_maps_refresh_cache {
	float total = coop_maps_total();
	float pages = coop_maps_page_count();
	if (me.page < 0) me.page = 0;
	if (me.page >= pages) me.page = pages - 1;

	if (me.cachePage == me.page && me.cacheCount == total)
		return;

	me.cachePage = me.page;
	me.cacheCount = total;

	float base = me.page * COOP_MAP_GRID_PER_PAGE;
	float i;
	for (i = 0; i < COOP_MAP_GRID_PER_PAGE; i++) {
		str_unzone_ifneeded(coop_map_tile_pic[i]);
		if (base + i < total) {
			string m = bufstr_get(map_list, base + i);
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
			? strcat("Page ", ftos(me.page + 1), " / ", ftos(pages), "  (", ftos(total), " maps)")
			: "Loading maps...";
		str_unzone_ifneeded(coop_maps_page_text);
		coop_maps_page_text = str_zone_ifneeded(lbl);
		coop_maps_page_label.setText(coop_maps_page_label, coop_maps_page_text);
	}
	if (coop_maps_prev_btn)
		coop_maps_prev_btn.disabled = (me.page <= 0);
	if (coop_maps_next_btn)
		coop_maps_next_btn.disabled = (me.page >= pages - 1);
}

entity makeNexuizCoopMapGrid(void) {
	entity me = spawnNexuizCoopMapGrid();
	me.page = 0;
	me.hoverIdx = -1;
	me.selectedIdx = -1;
	me.lastClickIdx = -1;
	me.cachePage = -1;
	me.cacheCount = -1;
	return me;
}

void resizeNotifyNexuizCoopMapGrid(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) {
	resizeNotifyItem(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = (me.fontSize * 0.85) / absSize_y;
	me.realFontSize_x = (me.fontSize * 0.85) / absSize_x;
}

void setPageNexuizCoopMapGrid(entity me, float p) {
	float pages = coop_maps_page_count();
	if (p < 0) p = 0;
	if (p >= pages) p = pages - 1;
	if (p != me.page) {
		me.page = p;
		me.hoverIdx = -1;
		me.selectedIdx = -1;
		me.lastClickIdx = -1;
		coop_maps_refresh_cache(me);
	}
}

float(entity me, vector pos) coop_map_grid_hit {
	if (pos_x < 0 || pos_x >= 1 || pos_y < 0 || pos_y >= 1)
		return -1;
	float c = floor(pos_x * COOP_MAP_GRID_COLS);
	float r = floor(pos_y * COOP_MAP_GRID_ROWS);
	if (c < 0 || c >= COOP_MAP_GRID_COLS || r < 0 || r >= COOP_MAP_GRID_ROWS)
		return -1;
	float idx = me.page * COOP_MAP_GRID_PER_PAGE + r * COOP_MAP_GRID_COLS + c;
	if (idx >= coop_maps_total())
		return -1;
	return idx;
}

float mouseMoveNexuizCoopMapGrid(entity me, vector pos) {
	me.hoverIdx = coop_map_grid_hit(me, pos);
	return 1;
}

float mousePressNexuizCoopMapGrid(entity me, vector pos) {
	float idx = coop_map_grid_hit(me, pos);
	me.selectedIdx = idx;
	if (idx >= 0) {
		if (idx == me.lastClickIdx && time < me.lastClickTime) {
			string m = bufstr_get(map_list, idx);
			if (m != "" && m != map_shortname) {
				localcmd(strcat("cmd vote call gotomap ", m, ";"));
				GUI_Hide();
				GUI_Hide();
			}
			me.lastClickIdx = -1;
			return 1;
		}
		me.lastClickIdx = idx;
		me.lastClickTime = time + 0.45;
	}
	return 1;
}

float keyDownNexuizCoopMapGrid(entity me, float scan, float ascii, float shift) {
	if (scan == VM_K_LEFTARROW || scan == VM_K_PGUP || scan == VM_K_MWHEELUP) {
		me.setPage(me, me.page - 1);
		return 1;
	}
	if (scan == VM_K_RIGHTARROW || scan == VM_K_PGDN || scan == VM_K_MWHEELDOWN) {
		me.setPage(me, me.page + 1);
		return 1;
	}
	return 0;
}

void drawNexuizCoopMapGrid(entity me) {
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
	float base = me.page * COOP_MAP_GRID_PER_PAGE;
	float r, c, slot, idx;

	for (r = 0; r < COOP_MAP_GRID_ROWS; r++) {
		for (c = 0; c < COOP_MAP_GRID_COLS; c++) {
			slot = r * COOP_MAP_GRID_COLS + c;
			idx = base + slot;
			if (idx >= total)
				continue;

			string m = bufstr_get(map_list, idx);
			string pic = coop_map_tile_pic[slot];
			float is_cur = (m == map_shortname);
			float is_sel = (idx == me.selectedIdx);
			float is_hov = (idx == me.hoverIdx);

			vector o = eX * (c * cell_w + pad_x) + eY * (r * cell_h + pad_y);
			vector sz = eX * (cell_w - pad_x * 2) + eY * (cell_h - pad_y * 2);

			// Card background
			gui_draw_fill(o, sz, '0.06 0.08 0.12', 0.85);

			// Thumbnail (drawpic directly to bypass gui_image_path skin prefix)
			float label_h = max(me.realFontSize_y * 1.45, sz_y * 0.20);
			vector img_o = o + '0.003 0.004 0';
			vector img_sz = eX * (sz_x - 0.006) + eY * (sz_y - label_h - 0.006);
			if (pic != "")
				drawpic(gui_box_to_global(img_o, gui_draw_shift, gui_draw_scale), pic, gui_box_to_global_size(img_sz, gui_draw_scale), '1 1 1', gui_draw_alpha, 0);

			// Bottom caption bar
			vector bar_o = o + eY * (sz_y - label_h);
			vector bar_sz = eX * sz_x + eY * label_h;
			gui_draw_fill(bar_o, bar_sz, is_sel ? '0.15 0.35 0.55' : '0.02 0.03 0.05', 0.88);

			// Border highlight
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

			// Map name centered-left in caption bar
			string disp = (strlen(m) > 22) ? strcat(str_sub(m, 0, 20), "..") : m;
			vector tcol = is_cur ? '0.35 1 0.55' : (is_sel ? '1 0.92 0.4' : SKINCOLOR_TEXT);
			vector to = bar_o + eX * 0.008 + eY * ((label_h - me.realFontSize_y) * 0.5);
			gui_draw_text(to, disp, me.realFontSize, tcol, 1, 0);
		}
	}
}

void coopMapsPrev_onClick(entity btn, entity grid) {
	if (grid) grid.setPage(grid, grid.page - 1);
}

void coopMapsNext_onClick(entity btn, entity grid) {
	if (grid) grid.setPage(grid, grid.page + 1);
}

float keyDownNexuizCoopMapsDialog(entity me, float scan, float ascii, float shift) {
	if (me.mapGrid) {
		if (scan == VM_K_LEFTARROW || scan == VM_K_PGUP || scan == VM_K_MWHEELUP) {
			me.mapGrid.setPage(me.mapGrid, me.mapGrid.page - 1);
			return 1;
		}
		if (scan == VM_K_RIGHTARROW || scan == VM_K_PGDN || scan == VM_K_MWHEELDOWN) {
			me.mapGrid.setPage(me.mapGrid, me.mapGrid.page + 1);
			return 1;
		}
	}
	return keyDownDialog(me, scan, ascii, shift);
}

void fillNexuizCoopMapsDialog(entity me) {
	entity e, grid;
	me.gotoRC(me, 0, 0);
		me.TD(me, 20.6, me.columns, grid = makeNexuizCoopMapGrid());
		me.mapGrid = grid;
	me.gotoRC(me, 21, 0);
		me.TD(me, 1, 5, e = makeNexuizButton(_("< Prev Page"), '0 0 0'));
			e.onClick = coopMapsPrev_onClick;
			e.onClickEntity = grid;
			coop_maps_prev_btn = e;
		me.TD(me, 1, 14, e = makeNexuizTextLabel(0.5, _("Loading maps...")));
			coop_maps_page_label = e;
		me.TD(me, 1, 5, e = makeNexuizButton(_("Next Page >"), '0 0 0'));
			e.onClick = coopMapsNext_onClick;
			e.onClickEntity = grid;
			coop_maps_next_btn = e;
}
#endif
