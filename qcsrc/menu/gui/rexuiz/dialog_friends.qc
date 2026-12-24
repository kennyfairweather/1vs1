entity(void) gui_rexuiz_friendslist_spawn;
void(entity btn, entity me) friend_dialog_close { me.close(me); }


#define FLIST_NICK     0
#define FLIST_RAW      1
#define FLIST_ONLINE   2
#define FLIST_SPEC     3
#define FLIST_SERVER   4
#define FLIST_MAP      5
#define FLIST_CNAME    6
#define FLIST_COLS     7

// Shared online-player snapshot buffer built from hostcache
float g_online_buf;
float g_online_count;
float g_online_last_build;

float Friends_HasNick(string cvarname, string target_clean)
{
	float i, n;
	string t = strtolower(strdecolorize(target_clean));
	if(t == "")
		return FALSE;
	n = tokenize_console(cvar_string(cvarname));
	for(i = 0; i < n; ++i)
	{
		if(strtolower(strdecolorize(argv(i))) == t)
			return TRUE;
	}
	return FALSE;
}

void Friends_AddNick(string cvarname, string nick)
{
	string clean = strdecolorize(nick);
	string cur, out;
	if(clean == "")
		return;
	if(Friends_HasNick(cvarname, clean))
		return;
	cur = cvar_string(cvarname);
	if(strstrofs(clean, " ", 0) >= 0 || strstrofs(clean, ";", 0) >= 0)
		out = strcat(cur, (cur != "" ? " " : ""), "\"", clean, "\"");
	else
		out = strcat(cur, (cur != "" ? " " : ""), clean);
	cvar_set(cvarname, out);
}

void Friends_RemoveNick(string cvarname, string nick)
{
	string target = strtolower(strdecolorize(nick));
	string cur = cvar_string(cvarname);
	string out = "";
	float i, n;
	if(target == "")
		return;
	n = tokenize_console(cur);
	for(i = 0; i < n; ++i)
	{
		string tok = strdecolorize(argv(i));
		if(tok == "" || strtolower(tok) == target)
			continue;
		if(out != "")
			out = strcat(out, " ");
		if(strstrofs(tok, " ", 0) >= 0 || strstrofs(tok, ";", 0) >= 0)
			out = strcat(out, "\"", tok, "\"");
		else
			out = strcat(out, tok);
	}
	cvar_set(cvarname, out);
}

void Friends_RebuildOnlineCache(float force)
{
	float f_name, f_map, f_cname, f_players;
	float scount, s, i, lcount, p, tokc;
	float linebuf;
	string plist, sname, smap, scname, line, rawname, cleanname;
	float score, ping, dup, k;

	if(!force && g_online_buf >= 0 && (time - g_online_last_build) < 0.75)
		return;

	if(g_online_buf < 0)
		g_online_buf = str_array_create();
	g_online_count = 0;
	g_online_last_build = time;

	f_name = gethostcacheindexforkey("name");
	f_map = gethostcacheindexforkey("map");
	f_cname = gethostcacheindexforkey("cname");
	f_players = gethostcacheindexforkey("players");
	if(f_players < 0)
		return;

	linebuf = str_array_create();
	scount = gethostcachevalue(VM_SLIST_HOSTCACHEVIEWCOUNT);
	for(s = 0; s < scount && g_online_count < 256; ++s)
	{
		plist = gethostcachestring(f_players, s);
		if(plist == "")
			continue;
		sname = strdecolorize(gethostcachestring(f_name, s));
		smap = gethostcachestring(f_map, s);
		scname = gethostcachestring(f_cname, s);

		lcount = tokenizebyseparator(plist, "\n");
		for(i = 0; i < lcount; ++i)
			str_array_set(linebuf, i, argv(i));

		for(i = 0; i < lcount && g_online_count < 256; ++i)
		{
			line = str_array_get(linebuf, i);
			if(line == "")
				continue;
			tokc = tokenize_console(line);
			if(tokc < 3)
				continue;
			score = stof(argv(0));
			ping = stof(argv(1));
			if(ping <= 0)
				continue; // skip bots

			if(tokc >= 4)
				rawname = argv(3);
			else
				rawname = argv(2);

			cleanname = strdecolorize(rawname);
			if(cleanname == "")
				continue;

			// Deduplicate multi-homed servers
			dup = FALSE;
			for(k = 0; k < g_online_count; ++k)
			{
				if(strtolower(str_array_get(g_online_buf, k * FLIST_COLS + FLIST_NICK)) == strtolower(cleanname) &&
				   str_array_get(g_online_buf, k * FLIST_COLS + FLIST_SERVER) == sname)
				{
					dup = TRUE;
					break;
				}
			}
			if(dup)
				continue;

			p = g_online_count * FLIST_COLS;
			str_array_set(g_online_buf, p + FLIST_NICK, cleanname);
			str_array_set(g_online_buf, p + FLIST_RAW, rawname);
			str_array_set(g_online_buf, p + FLIST_ONLINE, "1");
			str_array_set(g_online_buf, p + FLIST_SPEC, (score == -666 ? "1" : "0"));
			str_array_set(g_online_buf, p + FLIST_SERVER, sname);
			str_array_set(g_online_buf, p + FLIST_MAP, smap);
			str_array_set(g_online_buf, p + FLIST_CNAME, scname);
			g_online_count += 1;
		}
	}
	str_array_delete(linebuf);
}

