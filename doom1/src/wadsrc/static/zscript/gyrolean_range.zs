// Gyro Lean: the practice range (Main menu - Practice range). One room, every gun, and nothing in it can kill you. What stands there comes back.
// The switches along the wall: walk up to one and use it. Over each of them it says what it does. (The room: range/range.py)
class GleanRange : EventHandler
{
	static clearscope bool On() { return Level.MapName ~== "GLRANGE"; }

	enum ESwitch { SW_Arrows, SW_Targets, SW_Crowd, SW_Big, SW_Boss, SW_Clear, SW_Throws, SW_Hurt }
	const SWITCHES = 8;
	int arrows;						// so many you always have. 7: what you earn
	int throws;						// 0 nobody, 1 now and then, 2 often, 3 rockets
	bool stands, hurts;
	int restTic, pressed[SWITCHES], throwTic;
	bool useWas;
	Actor target[6], thrower;
	int targetGone[6];

	// what you have just done to them
	Vector3 hitAt[24];
	int hitFor[24], hitTic[24], hitNext;
	Actor hitWho[24];

	static clearscope Vector3 SwitchAt(int i) { return (-700 + 200 * i, -852, 112); }

	override void WorldLoaded(WorldEvent e)
	{
		if (!On()) return;
		if (e.IsSaveGame || e.IsReopen) return;
		arrows = 6;
		stands = true;
		throws = 0;
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		static const String guns[] = { "Backpack", "Chainsaw", "Shotgun", "Chaingun", "RocketLauncher", "PlasmaRifle", "BFG9000" };
		for (int i = 0; i < 7; i++) mo.GiveInventory(guns[i], 1);
		if (TexMan.CheckForTexture("SHT2A0", TexMan.Type_Sprite).IsValid()) mo.GiveInventory("SuperShotgun", 1);
		players[consoleplayer].PendingWeapon = Weapon(mo.FindInventory("Fist"));
	}

	private Actor Put(class<Actor> who, Vector2 at, double way, bool real)
	{
		let m = Actor.Spawn(who, (at, 0), ALLOW_REPLACE);
		if (!m) return null;
		m.SetOrigin((at, m.floorz + (m.bFloat ? 48 : 0)), false);
		m.ClearCounters();
		m.angle = way;
		Actor.Spawn("TeleportFog", m.pos, ALLOW_REPLACE);
		if (real)
		{
			m.target = players[consoleplayer].mo;
			if (m.SeeState) m.SetState(m.SeeState);
		}
		return m;
	}

	private void Press(int which)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		pressed[which] = Level.maptime + 14;
		mo.A_StartSound("switches/normbutn", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		switch (which)
		{
		case SW_Arrows: arrows = (arrows + 1) % 8; restTic = 0; break;
		case SW_Targets:
			stands = !stands;
			for (int i = 0; i < 6; i++) { if (!stands && target[i]) target[i].Destroy(); targetGone[i] = 0; }
			break;
		case SW_Crowd:
		{
			static const class<Actor> who[] = { "Zombieman", "DoomImp", "ShotgunGuy", "DoomImp", "Demon", "DoomImp", "Demon", "Zombieman", "LostSoul", "DoomImp" };
			for (int i = 0; i < 10; i++) Put(who[i], (760 + 130 * (i % 3), -420 + 230 * (i / 3)), 180, true);
			break;
		}
		case SW_Big:
			Put("BaronOfHell", (820, -260), 180, true);
			Put("Cacodemon", (760, 60), 180, true);
			Put("Cacodemon", (900, 260), 180, true);
			break;
		case SW_Boss: Put("Cyberdemon", (860, 0), 180, true); break;
		case SW_Clear:
		{
			Array<Actor> gone;
			let it = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
			Actor a;
			while (a = Actor(it.Next())) if (a != thrower && Mine(a) < 0 && (a.bIsMonster || a.bMissile || a.bCorpse)) gone.Push(a);
			for (int i = 0; i < gone.Size(); i++) if (gone[i]) { gone[i].ClearCounters(); gone[i].Destroy(); }
			break;
		}
		case SW_Throws: throws = (throws + 1) % 4; throwTic = Level.maptime + 60; break;
		case SW_Hurt: hurts = !hurts; break;
		}
	}
	private int Mine(Actor a) { for (int i = 0; i < 6; i++) if (target[i] == a) return i; return -1; }

