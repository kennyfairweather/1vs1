#ifdef INTERFACE
CLASS(NexuizRecordNickList) EXTENDS(NexuizListBox)
	METHOD(NexuizRecordNickList, drawListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordNickList, setSelected, void(entity, float))
	METHOD(NexuizRecordNickList, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordNickList, realUpperMargin, float, 0)
	ATTRIB(NexuizRecordNickList, columnNameOrigin, float, 0)
ENDCLASS(NexuizRecordNickList)
entity makeNexuizRecordNickList();

CLASS(NexuizRecordPosList) EXTENDS(NexuizListBox)
	METHOD(NexuizRecordPosList, drawListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordPosList, setSelected, void(entity, float))
	METHOD(NexuizRecordPosList, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordPosList, realUpperMargin, float, 0)
	ATTRIB(NexuizRecordPosList, columnNameOrigin, float, 0)
ENDCLASS(NexuizRecordPosList)
entity makeNexuizRecordPosList();

CLASS(NexuizRecordRankList) EXTENDS(NexuizListBox)
	METHOD(NexuizRecordRankList, drawListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordRankList, clickListBoxItem, void(entity, float, vector, float))
	METHOD(NexuizRecordRankList, resizeNotify, void(entity, vector, vector, vector, vector))
	ATTRIB(NexuizRecordRankList, realUpperMargin, float, 0)
	ATTRIB(NexuizRecordRankList, columnNameOrigin, float, 0)
	ATTRIB(NexuizRecordRankList, nickList, entity, NULL)
ENDCLASS(NexuizRecordRankList)
entity makeNexuizRecordRankList();

CLASS(NexuizRecordListDialog) EXTENDS(NexuizRootDialog)
	METHOD(NexuizRecordListDialog, fill, void(entity)) // to be overridden by user to fill the dialog with controls
	ATTRIB(NexuizRecordListDialog, title, string, _("Records"))
	ATTRIB(NexuizRecordListDialog, color, vector, SKINCOLOR_DIALOG_TEAMSELECT)
	ATTRIB(NexuizRecordListDialog, intendedWidth, float, 0.85)
	ATTRIB(NexuizRecordListDialog, rows, float, 22)
	ATTRIB(NexuizRecordListDialog, columns, float, 24)
	ATTRIB(NexuizRecordListDialog, name, string, "RecordList")
ENDCLASS(NexuizRecordListDialog)
#endif

#ifdef IMPLEMENTATION
// --- Column 1: Nick Filter List ---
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

// --- Column 2: Position Filter List ---
entity makeNexuizRecordPosList(void) {
	entity me = spawnNexuizRecordPosList();
	me.configureNexuizListBox(me);
	me.nItems = 6;
	me.selectedItem = 0;
	return me;
}

void resizeNotifyNexuizRecordPosList(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) {
	resizeNotifyNexuizListBox(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void setSelectedNexuizRecordPosList(entity me, float i) {
	setSelectedListBox(me, i);
	if (i != recordstats_selected_pos)
		recordfilter_set(recordstats_selected_player, i, recordstats_selected_type);
}

void drawListBoxItemNexuizRecordPosList(entity me, float i, vector absSize, float isSelected) {
	if (isSelected)
		gui_draw_fill('0 0 0', '1 1 0', SKINCOLOR_LISTBOX_SELECTED, SKINALPHA_LISTBOX_SELECTED);

	string lbl;
	if (i == 0) lbl = _("All (1-10)");
	else if (i == 1) lbl = _("1st");
	else if (i == 2) lbl = _("2nd");
	else if (i == 3) lbl = _("3rd");
	else if (i == 4) lbl = _("4th");
	else lbl = _("5th");

	vector c = (i == 1) ? '1 0.85 0.25' : ((i == 2) ? '0.82 0.86 0.92' : ((i == 3) ? '0.88 0.55 0.30' : SKINCOLOR_TEXT));
	gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, lbl, me.realFontSize, c, SKINALPHA_TEXT, 0);
}

// --- Column 3: Ranking List (Points 10..1 or Medals 1st/2nd/3rd) ---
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
	me.nItems = max(1, cnt);
	if (cnt == 0) {
		string msg = (recordstats_chunk_expected < 0) ? _("(No records yet)") : _("[Loading rankings...]");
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
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.13 0 0', nick, me.realFontSize, c, SKINALPHA_TEXT, 1);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.72 0 0', strcat(pts, " pts"), me.realFontSize, c, SKINALPHA_TEXT, 0);
	} else {
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, strcat("#", med_rank), me.realFontSize, '1 0.85 0.3', SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.13 0 0', nick, me.realFontSize, c, SKINALPHA_TEXT, 1);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.62 0 0', strcat("^3", c1, "^7/^8", c2, "^7/^1", c3), me.realFontSize, c, SKINALPHA_TEXT, 1);
	}
}