float Friends_FindInOnlineCache(string clean_nick)
{
	float i;
	string t = strtolower(clean_nick);
	if(g_online_buf < 0 || t == "")
		return -1;
	for(i = 0; i < g_online_count; ++i)
	{
		if(strtolower(str_array_get(g_online_buf, i * FLIST_COLS + FLIST_NICK)) == t)
			return i;
	}
	return -1;
}

//=============================================================================
// Right-Click Quick Context Menu Dialog
//=============================================================================

void FriendContext_ToggleFriend_Click(entity btn, entity me)
{
	if(me.targetNick && me.targetNick != "")
	{
		if(Friends_HasNick("cl_friends", me.targetNick))
			Friends_RemoveNick("cl_friends", me.targetNick);
		else
			Friends_AddNick("cl_friends", me.targetNick);
		if(me.ownerDialog)
			me.ownerDialog.refreshAll(me.ownerDialog);
	}
	friend_dialog_close(btn, me);
}

void FriendContext_ToggleFoe_Click(entity btn, entity me)
{
	if(me.targetNick && me.targetNick != "")
	{
		if(Friends_HasNick("cl_foes", me.targetNick))
			Friends_RemoveNick("cl_foes", me.targetNick);
		else
			Friends_AddNick("cl_foes", me.targetNick);
		if(me.ownerDialog)
			me.ownerDialog.refreshAll(me.ownerDialog);
	}
	friend_dialog_close(btn, me);
}

void FriendContext_Join_Click(entity btn, entity me)
{
	if(me.targetCName && me.targetCName != "")
	{
		localcmd("connect ", me.targetCName, "\n");
		friend_dialog_close(btn, me);
	}
}

void FriendContext_FTell_Click(entity btn, entity me)
{
	if(me.targetNick && me.targetNick != "")
	{
		friend_dialog_close(btn, me);
		localcmd("togglemenu 0; messagemode_ftell\n");
	}
}

void loadPlayerNexuizFriendContextDialog(entity me, string nick, string srv, string cname, entity ownerDlg)
{
	float is_friend, is_foe, is_online;
	str_unzone_ifneeded(me.targetNick);
	str_unzone_ifneeded(me.targetServer);
	str_unzone_ifneeded(me.targetCName);
	me.targetNick = str_zone_ifneeded(nick);
	me.targetServer = str_zone_ifneeded(srv);
	me.targetCName = str_zone_ifneeded(cname);
	me.ownerDialog = ownerDlg;

	is_friend = Friends_HasNick("cl_friends", nick);
	is_foe = Friends_HasNick("cl_foes", nick);
	is_online = (cname != "");

	me.nickLabel.setText(me.nickLabel, nick);
	if(is_online)
		me.serverLabel.setText(me.serverLabel, srv);
	else
		me.serverLabel.setText(me.serverLabel, _("Offline"));

	me.friendBtn.setText(me.friendBtn, is_friend ? _("Remove from Friends") : _("Add to Friends"));
	me.foeBtn.setText(me.foeBtn, is_foe ? _("Unmute (Remove Foe)") : _("Mute (Add to Foes)"));
	me.joinBtn.disabled = !is_online;
	me.ftellBtn.disabled = !(is_online && is_friend);
}

