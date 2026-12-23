#ifdef INTERFACE
CLASS(NexuizRecordNickList) EXTENDS(NexuizListBox)
	METHOD(NexuizRecordNickList, drawListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordNickList, setSelected, void(entity, float))
	METHOD(NexuizRecordNickList, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordNickList, realUpperMargin, float, 0)
	ATTRIB(NexuizRecordNickList, columnNameOrigin, float, 0)
ENDCLASS(NexuizRecordNickList)
entity makeNexuizRecordNickList();

CLASS(NexuizRecordRankList) EXTENDS(NexuizListBox)
	METHOD(NexuizRecordRankList, drawListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordRankList, clickListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordRankList, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordRankList, realUpperMargin, float, 0)
	ATTRIB(NexuizRecordRankList, columnNameOrigin, float, 0)
	ATTRIB(NexuizRecordRankList, nickList, entity, NULL)
ENDCLASS(NexuizRecordRankList)
entity makeNexuizRecordRankList();

CLASS(NexuizRecordSelectedRank) EXTENDS(Item)
	METHOD(NexuizRecordSelectedRank, draw, void(entity))
	METHOD(NexuizRecordSelectedRank, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordSelectedRank, fontSize, float, SKINFONTSIZE_NORMAL)
	ATTRIB(NexuizRecordSelectedRank, realFontSize, vector, '0 0 0')
ENDCLASS(NexuizRecordSelectedRank)
entity makeNexuizRecordSelectedRank();

CLASS(NexuizRecordListDialog) EXTENDS(NexuizRootDialog)
	METHOD(NexuizRecordListDialog, fill, void(entity))
	ATTRIB(NexuizRecordListDialog, title, string, _("Records"))
	ATTRIB(NexuizRecordListDialog, color, vector, SKINCOLOR_DIALOG_TEAMSELECT)
	ATTRIB(NexuizRecordListDialog, intendedWidth, float, 0.92)
	ATTRIB(NexuizRecordListDialog, rows, float, 22)
	ATTRIB(NexuizRecordListDialog, columns, float, 30)
	ATTRIB(NexuizRecordListDialog, name, string, "RecordList")
ENDCLASS(NexuizRecordListDialog)
#endif

#ifdef IMPLEMENTATION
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
entity makeNexuizRecordNickList(void) {
	entity me = spawnNexuizRecordNickList();
	me.configureNexuizListBox(me);
	me.nItems = 1;
	me.selectedItem = 0;
	return me;
}

