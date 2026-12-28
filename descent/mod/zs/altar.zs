// Things that you walk up to and use. HellRules finds the nearest one.
class HellOffer : Actor
{
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT }
	bool gone;
	virtual void Look(Actor who, HellRun r) {}
	virtual void Chosen(Actor who, HellRun r) {}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		let h = HellRules(EventHandler.Find("HellRules"));
		if (h) h.offers.Push(self);
	}
	void Hover(double base) { SetZ(base + 4 * sin(Level.maptime * 5 + 50 * special1)); }
}

class HellAltar : HellOffer
{
	int phase, gun, wave, waves, late;	// 0 waiting, 1 they come, 2 choose, 3 it changes, 4 spent
	HellLying lying;
	Array<Actor> pack;
	int beat, fed, meal, taken, turn, dim, was;
	double swell;
	const LENGTH = 105;
	States { Spawn: TNT1 A -1; Stop; }

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_StartSound("hell/heart", CHAN_BODY, CHANF_LOOP, 1., 1.15);
		dim = CurSector.lightlevel;
	}

	override void Look(Actor who, HellRun r)
	{
		if (phase == 0)
		{
			let w = who.player.ReadyWeapon;
			if (!w) return;
			int g = w is "HellShotgun";
			if (r.Count(g) >= HellRun.SLOTS) r.Say("The altar", String.Format("%s is complete. Bring the other one.", r.Title(g)));
			else r.Say("The altar wants your " .. HellRun.GunName(g).MakeLower(), "Use: give it up. Survive without it, and it comes back changed.");
		}
	}

	override void Chosen(Actor who, HellRun r)
	{
		if (phase != 0 || !who.player.ReadyWeapon) return;
		gun = who.player.ReadyWeapon is "HellShotgun";
		if (r.Count(gun) >= HellRun.SLOTS) return;
		phase = 1;
		r.offered = gun + 1;
		let p = who.player;
		p.SetPsprite(30, null);
		p.SetPsprite(31, null);
		who.A_TakeInventory(HellRun.GunClass(gun), 1);
		who.GiveInventory(HellRun.GunClass(1 - gun), 1);
		who.A_SelectWeapon(HellRun.GunClass(1 - gun));
		if (gun == 0 && who.CountInv("HellShells") < 16) who.GiveInventory("HellShells", 16 - who.CountInv("HellShells"));		// enough for it
		else if (gun == 1) who.GiveInventory("HellRounds", 24);
		A_StopSound(CHAN_BODY);
		A_StartSound("hell/offer", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
		A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.7);
		lying = HellLying(Spawn("HellLying", pos + (0, 0, 6)));
		if (lying) { lying.Become(r.Skin(gun, "Y")); lying.high = pos.z + 26; }
		A_QuakeEx(3, 3, 3, 90, 0, 900, "", 0);
		who.A_SetBlend(0x700000, 0.45, 60);
		waves = 1 + (r.layer + 1) / 2;
		wave = 0;
		late = 105;
		S_ChangeMusic("D_EVIL");
		HellRules.Get().ritual = self;
	}

	void Glow(int more) { CurSector.SetLightLevel(clamp(dim + more, 0, 255)); }

	void Ring(double far, color c, double up, double way)
	{
		for (int a = 0; a < 360; a += 12) A_SpawnParticle(c, SPF_FULLBRIGHT, 26, 4, 0, far * cos(a + Level.maptime * 3), far * sin(a + Level.maptime * 3), -20, -way * cos(a), -way * sin(a), up);
	}

	// one of them is dead: that goes to the altar
	void Feed(Actor m)
	{
		let w = HellWisp(Spawn("HellWisp", m.pos + (0, 0, m.height / 2)));
		if (w) w.to = self;
	}
	void Eaten()
	{
		fed++;
		swell = 1;
		A_StartSound("hell/heart", CHAN_AUTO, CHANF_DEFAULT, 1., 0.5, 1.25);
		Ring(50, 0xff3010, 1.5, 0);
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		let who = players[consoleplayer].mo;
		if (!who || phase == 0 || phase == 4) return;
		swell *= 0.9;
		if (lying) { lying.scale.x = lying.scale.y = lying.big * (1 + swell * 0.5); }
		if (phase == 1) Feast(who);
		else if (phase == 2)
		{
			Glow(int(24 + 24 * sin(Level.maptime * 5)));
			if (Level.maptime % 9 == 0) Ring(60, 0xffb050, 0.8, 0.8);
		}
		else if (phase == 3) Change(who);
	}

	void Feast(Actor who)
	{
		// it beats faster the more it has had
		if (--beat <= 0)
		{
			double full = clamp(double(max(0, wave - 1) * 3 + fed) / max(1, waves * 5), 0, 1);
			beat = int(46 - 24 * full);
			swell = max(swell, 0.35);
			who.A_StartSound("hell/heart", 5609, CHANF_DEFAULT, 0.55, ATTN_NONE, 1. + 0.5 * full);
			Glow(46);
		}
		else Glow(int(46 * swell * 2) - 18);
		if (Level.maptime % 7 == 0) Ring(110, 0xc01008, 1.1, 3.4);
		if (late > 0 && --late > 0) return;
		int alive = 0;
		for (int i = 0; i < pack.Size(); i++) if (pack[i] && pack[i].health > 0) alive++;
		if (alive > 0 || who.health <= 0) return;
		let h = HellRules.Get();
		if (wave < waves)
		{
			wave++;
			pack.Clear();
			h.Pack(pack, 7 + 3.2 * h.Depth(), who, 1500);
			late = pack.Size() ? 20 : 35;
			if (!pack.Size()) wave--;
			else who.A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE, 0.8 + 0.1 * wave);
			return;
		}
		// it has had enough
		phase = 2;
		h.ritual = null;
		h.Quiet();
		A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
		A_QuakeEx(2, 2, 2, 40, 0, 2000, "", 0);
		let r = HellRun.Of(who);
		if (r) r.Say("The altar is satisfied", "Go back, and choose what it becomes");
		HellGift.Lay(self, r, gun, 74);
	}

	void Take(int kind)
	{
		phase = 3;
		turn = 0;
		taken = kind;
		A_StartSound("hell/offer", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE, 0.8);
	}

	// It changes in front of you, faster and faster, and then it is yours again
	void Change(Actor who)
	{
		let r = HellRun.Of(who);
		if (!r || !lying) return;
		static const color c[] = { 0, 0xff3020, 0xffa020, 0x60b0ff };
		int w = HellRun.WayOf(gun * HellRun.KINDS + taken);
		turn++;
		if (turn == 1)
		{
			lying.now = r.Skin(gun, "Y");
			was = r.way[gun];
			r.Give(gun, taken);
			lying.next = r.Skin(gun, "Y");
			lying.high = pos.z + 34;
		}
		if (turn < LENGTH)
		{
			double t = double(turn) / LENGTH;
			int step = max(2, int(14 - 13 * t));
			bool flip = (turn / step) % 2;
			lying.Become(flip && turn > 18 ? lying.next : lying.now);
			swell = max(swell, 0.6 * t);
			Glow(int(80 * t + 30 * frandom[Hell](0, 1)));
			if (turn % 3 == 0) Ring(150 - 90 * t, c[w], 1.4 + t, 4.5);
			if (turn % 12 == 0) { A_QuakeEx(1 + 2 * t, 1 + 2 * t, 1 + 2 * t, 14, 0, 600, "", 0); A_StartSound("hell/heart", CHAN_AUTO, CHANF_DEFAULT, 1., 0.3, 1. + t); }
			return;
		}
		if (turn == LENGTH)
		{
			lying.Become(lying.next);
			swell = 1.2;
			who.A_SetBlend(c[w], 0.85, 45);
			A_StartSound("hell/gift", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
			A_StartSound("hell/cannon", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, 0.7);
			A_QuakeEx(5, 5, 5, 20, 0, 900, "", 0);
			for (int i = 0; i < 90; i++) A_SpawnParticle(c[w], SPF_FULLBRIGHT, 40, 5, i * 4, 0, 0, 24, frandom[Hell](2, 9), 0, frandom[Hell](-1, 5), 0, 0, -0.12);
			bool done = r.Count(gun) >= HellRun.SLOTS;
			r.Reveal(done ? r.Title(gun) : HellRun.AugName(gun * HellRun.KINDS + taken), (done ? "It is no longer yours. You are its." : HellRun.AugText(gun * HellRun.KINDS + taken)) .. (r.way[gun] != was ? "\n\n" .. HellRun.JuiceText(r.way[gun]) : ""), HellRun.WayColor(w), r.way[gun] != was);
			Glow(90);
			return;
		}
		if (turn < LENGTH + 45) return;
		// into your hand
		Vector3 to = who.pos + (0, 0, 30) - lying.pos;
		double far = to.Length();
		if (far > 40 && turn < LENGTH + 90) { lying.free = true; lying.SetOrigin(lying.pos + to.Unit() * min(far, 14), true); return; }
		r.offered = 0;
		r.Arm(gun);
		who.GiveInventory("HellRounds", 24);
		who.A_StartSound("misc/w_pkup", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.7);
		lying.Destroy();
		Glow(-30);
		phase = 4;
	}
}