void fillNexuizFriendContextDialog(entity me)
{
	entity e;
	me.TR(me);
		me.TD(me, 1, 2, me.nickLabel = gui_rexuiz_textlabel_make(0.5, ""));
	me.TR(me);
		me.TD(me, 1, 2, me.serverLabel = gui_rexuiz_textlabel_make(0.5, ""));
	me.TR(me);
		me.TD(me, 1, 2, me.friendBtn = gui_rexuiz_button_make(_("Add to Friends"), '0 0 0'));
			me.friendBtn.onClick = FriendContext_ToggleFriend_Click;
			me.friendBtn.onClickEntity = me;
	me.TR(me);
		me.TD(me, 1, 2, me.foeBtn = gui_rexuiz_button_make(_("Mute (Add to Foes)"), '0 0 0'));
			me.foeBtn.onClick = FriendContext_ToggleFoe_Click;
			me.foeBtn.onClickEntity = me;
	me.TR(me);
		me.TD(me, 1, 2, me.joinBtn = gui_rexuiz_button_make(_("Join Server"), '0 0 0'));
			me.joinBtn.onClick = FriendContext_Join_Click;
			me.joinBtn.onClickEntity = me;
	me.TR(me);
		me.TD(me, 1, 2, me.ftellBtn = gui_rexuiz_button_make(_("Message (ftell)"), '0 0 0'));
			me.ftellBtn.onClick = FriendContext_FTell_Click;
			me.ftellBtn.onClickEntity = me;
	me.TR(me);
		me.TD(me, 1, 2, e = gui_rexuiz_button_make(_("Close"), '0 0 0'));
			e.onClick = friend_dialog_close;
			e.onClickEntity = me;
}

//=============================================================================
// Friends / Foes / Online ListBox
//=============================================================================

entity gui_rexuiz_friendslist_make(float mode)
{
	entity me;
	me = gui_rexuiz_friendslist_spawn();
	me.configureNexuizFriendsList(me, mode);
	return me;
}

void configureNexuizFriendsListNexuizFriendsList(entity me, float mode)
{
	me.listMode = mode;
	me.itemBuf = str_array_create();
	me.configureNexuizListBox(me);
	me.nItems = 0;
}

void resizeNotifyNexuizFriendsList(entity me, vector relOrigin, vector relSize, vector absOrigin, vector absSize)
{
	gui_rexuiz_listbox_resize(me, relOrigin, relSize, absOrigin, absSize);
	me.realFontSize_y = me.fontSize / (absSize_y * me.itemHeight);
	me.realFontSize_x = me.fontSize / (absSize_x * (1 - me.controlWidth));
	me.realUpperMargin = 0.5 * (1 - me.realFontSize_y);
}

