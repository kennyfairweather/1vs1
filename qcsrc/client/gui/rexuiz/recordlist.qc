void(entity me, float i) gui_rexuiz_recordlist_select;
void(entity me, float i, vector where, float doubleclick) gui_rexuiz_recordlist_click;
void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_recordlist_resize;
void(entity me, float i, vector absSize, float isSelected) gui_rexuiz_recordlist_item_draw;

entity(void) gui_rexuiz_recordlist_spawn {
	entity me; me = gui_rexuiz_listbox_spawn();
	me.drawListBoxItem = gui_rexuiz_recordlist_item_draw;
	me.setSelected = gui_rexuiz_recordlist_select;
	me.resizeNotify = gui_rexuiz_recordlist_resize;
	me.clickListBoxItem = gui_rexuiz_recordlist_click;
	me.realUpperMargin = 0;
	me.columnNameOrigin = 0;
	me.voteList = NULL;
	me.classname = "NexuizRecordList";
	return me;
}

entity(void) gui_rexuiz_recordlist_make {
	entity me;
	me = gui_rexuiz_recordlist_spawn();
	me.configureNexuizListBox(me);
	me.nItems = 1;
	return me;
}

void(entity me, float i) gui_rexuiz_recordlist_select {
	gui_listbox_select(me, i);
	if (i >= me.nItems)
		return;
}

void(entity me, float i, vector where, float doubleclick) gui_rexuiz_recordlist_click {
	if (doubleclick && i > -1) {
		string s = recordfilter_active() ? recordfilter_get(i) : recordlist_get(i);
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
		gui_hide();
		gui_hide();
	}
}

void(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize) gui_rexuiz_recordlist_resize {
	gui_rexuiz_listbox_resize(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void(entity me, float i, vector absSize, float isSelected) gui_rexuiz_recordlist_item_draw {
	if (isSelected)
		gui_draw_fill('0 0 0', '1 1 0', SKINCOLOR_LISTBOX_SELECTED, SKINALPHA_LISTBOX_SELECTED);

	if (recordfilter_active()) {
		string s = recordfilter_get(i);
		if (s == "[Loading...]" || s == "(No matching records)" || s == "") {
			gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, s, me.realFontSize, SKINCOLOR_TEXT, SKINALPHA_TEXT, 0);
			me.nItems = max(1, recordfilter_size());
			return;
		}
		float n = tokenizebyseparator(s, "\t");
		string record_map = argv(0);
		string raw_pos = (n > 1) ? argv(1) : "";
		string record_pos = (raw_pos != "" && raw_pos != "-") ? strcat("#", raw_pos) : "-";
		string record_time = (n > 2) ? argv(2) : "";
		string record_name = (n > 3) ? argv(3) : "";
		vector c = (record_map == map_shortname) ? SKINCOLOR_TEXT_HIGHLIGHTED : SKINCOLOR_TEXT;

		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX, record_map, me.realFontSize, c, SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.44 0 0', record_pos, me.realFontSize, '1 0.85 0.3', SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.53 0 0', record_time, me.realFontSize, c, SKINALPHA_TEXT, 0);
		gui_draw_text(me.realUpperMargin * eY + me.columnNameOrigin * eX + '0.71 0 0', record_name, me.realFontSize, c, SKINALPHA_TEXT, 1);
		me.nItems = max(1, recordfilter_size());
		return;
	}

	string s = recordlist_get(i);
	string record_map = str_car(s);
	s = str_cdr(s);
	float trim = 0;
	while (str_sub(s, trim, 1) == " ")
		trim++;

	vector c;
	s = str_sub(s, trim, -1);
	string record_time = str_car(s);
	string record_name = str_cdr(s);
	if (record_map == map_shortname) {
		c = SKINCOLOR_TEXT_HIGHLIGHTED;
		if (game_type == GAME_TYPE_CTS) {
			if (race_records_time[0]) {
				record_name = race_records_name[0];
				record_time = TIME_ENCODED_TOSTRING(race_records_time[0]);
			}
		}
	} else
		c = SKINCOLOR_TEXT;

	gui_draw_text(me.realUpperMargin * eY + (me.columnNameOrigin) * eX, record_map, me.realFontSize, c, SKINALPHA_TEXT, 0);
	gui_draw_text(me.realUpperMargin * eY + (me.columnNameOrigin) * eX + '0.48 0 0', record_time, me.realFontSize, c, SKINALPHA_TEXT, 0);
	gui_draw_text(me.realUpperMargin * eY + (me.columnNameOrigin) * eX + '0.68 0 0', record_name, me.realFontSize, c, SKINALPHA_TEXT, 1);
	me.nItems = max(1, recordlist_size());
}
