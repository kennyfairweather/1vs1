float recordlist_offset;
float recordlist_chunk_expected;
string recordlist_chunk_end;
float recordlist_last_request;
float recordlist;
float recordlist_init_done;

// Player stats & rankings buffer (lines: pts_rank\tpts\tmed_rank\tc1\tc2\tc3\ttotal\tnick)
float recordstats_buf;
float recordstats_init_done;
float recordstats_last_request;
string recordstats_chunk_end;

// Filtered map records buffer (lines: map\tpos\ttime\tnick)
float recordfilter_buf;
float recordfilter_buf_ready;
float recordfilter_chunk_expected;
float recordfilter_last_request;
string recordfilter_chunk_end;
float recordfilter_req_player;
float recordfilter_req_pos;
float recordfilter_req_type;

// Medal-sorted index cache (max 256 players)
#define RECORDSTATS_MAX_CLIENTS 256
float recordstats_med_order[RECORDSTATS_MAX_CLIENTS];
float recordstats_med_order_count;

void(float n1, float n2) recordlist_request_chunk {
	if (recordlist_last_request > time)
		return;

	recordlist_last_request = time + 0.1;
	localcmd(strcat("cmd recordlistchunk ", ftos(n1), " ", ftos(n2), ";"));
}

float(void) recordlist_size {
	if not(recordlist_init_done) return 1;
	if (recordlist_chunk_expected < 0) return str_array_size(recordlist);
	return str_array_size(recordlist) + 1; // for [Loading...]
}

string(float i) recordlist_get {
	if not(recordlist_init_done) {
		recordlist_request_chunk(0, 0);
		return "[Loading...]";
	}
	if (recordlist_chunk_expected >= 0) {
		recordlist_request_chunk(recordlist_offset, recordlist_chunk_expected);
	}
	if (i < str_array_size(recordlist))
		return str_array_get(recordlist, i);

	if (recordlist_chunk_expected >= 0)
		return "[Loading...]";
	else
		return "[END]";
}

void() recordlist_read {
	float n1 = net_read_byte();
	float n2 = net_read_byte();
	string s = net_read_string();
	if not(recordlist_init_done) {
		recordlist_init_done = TRUE;
		recordlist = str_array_create();
	}
	if (n1 != recordlist_offset)
		return;

	if (n2 != recordlist_chunk_expected)
		return;

	if (s == "") {
		if (recordlist_chunk_expected) {
			recordlist_offset++;
			recordlist_chunk_expected = 0;
		} else {
			recordlist_chunk_expected = -1;
		}
		str_unzone_ifneeded(recordlist_chunk_end);
		recordlist_chunk_end = "";
	} else {
		s = strcat(recordlist_chunk_end, s);
		recordlist_chunk_expected++;
		float p1, p2 = -1;
		for (;;) {
			p1 = p2 + 1;
			p2 = strstrofs(s, "\n", p1);
			if (p2 < 0) {
				str_unzone_ifneeded(recordlist_chunk_end);
				recordlist_chunk_end = str_zone_ifneeded(str_sub(s, p1, -1));
				break;
			}
			str_array_add(recordlist, str_sub(s, p1, p2 - p1), TRUE);
		}
	}
}

void(void) recordstats_rebuild_med_order {
	float n = recordstats_init_done ? min(str_array_size(recordstats_buf), RECORDSTATS_MAX_CLIENTS) : 0;
	recordstats_med_order_count = n;
	float i, j, tmp, ri, rj;
	for (i = 0; i < n; i++)
		recordstats_med_order[i] = i;

	for (i = 0; i < n; i++) {
		for (j = i + 1; j < n; j++) {
			tokenizebyseparator(str_array_get(recordstats_buf, recordstats_med_order[i]), "\t");
			ri = stof(argv(2));
			tokenizebyseparator(str_array_get(recordstats_buf, recordstats_med_order[j]), "\t");
			rj = stof(argv(2));
			if (rj < ri) {
				tmp = recordstats_med_order[i];
				recordstats_med_order[i] = recordstats_med_order[j];
				recordstats_med_order[j] = tmp;
			}
		}
	}
}

void(float chunk_idx) recordstats_request_chunk {
	if (recordstats_last_request > time)
		return;

	recordstats_last_request = time + 0.4;
	localcmd(strcat("cmd recordstats ", ftos(chunk_idx), "\n"));
}

void(float player_idx, float pos_filter, float type_filter, float chunk_idx) recordfilter_request_chunk {
	if (recordfilter_last_request > time)
		return;

	recordfilter_last_request = time + 0.4;
	string p1 = strcat("cmd recordfilter ", ftos(player_idx), " ", ftos(pos_filter), " ");
	string p2 = strcat(ftos(type_filter), " ", ftos(chunk_idx), "\n");
	localcmd(strcat(p1, p2));
}

void() recordstats_refresh {
	if (recordstats_init_done)
		str_array_delete(recordstats_buf);
	recordstats_buf = str_array_create();
	recordstats_init_done = TRUE;
	recordstats_chunk_expected = 0;
	recordstats_last_request = 0;
	recordstats_med_order_count = 0;
	str_unzone_ifneeded(recordstats_chunk_end);
	recordstats_chunk_end = "";
	recordstats_request_chunk(0);
	if (game_type == GAME_TYPE_CTS || recordstats_selected_player >= 0 || recordstats_selected_type > 0)
		recordfilter_set(recordstats_selected_player, recordstats_selected_pos, recordstats_selected_type);
}