void rankModePoints_onClick(entity btn, entity me) {
	recordstats_rank_mode = 0;
}

void rankModeMedals_onClick(entity btn, entity me) {
	recordstats_rank_mode = 1;
}

void mapTypeAll_onClick(entity btn, entity me) {
	if (recordstats_selected_type != 0)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, 0);
}

void mapTypeSane_onClick(entity btn, entity me) {
	if (recordstats_selected_type != 1)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, 1);
}

void mapTypeWeapons_onClick(entity btn, entity me) {
	if (recordstats_selected_type != 2)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, 2);
}

void mapTypeLong_onClick(entity btn, entity me) {
	if (recordstats_selected_type != 3)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, 3);
}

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
	entity e, record_list, nick_list, pos_list, rank_list;

	// Row 0: Filter & Ranking column headers
	me.TR(me);
		me.TD(me, 1, 7, e = makeNexuizTextLabel(0, _("Nick")));
		me.TD(me, 1, 4, e = makeNexuizTextLabel(0, _("Position")));
		me.TD(me, 1, 6.5, e = makeNexuizButton(_("Rank: Points (10-1)"), '0 0 0'));
			e.onClick = rankModePoints_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 6.5, e = makeNexuizButton(_("Rank: 1st / 2nd / 3rd"), '0 0 0'));
			e.onClick = rankModeMedals_onClick;
			e.onClickEntity = me;

	// Rows 1..9: 3-column Filter & Ranking panel
	me.TR(me);
		me.TD(me, 9, 7, nick_list = makeNexuizRecordNickList());
			nick_list.nexuizFont = 1;
		me.TD(me, 9, 4, pos_list = makeNexuizRecordPosList());
			pos_list.nexuizFont = 1;
		me.TD(me, 9, 13, rank_list = makeNexuizRecordRankList());
			rank_list.nexuizFont = 1;
			rank_list.nickList = nick_list;

	// Row 10: Map type filter bar
	me.gotoRC(me, 10, 0);
		me.TD(me, 1, 5, e = makeNexuizButton(_("All Maps"), '0 0 0'));
			e.onClick = mapTypeAll_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 6, e = makeNexuizButton(_("Sane Strafe"), '0.25 0.9 0.45'));
			e.onClick = mapTypeSane_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 6, e = makeNexuizButton(_("Weapons"), '1 0.72 0.22'));
			e.onClick = mapTypeWeapons_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 7, e = makeNexuizButton(_("Crazy Long (>1:30)"), '1 0.3 0.25'));
			e.onClick = mapTypeLong_onClick;
			e.onClickEntity = me;

	// Rows 11..20: Filtered Map Records list
	me.gotoRC(me, 11, 0);
		me.TD(me, 10, 24, record_list = makeNexuizRecordList());
		record_list.nexuizFont = 1;

	// Row 21: Action buttons
	me.gotoRC(me, me.rows - 1, 0);
		me.TD(me, 1, 10, e = makeNexuizButton(_("Call a vote for this map"), '0 0 0'));
			e.onClick = gotomapNexuizRecordListDialog;
			e.onClickEntity = record_list;
		record_list.onClickEntity = e;
		me.TD(me, 1, 6, e = makeNexuizButton(_("Refresh"), '0 0 0'));
			e.onClick = refreshRecords_onClick;
			e.onClickEntity = me;
		me.TD(me, 1, 8, e = makeNexuizCommandButton(_("Close"), '0 0 0', "", 1));
}
#endif