	override void WorldTick()
	{
		if (!On()) return;
		let p = players[consoleplayer];
		let mo = DoomPlayer(p.mo);
		if (!mo) return;
		// the switches
		bool use = !!(p.cmd.buttons & BT_USE);
		if (use && !useWas) for (int i = 0; i < SWITCHES; i++)
		{
			Vector3 there = SwitchAt(i);
			Vector2 off = there.xy - mo.pos.xy;
			if (off.Length() < 96 && abs(Actor.deltaangle(mo.angle, atan2(off.y, off.x))) < 60) { Press(i); break; }
		}
		useWas = use;
		for (int i = 0; i < SWITCHES; i++)
		{
			let it = Level.CreateLineIdIterator(11 + i);
			int l = it.Next();
			if (l >= 0) Level.Lines[l].sidedef[0].SetTexture(Side.bottom, TexMan.CheckForTexture(pressed[i] > Level.maptime ? "SW2STRTN" : "SW1STRTN", TexMan.Type_Any));
		}
		// nothing runs out
		if (Level.maptime % 8 == 0)
		{
			static const String rounds[] = { "Clip", "Shell", "RocketAmmo", "Cell" };
			for (int i = 0; i < 4; i++) { let a = Ammo(mo.FindInventory(rounds[i])); if (a) a.Amount = a.MaxAmount; }
		}
		if (p.health > 0)
		{
			if (!hurts) { p.cheats |= CF_BUDDHA; if (p.health < 100 && Level.maptime % 20 == 0) p.health = mo.health = min(100, p.health + 20); }
			else p.cheats &= ~CF_BUDDHA;
		}
		if (arrows < 7)
		{
			if (mo.hopUlt > 0 || mo.hopWind > 0 || mo.hopCharge > 0 || mo.hopFinal > 0) restTic = Level.maptime + 30;
			else if (mo.hopChain < arrows && restTic < Level.maptime && mo.hopCutWaits == 0)
			{
				mo.hopChain++;
				mo.hopHeld = max(mo.hopHeld, mo.hopChain);
				mo.hopGrewTic = Level.maptime;
				restTic = Level.maptime + 7;
			}
			if (mo.hopChain > arrows) mo.hopChain = mo.hopHeld = arrows;
			mo.ChainHold();
			mo.hopKeep = max(mo.hopKeep, 30);
		}
		Targets();
		ThrowAt(mo);
	}

	// they stand there, and when they are gone they come again
	private void Targets()
	{
		static const class<Actor> who[] = { "Zombieman", "DoomImp", "Demon", "Cacodemon", "BaronOfHell", "DoomImp" };
		static const double x[] = { 420, 560, 700, 560, 840, 980 };
		static const double y[] = { -420, -280, -420, 20, -120, 120 };
		if (!stands) return;
		for (int i = 0; i < 6; i++)
		{
			let m = target[i];
			if (!m || m.health <= 0)
			{
				if (targetGone[i] == 0) targetGone[i] = Level.maptime + (Level.maptime < 20 ? 1 : 80);
				if (Level.maptime < targetGone[i]) continue;
				targetGone[i] = 0;
				target[i] = Put(who[i], (x[i], y[i]), 180, false);
				continue;
			}
			// (he has been told to stand still, whatever you do)
			m.target = null;
			if (m.SeeState && m.InStateSequence(m.CurState, m.SeeState) || m.MissileState && m.InStateSequence(m.CurState, m.MissileState) || m.MeleeState && m.InStateSequence(m.CurState, m.MeleeState)) m.SetState(m.SpawnState);
			if (m.SpawnState && m.InStateSequence(m.CurState, m.SpawnState)) m.tics = -1;
		}
	}

	// somebody to parry
	private void ThrowAt(DoomPlayer mo)
	{
		if (throws == 0) { if (thrower) thrower.Destroy(); return; }
		if (!thrower || thrower.health <= 0)
		{
			thrower = Put("DoomImp", (-1020, 0), 0, false);
			if (!thrower) return;
			thrower.bInvulnerable = true;
			thrower.bNoPain = true;
		}
		thrower.target = null;
		thrower.angle = thrower.AngleTo(mo);
		int left = throwTic - Level.maptime;
		if (left == 16 && thrower.MissileState) { thrower.SetState(thrower.MissileState); thrower.A_StartSound("imp/active", CHAN_VOICE, CHANF_DEFAULT, 1, 0.4); }
		if (left == 2) thrower.SetState(thrower.SpawnState);
		if (left > 0) return;
		throwTic = Level.maptime + (throws == 2 ? 45 : 95);
		thrower.target = mo;
		let b = thrower.SpawnMissile(mo, throws == 3 ? "Rocket" : "DoomImpBall");
		if (b) b.target = thrower;
		thrower.target = null;
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (!On() || !e.Thing || !e.Thing.bIsMonster || e.Damage <= 0) return;
		// what hits in the same moment is one number
		for (int i = 0; i < 24; i++) if (hitWho[i] == e.Thing && hitTic[i] == Level.maptime) { hitFor[i] += e.Damage; return; }
		int n = hitNext++ % 24;
		hitWho[n] = e.Thing;
		hitFor[n] = e.Damage;
		hitTic[n] = Level.maptime;
		hitAt[n] = e.Thing.pos + (0, 0, e.Thing.default.height + 14);
	}