class HellLying : Actor
{
	double high, big;
	bool free;
	String now, next;
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT +INTERPOLATEANGLES }
	override void PostBeginPlay() { Super.PostBeginPlay(); big = 1.1; }
	void Become(String s)
	{
		sprite = GetSpriteIndex(s);
		big = s == "SHOT" || s.Left(1) == "S" ? 1.25 : 1.;
	}
	override void Tick()
	{
		Super.Tick();
		if (!free) SetZ(pos.z + (high + 4 * sin(Level.maptime * 4) - pos.z) * 0.05);
	}
	States { Spawn: PB0Y A -1 Bright; Stop; }
}

// what is left of a demon, on its way to the altar
class HellWisp : Actor
{
	HellAltar to;
	int age;
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT RenderStyle "Add"; Scale 0.45; Alpha 0.8; }
	override void Tick()
	{
		Super.Tick();
		if (!to || to.phase != 1) { Destroy(); return; }
		Vector3 way = to.pos + (0, 0, 24) - pos;
		double d = way.Length(), v = min(6 + age * 0.9, 34);
		age++;
		if (d <= v) { to.Eaten(); Destroy(); return; }
		SetOrigin(pos + way / d * v + (0, 0, max(0, 3 - age * 0.15)), true);
		A_SpawnParticle(0xff4020, SPF_FULLBRIGHT, 22, 5, 0, frandom[Hell](-3, 3), frandom[Hell](-3, 3), frandom[Hell](-3, 3));
	}
	States { Spawn: SOUL ABCD 3 Bright; Loop; }
}

