// Button references for active-filter highlighting
entity rec_btn_type[10];
entity rec_btn_pos[6];
entity rec_btn_rmode[2];

void(void) record_update_filter_buttons {
	float i;
	for (i = 0; i < 10; i++) {
		if (!rec_btn_type[i]) continue;
		if (i == recordstats_selected_type) {
			rec_btn_type[i].color = (i >= 5) ? '0.85 0.55 1' : '0.25 0.9 0.45';
			rec_btn_type[i].colorC = (i >= 5) ? '0.95 0.68 1' : '0.35 1 0.55';
			rec_btn_type[i].colorF = (i >= 5) ? '0.95 0.68 1' : '0.35 1 0.55';
		} else {
			rec_btn_type[i].color = SKINCOLOR_BUTTON_N;
			rec_btn_type[i].colorC = SKINCOLOR_BUTTON_C;
			rec_btn_type[i].colorF = SKINCOLOR_BUTTON_F;
		}
	}
	for (i = 0; i < 6; i++) {
		if (!rec_btn_pos[i]) continue;
		if (i == recordstats_selected_pos) {
			rec_btn_pos[i].color = '1 0.8 0.2';
			rec_btn_pos[i].colorC = '1 0.9 0.35';
			rec_btn_pos[i].colorF = '1 0.9 0.35';
		} else {
			rec_btn_pos[i].color = SKINCOLOR_BUTTON_N;
			rec_btn_pos[i].colorC = SKINCOLOR_BUTTON_C;
			rec_btn_pos[i].colorF = SKINCOLOR_BUTTON_F;
		}
	}
	for (i = 0; i < 2; i++) {
		if (!rec_btn_rmode[i]) continue;
		if (i == recordstats_rank_mode) {
			rec_btn_rmode[i].color = '0.3 0.75 1';
			rec_btn_rmode[i].colorC = '0.45 0.85 1';
			rec_btn_rmode[i].colorF = '0.45 0.85 1';
		} else {
			rec_btn_rmode[i].color = SKINCOLOR_BUTTON_N;
			rec_btn_rmode[i].colorC = SKINCOLOR_BUTTON_C;
			rec_btn_rmode[i].colorF = SKINCOLOR_BUTTON_F;
		}
	}
}

// --- Pane 2: Players List ---
void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_recordnicklist_resize {
	gui_rexuiz_listbox_resize(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void(entity me, float i) gui_rexuiz_recordnicklist_select {
	gui_listbox_select(me, i);
	float p = i - 1; // 0 = All Players -> -1
	if (p != recordstats_selected_player)
		recordfilter_set(p, recordstats_selected_pos, recordstats_selected_type);
}

void(entity me, float i, vector absSize, float isSelected) gui_rexuiz_recordnicklist_draw_item {
	if (isSelected)
		gui_draw_fill('0 0 0', '1 1 0', SKINCOLOR_LISTBOX_SELECTED, SKINALPHA_LISTBOX_SELECTED);

	float cnt = recordstats_player_count();
	me.nItems = cnt + 1;
	if (i == 0) {
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, _("[All Players]"), me.realFontSize, SKINCOLOR_TEXT_HIGHLIGHTED, SKINALPHA_TEXT, 0);
		return;
	}
	string line = recordstats_player_line(i - 1);
	if (line == "") return;
	tokenizebyseparator(line, "\t");
	string nick = argv(7);
	gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, nick, me.realFontSize, SKINCOLOR_TEXT, SKINALPHA_TEXT, 1);
}

entity(void) gui_rexuiz_recordnicklist_make {
	entity me = gui_rexuiz_listbox_spawn();
	me.drawListBoxItem = gui_rexuiz_recordnicklist_draw_item;
	me.setSelected = gui_rexuiz_recordnicklist_select;
	me.resizeNotify = gui_rexuiz_recordnicklist_resize;
	me.realUpperMargin = 0;
	me.columnNameOrigin = 0;
	me.classname = "NexuizRecordNickList";
	me.configureNexuizListBox(me);
	me.nItems = 1;
	me.selectedItem = 0;
	return me;
}

// --- Pane 3 (Top): Overall Top-10 Ranking List ---
.entity record_nick_list;