void rebuildListNexuizFriendsList(entity me)
{
	float i, n, oidx, p, pass;
	string cvarname, nick, filt;
	float tmpbuf, tmpcount;

	Friends_RebuildOnlineCache(FALSE);
	me.nItems = 0;

	if(me.listMode == 2) // Online players
	{
		filt = (me.filterString ? strtolower(me.filterString) : "");
		for(i = 0; i < g_online_count; ++i)
		{
			string onick = str_array_get(g_online_buf, i * FLIST_COLS + FLIST_NICK);
			string osrv = str_array_get(g_online_buf, i * FLIST_COLS + FLIST_SERVER);
			if(filt != "" && strstrofs(strtolower(onick), filt, 0) < 0 && strstrofs(strtolower(osrv), filt, 0) < 0)
				continue;
			p = me.nItems * FLIST_COLS;
			str_array_set(me.itemBuf, p + FLIST_NICK, onick);
			str_array_set(me.itemBuf, p + FLIST_RAW, str_array_get(g_online_buf, i * FLIST_COLS + FLIST_RAW));
			str_array_set(me.itemBuf, p + FLIST_ONLINE, "1");
			str_array_set(me.itemBuf, p + FLIST_SPEC, str_array_get(g_online_buf, i * FLIST_COLS + FLIST_SPEC));
			str_array_set(me.itemBuf, p + FLIST_SERVER, osrv);
			str_array_set(me.itemBuf, p + FLIST_MAP, str_array_get(g_online_buf, i * FLIST_COLS + FLIST_MAP));
			str_array_set(me.itemBuf, p + FLIST_CNAME, str_array_get(g_online_buf, i * FLIST_COLS + FLIST_CNAME));
			me.nItems += 1;
		}
		return;
	}

	cvarname = (me.listMode == 0 ? "cl_friends" : "cl_foes");
	tmpbuf = str_array_create();
	n = tokenize_console(cvar_string(cvarname));
	tmpcount = 0;
	for(i = 0; i < n; ++i)
	{
		nick = strdecolorize(argv(i));
		if(nick != "")
		{
			str_array_set(tmpbuf, tmpcount, nick);
			tmpcount += 1;
		}
	}

	// Pass 0 = currently online first, Pass 1 = offline below
	for(pass = 0; pass < 2; ++pass)
	{
		for(i = 0; i < tmpcount; ++i)
		{
			nick = str_array_get(tmpbuf, i);
			oidx = Friends_FindInOnlineCache(nick);
			if((pass == 0 && oidx < 0) || (pass == 1 && oidx >= 0))
				continue;
			p = me.nItems * FLIST_COLS;
			str_array_set(me.itemBuf, p + FLIST_NICK, nick);
			if(oidx >= 0)
			{
				str_array_set(me.itemBuf, p + FLIST_RAW, str_array_get(g_online_buf, oidx * FLIST_COLS + FLIST_RAW));
				str_array_set(me.itemBuf, p + FLIST_ONLINE, "1");
				str_array_set(me.itemBuf, p + FLIST_SPEC, str_array_get(g_online_buf, oidx * FLIST_COLS + FLIST_SPEC));
				str_array_set(me.itemBuf, p + FLIST_SERVER, str_array_get(g_online_buf, oidx * FLIST_COLS + FLIST_SERVER));
				str_array_set(me.itemBuf, p + FLIST_MAP, str_array_get(g_online_buf, oidx * FLIST_COLS + FLIST_MAP));
				str_array_set(me.itemBuf, p + FLIST_CNAME, str_array_get(g_online_buf, oidx * FLIST_COLS + FLIST_CNAME));
			}
			else
			{
				str_array_set(me.itemBuf, p + FLIST_RAW, nick);
				str_array_set(me.itemBuf, p + FLIST_ONLINE, "0");
				str_array_set(me.itemBuf, p + FLIST_SPEC, "0");
				str_array_set(me.itemBuf, p + FLIST_SERVER, "");
				str_array_set(me.itemBuf, p + FLIST_MAP, "");
				str_array_set(me.itemBuf, p + FLIST_CNAME, "");
			}
			me.nItems += 1;
		}
	}
	str_array_delete(tmpbuf);
}

void drawNexuizFriendsList(entity me)
{
	if(me.lastRefreshTime < 0 || (time - me.lastRefreshTime) >= 1.0)
	{
		me.lastRefreshTime = time;
		me.rebuildList(me);
	}
	gui_listbox_draw(me);
}

void drawListBoxItemNexuizFriendsList(entity me, float i, vector absSize, float isSelected)
{
	float p = i * FLIST_COLS;
	string nick, srv, smap, line;
	float is_online, is_spec;
	vector col;
	float alpha;

	if(isSelected)
		gui_draw_fill('0 0 0', '1 1 0', SKINCOLOR_LISTBOX_SELECTED, SKINALPHA_LISTBOX_SELECTED);

	nick = str_array_get(me.itemBuf, p + FLIST_NICK);
	is_online = stof(str_array_get(me.itemBuf, p + FLIST_ONLINE));
	is_spec = stof(str_array_get(me.itemBuf, p + FLIST_SPEC));
	srv = str_array_get(me.itemBuf, p + FLIST_SERVER);
	smap = str_array_get(me.itemBuf, p + FLIST_MAP);

	if(me.listMode == 0) // Friends
	{
		if(is_online)
		{
			col = '0.35 1 0.55';
			alpha = 1;
			line = strcat(nick, (is_spec ? " [spec] - " : " - "), srv, " (", smap, ")");
		}
		else
		{
			col = '0.6 0.6 0.6';
			alpha = 0.65;
			line = strcat(nick, " (offline)");
		}
	}
	else if(me.listMode == 1) // Foes
	{
		if(is_online)
		{
			col = '1 0.45 0.45';
			alpha = 0.95;
			line = strcat(nick, " - ", srv);
		}
		else
		{
			col = '0.75 0.5 0.5';
			alpha = 0.7;
			line = strcat(nick, " (muted)");
		}
	}
	else // Online
	{
		if(Friends_HasNick("cl_friends", nick))
		{
			col = '0.35 1 0.55';
			alpha = 1;
			line = strcat("[F] ", nick, (is_spec ? " [spec] - " : " - "), srv);
		}
		else if(Friends_HasNick("cl_foes", nick))
		{
			col = '1 0.45 0.45';
			alpha = 0.9;
			line = strcat("[M] ", nick, " - ", srv);
		}
		else
		{
			col = '0.92 0.95 1';
			alpha = 0.92;
			line = strcat(nick, (is_spec ? " [spec] - " : " - "), srv);
		}
	}

	line = gui_draw_text_shorten_to_width(line, (1 - 2 * me.realFontSize_x) / me.realFontSize_x, 0);
	gui_draw_text(me.realUpperMargin * eY + me.realFontSize_x * eX, line, me.realFontSize, col, alpha, 0);
}

