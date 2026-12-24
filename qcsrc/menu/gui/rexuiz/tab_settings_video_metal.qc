void(entity me) gui_rexuiz_tab_settings_video_metal_fill;

entity(void) gui_rexuiz_tab_settings_video_metal_spawn {
	entity me = gui_rexuiz_tab_spawn();
	me.fill = gui_rexuiz_tab_settings_video_metal_fill;
	me.title = _("Metal");
	me.intendedWidth = 0.9;
	me.rows = 20;
	me.columns = 6.5;
	me.classname = "NexuizVideoSettingsMetalTab";
	return me;
}

entity(void) gui_rexuiz_tab_settings_video_metal_make {
	entity me = gui_rexuiz_tab_settings_video_metal_spawn();
	me.configureDialog(me);
	return me;
}

void(entity btn, entity me) metalUltraPresetClick {
	localcmd("r_sdlgpu_preset_ultra\n");
	cvar_set("r_sdlgpu_msaa", "4");
	cvar_set("r_sdlgpu_bloom", "1");
	cvar_set("r_sdlgpu_bloom_intensity", "0.35");
	cvar_set("r_sdlgpu_tonemap", "1");
	cvar_set("r_sdlgpu_dlights", "1");
	cvar_set("r_sdlgpu_dlight_shadows", "1");
	cvar_set("r_sdlgpu_ssao", "1");
	cvar_set("r_sdlgpu_ssao_intensity", "0.45");
	cvar_set("r_sdlgpu_ssao_scale", "0");
	cvar_set("r_sdlgpu_sharpen", "0.35");
	cvar_set("r_sdlgpu_water", "1");
	cvar_set("r_sdlgpu_ssr", "1");
	cvar_set("r_sdlgpu_softparticles", "1");
	cvar_set("r_sdlgpu_shadows", "1");
	cvar_set("r_sdlgpu_relief", "1");
	gui_load_all_cvars(main);
}

void(entity btn, entity me) metalCompetitivePresetClick {
	localcmd("r_sdlgpu_preset_competitive\n");
	cvar_set("r_sdlgpu_msaa", "2");
	cvar_set("r_sdlgpu_bloom", "0");
	cvar_set("r_sdlgpu_tonemap", "1");
	cvar_set("r_sdlgpu_dlights", "1");
	cvar_set("r_sdlgpu_dlight_shadows", "0");
	cvar_set("r_sdlgpu_ssao", "0");
	cvar_set("r_sdlgpu_sharpen", "0.35");
	cvar_set("r_sdlgpu_water", "1");
	cvar_set("r_sdlgpu_ssr", "0");
	cvar_set("r_sdlgpu_softparticles", "1");
	cvar_set("r_sdlgpu_shadows", "1");
	cvar_set("r_sdlgpu_relief", "0");
	gui_load_all_cvars(main);
}