void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_recordranklist_resize {
	gui_rexuiz_listbox_resize(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void(entity me, float i, vector where, float doubleclick) gui_rexuiz_recordranklist_click {
	float pidx = recordstats_rank_player_index(i, recordstats_rank_mode);
	if (pidx >= 0) {
		if (me.record_nick_list)
			me.record_nick_list.setSelected(me.record_nick_list, pidx + 1);
		else
			recordfilter_set(pidx, recordstats_selected_pos, recordstats_selected_type);
	}
}

void(entity me, float i, vector absSize, float isSelected) gui_rexuiz_recordranklist_draw_item {
	float cnt = recordstats_player_count();
	float top_cnt = min(10, cnt);
	me.nItems = max(1, top_cnt);
	if (cnt == 0) {
		string msg = (recordstats_chunk_expected < 0) ? _("(No records yet)") : _("[Loading...]");
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, msg, me.realFontSize, SKINCOLOR_TEXT, SKINALPHA_TEXT, 0);
		return;
	}
	float pidx = recordstats_rank_player_index(i, recordstats_rank_mode);
	if (pidx < 0) return;

	float is_chosen = (pidx == recordstats_selected_player);
	if (is_chosen)
		gui_draw_fill('0 0 0', '1 1 0', '0.2 0.55 0.9', 0.45);
	else if (isSelected)
		gui_draw_fill('0 0 0', '1 1 0', SKINCOLOR_LISTBOX_SELECTED, SKINALPHA_LISTBOX_SELECTED);

	string line = recordstats_player_line(pidx);
	if (line == "") return;
	tokenizebyseparator(line, "\t");
	string pts_rank = argv(0);
	string pts = argv(1);
	string med_rank = argv(2);
	string c1 = argv(3);
	string c2 = argv(4);
	string c3 = argv(5);
	string nick = argv(7);

	vector c = is_chosen ? '1 0.92 0.35' : SKINCOLOR_TEXT;
	if (recordstats_rank_mode == 0) {
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, strcat("#", pts_rank), me.realFontSize, '1 0.85 0.3', SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.16 0 0', nick, me.realFontSize, c, SKINALPHA_TEXT, 1);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.73 0 0', strcat(pts, "p"), me.realFontSize, c, SKINALPHA_TEXT, 0);
	} else {
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, strcat("#", med_rank), me.realFontSize, '1 0.85 0.3', SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.16 0 0', nick, me.realFontSize, c, SKINALPHA_TEXT, 1);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.62 0 0', strcat("^3", c1, "^7/^8", c2, "^7/^1", c3), me.realFontSize, c, SKINALPHA_TEXT, 1);
	}
}

entity(void) gui_rexuiz_recordranklist_make {
	entity me = gui_rexuiz_listbox_spawn();
	me.drawListBoxItem = gui_rexuiz_recordranklist_draw_item;
	me.clickListBoxItem = gui_rexuiz_recordranklist_click;
	me.resizeNotify = gui_rexuiz_recordranklist_resize;
	me.realUpperMargin = 0;
	me.columnNameOrigin = 0;
	me.classname = "NexuizRecordRankList";
	me.configureNexuizListBox(me);
	me.nItems = 1;
	return me;
}

// --- Pane 3 (Bottom): Selected Player Ranking Card ---
void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_recordselectedrank_resize {
	me.origin = absOrigin;
	me.size = absSize;
	me.realFontSize_y = me.fontSize / absSize_y;
	me.realFontSize_x = me.fontSize / absSize_x;
}

void(entity me) gui_rexuiz_recordselectedrank_draw {
	gui_draw_fill('0 0 0', '1 1 0', '0.06 0.1 0.16', 0.72);
	gui_draw_fill('0 0 0', '1 0.02 0', '0.3 0.65 0.95', 0.75);
	gui_draw_fill('0 0.98 0', '1 0.02 0', '0.3 0.65 0.95', 0.75);

	float lh = me.realFontSize_y * 1.15;
	if (recordstats_selected_player < 0) {
		gui_draw_text('0.04 0.18 0', _("Selected Player Rank"), me.realFontSize, '0.6 0.8 1', 0.9, 0);
		gui_draw_text('0.04 0.52 0', _("Pick a player in Pane 2"), me.realFontSize, '0.7 0.7 0.7', 0.75, 0);
		return;
	}
	string line = recordstats_player_line(recordstats_selected_player);
	if (line == "") return;
	tokenizebyseparator(line, "\t");
	string pts_rank = argv(0);
	string pts = argv(1);
	string med_rank = argv(2);
	string c1 = argv(3);
	string c2 = argv(4);
	string c3 = argv(5);
	string tot = argv(6);
	string nick = argv(7);

	string med_str = strcat("^3", c1, "^7/^8", c2, "^7/^1", c3, "^7");
	gui_draw_text('0.04 0.08 0', nick, me.realFontSize, '1 1 1', 1, 1);
	gui_draw_text('0.04 0.08 0' + eY * lh, strcat("Points Rank: ^3#", pts_rank, " ^7(", pts, " pts)"), me.realFontSize, '0.9 0.95 1', 1, 1);
	gui_draw_text('0.04 0.08 0' + eY * (lh * 2), strcat("Medals Rank: ^3#", med_rank, " ^7(", med_str, ")"), me.realFontSize, '0.9 0.95 1', 1, 1);
	gui_draw_text('0.04 0.08 0' + eY * (lh * 3), strcat("Top-10 Records: ^2", tot), me.realFontSize, '0.85 0.9 0.95', 1, 1);
}