string getSelectedNickNexuizFriendsList(entity me)
{
	if(me.nItems <= 0 || me.selectedItem < 0 || me.selectedItem >= me.nItems)
		return "";
	return str_array_get(me.itemBuf, me.selectedItem * FLIST_COLS + FLIST_NICK);
}

string getSelectedCNameNexuizFriendsList(entity me)
{
	if(me.nItems <= 0 || me.selectedItem < 0 || me.selectedItem >= me.nItems)
		return "";
	return str_array_get(me.itemBuf, me.selectedItem * FLIST_COLS + FLIST_CNAME);
}

string getSelectedServerNexuizFriendsList(entity me)
{
	if(me.nItems <= 0 || me.selectedItem < 0 || me.selectedItem >= me.nItems)
		return "";
	return str_array_get(me.itemBuf, me.selectedItem * FLIST_COLS + FLIST_SERVER);
}

void clickListBoxItemNexuizFriendsList(entity me, float i, vector where, float doubleclick)
{
	if(doubleclick)
	{
		string cname = str_array_get(me.itemBuf, i * FLIST_COLS + FLIST_CNAME);
		if(cname != "")
			localcmd("connect ", cname, "\n");
	}
}

float mouseMoveNexuizFriendsList(entity me, vector pos)
{
	if(pos_x >= 0 && pos_x < (1 - me.controlWidth) && pos_y >= 0 && pos_y < 1)
		me.hoverItem = floor((me.scrollPos + pos_y) / me.itemHeight);
	else
		me.hoverItem = -1;
	return 1;
}

float keyDownNexuizFriendsList(entity me, float scan, float ascii, float shift)
{
	if(scan == VM_K_MOUSE2 || scan == VM_K_SPACE)
	{
		float idx = me.selectedItem;
		if(scan == VM_K_MOUSE2 && me.hoverItem >= 0 && me.hoverItem < me.nItems)
		{
			idx = me.hoverItem;
			me.setSelected(me, idx);
		}
		if(idx >= 0 && idx < me.nItems && main.friendContextDialog)
		{
			vector org, sz;
			string nick = str_array_get(me.itemBuf, idx * FLIST_COLS + FLIST_NICK);
			string srv = str_array_get(me.itemBuf, idx * FLIST_COLS + FLIST_SERVER);
			string cname = str_array_get(me.itemBuf, idx * FLIST_COLS + FLIST_CNAME);
			org = gui_box_to_global(eY * (idx * me.itemHeight - me.scrollPos), me.origin, me.size);
			sz = gui_box_to_global_size(eY * me.itemHeight + eX * (1 - me.controlWidth), me.size);
			main.friendContextDialog.loadPlayer(main.friendContextDialog, nick, srv, cname, me.ownerDialog);
			gui_modalcontroller_open_click(me, main.friendContextDialog);
			return 1;
		}
	}
	else if(scan == VM_K_ENTER)
	{
		string cname = me.getSelectedCName(me);
		if(cname != "")
		{
			localcmd("connect ", cname, "\n");
			return 1;
		}
	}
	return gui_listbox_key_down(me, scan, ascii, shift);
}

//=============================================================================
// Friends Main Menu Dialog (4th Main Window: Friends | Foes | Online)
//=============================================================================

void refreshAllNexuizFriendsDialog(entity me)
{
	Friends_RebuildOnlineCache(TRUE);
	if(me.friendsList) me.friendsList.rebuildList(me.friendsList);
	if(me.foesList) me.foesList.rebuildList(me.foesList);
	if(me.onlineList) me.onlineList.rebuildList(me.onlineList);
}