// ... and what your gun keeps of every other one
class HellSpark : Actor
{
	Actor to;
	int age, shade;
	Default { +NOGRAVITY +NOBLOCKMAP +NOINTERACTION +BRIGHT RenderStyle "Add"; Scale 0.16; Alpha 0.9; }
	override void Tick()
	{
		Super.Tick();
		if (!to || to.health <= 0 || ++age > 120) { Destroy(); return; }
		if (age < 12) { SetOrigin(pos + (0, 0, 1.6), true); return; }
		Vector3 way = to.pos + (AngleToVector(to.angle, 14), 32) - pos;
		double d = way.Length(), v = min((age - 12) * 1.3, 30);
		if (d <= v + 6)
		{
			to.A_StartSound("hell/ping", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 0.5);
			let r = HellRun.Of(to);
			if (r) r.glow = 12;
			Destroy();
			return;
		}
		SetOrigin(pos + way / d * v, true);
		A_SpawnParticle(0xff4028, SPF_FULLBRIGHT, 14, 3);
	}
	States { Spawn: SOUL ABCD 3 Bright; Loop; }
}

class HellGift : HellOffer
{
	int gun, kind;
	HellGift other;
	HellAltar from;
	double base;
	Default { Scale 1.1; }
	States
	{
	Spawn: RSKU AB 8 Bright; Loop;
	Forge: YSKU AB 8 Bright; Loop;
	Soul: BSKU AB 8 Bright; Loop;
	}
	static void Lay(Actor at, HellRun r, int gun, double apart)
	{
		if (!r) return;
		int a = r.Roll(gun), b = r.Roll(gun, a);
		HellGift one, two;
		Vector2 side = AngleToVector(at.AngleTo(r.owner) + 90, apart);
		for (int i = 0; i < 2; i++)
		{
			int k = i ? b : a;
			if (k < 0) continue;
			let g = HellGift(Spawn("HellGift", (at.Vec2Offset(i ? side.x : -side.x, i ? side.y : -side.y), at.pos.z + 26)));
			if (!g) continue;
			g.gun = gun;
			g.kind = k;
			g.special1 = i;
			g.from = HellAltar(at);
			g.base = g.pos.z;
			int w = HellRun.WayOf(gun * HellRun.KINDS + k);
			if (w == 2) g.SetStateLabel("Forge");
			if (w == 3) g.SetStateLabel("Soul");
			if (i) two = g;
			else one = g;
			Spawn("TeleportFog", g.pos - (0, 0, 20));
		}
		if (one) one.other = two;
		if (two) two.other = one;
	}
	override void Tick()
	{
		Super.Tick();
		Hover(base);
		if (Level.maptime % 5 == 0)
		{
			static const color c[] = { 0, 0xff3020, 0xffa020, 0x60b0ff };
			A_SpawnParticle(c[HellRun.WayOf(gun * HellRun.KINDS + kind)], SPF_FULLBRIGHT, 30, 4, 0, frandom[Hell](-12, 12), frandom[Hell](-12, 12), frandom[Hell](-10, 14), 0, 0, 1);
		}
	}
	override void Look(Actor who, HellRun r)
	{
		int k = gun * HellRun.KINDS + kind;
		r.Say(String.Format("%s   -   %s", HellRun.AugName(k), HellRun.WayName(HellRun.WayOf(k))), HellRun.AugText(k));
	}
	override void Chosen(Actor who, HellRun r)
	{
		if (gone) return;
		if (from) from.Take(kind);
		else
		{
			// from a boss: no waiting
			int was = r.way[gun];
			r.Give(gun, kind);
			r.Arm(gun);
			who.GiveInventory("HellRounds", 24);
			A_StartSound("hell/gift", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
			who.A_SetBlend(0xb01000, 0.6, 35);
			int k = gun * HellRun.KINDS + kind;
			bool done = r.Count(gun) >= HellRun.SLOTS;
			r.Reveal(done ? r.Title(gun) : HellRun.AugName(k), (done ? "It is no longer yours. You are its." : HellRun.AugText(k)) .. (r.way[gun] != was ? "\n\n" .. HellRun.JuiceText(r.way[gun]) : ""), HellRun.WayColor(HellRun.WayOf(k)), r.way[gun] != was);
		}
		r.prompt = "";
		if (other) { Spawn("TeleportFog", other.pos - (0, 0, 20)); other.gone = true; other.Destroy(); }
		gone = true;
		Destroy();
	}
}

// The way down
class HellGate : HellOffer
{
	States { Spawn: TNT1 A -1; Stop; }
	override void Look(Actor who, HellRun r)
	{
		let h = HellRules.Get();
		if (h.open) return;
		if (h.total > 0) r.Say("The way down", String.Format("It stays shut while %d still %s", h.Left(), h.Left() == 1 ? "lives" : "live"));
	}
	override void Tick()
	{
		Super.Tick();
		let h = HellRules.Get();
		let who = players[consoleplayer].mo;
		if (!h || !h.open || h.leaving || !who || who.health <= 0 || Distance2D(who) > 30 || abs(who.pos.z - floorz) > 40) return;
		let r = HellRun.Of(who);
		if (r && r.offered) { r.Say("The way down", "Not without what lies on the altar"); return; }
		h.Leave(who);
	}
}

// The threshold: who are you, and with what?
class HellFigure : HellOffer
{
	int who;
	States
	{
	Spawn: PLAY A -1; Stop;
	Dead: POSS A -1; Stop;
	}
	Default { -NOGRAVITY -BRIGHT }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		who = clamp(args[0], 1, 3);
		if (who == 2) A_SetTranslation("HellOrange");
		if (who == 3) SetStateLabel("Dead");
	}
	override void Look(Actor a, HellRun r) { if (r.who != who) r.Say(HellRun.WhoName(who), HellRun.WhoText(who)); }
	override void Chosen(Actor a, HellRun r)
	{
		r.who = who;
		A_StartSound("hell/gift", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
		let it = ThinkerIterator.Create("HellRack");
		HellRack k;
		while (k = HellRack(it.Next())) k.Show();
		r.Say(HellRun.WhoName(who), "Now choose what you trust most");
	}
}
class HellRack : HellOffer
{
	bool up;
	double base;
	States
	{
	Spawn: TNT1 A -1; Stop;
	Shot: SHOT A -1 Bright; Stop;
	Pist: PB0Y A -1 Bright; Stop;
	}
	void Show()
	{
		if (up) return;
		up = true;
		base = pos.z + 14;
		if (args[0]) SetStateLabel("Shot"); else SetStateLabel("Pist");
		Spawn("TeleportFog", (pos.xy, pos.z + 10));
	}
	override void Tick() { Super.Tick(); if (up) Hover(base); }
	override void Look(Actor a, HellRun r)
	{
		if (!up) return;
		if (args[0]) r.Say("The shotgun", "One big moment. The pistol stays at your side.");
		else r.Say("The pistol", "Precise, and it never runs dry. The shotgun stays at your side.");
	}
	override void Chosen(Actor a, HellRun r)
	{
		if (!up) return;
		int g = args[0];
		a.A_TakeInventory("HellPistol");
		a.A_TakeInventory("HellShotgun");
		a.A_TakeInventory("HellShells");
		for (int k = 0; k < 14; k++) r.aug[k] = 0;
		r.way[0] = r.way[1] = 0;
		let h = a.FindInventory("HellRounds");
		if (h) h.Destroy();
		a.GiveInventory("HellShells", g ? 30 : 16);
		r.Arm(1 - g);
		r.Arm(g);
		if (r.who == HellRun.WHO_Marine) r.Give(1 - g, r.Roll(1 - g));
		r.soul[g] = 1;
		r.soul[1 - g] = 0;
		A_StartSound("misc/w_pkup", CHAN_AUTO);
		HellRules.Get().OpenGate();
		r.Say("The way down is open", "Clear a floor, then listen for the heartbeat");
	}
}
