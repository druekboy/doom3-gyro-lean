class HellRules : EventHandler
{
	Array<HellOffer> offers;
	HellAltar ritual;
	int layer, total, dead, openTic, spree;
	bool open, leaving, boss, usedOld, swapOld;
	Array<Actor> living;
	Array<Actor> spots;
	const POOL = 12;

	clearscope static HellRules Get() { return HellRules(EventHandler.Find("HellRules")); }
	clearscope int Left() { return max(0, total - dead); }

	// 0 on the first floor, 8 on the last
	clearscope int Depth()
	{
		let r = players[consoleplayer].mo ? HellRun(players[consoleplayer].mo.FindInventory("HellRun")) : null;
		return r && r.floor > 0 ? (r.layer - 1) * 3 + r.floor - 1 : max(0, layer - 1) * 3;
	}

	override void CheckReplacement(ReplaceEvent e)
	{
		if (e.Replacee is "Shotgun" || e.Replacee is "Chaingun") e.Replacement = "HellShells";
		else if (e.Replacee is "Clip") e.Replacement = "HellNothing";
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame || e.IsReopen) return;
		String m = Level.MapName.MakeUpper();
		boss = m.Left(2) == "HB";
		layer = boss ? m.Mid(2, 1).ToInt() : m.Mid(1, 1).ToInt();
		if (m == "HELL" || m == "HEND") layer = 0;
		let it = ThinkerIterator.Create("HellSpot");
		Actor a;
		while (a = Actor(it.Next())) spots.Push(a);
	}

	bool started;
	void Start()
	{
		started = true;
		let who = players[consoleplayer].mo;
		let r = HellRun.Of(who);
		if (!r) return;
		if (layer == 0)
		{
			S_ChangeMusic(Level.MapName.MakeUpper() == "HEND" ? "D_READ_M" : "D_DM2INT");
			if (Level.MapName.MakeUpper() == "HEND") { open = true; openTic = 1; }
			else r.Reset();
			return;
		}
		if (r.who == 0)			// straight into a map
		{
			r.who = 1;
			who.GiveInventory("HellShells", 30);
			r.Arm(0);
			r.Arm(1);
		}
		if (r.layer != layer) { r.layer = layer; r.floor = boss ? 3 : max(r.floor, 1); }
		static const String songs[] = { "D_STALKS", "D_DEAD", "D_THE_DA", "D_ROMERO", "D_DDTBLU", "D_SHAWN", "D_TENSE", "D_MESSAG", "D_THEDA2" };
		S_ChangeMusic(boss ? "D_ULTIMA" : songs[(layer - 1) * 3 + random[Hell](0, 2)]);
		if (boss) Bosses();
		else Fill(who);
		Things(r);
		for (int i = 0; i < living.Size(); i++) Dull(living[i], r);
	}

	static class<Actor> Pick(int layer, double depth, bool big, out double cost)
	{
		static const class<Actor> small1[] = { "ZombieMan", "ZombieMan", "ShotgunGuy", "DoomImp", "DoomImp", "DoomImp", "Demon", "LostSoul" };
		static const double cs1[] = { 1, 1, 2, 2, 2, 2, 3, 2 };
		static const class<Actor> small2[] = { "ShotgunGuy", "DoomImp", "DoomImp", "Demon", "Spectre", "ChaingunGuy", "LostSoul", "Revenant" };
		static const double cs2[] = { 2, 2, 2, 3, 3.5, 4, 2, 7 };
		static const class<Actor> small3[] = { "DoomImp", "Demon", "Spectre", "ChaingunGuy", "Revenant", "Revenant", "HellKnight", "DoomImp" };
		static const double cs3[] = { 2, 3, 3.5, 4, 7, 7, 8, 2 };
		static const class<Actor> big1[] = { "Demon", "Cacodemon", "HellKnight", "Demon" };
		static const double cb1[] = { 3, 6, 8, 3 };
		static const class<Actor> big2[] = { "Cacodemon", "HellKnight", "Arachnotron", "PainElemental", "Fatso" };
		static const double cb2[] = { 6, 8, 9, 9, 11 };
		static const class<Actor> big3[] = { "BaronOfHell", "Fatso", "Archvile", "Cacodemon", "PainElemental", "HellKnight" };
		static const double cb3[] = { 13, 11, 15, 6, 9, 8 };
		int i;
		if (big)
		{
			if (layer <= 1) { i = random[Hell](0, 3); if (depth < 1 && i == 2) i = 0; cost = cb1[i]; return big1[i]; }
			if (layer == 2) { i = random[Hell](0, 4); cost = cb2[i]; return big2[i]; }
			i = random[Hell](0, 5); cost = cb3[i]; return big3[i];
		}
		i = random[Hell](0, 7);
		if (layer <= 1) { cost = cs1[i]; return small1[i]; }
		if (layer == 2) { cost = cs2[i]; return small2[i]; }
		cost = cs3[i];
		return small3[i];
	}

	Actor Place(class<Actor> c, Actor at, bool fog = false)
	{
		let m = Actor.Spawn(c, at.pos, ALLOW_REPLACE);
		if (!m) return null;
		if (!m.TestMobjLocation()) { m.ClearCounters(); m.Destroy(); return null; }
		m.angle = at.angle;
		if (fog) Actor.Spawn("TeleportFog", at.pos, ALLOW_REPLACE);
		return m;
	}

	void Fill(Actor who)
	{
		double left = 30 + 6.5 * Depth();
		Array<Actor> free;
		for (int i = 0; i < spots.Size(); i++) if (spots[i].Distance2D(who) > 480) free.Push(spots[i]);
		// two or three big ones first
		int bigs = 1 + (Depth() + 1) / 3;
		for (int pass = 0; pass < 2; pass++)
			for (int guard = 0; guard < 400 && left > 0 && free.Size(); guard++)
			{
				int i = random[Hell](0, free.Size() - 1);
				bool big = free[i] is "HellBigSpot";
				if (pass == 0 && !big) continue;
				if (pass == 0 && --bigs < 0) break;
				if (pass == 1 && big) continue;
				double cost;
				let c = Pick(layer, Depth(), big, cost);
				if (cost > left + 2) { left -= 0.5; continue; }
				let m = Place(c, free[i]);
				free.Delete(i);
				if (!m) continue;
				left -= cost;
				living.Push(m);
			}
		total = living.Size();
	}

	void Bosses()
	{
		Actor best;
		for (int i = 0; i < spots.Size(); i++) if (spots[i] is "HellBigSpot" && spots[i].args[0] == 1) best = spots[i];
		Array<Actor> side;
		for (int i = 0; i < spots.Size(); i++) if (spots[i] is "HellBigSpot" && spots[i] != best) side.Push(spots[i]);
		if (!best) return;
		Actor m;
		if (layer == 1)
		{
			m = Place("BaronOfHell", best);
			if (m) living.Push(m);
			for (int i = 0; i < 2 && i < side.Size(); i++) { m = Place("HellKnight", side[i]); if (m) living.Push(m); }
		}
		else
		{
			m = Place(layer == 2 ? "SpiderMastermind" : "Cyberdemon", best);
			if (m)
			{
				living.Push(m);
			}
			for (int i = 0; i < 2 && i < side.Size(); i++) { m = Place(layer == 2 ? "Cacodemon" : "Revenant", side[i]); if (m) living.Push(m); }
		}
		total = living.Size();
	}

	// a pack that hunts you, from where you don't look
	void Pack(Array<Actor> into, double worth, Actor who, double reach)
	{
		Array<Actor> free;
		for (int i = 0; i < spots.Size(); i++)
		{
			double d = spots[i].Distance2D(who);
			if (d < 260 || d > reach || spots[i].CheckSight(who)) continue;
			free.Push(spots[i]);
		}
		if (free.Size() < 3) for (int i = 0; i < spots.Size(); i++) if (spots[i].Distance2D(who) > 260 && free.Find(spots[i]) == free.Size()) free.Push(spots[i]);
		for (int guard = 0; guard < 60 && worth > 0 && free.Size(); guard++)
		{
			int i = random[Hell](0, free.Size() - 1);
			double cost;
			let c = Pick(layer, Depth(), guard < 1 && layer > 1 && free[i] is "HellBigSpot", cost);
			if (cost > worth + 1) { worth -= 0.4; continue; }
			let m = Place(c, free[i], true);
			free.Delete(i);
			if (!m) continue;
			worth -= cost;
			m.special2 = 77;			// from a ritual
			Hunt(m, who);
			into.Push(m);
		}
	}

	static void Hunt(Actor m, Actor who)
	{
		m.target = who;
		m.LastHeard = who;
		if (m.SeeState) m.SetState(m.SeeState);
	}

	// Possessed: the lesser ones don't see you
	void Dull(Actor m, HellRun r)
	{
		if (!m || r.who != HellRun.WHO_Possessed || r.seen) return;
	}
	static bool Lesser(Actor m) { return m is "ZombieMan" || m is "ShotgunGuy" || m is "ChaingunGuy" || m is "DoomImp" || m is "Demon"; }

	void Things(HellRun r)
	{
		let it = ThinkerIterator.Create("HellItemSpot");
		Actor a;
		bool rich = r.who == HellRun.WHO_Marine;
		while (a = Actor(it.Next()))
		{
			int k = random[Hell](0, 99);
			class<Actor> c = k < (rich ? 34 : 24) ? (class<Actor>)("HellShells") : k < (rich ? 44 : 31) ? (class<Actor>)("HellShellBox") : k < (rich ? 66 : 48) ? (class<Actor>)("HellMedicine") : k < (rich ? 76 : 55) ? (class<Actor>)("HellMedikit") : null;
			if (c) Actor.Spawn(c, a.pos);
		}
		it = ThinkerIterator.Create("HellStash");
		int n = random[Hell](0, 2);
		while (a = Actor(it.Next()))
		{
			switch (n++ % 3)
			{
			case 0: Actor.Spawn("HellSoul", a.pos + (0, 0, 20)); break;
			case 1: Actor.Spawn("HellMedikit", a.pos); Actor.Spawn("HellShells", a.pos + (24, 0, 0)); break;
			case 2: Actor.Spawn("HellShellBox", a.pos); Actor.Spawn("GreenArmor", a.pos + (0, 24, 0)); break;
			}
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster) return;
		let who = players[consoleplayer].mo;
		let r = HellRun.Of(who);
		if (!r) return;
		int i = living.Find(m);
		if (i < living.Size())
		{
			living.Delete(i);
			dead++;
			r.soul[r.lastGun] += 1. / max(total, 8);
			if (Left() == 3 || Left() == 1) for (int k = 0; k < living.Size(); k++) if (living[k] && living[k].health > 0) Hunt(living[k], who);
			if (dead >= total && !open) Cleared(r);
		}
		r.kills++;
		if (r.who == HellRun.WHO_Possessed && who.health > 0) who.GiveBody(m.SpawnHealth() >= 300 ? 8 : 3, 100);
		if (m.special2 == 77 && ritual && ritual.phase == 1) ritual.Feed(m);
		else
		{
			let k = HellSpark(Actor.Spawn("HellSpark", m.pos + (0, 0, m.height * 0.6)));
			if (k) k.to = who;
		}
		// one gun feeds the other
		if (who.health > 0)
		{
			if (r.lastGun == 0) who.GiveInventory("HellShells", m.SpawnHealth() >= 150 ? 3 : m.SpawnHealth() >= 60 ? 2 : 1);
			else if (who.FindInventory("HellRounds")) who.GiveInventory("HellRounds", 4);
			who.A_StartSound("hell/click", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 1.4);
		}
		// what it had on it
		int luck = random[Hell](0, 99), more = r.who == HellRun.WHO_Marine ? 9 : 0;
		if (luck < 8 + more) Toss("HellShells", m);
		else if (luck < 19 + more * 2) Toss("HellMedicine", m);
		if (m.SpawnHealth() >= 400) Toss("HellMedikit", m);
	}

	static void Toss(class<Actor> c, Actor m)
	{
		let a = Actor.Spawn(c, m.pos + (0, 0, 24));
		if (a) a.vel = (frandom[Hell](-1.5, 1.5), frandom[Hell](-1.5, 1.5), 4);
	}

	void Quiet()
	{
		S_ChangeMusic(open ? "" : "D_STALKS");
	}

	void Cleared(HellRun r)
	{
		if (boss)
		{
			// the boss leaves two gifts, no blood asked
			let it = ThinkerIterator.Create("HellAltarSpot");
			let a = Actor(it.Next());
			let w = players[consoleplayer].ReadyWeapon;
			int g = w is "HellShotgun";
			if (r.Count(g) >= HellRun.SLOTS) g = 1 - g;
			if (a && r.Count(g) < HellRun.SLOTS && layer < 3) HellGift.Lay(a, r, g, 60);
		}
		OpenGate();
		if (!ritual) S_ChangeMusic("");
		r.owner.A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE);
		r.owner.A_StartSound("hell/drone", 5608, CHANF_LOOP, 0.5, ATTN_NONE);
	}

	void OpenGate()
	{
		if (open) return;
		open = true;
		openTic = Level.maptime;
		let it = Level.CreateSectorTagIterator(900);
		int i;
		while ((i = it.Next()) >= 0)
		{
			Level.sectors[i].SetTexture(Sector.floor, TexMan.CheckForTexture("GATE1", TexMan.Type_Flat));
			Level.sectors[i].SetLightLevel(255);
		}
	}

	void Leave(Actor who)
	{
		leaving = true;
		let r = HellRun.Of(who);
		String next;
		if (Level.MapName.MakeUpper() == "HEND") { Over(); return; }
		if (layer == 0) { r.layer = 1; r.floor = 1; }
		else if (++r.floor > 3) { r.floor = 1; r.layer++; }
		if (r.layer > 3) next = "HEND";
		else if (r.floor == 3) next = String.Format("HB%d", r.layer);
		else
		{
			for (int k = 0; k < 40; k++)
			{
				next = String.Format("H%d%02d", r.layer, random[Hell](1, POOL));
				if (r.used.IndexOf(next) < 0) break;
			}
			r.used = r.used .. " " .. next;
		}
		who.A_StopSound(5608);
		who.A_StartSound("misc/teleport", CHAN_AUTO);
		r.prompt = "";
		Level.ChangeLevel(next, 0, CHANGELEVEL_NOINTERMISSION);
	}

	void Over() { Level.ChangeLevel("HELL", 0, CHANGELEVEL_NOINTERMISSION | CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH); }

	int fallen, diedTic;
	override void WorldTick()
	{
		let p = players[consoleplayer];
		let who = p.mo;
		if (!who) return;
		if (!started) Start();
		if (who.health <= 0)
		{
			// a run ends with you
			if (fallen == 0)
			{
				diedTic = Level.maptime;
				S_ChangeMusic("");
				who.A_StopSound(5608);
				who.A_StartSound("hell/bell", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NONE, 0.5);
			}
			if (++fallen > 35 * 25 || (fallen > 190 && (p.cmd.buttons & (BT_USE | BT_ATTACK)))) { if (!leaving) { leaving = true; Over(); } }
			p.cmd.buttons &= ~(BT_USE | BT_ATTACK);
			return;
		}
		let r = HellRun.Of(who);
		if (!r) return;
		bool use = !!(p.cmd.buttons & BT_USE), now = use && !usedOld;
		usedOld = use;
		// alt fire spends what the gun has saved up
		bool swap = !!(p.cmd.buttons & BT_ALTATTACK);
		if (swap && !swapOld && p.ReadyWeapon is "HellGun" && p.PendingWeapon == WP_NOCHANGE) HellGun(p.ReadyWeapon).Spend(r, p.ReadyWeapon is "HellShotgun");
		swapOld = swap;
		HellOffer near;
		double least = 132;
		for (int i = offers.Size() - 1; i >= 0; i--)
		{
			if (!offers[i]) { offers.Delete(i); continue; }
			double d = who.Distance2D(offers[i]);
			if (d < 40 || abs(Actor.deltaangle(who.angle, who.AngleTo(offers[i]))) < 50) if (d < least && abs(who.pos.z - offers[i].floorz) < 90) { least = d; near = offers[i]; }
		}
		if (near)
		{
			near.Look(who, r);
			if (now) near.Chosen(who, r);
		}
		// Possessed: until you shoot, the lesser demons take you for one of theirs
		if (r.who == HellRun.WHO_Possessed && Level.maptime % 5 == 0)
		{
			for (int i = 0; i < living.Size(); i++)
			{
				let m = living[i];
				if (!m || m.health <= 0 || m.special2 == 78 || !Lesser(m)) continue;
				if (m.health < m.SpawnHealth()) { m.special2 = 78; continue; }		// it knows now, and so do those who see it
				if (m.target == who)
				{
					m.target = null;
					m.LastHeard = null;
					m.SetIdle();
				}
			}
			if (p.attackdown)
			{
				for (int i = 0; i < living.Size(); i++) if (living[i] && living[i].special2 != 78 && Lesser(living[i]) && living[i].Distance2D(who) < 900 && living[i].CheckSight(who)) living[i].special2 = 78;
			}
		}
	}

	// ---- on the screen
	ui void Text(Font f, int c, double x, double y, String s, double size, double a = 1, bool mid = false)
	{
		double v = 400. / size, w = v * Screen.GetAspectRatio();
		x *= w; y *= v;
		if (mid) x -= f.StringWidth(s) / 2;
		Screen.DrawText(f, c, x, y, s, DTA_VirtualWidthF, w, DTA_VirtualHeightF, v, DTA_KeepRatio, true, DTA_Alpha, a);
	}

	// under the crosshair, over the gun
	ui void Gauge(HellRun r, double t)
	{
		let w = players[consoleplayer].ReadyWeapon;
		if (!(w is "HellGun")) return;
		int g = w is "HellShotgun", way = r.way[g];
		if (!way) return;
		double u = Screen.GetHeight() / 200., wide = 84, x = Screen.GetWidth() / 2 - wide * u / 2, y = 157 * u, h = 3 * u, n = r.juice[g] / r.Most(g);
		if (r.deny > 0) x += sin(r.deny * 90) * 2 * u;
		bool full = r.juice[g] >= r.Most(g) * 0.96 || r.Gorging(g);
		double beat = 0.5 + 0.5 * sin(t * (full ? 40 : 14));
		if (way == 3)
		{
			// six shards
			for (int i = 0; i < 6; i++)
			{
				double cx = Screen.GetWidth() / 2 + (i - 2.5) * 11 * u + (r.deny > 0 ? sin(r.deny * 90) * 2 * u : 0), cy = 158 * u, s = 4 * u;
				bool on = i < r.juice[g];
				for (int k = 0; k < 9; k++)
				{
					double q = abs(k - 4) / 4.5, hw = s * (1 - q);
					Color c = on ? (full ? Color(255, int(150 + 105 * beat), 235, 255) : Color(255, int(70 + 60 * (1 - q)), int(140 + 70 * (1 - q)), 255)) : Color(255, 24, 30, 48);
					Screen.Dim(c, on ? 0.95 : 0.6, int(cx - hw), int(cy + (k - 4.5) * u), max(1, int(hw * 2)), int(u) + 1);
				}
			}
		}
		else
		{
			Screen.Dim(0x000000, 0.75, int(x - u), int(y - u), int(wide * u + 2 * u), int(h + 2 * u));
			Color c;
			if (way == 1) c = full ? Color(255, 255, int(60 * beat), int(50 * beat)) : Color(255, int(120 + 80 * n), 10, 16);
			else c = r.TooHot(g) ? Color(255, 90, 90, 90) : n > 0.8 ? Color(255, 255, int(200 + 55 * beat), int(90 + 150 * beat)) : Color(255, int(150 + 105 * n), int(40 + 130 * n), 0);
			Screen.Dim(c, 1, int(x), int(y), int(wide * u * n), int(h));
			Screen.Dim(0xffffff, 0.45, int(x + wide * u * 0.3), int(y), max(1, int(u * 0.5)), int(h));
			if (way == 2) Screen.Dim(0xffffff, 0.8, int(x + wide * u * 0.8), int(y - u), max(1, int(u * 0.7)), int(h + 2 * u));
		}
		String s = r.TooHot(g) ? "Overheated" : r.Gorging(g) ? "It gorges" : way == 1 && full ? "Full" : way == 2 && n > 0.8 ? "White-hot" : HellRun.JuiceName(way);
		Text(SmallFont, full || n > 0.8 && way == 2 ? Font.CR_WHITE : HellRun.WayColor(way), 0.5, 0.815, s, 1.05, 0.9, true);
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (automapactive && !viewactive) return;
		let who = players[consoleplayer].mo;
		if (!who) return;
		let r = HellRun(who.FindInventory("HellRun"));
		if (!r) return;
		static const String layers[] = { "The Threshold", "The Crypt", "The Furnace", "The Flesh" };
		static const String bosses[] = { "", "The Gatekeepers", "The Mind", "The Butcher of the Deep" };
		double t = Level.maptime + e.FracTic;
		bool end = Level.MapName.MakeUpper() == "HEND";
		String name = end ? "You came out on the other side" : layer == 0 ? layers[0] : boss ? bosses[layer] : layers[layer];
		if (t < 150)
		{
			double a = clamp(min(t / 20, (150 - t) / 40), 0, 1);
			Text(BigFont, Font.CR_RED, 0.5, 0.28, name, 1.5, a, true);
			if (layer) Text(SmallFont, Font.CR_GRAY, 0.5, 0.36, String.Format("Floor %d of 9", Depth() + 1), 1.4, a, true);
			else if (end) Text(SmallFont, Font.CR_GRAY, 0.5, 0.36, String.Format("%d demons dead in %d minutes. Step into the gate to go again.", r.kills, r.seconds / 60), 1.3, a, true);
		}
		if (who.health <= 0)
		{
// what goes with you
			double g0 = Level.maptime - diedTic + e.FracTic;
			Screen.Dim(0x000000, clamp(g0 / 120, 0, 0.72), 0, 0, Screen.GetWidth(), Screen.GetHeight());
			Text(BigFont, Font.CR_RED, 0.5, 0.2, "You belong to Hell now", 1.6, clamp((g0 - 25) / 25, 0, 1), true);
			double y = 0.34;
			for (int g = 0; g < 2; g++)
			{
				if (!r.Count(g)) continue;
				double a = clamp((g0 - 60 - 45 * g) / 30, 0, 1);
				Text(BigFont, HellRun.WayColor(r.way[g]), 0.5, y, String.Format("%s%s is lost", r.Count(g) < HellRun.SLOTS ? "Your " : "", r.Title(g)), 1.1, a, true);
				y += 0.055;
				String s;
				for (int k = 0; k < HellRun.KINDS; k++) if (r.Has(g, k)) s = s .. (s == "" ? "" : "   -   ") .. HellRun.AugName(g * HellRun.KINDS + k);
				Text(SmallFont, Font.CR_GRAY, 0.5, y, s, 1.3, a, true);
				y += 0.075;
			}
			Text(SmallFont, Font.CR_DARKGRAY, 0.5, max(y, 0.44) + 0.02, String.Format("Floor %d   -   %d demons   -   %d minutes", Depth() + 1, r.kills, r.seconds / 60), 1.35, clamp((g0 - 130) / 30, 0, 1), true);
			if (g0 > 190 && Level.maptime % 40 < 26) Text(SmallFont, Font.CR_GRAY, 0.5, 0.74, "Fire", 1.3, 1, true);
			return;
		}
		if (layer)
		{
			if (ritual)
			{
				int n = 0;
				for (int i = 0; i < ritual.pack.Size(); i++) if (ritual.pack[i] && ritual.pack[i].health > 0) n++;
				Text(SmallFont, Font.CR_RED, 0.5, 0.05, String.Format("The ritual   %d of %d   -   %d left", max(1, ritual.wave), ritual.waves, n), 1.5, 1, true);
			}
			else if (!open) Text(SmallFont, Font.CR_DARKGRAY, 0.5, 0.05, String.Format("%d left", Left()), 1.4, 0.9, true);
			else if (openTic > 1 && t - openTic < 260) Text(SmallFont, Font.CR_GOLD, 0.5, 0.11, boss ? "The way down is open" : "Silence. The way down is open. Somewhere a heart is beating.", 1.4, clamp((260 - (t - openTic)) / 50, 0, 1), true);
			// what your guns have become
			let w = players[consoleplayer].ReadyWeapon;
			double y = 0.04;
			for (int g = 0; g < 2; g++)
			{
				bool held = w && (g == 1) == (w is "HellShotgun");
				bool away = r.offered == g + 1;
				Text(SmallFont, away ? Font.CR_RED : r.glow > 0 && g == r.lastGun ? Font.CR_GOLD : held ? Font.CR_WHITE : Font.CR_DARKGRAY, 0.015, y, String.Format("%s  +%d%%%s", r.Title(g), int(12 * r.soul[g]), away ? "  (on the altar)" : ""), 1.15, held || away ? 1 : 0.7);
				y += 0.026;
				for (int k = 0; k < HellRun.KINDS; k++) if (r.Has(g, k))
				{
					String s = HellRun.AugName(g * HellRun.KINDS + k);
					if (g == 1 && k == 5) s = String.Format("%s %d", s, r.marrow);
					Text(SmallFont, held ? HellRun.WayColor(HellRun.WayOf(g * HellRun.KINDS + k)) : Font.CR_DARKGRAY, 0.024, y, s, 1.05, held ? 1 : 0.7);
					y += 0.024;
				}
				y += 0.008;
			}
		}
		if (layer) Gauge(r, t);
		double seen = t - r.revealTic;
		if (r.shown != "" && r.revealTic > 0 && seen >= 0 && seen < r.revealLong)
		{
			double a = clamp(min(seen / 6, (r.revealLong - seen) / 40), 0, 1);
			Text(BigFont, r.revealColor, 0.5, 0.22, r.shown, 2.4 + 0.8 * clamp(1 - seen / 8, 0, 1), a, true);
			Array<String> l;
			r.shown2.Split(l, "\n");
			for (int i = 0; i < l.Size(); i++) Text(SmallFont, i ? Font.CR_GOLD : Font.CR_WHITE, 0.5, 0.33 + 0.035 * i, l[i], 1.4, a, true);
		}
		double age = t - r.promptTic;
		if (r.prompt != "" && age < 70)
		{
			double a = clamp((70 - age) / 30, 0, 1);
			Text(BigFont, Font.CR_GOLD, 0.5, 0.6, r.prompt, 1.1, a, true);
			Array<String> l;
			r.prompt2.Split(l, "\n");
			for (int i = 0; i < l.Size(); i++) Text(SmallFont, Font.CR_WHITE, 0.5, 0.66 + 0.035 * i, l[i], 1.4, a, true);
		}
	}
}
class HellAltarSpot : MapSpot {}