entity(void) gui_rexuiz_recordselectedrank_make {
	entity me = gui_item_spawn();
	me.draw = gui_rexuiz_recordselectedrank_draw;
	me.resizeNotify = gui_rexuiz_recordselectedrank_resize;
	me.fontSize = SKINFONTSIZE_NORMAL;
	me.realFontSize = '0 0 0';
	me.classname = "NexuizRecordSelectedRank";
	return me;
}

// --- Button Handlers ---
void(float t) mapType_set {
	if (t > 0 && recordstats_selected_type == t)
		t = 0;
	if (recordstats_selected_type != t)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, t);
	record_update_filter_buttons();
}
void(entity btn, entity me) mapTypeAll_onClick      { mapType_set(0); }
void(entity btn, entity me) mapTypeSane_onClick     { mapType_set(1); }
void(entity btn, entity me) mapTypeWeapons_onClick  { mapType_set(2); }
void(entity btn, entity me) mapTypeLong_onClick     { mapType_set(3); }
void(entity btn, entity me) mapTypeNew_onClick      { mapType_set(4); }
void(entity btn, entity me) mapTypeR7_onClick       { mapType_set(5); }
void(entity btn, entity me) mapTypeBug_onClick      { mapType_set(6); }
void(entity btn, entity me) mapTypeKool_onClick     { mapType_set(7); }
void(entity btn, entity me) mapTypePornstar_onClick { mapType_set(8); }
void(entity btn, entity me) mapTypeRdk_onClick      { mapType_set(9); }

void(float p) posFilter_set {
	if (recordstats_selected_pos != p)
		recordfilter_set(recordstats_selected_player, p, recordstats_selected_type);
	record_update_filter_buttons();
}
void(entity btn, entity me) posAll_onClick { posFilter_set(0); }
void(entity btn, entity me) pos1_onClick   { posFilter_set(1); }
void(entity btn, entity me) pos2_onClick   { posFilter_set(2); }
void(entity btn, entity me) pos3_onClick   { posFilter_set(3); }
void(entity btn, entity me) pos4_onClick   { posFilter_set(4); }
void(entity btn, entity me) pos5_onClick   { posFilter_set(5); }

void(entity btn, entity me) rankModePoints_onClick { recordstats_rank_mode = 0; record_update_filter_buttons(); }
void(entity btn, entity me) rankModeMedals_onClick { recordstats_rank_mode = 1; record_update_filter_buttons(); }

void(entity me) gui_rexuiz_dialog_recordlist_fill;

entity(void) gui_rexuiz_dialog_recordlist_spawn {
	entity me = gui_rexuiz_rootdialog_spawn();
	me.fill = gui_rexuiz_dialog_recordlist_fill;
	me.title = _("Records");
	me.color = SKINCOLOR_DIALOG_TEAMSELECT;
	me.intendedWidth = 0.92;
	me.rows = 21;
	me.columns = 30;
	me.name = "RecordList";
	me.classname = "NexuizRecordListDialog";
	return me;
}