void FriendsDialog_AddFriend_Click(entity btn, entity me)
{
	string nick = me.friendInputBox.text;
	if(nick == "")
		nick = me.onlineList.getSelectedNick(me.onlineList);
	if(nick != "")
	{
		Friends_AddNick("cl_friends", nick);
		me.friendInputBox.setText(me.friendInputBox, "");
		me.refreshAll(me);
	}
}

void FriendsDialog_RemoveFriend_Click(entity btn, entity me)
{
	string nick = me.friendsList.getSelectedNick(me.friendsList);
	if(nick != "")
	{
		Friends_RemoveNick("cl_friends", nick);
		me.refreshAll(me);
	}
}

void FriendsDialog_JoinFriend_Click(entity btn, entity me)
{
	string cname = me.friendsList.getSelectedCName(me.friendsList);
	if(cname != "")
		localcmd("connect ", cname, "\n");
}

void FriendsDialog_AddFoe_Click(entity btn, entity me)
{
	string nick = me.foeInputBox.text;
	if(nick == "")
		nick = me.onlineList.getSelectedNick(me.onlineList);
	if(nick != "")
	{
		Friends_AddNick("cl_foes", nick);
		me.foeInputBox.setText(me.foeInputBox, "");
		me.refreshAll(me);
	}
}

void FriendsDialog_RemoveFoe_Click(entity btn, entity me)
{
	string nick = me.foesList.getSelectedNick(me.foesList);
	if(nick != "")
	{
		Friends_RemoveNick("cl_foes", nick);
		me.refreshAll(me);
	}
}

void FriendsDialog_ScanOnline_Click(entity btn, entity me)
{
	resethostcachemasks();
	refreshhostcache();
	localcmd("friend_scan\n");
	me.refreshAll(me);
}

void FriendsDialog_AddOnlineFriend_Click(entity btn, entity me)
{
	string nick = me.onlineList.getSelectedNick(me.onlineList);
	if(nick != "")
	{
		Friends_AddNick("cl_friends", nick);
		me.refreshAll(me);
	}
}

void FriendsDialog_MuteOnline_Click(entity btn, entity me)
{
	string nick = me.onlineList.getSelectedNick(me.onlineList);
	if(nick != "")
	{
		Friends_AddNick("cl_foes", nick);
		me.refreshAll(me);
	}
}

void FriendsDialog_OnlineFilter_Change(entity box, entity me)
{
	str_unzone_ifneeded(me.onlineList.filterString);
	if(box.text != "")
		me.onlineList.filterString = str_zone_ifneeded(box.text);
	else
		me.onlineList.filterString = NULL;
	me.onlineList.rebuildList(me.onlineList);
}