float() recordstats_player_count {
	if not(recordstats_init_done) {
		recordstats_selected_player = -1;
		recordstats_selected_pos = 0;
		recordstats_selected_type = 0;
		recordstats_refresh();
		return 0;
	}
	if (recordstats_chunk_expected >= 0)
		recordstats_request_chunk(recordstats_chunk_expected);

	return str_array_size(recordstats_buf);
}

string(float idx) recordstats_player_line {
	if (!recordstats_init_done || idx < 0 || idx >= str_array_size(recordstats_buf))
		return "";
	return str_array_get(recordstats_buf, idx);
}

float(float row, float mode) recordstats_rank_player_index {
	float n = recordstats_player_count();
	if (row < 0 || row >= n)
		return -1;
	if (mode == 1 && row < recordstats_med_order_count)
		return recordstats_med_order[row];
	return row;
}

void(float player_idx, float pos_filter, float type_filter) recordfilter_set {
	recordstats_selected_player = player_idx;
	recordstats_selected_pos = pos_filter;
	recordstats_selected_type = type_filter;
	recordfilter_req_player = player_idx;
	recordfilter_req_pos = pos_filter;
	recordfilter_req_type = type_filter;
	if (recordfilter_buf_ready)
		str_array_delete(recordfilter_buf);
	recordfilter_buf = str_array_create();
	recordfilter_buf_ready = TRUE;
	str_unzone_ifneeded(recordfilter_chunk_end);
	recordfilter_chunk_end = "";
	recordfilter_last_request = 0;
	if (game_type != GAME_TYPE_CTS && player_idx < 0 && type_filter <= 0) {
		recordfilter_chunk_expected = -1;
		return;
	}
	recordfilter_chunk_expected = 0;
	recordfilter_request_chunk(player_idx, pos_filter, type_filter, 0);
}

float() recordfilter_active {
	return (game_type == GAME_TYPE_CTS || recordstats_selected_player >= 0 || recordstats_selected_type > 0);
}

float() recordfilter_size {
	if (!recordfilter_active())
		return recordlist_size();

	if (recordfilter_chunk_expected >= 0) {
		recordfilter_request_chunk(recordfilter_req_player, recordfilter_req_pos, recordfilter_req_type, recordfilter_chunk_expected);
		return (recordfilter_buf_ready ? str_array_size(recordfilter_buf) : 0) + 1;
	}
	return max(1, recordfilter_buf_ready ? str_array_size(recordfilter_buf) : 0);
}

string(float i) recordfilter_get {
	if (!recordfilter_active())
		return recordlist_get(i);

	if (recordfilter_chunk_expected >= 0)
		recordfilter_request_chunk(recordfilter_req_player, recordfilter_req_pos, recordfilter_req_type, recordfilter_chunk_expected);

	float n = recordfilter_buf_ready ? str_array_size(recordfilter_buf) : 0;
	if (i < n)
		return str_array_get(recordfilter_buf, i);

	if (recordfilter_chunk_expected >= 0)
		return "[Loading...]";
	if (n == 0)
		return "(No matching records)";
	return "";
}

void() recordstats_read {
	float mode = net_read_byte();
	float chunk_idx = net_read_byte();
	string s = net_read_string();
	float p1, p2;
	if (mode == 0) {
		if not(recordstats_init_done) {
			recordstats_init_done = TRUE;
			recordstats_buf = str_array_create();
		}
		if (chunk_idx != recordstats_chunk_expected)
			return;

		if (s == "") {
			recordstats_chunk_expected = -1;
			str_unzone_ifneeded(recordstats_chunk_end);
			recordstats_chunk_end = "";
			recordstats_rebuild_med_order();
		} else {
			s = strcat(recordstats_chunk_end, s);
			recordstats_chunk_expected++;
			p2 = -1;
			for (;;) {
				p1 = p2 + 1;
				p2 = strstrofs(s, "\n", p1);
				if (p2 < 0) {
					str_unzone_ifneeded(recordstats_chunk_end);
					recordstats_chunk_end = str_zone_ifneeded(str_sub(s, p1, -1));
					break;
				}
				str_array_add(recordstats_buf, str_sub(s, p1, p2 - p1), FALSE);
			}
			recordstats_last_request = 0;
			recordstats_request_chunk(recordstats_chunk_expected);
		}
	} else if (mode == 1) {
		if (!recordfilter_buf_ready) {
			recordfilter_buf = str_array_create();
			recordfilter_buf_ready = TRUE;
		}
		if (chunk_idx != recordfilter_chunk_expected)
			return;

		if (s == "") {
			recordfilter_chunk_expected = -1;
			str_unzone_ifneeded(recordfilter_chunk_end);
			recordfilter_chunk_end = "";
		} else {
			s = strcat(recordfilter_chunk_end, s);
			recordfilter_chunk_expected++;
			p2 = -1;
			for (;;) {
				p1 = p2 + 1;
				p2 = strstrofs(s, "\n", p1);
				if (p2 < 0) {
					str_unzone_ifneeded(recordfilter_chunk_end);
					recordfilter_chunk_end = str_zone_ifneeded(str_sub(s, p1, -1));
					break;
				}
				str_array_add(recordfilter_buf, str_sub(s, p1, p2 - p1), FALSE);
			}
			recordfilter_last_request = 0;
			recordfilter_request_chunk(recordfilter_req_player, recordfilter_req_pos, recordfilter_req_type, recordfilter_chunk_expected);
		}
	}
}
