void(void) monster_common_on_remove {
	remove(self.exteriorweaponentity);
	if (self.weaponentity) {
		remove(self.weaponentity.weaponentity);
		remove(self.weaponentity);
	}
}

void(void) monster_common_composite_dlc_reset {
	setattachment(self.weaponentity, self, "tag_torso");
	setattachment(self.weaponentity.weaponentity, self.weaponentity, "tag_head");
	if (self.exteriorweaponentity)
		setattachment(self.exteriorweaponentity, self.weaponentity, "tag_weapon");
}

void(string monstermodel, string wepmodel) monster_common_composite_setup {
	float use_stormtrooper = ((cvar("g_monster_skin_override") == 2 || self.owner.skin == 2)
		&& (monstermodel == "soldier" || monstermodel == "heavysoldier" || monstermodel == "fireguy"));
	string use_model = use_stormtrooper ? "stormtrooper" : monstermodel;
	setmodel(self, strcat("models/monsters/", use_model, "/lower.md3"));
	self.scale = 1.25;
	self.weaponentity = spawn();
	setmodel(self.weaponentity, strcat("models/monsters/", use_model, "/upper.md3"));
	self.weaponentity.weaponentity = spawn();
	setmodel(self.weaponentity.weaponentity, strcat("models/monsters/", use_model, "/head.md3"));
	if (use_stormtrooper) {
		float st_skin = 0; // white Stormtrooper (soldier)
		if (monstermodel == "heavysoldier")
			st_skin = 1; // red Imperial Trooper
		else if (monstermodel == "fireguy")
			st_skin = 2; // black Shadow Trooper
		self.skin = self.weaponentity.skin = self.weaponentity.weaponentity.skin = st_skin;
	}
	self.movetype = VM_MOVETYPE_WALK;
	if (wepmodel != "") {
		self.exteriorweaponentity = spawn();
		self.exteriorweaponentity.scale = 0.8;
		self.exteriorweaponentity.colormap = 1024;
		setmodel(self.exteriorweaponentity, strcat("models/weapons/v_", wepmodel, ".md3"));
	}
	self.takedamage = DAMAGE_AIM;
	self.solid = VM_SOLID_BBOX;
	self.dlc_reset = monster_common_composite_dlc_reset;
	self.dlc_reset();
	if (self.colormod == '0 0 0')
		self.colormod = '2 2 2';
	else
		self.colormod *= 2;

	self.weaponentity.weaponentity.colormod = self.weaponentity.colormod = self.colormod;
	self.entremove = monster_common_on_remove;
}

void(vector loweranim, vector upperanim, vector fallbackanim, float lowerloop, float upperloop) monster_common_composite_anim {
	if (self.model == "models/monsters/stormtrooper/lower.md3") {
		if (!lowerloop && !upperloop) {
			loweranim = upperanim = '0 29 25'; // BOTH_DEATH1
		} else {
			loweranim = (loweranim_x >= 150) ? '134 11 8' : '90 8 15'; // LEGS_IDLE vs LEGS_RUN
			upperanim = (!upperloop) ? '93 6 20' : '93 1 15'; // TORSO_ATTACK vs TORSO_STAND
		}
	}
	if (self.weaponentity) {
		anim_set(self, loweranim, lowerloop, TRUE, FALSE);
		anim_set(self.weaponentity, upperanim, upperloop, TRUE, FALSE);
		anim_update(self.weaponentity);
		anim_update(self);
	} else
		anim_set(self, loweranim, lowerloop, TRUE, FALSE);
}

void(string monstermodel, string wepmodel) monster_common_composite_precache {
	precache_model(strcat("models/monsters/", monstermodel, "/lower.md3"));
	precache_model(strcat("models/monsters/", monstermodel, "/upper.md3"));
	precache_model(strcat("models/monsters/", monstermodel, "/head.md3"));
	precache_model(strcat("models/weapons/v_", wepmodel, ".md3"));
	if (cvar("g_monster_skin_override") == 2 || self.skin == 2) {
		if (monstermodel == "soldier" || monstermodel == "heavysoldier" || monstermodel == "fireguy") {
			precache_model("models/monsters/stormtrooper/lower.md3");
			precache_model("models/monsters/stormtrooper/upper.md3");
			precache_model("models/monsters/stormtrooper/head.md3");
		}
	}
}

void(vector _mins, vector _maxs, vector originadjust) monster_common_setup_spawn_size {
	if (originadjust != '0 0 0')
		setorigin(self, self.origin + originadjust);

	setsize(self, _mins - originadjust, _maxs - originadjust);
}