void(entity me) gui_rexuiz_tab_settings_video_metal_fill {
	entity e;

	me.TR(me);
		me.TD(me, 1, 1.5, e = gui_rexuiz_checkbox_make(0, "vid_sdlgpu", _("SDL_GPU (Metal)")));
		me.TD(me, 1, 1.5, e = gui_rexuiz_checkbox_make(0, "vid_sdlgpu_hidpi", _("Retina HiDPI")));
	me.TR(me);
		me.TD(me, 1, 1.2, e = gui_rexuiz_textlabel_make(0, _("Hardware MSAA:")));
		me.TD(me, 1, 1.8, e = gui_rexuiz_textslider_make("r_sdlgpu_msaa"));
			e.addValue(e, _("Off (1x)"), "1");
			e.addValue(e, _("2x MSAA"), "2");
			e.addValue(e, _("4x MSAA"), "4");
			e.configureNexuizTextSliderValues(e);
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_tonemap", _("HDR Filmic Tonemapping")));
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_bloom", _("HDR Bloom")));
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 1.0, e = gui_rexuiz_textlabel_make(0, _("Intensity:")));
			gui_set_dependent(e, "r_sdlgpu_bloom", 1, 1);
		me.TD(me, 1, 1.8, e = gui_rexuiz_slider_make(0.05, 0.8, 0.05, "r_sdlgpu_bloom_intensity"));
			gui_set_dependent(e, "r_sdlgpu_bloom", 1, 1);
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 1.0, e = gui_rexuiz_textlabel_make(0, _("Threshold:")));
			gui_set_dependent(e, "r_sdlgpu_bloom", 1, 1);
		me.TD(me, 1, 1.8, e = gui_rexuiz_slider_make(0.5, 1.5, 0.05, "r_sdlgpu_bloom_threshold"));
			gui_set_dependent(e, "r_sdlgpu_bloom", 1, 1);
	me.TR(me);
		me.TD(me, 1, 1.2, e = gui_rexuiz_textlabel_make(0, _("CAS Sharpen:")));
		me.TD(me, 1, 1.8, e = gui_rexuiz_slider_make(0, 1.0, 0.05, "r_sdlgpu_sharpen"));
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_relief", _("Parallax Relief Mapping")));
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_water", _("Animated Fresnel Water")));
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 2.8, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_ssr", _("Water Reflections (SSR)")));
			gui_set_dependent(e, "r_sdlgpu_water", 1, 1);
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_softparticles", _("Depth-Faded Soft Particles")));
	me.TR(me);
		me.TD(me, 1, 1.2, e = gui_rexuiz_textlabel_make(0, _("Present Mode:")));
		me.TD(me, 1, 1.8, e = gui_rexuiz_textslider_make("vid_sdlgpu_presentmode"));
			e.addValue(e, _("Auto"), "0");
			e.addValue(e, _("VSync"), "1");
			e.addValue(e, _("Mailbox"), "2");
			e.addValue(e, _("Immediate"), "3");
			e.configureNexuizTextSliderValues(e);

	me.gotoRC(me, 0, 3.5); me.setFirstColumn(me, me.currentColumn);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_dlights", _("Dynamic Point Lights")));
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 2.8, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_dlight_shadows", _("Dynamic Light Shadows")));
			gui_set_dependent(e, "r_sdlgpu_dlights", 1, 1);
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_shadows", _("Ground Contact Shadows")));
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "r_sdlgpu_ssao", _("Depth SSAO")));
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 1.0, e = gui_rexuiz_textlabel_make(0, _("Intensity:")));
			gui_set_dependent(e, "r_sdlgpu_ssao", 1, 1);
		me.TD(me, 1, 1.8, e = gui_rexuiz_slider_make(0.1, 0.8, 0.05, "r_sdlgpu_ssao_intensity"));
			gui_set_dependent(e, "r_sdlgpu_ssao", 1, 1);
	me.TR(me);
		me.TDempty(me, 0.2);
		me.TD(me, 1, 1.0, e = gui_rexuiz_textlabel_make(0, _("Resolution:")));
			gui_set_dependent(e, "r_sdlgpu_ssao", 1, 1);
		me.TD(me, 1, 1.8, e = gui_rexuiz_textslider_make("r_sdlgpu_ssao_scale"));
			e.addValue(e, _("Auto"), "0");
			e.addValue(e, _("Half"), "2");
			e.addValue(e, _("Quarter"), "4");
			e.configureNexuizTextSliderValues(e);
			gui_set_dependent(e, "r_sdlgpu_ssao", 1, 1);
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "shownetstats", _("Show Network Stats HUD")));
	me.TR(me);
		me.TD(me, 1, 3, e = gui_rexuiz_checkbox_make(0, "showframetime", _("Show Frametime & 1% Low Graph")));
	me.TR(me);
	me.TR(me);
		me.TD(me, 1, 1.45, e = gui_rexuiz_button_make(_("Metal Ultra"), '0 0 0'));
			e.onClick = metalUltraPresetClick;
		me.TDempty(me, 0.1);
		me.TD(me, 1, 1.45, e = gui_rexuiz_button_make(_("Competitive"), '0 0 0'));
			e.onClick = metalCompetitivePresetClick;
}