void fillNexuizFriendsDialog(entity me)
{
	entity e, btn;
	g_online_buf = -1;
	g_online_count = 0;
	g_online_last_build = -10;

	// Row 0: Column headers
	me.TR(me);
		me.TD(me, 1, 2, e = gui_rexuiz_textlabel_make(0.5, _("Friends")));
		me.TD(me, 1, 2, e = gui_rexuiz_textlabel_make(0.5, _("Foes (Muted)")));
		me.TD(me, 1, 2, e = gui_rexuiz_textlabel_make(0.5, _("Online")));

	// Row 1: Input / filter boxes
	me.TR(me);
		me.TD(me, 1, 2, me.friendInputBox = gui_rexuiz_inputbox_make(0, NULL));
			me.friendInputBox.onEnter = FriendsDialog_AddFriend_Click;
			me.friendInputBox.onEnterEntity = me;
		me.TD(me, 1, 2, me.foeInputBox = gui_rexuiz_inputbox_make(0, NULL));
			me.foeInputBox.onEnter = FriendsDialog_AddFoe_Click;
			me.foeInputBox.onEnterEntity = me;
		me.TD(me, 1, 2, me.onlineFilterBox = gui_rexuiz_inputbox_make(0, NULL));
			me.onlineFilterBox.onChange = FriendsDialog_OnlineFilter_Change;
			me.onlineFilterBox.onChangeEntity = me;

	// Rows 2..20: Three side-by-side listboxes
	me.TR(me);
		me.TD(me, me.rows - 5, 2, me.friendsList = gui_rexuiz_friendslist_make(0));
			me.friendsList.ownerDialog = me;
		me.TD(me, me.rows - 5, 2, me.foesList = gui_rexuiz_friendslist_make(1));
			me.foesList.ownerDialog = me;
		me.TD(me, me.rows - 5, 2, me.onlineList = gui_rexuiz_friendslist_make(2));
			me.onlineList.ownerDialog = me;

	// Row 21: Primary action buttons per column
	me.gotoRC(me, me.rows - 3, 0);
		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("Add"), '0 0 0'));
			btn.onClick = FriendsDialog_AddFriend_Click;
			btn.onClickEntity = me;
		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("Remove"), '0 0 0'));
			btn.onClick = FriendsDialog_RemoveFriend_Click;
			btn.onClickEntity = me;

		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("Mute"), '0 0 0'));
			btn.onClick = FriendsDialog_AddFoe_Click;
			btn.onClickEntity = me;
		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("Unmute"), '0 0 0'));
			btn.onClick = FriendsDialog_RemoveFoe_Click;
			btn.onClickEntity = me;

		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("Scan"), '0 0 0'));
			btn.onClick = FriendsDialog_ScanOnline_Click;
			btn.onClickEntity = me;
		me.TD(me, 1, 1, btn = gui_rexuiz_button_make(_("+ Friend"), '0 0 0'));
			btn.onClick = FriendsDialog_AddOnlineFriend_Click;
			btn.onClickEntity = me;

	// Row 22: Secondary actions
	me.gotoRC(me, me.rows - 2, 0);
		me.TD(me, 1, 2, btn = gui_rexuiz_button_make(_("Join Friend's Server"), '0 0 0'));
			btn.onClick = FriendsDialog_JoinFriend_Click;
			btn.onClickEntity = me;
		me.TD(me, 1, 2, e = gui_rexuiz_checkbox_make(0, "cl_friends_hud", _("Show Friends HUD")));
		me.TD(me, 1, 2, btn = gui_rexuiz_button_make(_("+ Mute Online"), '0 0 0'));
			btn.onClick = FriendsDialog_MuteOnline_Click;
			btn.onClickEntity = me;

	// Row 23: Help hint
	me.gotoRC(me, me.rows - 1, 0);
		me.TD(me, 1, 6, e = gui_rexuiz_textlabel_make(0.5, _("Right-click any player for quick menu  |  Double-click to join server")));
}

entity(void) gui_rexuiz_dialog_friendcontext_spawn {
	entity me = gui_rexuiz_dialog_spawn();
	me.fill = fillNexuizFriendContextDialog;
	me.loadPlayer = loadPlayerNexuizFriendContextDialog;
	me.title = _("Player Actions");
	me.color = SKINCOLOR_DIALOG_MULTIPLAYER;
	me.intendedWidth = 0.36;
	me.rows = 7;
	me.columns = 2;
	me.classname = "NexuizFriendContextDialog";
	return me;
}

entity(void) gui_rexuiz_friendslist_spawn {
	entity me = gui_rexuiz_listbox_spawn();
	me.configureNexuizFriendsList = configureNexuizFriendsListNexuizFriendsList;
	me.resizeNotify = resizeNotifyNexuizFriendsList;
	me.draw = drawNexuizFriendsList;
	me.drawListBoxItem = drawListBoxItemNexuizFriendsList;
	me.clickListBoxItem = clickListBoxItemNexuizFriendsList;
	me.keyDown = keyDownNexuizFriendsList;
	me.mouseMove = mouseMoveNexuizFriendsList;
	me.rebuildList = rebuildListNexuizFriendsList;
	me.getSelectedNick = getSelectedNickNexuizFriendsList;
	me.getSelectedCName = getSelectedCNameNexuizFriendsList;
	me.getSelectedServer = getSelectedServerNexuizFriendsList;
	me.rowsPerItem = 1;
	me.itemBuf = -1;
	me.lastRefreshTime = -1;
	me.hoverItem = -1;
	me.classname = "NexuizFriendsList";
	return me;
}

entity(void) gui_rexuiz_dialog_friends_spawn {
	entity me = gui_rexuiz_dialog_spawn();
	me.fill = fillNexuizFriendsDialog;
	me.refreshAll = refreshAllNexuizFriendsDialog;
	me.title = _("Friends");
	me.color = SKINCOLOR_DIALOG_MULTIPLAYER;
	me.intendedWidth = 0.96;
	me.rows = 24;
	me.columns = 6;
	me.classname = "NexuizFriendsDialog";
	return me;
}