// netevent hell_...: for trying things out
class HellTest : EventHandler
{
	override void NetworkProcess(ConsoleEvent e)
	{
		let who = players[e.Player].mo;
		let r = HellRun.Of(who);
		if (!r) return;
		let h = HellRules.Get();
		if (e.Name == "hell_aug") r.Give(e.Args[0], e.Args[1]);
		else if (e.Name == "hell_juice") r.juice[e.Args[0]] = e.Args[1];
		else if (e.Name == "hell_face") who.angle = e.Args[0];
		else if (e.Name == "hell_who") r.who = e.Args[0];
		else if (e.Name == "hell_clear")
		{
			Array<Actor> all;
			all.Copy(h.living);
			for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].DamageMobj(who, who, 99999, 'None');
			if (h.ritual) { all.Copy(h.ritual.pack); for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].DamageMobj(who, who, 99999, 'None'); }
		}
		else if (e.Name == "hell_go" || e.Name == "hell_use")
		{
			// 0 altar, 1 gate, 2 a gift, 3 figure, 4 rack
			static const Class<Actor> c[] = { "HellAltar", "HellGate", "HellGift", "HellFigure", "HellRack", "HellStash", "HellSoul" };
			let it = ThinkerIterator.Create(c[e.Args[0]]);
			Actor a;
			int n = e.Args[1];
			while (a = Actor(it.Next())) if (n-- == 0) break;
			if (!a) { Console.Printf("GL none"); return; }
			if (e.Name == "hell_use") { HellOffer(a).Chosen(who, r); return; }
			who.SetOrigin(a.Vec3Offset(e.Args[2], 0, 0), false);
			who.SetZ(who.floorz);
			who.angle = who.AngleTo(a);
		}
		else if (e.Name == "hell_put")
		{
			static const Class<Actor> c[] = { "ZombieMan", "DoomImp", "Demon", "HellKnight", "Cyberdemon" };
			let a = Actor.Spawn(c[e.Args[0]], who.Vec3Angle(e.Args[1], who.angle + e.Args[2]));
			if (a) { a.SetZ(a.floorz); a.angle = a.AngleTo(who); }
		}
		else if (e.Name == "hell_info")
		{
			Console.Printf("GL %s layer %d floor %d who %d left %d of %d open %d gun %s hp %d shells %d rounds %d soul %.2f %.2f offered %d juice %.1f/%.1f lock %d fr %d at %.0f %.0f z %.0f kills %d vel %.1f", Level.MapName, r.layer, r.floor, r.who, h.Left(), h.total, h.open, who.player.ReadyWeapon ? who.player.ReadyWeapon.GetClassName() : 'none', who.health, who.CountInv("HellShells"), who.CountInv("HellRounds"), r.soul[0], r.soul[1], r.offered, r.juice[0], r.juice[1], r.locked, r.frenzy, who.pos.x, who.pos.y, who.pos.z, r.kills, who.vel.xy.Length());
			String s = "GL ";
			let it = BlockThingsIterator.Create(who, 1500);
			while (it.Next()) if (it.thing.bIsMonster && it.thing.special2 != 79) { s = s .. it.thing.GetClassName() .. " " .. it.thing.health .. "/" .. (it.thing.target == who) .. "  "; }
			Console.Printf("%s", s);
		}
	}
}