	private ui String Says(int i)
	{
		static const String how[] = { "off", "now and then", "often", "rockets" };
		switch (i)
		{
		case SW_Arrows: return arrows == 7 ? "ARROWS: what you earn" : String.Format("ARROWS: always %d", arrows);
		case SW_Targets: return stands ? "TARGETS: on" : "TARGETS: off";
		case SW_Crowd: return "LET IN: a crowd";
		case SW_Big: return "LET IN: big ones";
		case SW_Boss: return "LET IN: cyberdemon";
		case SW_Clear: return "SEND THEM AWAY";
		case SW_Throws: return "THROWS AT YOU: " .. how[throws];
		}
		return hurts ? "YOU: can die" : "YOU: can't die";
	}
	// where a place is on the screen
	private ui bool, double, double, double Where(Vector3 eye, double way, Vector3 at)
	{
		Vector3 d = at - eye;
		double c = cos(way), s = sin(way), ahead = d.x * c + d.y * s, side = d.x * s - d.y * c;
		if (ahead < 24) return false, 0, 0, 0;
		double k = Screen.GetHeight() * (2. / 3) / tan(players[consoleplayer].FOV / 2);
		return true, Screen.GetWidth() / 2. + side / ahead * k, Screen.GetHeight() / 2. - d.z / ahead * k, ahead;
	}
	private ui void Text(String say, double x, double y, double size, int col, double alpha)
	{
		double k = Screen.GetHeight() / 400. * size;
		Screen.DrawText(SmallFont, col, x / k - SmallFont.StringWidth(say) / 2, y / k, say, DTA_VirtualWidthF, Screen.GetWidth() / k, DTA_VirtualHeightF, Screen.GetHeight() / k, DTA_KeepRatio, true, DTA_Alpha, alpha);
	}
	override void RenderUnderlay(RenderEvent e)
	{
		if (!On() || automapactive) return;
		Vector3 eye = e.ViewPos;
		double way = e.ViewAngle, x, y, far;
		bool seen;
		for (int i = 0; i < SWITCHES; i++)
		{
			Vector3 there = SwitchAt(i);
			[seen, x, y, far] = Where(eye, way, there + (0, 0, 10));
			if (!seen || far > 1300) continue;
			bool near = (there.xy - eye.xy).Length() < 96;
			y = max(y, Screen.GetHeight() * (near ? 0.17 : 0.03));
			Text(Says(i), x, y, clamp(420 / far, 0.7, 1.7), near ? Font.CR_GOLD : Font.CR_WHITE, clamp((1300 - far) / 300, 0, 1));
			if (near) Text("press USE", x, y + 24 * Screen.GetHeight() / 400., 1.2, Font.CR_GRAY, 1);
		}
		for (int i = 0; i < 24; i++)
		{
			if (hitFor[i] <= 0) continue;
			double age = Level.maptime + e.FracTic - hitTic[i];
			if (age > 44 || age < 0) continue;
			[seen, x, y, far] = Where(eye, way, hitAt[i] + (0, 0, age * 0.7));
			if (!seen) continue;
			Text(String.Format("%d", hitFor[i]), x, y, clamp(520 / far, 0.9, 2.6), hitFor[i] >= 150 ? Font.CR_GOLD : Font.CR_ORANGE, clamp((44 - age) / 16, 0, 1));
		}
	}
}

// (the main menu knows nothing but menus to go to. This goes somewhere)
class ListMenuItemGleanRange : ListMenuItemTextItem
{
	void Init(ListMenuDescriptor desc, String text, String hotkey) { Super.Init(desc, text, hotkey, 'None'); }
	override bool Activate()
	{
		Menu.MenuSound("menu/choose");
		OptionMenuItemCommand.ToRange();
		let m = Menu.GetCurrentMenu();
		if (m) m.Close();
		return true;
	}
}