void resizeNotifyNexuizRecordNickList(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) {
	resizeNotifyNexuizListBox(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void setSelectedNexuizRecordNickList(entity me, float i) {
	setSelectedListBox(me, i);
	float p = i - 1; // 0 = All Players -> -1
	if (p != recordstats_selected_player)
		recordfilter_set(p, recordstats_selected_pos, recordstats_selected_type);
}

void drawListBoxItemNexuizRecordNickList(entity me, float i, vector absSize, float isSelected) {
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

// --- Pane 3 (Top): Overall Top-10 Ranking List ---
entity makeNexuizRecordRankList(void) {
	entity me = spawnNexuizRecordRankList();
	me.configureNexuizListBox(me);
	me.nItems = 1;
	return me;
}

void resizeNotifyNexuizRecordRankList(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) {
	resizeNotifyNexuizListBox(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void clickListBoxItemNexuizRecordRankList(entity me, float i, vector where, float doubleclick) {
	float pidx = recordstats_rank_player_index(i, recordstats_rank_mode);
	if (pidx >= 0) {
		if (me.nickList)
			me.nickList.setSelected(me.nickList, pidx + 1);
		else
			recordfilter_set(pidx, recordstats_selected_pos, recordstats_selected_type);
	}
}

void drawListBoxItemNexuizRecordRankList(entity me, float i, vector absSize, float isSelected) {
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

// --- Pane 3 (Bottom): Selected Player Ranking Card ---
entity makeNexuizRecordSelectedRank(void) {
	entity me = spawnNexuizRecordSelectedRank();
	return me;
}

void resizeNotifyNexuizRecordSelectedRank(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) {
	resizeNotifyItem(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / absSize_y;
	me.realFontSize_x = me.fontSize / absSize_x;
}

void drawNexuizRecordSelectedRank(entity me) {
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

// --- Button Handlers ---
void mapType_set(float t) {
	if (t > 0 && recordstats_selected_type == t)
		t = 0;
	if (recordstats_selected_type != t)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, t);
	record_update_filter_buttons();
}
void mapTypeAll_onClick(entity btn, entity me)      { mapType_set(0); }
void mapTypeSane_onClick(entity btn, entity me)     { mapType_set(1); }
void mapTypeWeapons_onClick(entity btn, entity me)  { mapType_set(2); }
void mapTypeLong_onClick(entity btn, entity me)     { mapType_set(3); }
void mapTypeNew_onClick(entity btn, entity me)      { mapType_set(4); }
void mapTypeR7_onClick(entity btn, entity me)       { mapType_set(5); }
void mapTypeBug_onClick(entity btn, entity me)      { mapType_set(6); }
void mapTypeKool_onClick(entity btn, entity me)     { mapType_set(7); }
void mapTypePornstar_onClick(entity btn, entity me) { mapType_set(8); }
void mapTypeRdk_onClick(entity btn, entity me)      { mapType_set(9); }

void posFilter_set(float p) {
	if (recordstats_selected_pos != p)
		recordfilter_set(recordstats_selected_player, p, recordstats_selected_type);
	record_update_filter_buttons();
}
void posAll_onClick(entity btn, entity me) { posFilter_set(0); }
void pos1_onClick(entity btn, entity me)   { posFilter_set(1); }
void pos2_onClick(entity btn, entity me)   { posFilter_set(2); }
void pos3_onClick(entity btn, entity me)   { posFilter_set(3); }
void pos4_onClick(entity btn, entity me)   { posFilter_set(4); }
void pos5_onClick(entity btn, entity me)   { posFilter_set(5); }

void rankModePoints_onClick(entity btn, entity me) { recordstats_rank_mode = 0; record_update_filter_buttons(); }
void rankModeMedals_onClick(entity btn, entity me) { recordstats_rank_mode = 1; record_update_filter_buttons(); }

void refreshRecords_onClick(entity btn, entity me) {
	recordstats_refresh();
}

void gotomapNexuizRecordListDialog(entity btn, entity me) {
	if (me.selectedItem >= 0) {
		string s = recordfilter_active() ? recordfilter_get(me.selectedItem) : recordlist_get(me.selectedItem);
		if (s == _("[Loading...]") || s == "(No matching records)" || s == "")
			return;

		if (recordfilter_active()) {
			tokenizebyseparator(s, "\t");
			s = argv(0);
		} else {
			s = str_car(s);
		}
		if (s == "" || s == map_shortname)
			return;

		localcmd(strcat("cmd vote call gotomap ", s, ";"));
		GUI_Hide();
		GUI_Hide();
	}
}

void fillNexuizRecordListDialog(entity me) {
	entity e, record_list, nick_list, rank_list, sel_card;

	// ==================== Row 0: Pane Headers ====================
	me.gotoRC(me, 0, 0);
		me.TD(me, 1, 14, e = makeNexuizTextLabel(0, _("Maps (double-click to vote)")));
	me.gotoRC(me, 0, 14);
		me.TD(me, 1, 7.5, e = makeNexuizTextLabel(0, _("Players")));
	me.gotoRC(me, 0, 21.5);
		me.TD(me, 1, 4.25, e = makeNexuizButton(_("Top 10 Pts"), '0 0 0'));
			e.onClick = rankModePoints_onClick;
			e.onClickEntity = me;
			rec_btn_rmode[0] = e;
		me.TD(me, 1, 4.25, e = makeNexuizButton(_("1st/2nd/3rd"), '0 0 0'));
			e.onClick = rankModeMedals_onClick;
			e.onClickEntity = me;
			rec_btn_rmode[1] = e;

	// ==================== Pane 1 (Left, cols 0..14): Maps + Map Type & Series Filters ====================
	me.gotoRC(me, 1, 0);
		me.TD(me, 17.4, 13.8, record_list = makeNexuizRecordList());
		record_list.nexuizFont = 1;
	me.gotoRC(me, 18.5, 0);
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("All"), '0 0 0'));
			e.onClick = mapTypeAll_onClick; e.onClickEntity = me; rec_btn_type[0] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("Strafe"), '0 0 0'));
			e.onClick = mapTypeSane_onClick; e.onClickEntity = me; rec_btn_type[1] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("Weapons"), '0 0 0'));
			e.onClick = mapTypeWeapons_onClick; e.onClickEntity = me; rec_btn_type[2] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("Long"), '0 0 0'));
			e.onClick = mapTypeLong_onClick; e.onClickEntity = me; rec_btn_type[3] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("New"), '0 0 0'));
			e.onClick = mapTypeNew_onClick; e.onClickEntity = me; rec_btn_type[4] = e;
	me.gotoRC(me, 19.6, 0);
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("r7"), '0 0 0'));
			e.onClick = mapTypeR7_onClick; e.onClickEntity = me; rec_btn_type[5] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("bug"), '0 0 0'));
			e.onClick = mapTypeBug_onClick; e.onClickEntity = me; rec_btn_type[6] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("kool"), '0 0 0'));
			e.onClick = mapTypeKool_onClick; e.onClickEntity = me; rec_btn_type[7] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("pornstar"), '0 0 0'));
			e.onClick = mapTypePornstar_onClick; e.onClickEntity = me; rec_btn_type[8] = e;
		me.TD(me, 1, 2.76, e = makeNexuizButton(_("rdk"), '0 0 0'));
			e.onClick = mapTypeRdk_onClick; e.onClickEntity = me; rec_btn_type[9] = e;

	// ==================== Pane 2 (Middle, cols 14..21.5): Players + Position Filters (1->5) ====================
	me.gotoRC(me, 1, 14);
		me.TD(me, 17.4, 7.3, nick_list = makeNexuizRecordNickList());
		nick_list.nexuizFont = 1;
	me.gotoRC(me, 18.5, 14);
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("All"), '0 0 0'));
			e.onClick = posAll_onClick; e.onClickEntity = me; rec_btn_pos[0] = e;
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("#1"), '0 0 0'));
			e.onClick = pos1_onClick; e.onClickEntity = me; rec_btn_pos[1] = e;
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("#2"), '0 0 0'));
			e.onClick = pos2_onClick; e.onClickEntity = me; rec_btn_pos[2] = e;
	me.gotoRC(me, 19.6, 14);
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("#3"), '0 0 0'));
			e.onClick = pos3_onClick; e.onClickEntity = me; rec_btn_pos[3] = e;
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("#4"), '0 0 0'));
			e.onClick = pos4_onClick; e.onClickEntity = me; rec_btn_pos[4] = e;
		me.TD(me, 1, 2.43, e = makeNexuizButton(_("#5"), '0 0 0'));
			e.onClick = pos5_onClick; e.onClickEntity = me; rec_btn_pos[5] = e;

	// ==================== Pane 3 (Right, cols 21.5..30): Top 10 Overall + Selected Player Rank ====================
	me.gotoRC(me, 1, 21.5);
		me.TD(me, 14.5, 8.5, rank_list = makeNexuizRecordRankList());
		rank_list.nexuizFont = 1;
		rank_list.nickList = nick_list;
	me.gotoRC(me, 15.8, 21.5);
		me.TD(me, 4.8, 8.5, sel_card = makeNexuizRecordSelectedRank());

	// ==================== Bottom Action Bar (Row 21) ====================
	me.gotoRC(me, me.rows - 1, 0);
		me.TD(me, 1, 13.8, e = makeNexuizButton(_("Call a vote for this map"), '0 0 0'));
			e.onClick = gotomapNexuizRecordListDialog;
			e.onClickEntity = record_list;
		record_list.onClickEntity = e;
		me.TD(me, 1, 7.5, e = makeNexuizButton(_("Refresh"), '0 0 0'));
			e.onClick = refreshRecords_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 8.7, e = makeNexuizCommandButton(_("Close"), '0 0 0', "", 1));

	record_update_filter_buttons();
}
#endif