void(entity me) gui_rexuiz_dialog_recordlist_fill {
	entity e, record_list, nick_list, rank_list, sel_card;

	// ==================== Row 0: Pane Headers ====================
	me.gotoRC(me, 0, 0);
		me.TD(me, 1, 14, e = gui_rexuiz_textlabel_make(0, _("Maps (double-click to vote)")));
	me.gotoRC(me, 0, 14);
		me.TD(me, 1, 7.5, e = gui_rexuiz_textlabel_make(0, _("Players")));
	me.gotoRC(me, 0, 21.5);
		me.TD(me, 1, 4.25, e = gui_rexuiz_button_make(_("Top 10 Pts"), '0 0 0'));
			e.onClick = rankModePoints_onClick;
			e.onClickEntity = me;
			rec_btn_rmode[0] = e;
		me.TD(me, 1, 4.25, e = gui_rexuiz_button_make(_("1st/2nd/3rd"), '0 0 0'));
			e.onClick = rankModeMedals_onClick;
			e.onClickEntity = me;
			rec_btn_rmode[1] = e;

	// ==================== Pane 1 (Left, cols 0..14): Maps + Map Type & Series Filters ====================
	me.gotoRC(me, 1, 0);
		me.TD(me, 17.4, 13.8, record_list = gui_rexuiz_recordlist_make());
		record_list.nexuizFont = 1;
	me.gotoRC(me, 18.5, 0);
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("All"), '0 0 0'));
			e.onClick = mapTypeAll_onClick; e.onClickEntity = me; rec_btn_type[0] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("Strafe"), '0 0 0'));
			e.onClick = mapTypeSane_onClick; e.onClickEntity = me; rec_btn_type[1] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("Weapons"), '0 0 0'));
			e.onClick = mapTypeWeapons_onClick; e.onClickEntity = me; rec_btn_type[2] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("Long"), '0 0 0'));
			e.onClick = mapTypeLong_onClick; e.onClickEntity = me; rec_btn_type[3] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("New"), '0 0 0'));
			e.onClick = mapTypeNew_onClick; e.onClickEntity = me; rec_btn_type[4] = e;
	me.gotoRC(me, 19.6, 0);
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("r7"), '0 0 0'));
			e.onClick = mapTypeR7_onClick; e.onClickEntity = me; rec_btn_type[5] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("bug"), '0 0 0'));
			e.onClick = mapTypeBug_onClick; e.onClickEntity = me; rec_btn_type[6] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("kool"), '0 0 0'));
			e.onClick = mapTypeKool_onClick; e.onClickEntity = me; rec_btn_type[7] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("pornstar"), '0 0 0'));
			e.onClick = mapTypePornstar_onClick; e.onClickEntity = me; rec_btn_type[8] = e;
		me.TD(me, 1, 2.76, e = gui_rexuiz_button_make(_("rdk"), '0 0 0'));
			e.onClick = mapTypeRdk_onClick; e.onClickEntity = me; rec_btn_type[9] = e;

	// ==================== Pane 2 (Middle, cols 14..21.5): Players + Position Filters (1->5) ====================
	me.gotoRC(me, 1, 14);
		me.TD(me, 17.4, 7.3, nick_list = gui_rexuiz_recordnicklist_make());
		nick_list.nexuizFont = 1;
	me.gotoRC(me, 18.5, 14);
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("All"), '0 0 0'));
			e.onClick = posAll_onClick; e.onClickEntity = me; rec_btn_pos[0] = e;
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("#1"), '0 0 0'));
			e.onClick = pos1_onClick; e.onClickEntity = me; rec_btn_pos[1] = e;
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("#2"), '0 0 0'));
			e.onClick = pos2_onClick; e.onClickEntity = me; rec_btn_pos[2] = e;
	me.gotoRC(me, 19.6, 14);
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("#3"), '0 0 0'));
			e.onClick = pos3_onClick; e.onClickEntity = me; rec_btn_pos[3] = e;
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("#4"), '0 0 0'));
			e.onClick = pos4_onClick; e.onClickEntity = me; rec_btn_pos[4] = e;
		me.TD(me, 1, 2.43, e = gui_rexuiz_button_make(_("#5"), '0 0 0'));
			e.onClick = pos5_onClick; e.onClickEntity = me; rec_btn_pos[5] = e;

	// ==================== Pane 3 (Right, cols 21.5..30): Top 10 Overall + Selected Player Rank ====================
	me.gotoRC(me, 1, 21.5);
		me.TD(me, 14.5, 8.5, rank_list = gui_rexuiz_recordranklist_make());
		rank_list.nexuizFont = 1;
		rank_list.record_nick_list = nick_list;
	me.gotoRC(me, 15.8, 21.5);
		me.TD(me, 4.8, 8.5, sel_card = gui_rexuiz_recordselectedrank_make());

	record_update_filter_buttons();
}