class HellBar : DoomStatusBar
{
	HUDFont letters;
	override void Init() { Super.Init(); letters = HUDFont.Create("SmallFont"); }
	override void Draw(int state, double frac)
	{
		Super.Draw(state, frac);
		if (state != HUD_StatusBar || !glean_slimbar || screenblocks != 10 || (automapactive && !viewactive)) return;
		BeginStatusBar();
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		Table(320 + rx * 320 / unit);
	}
	void Table(double right)
	{
		let r = HellRun(CPlayer.mo.FindInventory("HellRun"));
		if (!r) return;
		Fill(Color(255, 15, 11, 8), right - 60, 169, 59, 31);
		int a, b;
		String s;
		for (int i = 0; i < 2; i++)
		{
			[a, b] = GetAmount(i ? "HellRounds" : "HellShells");
			DrawString(letters, i ? "ROUND" : "SHELL", (right - 57, 171 + 9 * i), 0, Font.CR_GRAY);
			DrawString(letters, String.Format("%d", a), (right - 3, 171 + 9 * i), DI_TEXT_ALIGN_RIGHT, Font.CR_GOLD);
		}
		DrawString(letters, "KILLS", (right - 57, 189), 0, Font.CR_GRAY);
		DrawString(letters, String.Format("%d", r.kills), (right - 3, 189), DI_TEXT_ALIGN_RIGHT, Font.CR_RED);
	}
}
