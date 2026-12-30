// Gyro Lean: "CONTINUE?" One machine, alone in a corner that somebody has blocked. Another light falls on it than on all the
// rest. You have no coin; whoever that light belongs to has three.

extend class DoomPlayer
{
	native static void SecondRun(int which);	// level one from the start: 2 = with everything you can do, 3 = the way back
	native static void HallGo();
	native static clearscope void DrawCoin(double x, double y, double cell, double radius, double nx, double ny, double nz, double roll, double time, bool dragon = false);

	enum EStage { STAGE_None, STAGE_See, STAGE_Sheet, STAGE_Ask, STAGE_Help, STAGE_Insert, STAGE_One, STAGE_Two, STAGE_In }
	const SURGE_AT = 84;			// nothing happens, for so long
	int hopStage, hopStageTic, hopStageBeat;
	bool hopMet;					// it has offered its help, some time
	Array<WhCoin> hopCoins;			// what lies about, or flies
	WhCoin hopCoin;					// the last one that fell; or the one on its way into the slot
	int hopPurse;					// how many you hold
	int hopPut;						// tics that it has been on its way into the slot
	Line hopGap;					// what keeps them out
	int hopGapWas;
	double hopFlash;				// the light that takes you back, 0 to 1
	double hopWake;					// how much of a picture its glass has, before it stays on
	int hopCatch;					// tic at which it did
	int hopHero, hopHeroAt, hopHeroNext;	// how many steps the one in the picture has done; when he got there; when he may do the next
	double hopHeroMove;				// ... and how far you have gone since his last
	int hopDark;					// tic at which the picture goes
	int hopLash;					// its cord, like a tail
	int hopOut;						// tic at which she left the glass
	const HERO_STEPS = 8;

	void DracoClear()
	{
		hopStage = hopStageTic = hopStageBeat = hopPut = 0;
		hopFlash = hopWake = hopHeroMove = 0;
		hopCatch = hopHero = hopHeroAt = hopHeroNext = hopDark = hopLash = hopOut = 0;
		if (hopPurse > 0)
		{
			hopPurse = 0;
			CoinGone();
		}
		for (int i = 0; i < hopCoins.Size(); i++) if (hopCoins[i]) hopCoins[i].Destroy();
		hopCoins.Clear();
		if (hopCoin) hopCoin.Destroy();
		hopCoin = null;
		A_StopSound(CHAN_6);
		if (hopGap) hopGap.flags = hopGapWas;
		if (!hopHall) return;
		hopHall.draco.A_StopSound(CHAN_BODY);
		hopHall.draco.SetOrigin((GleanHall.DRACO_X, GleanHall.DRACO_Y, 0), false);
		hopHall.draco.roll = 0;
		if (hopHall.spirit) hopHall.spirit.Destroy();
		if (hopHall.cord)
		{
			hopHall.cord.frame = 0;
			hopHall.paint.alpha = hopHall.through.alpha = 0;
		}
		if (hopHall.cloth)
		{
			hopHall.cloth.SetOrigin(hopHall.draco.pos, false);
			hopHall.cloth.pitch = hopHall.cloth.roll = 0;
			hopHall.cloth.alpha = 1;
		}
		for (int i = 0; i < hopHall.gate.Size(); i++) hopHall.gate[i].SetOrigin((2168, i ? 1284 : 1162, 0), false);
	}

	private void Stage(int which)
	{
		hopStage = which;
		Console.PrintfEx(PRINT_LOG, "  step %d, tic %d, coins %d", which, Level.maptime, hopPurse);
		hopStageTic = hopStageBeat = hopBeatWait = 0;
	}

	// a line of this stage
	private void Line_(int which)
	{
		Say(which, true);
		hopStageBeat++;
		hopBeatWait = 0;
	}

	private void DracoStart()
	{
		SceneSet(SCENE_Draco);
		hopDoomed = false;
		hopTapeRate = 0;
		Stage(STAGE_See);
		hopHall.All(WhCab.GLASS_Hall);
		hopHall.Bright(70);
		Pane(PANE_Over);
		if (!hopGap) for (int i = 0; i < Level.lines.Size(); i++) if (Level.lines[i].flags & Line.ML_BLOCKMONSTERS)
		{
			hopGap = Level.lines[i];
			hopGapWas = hopGap.flags;
		}
		// out here it is quiet: whoever is in the hall has lost you
		HallShut(true);
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		Array<Actor> gone;
		while (m = Inventory(it.Next())) if (m.owner) gone.Push(m.owner);
		let ti = ThinkerIterator.Create("GleanCrawler");
		Actor c;
		while (c = Actor(ti.Next())) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
		hopBig = null;
	}

	// they come again when it is loud in here, right outside the gap; or when you go back to look for them
	private void DracoCrowd()
	{
		bool back = hopStage != STAGE_In;
		if (hopSceneTic % 14 || SwarmCount() >= 12 || back && pos.x < 2190) return;
		Array<WhCab> ok;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.pressed > 0 || c.broken) continue;
			if (back ? c.pos.x > 2240 && c.pos.y < 700 : c.pos.x > 2200 && c.pos.x < 2480 && c.pos.y > 850 && c.pos.y < 1560) ok.Push(c);
		}
		if (ok.Size() == 0) return;
		static const class<Actor> who[] = { "Zombieman", "DoomImp", "Demon", "ShotgunGuy", "DoomImp", "Demon" };
		let c = ok[random[Hall](0, ok.Size() - 1)];
		c.Show(WhCab.GLASS_Hall);
		GleanCrawler.Begin(c, who[random[Hall](0, 5)]);
	}

	// the slot, out in the world
	private Vector3 SlotAt() { return ((GleanHall.DRACO_X, GleanHall.DRACO_Y) + AngleToVector(hopHall.draco.angle, 21), 18); }

	private void CoinFall(double x, double y)
	{
		Vector3 at = (hopHall.draco.pos.xy + AngleToVector(hopHall.draco.angle, x) + AngleToVector(hopHall.draco.angle + 90, y), 230);
		hopCoin = WhCoin(Spawn("WhCoin", at, NO_REPLACE));
		hopCoin.vel = (frandom[Hall](-0.4, 0.4), frandom[Hall](-0.4, 0.4), -1);
		hopCoin.spin = 21;
		hopCoin.home = at.xy;
		hopCoin.angle = frandom[Hall](0, 360);
		hopCoins.Push(hopCoin);
		A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE, 0.9 + 0.12 * hopCoins.Size());
	}

	// You walk over them, and they are what you hold: a weapon like any other, with as many shots. You throw it (and fetch it), or you
	// stand before the slot and press. true = it is in
	const PUT_WAIT = 12;			// the coin is at the slot, and waits for the other one to have said its piece
	Weapon hopGunWas;
	int hopToss;					// when it was flicked into the air
	bool hopPutAsk, hopCoinWas;
	clearscope bool AtSlot() const { return hopHall && hopHall.draco && Distance2D(hopHall.draco) < 92 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < 50; }
	private bool CoinDeal(int slow, bool may)
	{
		for (int i = hopCoins.Size() - 1; i >= 0; i--)
		{
			let c = hopCoins[i];
			if (!c)
			{
				hopCoins.Delete(i);
				continue;
			}
			if (Distance2D(c) >= 42 || c.how != 2 && (c.since <= (c.by ? 24 : 40) || c.how == 0 && !(c.by && c.pos.z < pos.z + 60))) continue;
			if (hopCoin == c) hopCoin = null;
			c.Destroy();
			hopCoins.Delete(i);
			hopPurse++;
			hopToss = 0;
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.94 + 0.06 * hopPurse);
			if (!(player.ReadyWeapon is "GleanCoinHand")) hopGunWas = player.ReadyWeapon;
			if (!FindInventory("GleanCoinHand")) GiveInventory("GleanCoinHand", 1);
			SetInventory("GleanCoinShot", hopPurse);
			if (hopPut == 0) player.PendingWeapon = Weapon(FindInventory("GleanCoinHand"));
		}
		if (hopPutAsk && hopPurse > 0 && hopPut == 0 && AtSlot())
		{
			hopPut = 1;				// (what you hold stays down until it is in: this you want to see)
			hopPurse--;
			hopCoinTic = Level.maptime;
			SetInventory("GleanCoinShot", hopPurse);
			if (player.ReadyWeapon is "GleanCoinHand") player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Put"));
			hopCoin = WhCoin(Spawn("WhCoin", pos + (AngleToVector(angle, 15), 27), NO_REPLACE));
			hopCoin.how = 3;
			hopCoinFrom = hopCoin.pos;
			A_StartSound("glean/coinflick", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE, 0.8);
		}
		hopPutAsk = false;
		if (hopPut == 0) return false;
		// at arm's length, so that you see where it goes
		if (Distance2D(hopHall.draco) < 66) vel.xy += AngleToVector(hopHall.draco.AngleTo(self), 0.45);
		// edge on, slowly
		double k = clamp(hopPut / double(slow), 0, 1), e = k * k * (3 - 2 * k);
		if (slow > 40) e = min(1, e * 1.08) * 0.86 + 0.14 * clamp((hopPut - slow + 8) / 8., 0, 1);		// it stops right in front of it
		Vector3 to = SlotAt();
		if (hopCoin)
		{
			hopCoin.SetOrigin(hopCoinFrom + (to - hopCoinFrom) * e, true);
			hopCoin.angle = hopHall.draco.angle;
			hopCoin.roll = 90;
			hopCoin.pitch = 0;
			hopCoin.angle += 90 + (slow > 40 && k > 0.4 && k < 0.95 ? sin(hopPut * 60) * 3 : 0);
		}
		if (hopPut == PUT_WAIT && !may) return false;
		if (hopPut++ < slow) return false;
		if (hopCoin) hopCoin.Destroy();
		hopCoin = null;
		hopPut = 0;
		CoinGone();
		CoinNext();
		A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		return true;
	}

	// your hand is empty: the gun comes back
	void CoinGone()
	{
		SetInventory("GleanCoinShot", hopPurse);
		if (hopPurse > 0) return;
		if (player.ReadyWeapon is "GleanCoinHand" || player.PendingWeapon is "GleanCoinHand") player.PendingWeapon = hopGunWas ? hopGunWas : Weapon(FindInventory("Pistol"));
	}

	// or it comes back with the next one
	void CoinNext()
	{
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!(player.ReadyWeapon is "GleanCoinHand") || !psp) return;
		if (hopPurse > 0) psp.y = psp.oldy = 128;
		if (hopPurse > 0) player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Select"));
		else player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Ready"));
	}

	// it flies, it rings on whatever it hits, and it lies there until you come for it
	void CoinThrow()
	{
		if (hopPurse <= 0 || health <= 0) return;
		hopPurse--;
		CoinGone();
		hopCoinTic = Level.maptime;
		hopCoin = WhCoin(Spawn("WhCoin", pos + (AngleToVector(angle, 26), 34), NO_REPLACE));
		hopCoin.by = self;
		hopCoin.okay = pos.xy;
		hopCoin.home = pos.xy;
		hopCoin.vel = (AngleToVector(angle, 15) + vel.xy * 0.6, 4.4);
		hopCoin.spin = 33;
		hopCoin.angle = angle;
		hopCoins.Push(hopCoin);
		A_StartSound("glean/coinflick", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
	}

	// what the buttons do while you hold it
	private void CoinButtons()
	{
		if (hopPurse == 0)
		{
			hopCoinWas = true;
			if (!(player.ReadyWeapon is "GleanCoinHand") && FindInventory("GleanCoinHand")) TakeInventory("GleanCoinHand", 1);
			return;
		}
		bool fire = !!(player.cmd.buttons & BT_ATTACK), use = !!(player.cmd.buttons & BT_USE), flick = !!(player.cmd.buttons & BT_ALTATTACK), was = hopCoinWas;
		hopCoinWas = fire || use || flick;
		if (AtSlot())
		{
			if ((fire || use) && !was) hopPutAsk = true;
			player.cmd.buttons &= ~(BT_ATTACK | BT_USE);
		}
		else if (flick && !was && player.ReadyWeapon is "GleanCoinHand" && Level.maptime > hopToss + 34)
		{
			hopToss = Level.maptime;
			A_StartSound("glean/coinflick", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 1.15);
		}
		if (hopToss && Level.maptime == hopToss + 28) A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 1.2);
	}
	int hopCoinTic;
	Vector3 hopCoinFrom;

	private void GapOpen()
	{
		if (hopGap) hopGap.flags &= ~(Line.ML_BLOCKMONSTERS | Line.ML_BLOCKPROJECTILE | Line.ML_BLOCKSIGHT);
		hopDoomed = true;
		A_QuakeEx(5, 5, 5, 30, 0, 64, "", QF_SCALEDOWN);
		for (int i = 0; i < hopHall.gate.Size(); i++)
		{
			hopHall.gate[i].tipTo = -84;
			hopHall.gate[i].tipBy = -2;
		}
		// whoever stood closest is already in
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		int n = 0;
		while (m = Inventory(it.Next())) if (m.owner && m.owner.health > 0 && m.owner != hopBig)
		{
			let a = m.owner;
			a.target = self;
			if (n < 6 && a.radius < 32)
			{
				Vector3 was = a.pos;
				a.SetOrigin((GleanHall.GAP_X - 70 - 62 * (n / 2), GleanHall.GAP_Y + (n % 2 ? 34 : -34), a.floorz), false);
				if (!a.TestMobjLocation()) a.SetOrigin(was, false);
				else
				{
					a.vel.xy = AngleToVector(a.AngleTo(self), 7);
					a.vel.z = 7;
					n++;
				}
			}
			if (a.SeeSound && n < 4) a.A_StartSound(a.SeeSound, CHAN_VOICE);
		}
	}

	clearscope double StarLight() const { return Starred() + 0.9 * Jolted(0); }
	private clearscope double Starred() const
	{
		if (hopScene == SCENE_Rewind) return 1.6;
		if (!InHall()) return 0;
		int t = hopStageTic;
		double base = 0.35 + 0.1 * min(hopTries, 5), bad = (Level.maptime / 3 * 7919 % 97) < 26 ? 0.35 : (Level.maptime / 5 * 131 % 11) < 2 ? 0.7 : 1;
		if (hopScene != SCENE_Draco || hopStage < STAGE_Help) return base * bad;
		if (hopStage == STAGE_Help) return base * bad * (t < 20 ? 0.2 : 1);
		if (hopStage == STAGE_Insert) return t < 24 ? base + (1.1 - base) * t / 24. : 1.1;
		if (hopStage == STAGE_In) return t < SURGE_AT ? 0.25 : 1.6 + (t - SURGE_AT) * 0.006;
		return (hopStage == STAGE_One ? 1.2 : 1.5) + 0.16 * sin(Level.maptime * (hopStage == STAGE_One ? 23 : 61));
	}

	// The machine runs. How much is in it, 0 to 1
	clearscope double Charge() const
	{
		if (hopScene != SCENE_Draco) return 0;
		double t = hopStageTic;
		switch (hopStage)
		{
		case STAGE_One: return 0.24 * clamp(t / 50, 0, 1);
		case STAGE_Two: return 0.24 + 0.3 * clamp(t / 60, 0, 1);
		case STAGE_In: return t < SURGE_AT ? 0 : 0.35 + 0.65 * clamp((t - SURGE_AT) / 190, 0, 1);
		}
		return 0;
	}

	// it charges, and then it hits, like the thing that starts a heart: at which tics
	static const int StrokesOne[] = { 52, 64, 9999 };
	static const int StrokesTwo[] = { 40, 52, 62, 9999 };
	static const int StrokesIn[] = { 0, 17, 31, 42, 51, 58, 64, 69, 9999 };
	clearscope int Stroke(int i) const
	{
		return hopStage == STAGE_One ? StrokesOne[min(i, 2)] : hopStage == STAGE_Two ? StrokesTwo[min(i, 3)] : hopStage == STAGE_In ? StrokesIn[min(i, 8)] + SURGE_AT : 9999;
	}
	clearscope double Jolted(double frac) const
	{
		if (hopScene != SCENE_Draco) return 0;
		double t = hopStageTic + frac, kick = 0;
		for (int i = 0; i < 8 && t >= Stroke(i); i++)
		{
			double since = t - Stroke(i);
			kick = max(kick, since < 2 ? since / 2 : max(0, 1 - (since - 2) / 15));
		}
		return hopStage == STAGE_In ? max(kick, clamp((t - SURGE_AT - 40) / 34, 0, 1)) : kick;
	}

	// ... and what that does to the room. Nothing of it shows on your own glass: that power isn't yours yet
	private void Shock(double hard)
	{
		A_QuakeEx(2 + 3 * hard, 2 + 3 * hard, 2 + 3 * hard, 12, 0, 64, "", QF_SCALEDOWN);
		A_SetBlend(0xffe2b4, 0.06 + 0.16 * hard, 12);
		Vector3 at = hopHall.draco.pos + (AngleToVector(hopHall.draco.angle, 14), 0);
		GleanArcade.Bits(at + (0, 0, 40), 5 + int(9 * hard), 6, 6, 14, 24, 5);
		for (int i = 0; i < 1 + int(4 * hard); i++) Arc();
		// the others feel it
		for (int i = 0; i < hopHall.front.Size(); i++) if (hopHall.front[i].pos.y > 760 && random[HallFx](0, 9) < 5 * hard) hopHall.front[i].pressed = 20;
	}

	// a crooked spark, from it to the floor, the wall, the roof
	private void Arc()
	{
		double way = hopHall.draco.angle + frandom[HallFx](-100, 100), up = frandom[HallFx](-60, 55), far = 40 + 150 * Charge() * frandom[HallFx](0.5, 1.2);
		Vector3 at = hopHall.draco.pos + (AngleToVector(way, 16), frandom[HallFx](12, 62)), go = (AngleToVector(way, cos(up)), sin(up)) * 2.6;
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.lifetime = 5;
		p.fadestep = 0.14;
		Color c = GleanArcade.Hue(random[HallFx](0, 6));
		Vector3 off = (0, 0, 0);
		for (double d = 0; d < far; d += 2.6)
		{
			at += go;
			if (random[HallFx](0, 3) == 0) off = (frandom[HallFx](-3, 3), frandom[HallFx](-3, 3), frandom[HallFx](-3, 3));
			at += off * 0.5;
			if (at.z < 1) at.z = 1;
			p.pos = at;
			p.color1 = c;
			p.size = 3.6;
			Level.SpawnParticle(p);
			p.color1 = 0xffffff;
			p.size = 1.8;
			Level.SpawnParticle(p);
		}
		GleanArcade.Bits(at, 2, 2, 3, 3, 14, 3);
	}

	// it hums, it trembles, it doesn't know where to put it all
	private void ChargeThink()
	{
		double c = Charge(), wild = c * c;
		let d = hopHall.draco;
		CordThink();
		double j = c > 0 ? 0.25 + 2.6 * wild + 2 * Jolted(0) : 0;
		d.SetOrigin((GleanHall.DRACO_X + frandom[HallFx](-j, j), GleanHall.DRACO_Y + frandom[HallFx](-j, j), 0), true);
		d.roll = frandom[HallFx](-j, j) * 1.2;
		if (hopHall.paint)
		{
			hopHall.paint.SetOrigin(d.pos, true);
			hopHall.paint.roll = d.roll;
			hopHall.paint.alpha = c <= 0 || hopOut ? max(0, hopHall.paint.alpha - 0.1) : hopStage == STAGE_In ? 1 : 0.85;
		}
		if (c <= 0) return;
		for (int i = 0; i < 8; i++) if (hopStageTic == Stroke(i)) { Shock(hopStage == STAGE_One ? 0.35 : hopStage == STAGE_Two ? 0.5 + 0.12 * i : 0.45 + 0.07 * i); Lash(); }
		if (frandom[HallFx](0, 1) < c * c * 0.9)
		{
			Arc();
			if (random[HallFx](0, 3) == 0) d.A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_DEFAULT, 0.2 + 0.3 * c, 0.6, frandom[HallFx](0.8, 1.5));
		}
		if (random[HallFx](0, 99) < 40 * c) GleanArcade.Bits(d.pos + (AngleToVector(d.angle, 16), frandom[HallFx](10, 66)), 1 + int(3 * c), 3 + 4 * c, 4, 10, 22, 4);
		if (hopStage == STAGE_Two && hopStageTic > 160 && random[HallFx](0, 48) == 0)
		{
			Shock(0.12);
			Lash();
		}
		if (Level.maptime % 4 == 0 && c > 0.4) GleanArcade.Flare(d.pos + (AngleToVector(d.angle, 34), 40), Level.maptime / (hopStage == STAGE_In ? 4 : 14), 110 + 230 * c * c, 7);
	}

	private void DracoThink()
	{
		int t = ++hopStageTic;
		HallSteps();
		DracoCrowd();
		ChargeThink();
		switch (hopStage)
		{
		case STAGE_See:
			// the light, the dust, and nobody comes after you
			GlassWakes(t);
			if (hopCatch && t > hopCatch + 26 && Distance2D(hopHall.cone) < 80) Stage(STAGE_Sheet);
			break;
		case STAGE_Sheet:
			if (t == 1) A_StartSound("glean/sheet", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			if (t <= 46)
			{
				// it slides off to one side
				double k = (t / 46.) ** 2;
				hopHall.cloth.SetOrigin(hopHall.draco.pos + (AngleToVector(hopHall.draco.angle + 90, 40 * k), -76 * k), true);
				hopHall.cloth.roll = 34 * k;
				if (hopHall.through) hopHall.through.alpha = max(0, 0.6 - t * 0.05);
				if (t % 3 == 0) GleanArcade.Bits(hopHall.cloth.pos + (0, 0, 64), 0, 1, 1, 10, 10, 1);
			}
			PictureThink(t);
			break;
		case STAGE_Ask:
			if (hopStageBeat == 0 && t > 24) Line_(SAY_TurnedOn);
			else if (hopStageBeat == 1 && Quiet(100)) Line_(SAY_Coins);
			else if (hopStageBeat == 2 && Quiet(22))
			{
				Line_(SAY_Laugh);
				A_StartSound("glean/halllaugh", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE);
			}
			else if (hopStageBeat == 3 && ++hopBeatWait > 84) Stage(STAGE_Help);
			break;
		case STAGE_Help:
			// it goes dark. And then it says something else
			if (t == 1)
			{
				SayStop();
				A_StopSound(CHAN_7);
				A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.5);
				hopMet = true;
			}
			if (t >= HELP_AT && t < HELP_AT + 6 * 13 && (t - HELP_AT) % 6 == 0 && (t - HELP_AT) / 6 != 1) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE, 1.0 + 0.03 * ((t - HELP_AT) / 6));
			if (t >= HELP_AT + 78 + 150) Stage(STAGE_Insert);
			break;
		case STAGE_Insert:
			if (t % 24 == 1 && t < 200) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.5);
			// one, and another, and another
			if (t == 2) CoinFall(64, 16);
			if (t == 78) CoinFall(58, -34);
			if (t == 128) CoinFall(84, -6);
			if (hopStageBeat == 0 && t > 84) Line_(SAY_Where);
			else if (hopStageBeat == 1 && t > 160 && Quiet(40)) Line_(SAY_Who);
			if (CoinDeal(16, t > 128 && (hopStageBeat > 0 && Quiet(0)))) Power(STAGE_One, 1);
			break;
		case STAGE_One:
			if (t == 30) hopHall.draco.A_StartSound("glean/hum1", CHAN_BODY, CHANF_LOOPING, 0.55, 0.5);
			if (hopStageBeat == 0 && t == 104) Line_(SAY_Ha);
			if (CoinDeal(16, t > 104 && Quiet(0))) Power(STAGE_Two, 2);
			break;
		case STAGE_Two:
			// for a moment it has all of them
			if (t == 41) Pane(PANE_Ask);
			if (t == 30) hopHall.draco.A_StartSound("glean/hum2", CHAN_BODY, CHANF_LOOPING, 0.7, 0.5);
			if (t == 150)
			{
				A_StartSound("glean/unplug", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE);
				Pane(PANE_Over);
			}
			if (hopStageBeat == 0 && t == 172) Line_(SAY_Stop);
			else if (hopStageBeat == 1 && (hopPurse > 0 && AtSlot() || hopPut > 0) && Quiet(12)) Line_(SAY_Slot);
			if (hopPut == PUT_WAIT + 14) Say(SAY_Dont, true);
			if (CoinDeal(105, hopStageBeat == 2 && Quiet(26)))
			{
				// everything stops
				hopHall.draco.A_StopSound(CHAN_BODY);
				SayStop();
				Pane(PANE_Off);
				Stage(STAGE_In);
			}
			break;
		case STAGE_In:
			SurgeThink(t - SURGE_AT);
			break;
		}
	}
	const HELP_AT = 40;

	// Under the cloth it is dead. You come closer, and something in it tries; you go away, and it gives up
	private void GlassWakes(int t)
	{
		double d = Distance2D(hopHall.draco);
		if (hopCatch)
		{
			int since = t - hopCatch;
			hopWake = since < 5 ? 1.2 : since < 9 ? 0.15 : since < 12 ? 0.9 : since < 15 ? 0.35 : 1;
		}
		else if (d < 140)
		{
			hopCatch = t;
			hopWake = 1.2;
			A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		}
		else
		{
			double close = clamp((262 - d) / 110, 0, 1);
			hopWake *= random[HallFx](0, 2) ? 0.86 : 0.4;
			if (close > 0 && t >= hopHeroNext)
			{
				hopWake = 0.3 + 0.6 * close;
				hopHeroNext = t + random[HallFx](5, 12) + int(26 * (1 - close) * frandom[HallFx](0.5, 1.4));
				hopHall.draco.A_StartSound("glean/tubetick", CHAN_BODY, CHANF_DEFAULT, 0.35 + 0.5 * close, 0.6, frandom[HallFx](0.88, 1.1));
			}
		}
		if (hopHall.through) hopHall.through.alpha = hopWake * 0.6;
	}

	// Two dragons who fight, and somebody who walks in at the bottom, whenever you walk
	private void PictureThink(int t)
	{
		if (t == 40) A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.4);
		if (hopMet)
		{
			// (you have been here before: he has nothing to add)
			if (t == 90) PictureOut(t);
			if (hopDark) PictureAsk(t - hopDark);
			if (hopDark && t >= hopDark + 100) Stage(STAGE_Help);
			return;
		}
		if (hopHeroAt == 0)
		{
			if (t > 34 && t % 23 == 0) hopHall.draco.A_StartSound("glean/clash", CHAN_AUTO, CHANF_DEFAULT, 0.45, 0.6, frandom[HallFx](0.85, 1.15));
			if (t < 64)
			{
				hopHeroNext = 64;
				hopHeroMove = 0;
				return;
			}
			hopHeroMove = min(30, hopHeroMove + vel.xy.Length());
			if (t < hopHeroNext || hopHeroMove < 15 && t < hopHeroNext + 26) return;
			hopHeroMove = max(0, hopHeroMove - 15);
			hopHeroNext = t + 7;
			hopHero++;
			hopHall.draco.A_StartSound("glean/herostep", CHAN_AUTO, CHANF_DEFAULT, 0.6, 0.5, hopHero % 2 ? 1 : 0.9);
			if (hopHero >= HERO_STEPS) hopHeroAt = t;
			return;
		}
		int a = t - hopHeroAt;
		if (a == 10) A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, 0.75);
		if (a == 122) hopHall.draco.A_StartSound("glean/swordlow", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.5);
		if (a == 196) PictureOut(t);
		if (hopDark) PictureAsk(t - hopDark);
		if (hopDark && t >= hopDark + 124) Stage(STAGE_Ask);
	}
	private void PictureOut(int t)
	{
		hopDark = t;
		A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.5);
	}
	const ASK_AT = 36;
	private void PictureAsk(int since)
	{
		if (since >= ASK_AT && since < ASK_AT + 27 && since % 3 == 0) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.9 + 0.01 * (since - ASK_AT));
	}

	private void Lash()
	{
		if (hopLash) return;
		hopLash = 1;
		if (hopHall.cord) hopHall.cord.A_StartSound("glean/cordlash", CHAN_AUTO, CHANF_DEFAULT, 0.5 + 0.4 * Charge(), 0.6, frandom[HallFx](0.9, 1.15));
	}
	private void CordThink()
	{
		let c = hopHall.cord;
		if (!c) return;
		if (hopLash && ++hopLash > 11) hopLash = hopStage == STAGE_In && hopStageTic > SURGE_AT + 40 ? 1 : 0;
		c.frame = hopLash ? 1 + (hopLash - 1) / 2 % 5 : 0;
	}

	// With the third coin nothing holds her any more
	private void SpiritThink(int since, int left)
	{
		let h = hopHall;
		if (!h.spirit)
		{
			if (since > 0) return;
			h.spirit = WhSpirit(Spawn("WhSpirit", h.draco.pos, NO_REPLACE));
			A_StartSound("glean/spirit", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			Shock(0.9);
		}
		let s = h.spirit;
		// out of the glass, up in front of the machine; and with open wings to you
		double k = clamp(since / 60., 0, 1), e = k * k * (3 - 2 * k), come = clamp((30 - left) / 30., 0, 1);
		Vector2 way = AngleToVector(h.draco.AngleTo(self), 1);
		double size = 0.1 + 0.24 * e + 0.24 * come * come;
		s.SetOrigin(h.draco.pos + (way * (15 + 5 * e + 8 * come), 36 + 11 * e - 6 * come + 1.5 * sin(since * 9)), true);
		s.scale = (size, size);
		s.alpha = min(1, 0.4 + since * 0.05);
		s.frame = left < 20 ? 3 : left < 28 ? 2 : left < 36 ? 1 : since / 9 % 4 == 3 ? 1 : 0;
		if (left == 36) A_StartSound("glean/wings", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		for (int i = 0; i < 3; i++)
		{
			FSpawnParticleParams p;
			p.style = STYLE_Add;
			p.flags = SPF_FULLBRIGHT;
			p.color1 = random[HallFx](0, 3) ? 0xffc040 : 0xfff0c8;
			p.lifetime = 26;
			p.startalpha = 1;
			p.fadestep = 0.04;
			p.size = frandom[HallFx](1, 3.4);
			p.pos = s.pos + (frandom[HallFx](-40, 40) * size, frandom[HallFx](-40, 40) * size, frandom[HallFx](-60, 40) * size);
			p.vel = (frandom[HallFx](-0.4, 0.4), frandom[HallFx](-0.4, 0.4), frandom[HallFx](-1.6, -0.2));
			Level.SpawnParticle(p);
		}
	}

	private void Power(int stage, int n)
	{
		Stage(stage);
		hopHall.draco.A_StartSound(n == 1 ? "glean/power1" : "glean/power2", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3);
	}

	// Nothing happens. Then it hits, and again, and it runs, and there is no holding it any more
	private void SurgeThink(int t)
	{
		if (t == 0)
		{
			A_StartSound("glean/surge", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			A_StartSound("glean/power3", CHAN_6, CHANF_DEFAULT, 1, ATTN_NONE);
		}
		if (t < 6) return;
		if (hopStageBeat == 0) Line_(SAY_No);
		else if (hopStageBeat == 1 && Quiet(35))
		{
			Pane(PANE_Shout);
			hopHall.All(WhCab.GLASS_Hall);
			A_StartSound("glean/halllaugh", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 1.5);
			Line_(SAY_Over);
		}
		else if (hopStageBeat == 2 && Quiet(35)) Line_(SAY_ISaid);
		if (t > 74 && t % 9 == 0) Shock(0.5 + min(0.5, (t - 74) / 160.));
		if (hopStageBeat < 3) return;
		int left = hopSaying ? hopSaying.at[2] + 14 - hopSaying.tic : 0;
		if (!hopOut) hopOut = hopStageTic;
		left = max(left, 96 - (hopStageTic - hopOut));		// she takes her time, whatever he shouts
		if (left == 24)
		{
			GapOpen();
			hopDoomed = false;
		}
		SpiritThink(hopStageTic - hopOut, left);
		// the light takes the machine, then you, then all of it
		hopFlash = clamp((22 - left) / 20., 0, 1);
		if (left < 0)
		{
			if (hopHall.spirit) hopHall.spirit.Destroy();
			RewindStart();
		}
	}

	// What you hold, between two fingers. It is the hand that Doom has on the chainsaw, seen from the other side, without the
	// saw: only the dots that are hand, line by line (first line, then from - to)
	const PINCH_TOP = 18;
	ui static void DrawHeld(DoomPlayer mo, double frac)
	{
		static const int Pinch[] = { 42,48, 38,50, 37,53, 35,58, 34,61, 33,63, 32,65, 31,69, 31,70, 30,53, 29,53, 28,53, 27,53, 27,54, 25,54, 24,54, 23,54, 21,54, 20,73, 18,73, 17,73, 13,72, 12,72, 11,71, 10,70, 9,62, 6,57, 5,52, 4,47, 4,43, 3,41, 3,39, 3,36, 2,34, 1,34, 0,34, 0,34 };
		let psp = mo.player ? mo.player.FindPSprite(PSP_WEAPON) : null;
		if (!psp || !(mo.player.ReadyWeapon is "GleanCoinHand")) return;
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		double down = psp.oldy + (psp.y - psp.oldy) * frac - 32, since = Level.maptime - mo.hopCoinTic + frac, step = min(mo.vel.xy.Length(), 12) * 0.55;
		double k = 1.3, x = p.wide * 0.5 - 6 + sin(p.time * 9) * step, y = 158 + down + abs(cos(p.time * 9)) * step;
		// back, and away with it
		let gun = mo.player.ReadyWeapon;
		bool swing = gun.InStateSequence(psp.CurState, gun.FindState("Fire"));
		double w = swing ? mo.hopSwing < 9 ? clamp(mo.hopSwing + frac, 0, 5) / 5 : 1 + clamp(since / 4, 0, 1) : 0;
		if (w > 1) { x += 22 - 60 * (w - 1); y += 26 - 44 * (w - 1); k = 1.3 - 0.25 * (w - 1); }
		else if (w > 0) { x += 22 * w; y += 26 * w; }
		if (gun.InStateSequence(psp.CurState, gun.FindState("Put")))
		{
			// it gives it, and goes
			w = clamp(since / 11, 0, 1);
			x -= 16 * sin(180 * min(1, w * 1.4));
			y += 100 * w * w * w - 12 * sin(180 * w);
			k -= 0.25 * sin(90 * w);
			if (w >= 1) return;
		}
		double lit = clamp(0.5 + 0.4 * mo.StarLight(), 0, 1);
		if (w <= 1 && mo.hopPurse > 0 && !gun.InStateSequence(psp.CurState, gun.FindState("Put")))
		{
			// flicked up, it turns over and over and comes back into the same two fingers
			double t = mo.hopToss ? Level.maptime - mo.hopToss + frac : 99, h = t < 28 ? 4 * (t / 28) * (1 - t / 28) : 0, turn = t < 28 ? t / 28 * 360 * 5 : 0;
			DrawCoin(p.ox + (x - 7) * p.k, p.oy + (y - 8 * k - 104 * h) * p.k, p.k * 0.5, 31, 0.3 * sin(p.time * 3) * cos(turn), sin(turn) + 0.1, max(0.03, abs(cos(turn))), 0, p.time, true);
			if (t < 5) y -= 5 * sin(36 * t);
		}
		let fist = TexMan.CheckForTexture("SAWGA0", TexMan.Type_Any);
		if (!fist.IsValid()) return;
		Vector2 s = TexMan.GetScaledSize(fist);
		double left = p.ox + (x - (s.x - 72) * k) * p.k, top = p.oy + (y - 32 * k) * p.k, cell = k * p.k;
		int shade = int(255 * lit);
		for (int i = 0; i < Pinch.Size() + 4; i += 2)
		{
			// two lines have the end of a finger as well
			int row = i < Pinch.Size() ? i / 2 : 9 + (i - Pinch.Size()) / 2, from = i < Pinch.Size() ? Pinch[i] : 57, to = i < Pinch.Size() ? Pinch[i + 1] : 71;
			int l = int(left + (s.x - to) * cell), r = int(left + (s.x - from) * cell), t = int(top + (row + PINCH_TOP) * cell), b = int(top + (row + PINCH_TOP + 1) * cell);
			if (row == Pinch.Size() / 2 - 1) b = Screen.GetHeight();
			if (t >= Screen.GetHeight()) continue;
			Screen.SetClipRect(l, t, r - l, b - t);
			Screen.DrawTexture(fist, false, left, top, DTA_TopLeft, true, DTA_DestWidthF, s.x * cell, DTA_DestHeightF, s.y * cell, DTA_FlipX, true, DTA_Color, Color(255, shade, shade, shade));
		}
		Screen.ClearClipRect();
	}
	int hopSwing;
}

// One coin, one throw
class GleanCoinShot : Ammo { Default { Inventory.MaxAmount 3; Inventory.Amount 1; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 3; +INVENTORY.IGNORESKILL } }
class GleanCoinHand : Weapon
{
	Default
	{
		Weapon.AmmoType "GleanCoinShot";
		Weapon.AmmoUse 0;
		Weapon.AmmoGive 0;
		Weapon.SelectionOrder 99999;
		+WEAPON.NOALERT
		+WEAPON.AMMO_OPTIONAL
		+WEAPON.NOAUTOFIRE
		+WEAPON.DONTBOB
		+INVENTORY.UNTOSSABLE
	}
	action void A_Swing(int n) { let mo = DoomPlayer(self); if (mo) mo.hopSwing = n; }
	action void A_CoinThrow() { let mo = DoomPlayer(self); if (!mo) return; mo.CoinThrow(); mo.hopSwing = 9; }
	States
	{
	Ready:
		TNT1 A 1 A_WeaponReady;
		Loop;
	Deselect:
		TNT1 A 1 A_Lower(14);
		Loop;
	Select:
		TNT1 A 1 A_Raise(14);
		Loop;
	Fire:
		TNT1 A 1 A_Swing(0);
		TNT1 A 1 A_Swing(1);
		TNT1 A 1 A_Swing(2);
		TNT1 A 1 A_Swing(3);
		TNT1 A 1 A_Swing(4);
		TNT1 A 7 A_CoinThrow;
		TNT1 A 1 { let mo = DoomPlayer(self); if (mo) mo.CoinNext(); }
		Goto Ready;
	Put:
		TNT1 A 1 { A_WeaponReady(WRF_NOFIRE); }
		Loop;
	}
}

// ---- what is on the glass: every machine shows one of a few pictures, painted here. They are as coarse as the walls of
// Doom are: a dot is as big as a dot of a wall. And they are for a bent tube, see crt() in gen.py: what is seen of them
// ends EDGE dots from the rim, further out there is only the black in its corners
class GleanPanes ui
{
	const SIDE = 48;
	const EDGE = 4;
	private static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	// the machines' own letters, five dots by six
	static void Word(Canvas c, String text, double cx, double top, double s, Color tint, double shake = 0)
	{
		Font f = Font.GetFont("arcadefont");
		if (!f) return;
		double x = cx - text.Length() * 3 * s;
		for (int i = 0; i < int(text.Length()); i++) c.DrawText(f, Font.CR_UNTRANSLATED, x + i * 6 * s, top + random[PaneUi](-int(shake), int(shake)), text.Mid(i, 1), DTA_ScaleX, s, DTA_ScaleY, s, DTA_Color, tint | 0xff000000);
	}

	// three by five, for a long word: C E I N O T U ? S R A H L P Y . D 3 2 1
	static void Small(Canvas c, String text, double cx, int top, Color tint)
	{
		static const int looks[] = { 0x7927, 0x79A7, 0x7497, 0x6B6D, 0x7B6F, 0x7492, 0x5B6F, 0x6282, 0x388E, 0x6BAD, 0x2BED, 0x5BED, 0x4927, 0x6BA4, 0x5A92, 0x0002, 0x6B6E, 0x72CF, 0x73E7, 0x2C97 };
		String letters = "CEINOTU?SRAHLPY.D321";
		int x = int(cx - text.Length() * 2);
		for (int i = 0; i < int(text.Length()); i++, x += 4)
		{
			int at = letters.IndexOf(text.Mid(i, 1));
			if (at < 0) continue;
			for (int k = 0; k < 15; k++) if (looks[at] >> (14 - k) & 1) c.Clear(x + k % 3, top + k / 3, x + k % 3 + 1, top + k / 3 + 1, tint | 0xff000000);
		}
	}

	// its lines, a brighter one that rolls through, a window that shines in it, and the black around it
	static void Glass(Canvas c, int w, int h, int rim, bool on = true) { Tube(c, w, h, rim, on); }
	static void Critter(Canvas c, int which, int x, int y, Color tint) { Mite(c, which, x, y, tint); }
	private static void Tube(Canvas c, int w, int h, int rim, bool on = true)
	{
		if (on)
		{
			for (int y = 0; y < h; y += 2) c.Dim(0, 0.24, 0, y, w, 1);
			c.Dim(0xffffff, 0.06, 0, (Level.maptime / 2) % (h + 12) - 8, w, 6);
		}
		for (int i = 0; i < 4; i++) c.Dim(0xc8d8ff, 0.10, rim + 4 + i, rim + 3 + i / 2, w / 4 - i * 2, 1);
		c.Clear(0, 0, w, rim, 0xff000000);
		c.Clear(0, h - rim, w, h, 0xff000000);
		c.Clear(0, 0, rim, h, 0xff000000);
		c.Clear(w - rim, 0, w, h, 0xff000000);
		// round corners
		static const int cut[] = { 3, 2, 1 };
		for (int i = 0; i < 3; i++) for (int k = 0; k < 4; k++)
		{
			int x = k % 2 ? w - rim - cut[i] : rim, y = k / 2 ? h - rim - 1 - i : rim + i;
			c.Clear(x, y, x + cut[i], y + 1, 0xff000000);
		}
	}

	static void Paint(DoomPlayer mo)
	{
		bool leaves = mo.hopScene == DoomPlayer.SCENE_Torn || mo.hopScene == DoomPlayer.SCENE_Through;
		if (!mo.InHall() && !leaves && mo.hopScene != DoomPlayer.SCENE_Rewind) return;
		Desk(mo, leaves);
		if (leaves || !(Level.MapName ~== "GLWH")) return;
		if (mo.hopGame)
		{
			let g = TexMan.GetCanvas("GNGAME");
			if (g) GleanGameShow.Draw(g, mo.hopGame, mo.hopBest[mo.hopGame.kind]);
		}
		Hall(mo);
		Plays(mo.hopPlaying || mo.hopScene == DoomPlayer.SCENE_Rewind);
		if (mo.hopHall && mo.hopHall.big.Size() > 0) Big(mo);
		Draco(mo);
	}

	private static void Hall(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNHALL");
		if (!c) return;
		int t = Level.maptime - mo.hopPaneTic;
		c.Clear(0, 0, SIDE, SIDE, 0xff140609);
		Color red = Color(255, 58, 34);
		switch (mo.hopPane)
		{
		case DoomPlayer.PANE_Over:
			if (mo.HallBlink())
			{
				Word(c, "GAME", 24, 14, 1, red);
				Word(c, "OVER", 24, 25, 1, red);
			}
			break;
		case DoomPlayer.PANE_Tremble:
			{
				int k = t > 50 ? 1 : t % 3 == 0 ? 1 : 0;
				Word(c, "GAME", 24, 14, 1, red, k);
				Word(c, "OVER", 24, 25, 1, red, k);
				// hands, from inside: the glass gives way like skin
				for (int i = 0; i < 2; i++)
				{
					int life = (t + i * 33) % 70, turn = (t + i * 33) / 70;
					double x = 14 + 20 * GleanPage.Dice(turn, i + 3), y = 14 + 18 * GleanPage.Dice(turn, i + 8), push = sin(180 * life / 70.), s = 0.75 + 0.35 * push;
					for (int n = 2; n >= 0; n--) c.DrawTexture(Tex("GNHANDA"), false, x - 11 * (s + n * 0.14), y - 10 * (s + n * 0.14), DTA_TopLeft, true, DTA_DestWidthF, 24 * (s + n * 0.14), DTA_DestHeightF, 24 * (s + n * 0.14),
						DTA_FillColor, n == 0 ? 0xff6a4a : n == 1 ? 0xa02014 : 0x4a0806, DTA_Alpha, push);
				}
			}
			break;
		case DoomPlayer.PANE_Ask:
			// they are not his, for a moment
			c.Clear(0, 0, SIDE, SIDE, 0xff0a0a18);
			if (t > 3 && random[PaneUi](0, 11) > 0) Small(c, "CONTINUE?", 24.5 + random[PaneUi](-1, 1), 21, Color(255, 214, 110));
			for (int i = 0; i < 3; i++) if (random[PaneUi](0, 2) == 0)
			{
				int y = random[PaneUi](4, 40);
				c.Clear(random[PaneUi](0, 24), y, random[PaneUi](20, SIDE), y + random[PaneUi](1, 3), GleanArcade.Hue(Level.maptime + i) | 0xff000000);
			}
			break;
		case DoomPlayer.PANE_Shout:
			{
				int n = (t * 5 + t / 3 * 7) % 9;
				if (n < 3) c.Clear(0, 0, SIDE, SIDE, 0xffff3a22);
				Word(c, "GAME", 24 + random[PaneUi](-3, 3), 14, 1, n < 3 ? 0x401010 : 0xff3a22, 1);
				Word(c, "OVER", 24 + random[PaneUi](-3, 3), 25, 1, n < 3 ? 0x401010 : 0xffffff, 1);
			}
			break;
		}
		if (mo.hopSaying && mo.hopSaying.laughs && mo.hopPane != DoomPlayer.PANE_Tremble && mo.hopPane != DoomPlayer.PANE_Off && Level.maptime / 5 % 2)
		{
			c.Clear(0, 0, SIDE, SIDE, 0xff140609);
			Word(c, "HA", 24, 15, 2.5, Color(255, 150, 40));
		}
		// while it speaks they lose their picture
		if (mo.hopCrack > 0.06 && mo.hopPane != DoomPlayer.PANE_Off) for (int i = 0; i < 2 + int(mo.hopCrack * 8); i++)
		{
			int y = random[PaneUi](EDGE, SIDE - EDGE - 5), g = random[PaneUi](0, 2);
			c.Clear(random[PaneUi](0, 20), y, random[PaneUi](24, SIDE), y + random[PaneUi](1, 4), g == 0 ? 0xff78ff96 : g == 1 ? 0xff140609 : 0xffff3a22);
		}
		Tube(c, SIDE, SIDE, EDGE, mo.hopPane != DoomPlayer.PANE_Off);
	}

	// somebody small, seven dots by six
	private static void Mite(Canvas c, int which, int x, int y, Color tint)
	{
		static const String rows[] = { "#.....#", "##...##", ".#####.", ".#.#.#.", ".#####.", "..#.#..",   "#.....#", "##.#.##", "#######", ".#.#.#.", "..###..", "...#..." };
		for (int j = 0; j < 6; j++)
		{
			String r = rows[which * 6 + j];
			for (int i = 0; i < 7; i++) if (r.ByteAt(i) == 35) c.Clear(x + i, y + j, x + i + 1, y + j + 1, tint | 0xff000000);
		}
	}

	// three games that play to nobody
	private static void Plays(bool on)
	{
		for (int n = 0; n < 3; n++)
		{
			let c = TexMan.GetCanvas(String.Format("GNPLAY%d", n));
			if (!c) continue;
			int t = Level.maptime + n * 311;
			c.Clear(0, 0, SIDE, SIDE, 0xff060508);
			if (!on)
			{
				Tube(c, SIDE, SIDE, EDGE, false);
				continue;
			}
			if (n == 0)
			{
				// they come down in rows, and somebody below shoots
				c.Clear(0, 0, SIDE, SIDE, 0xff140a2c);
				for (int i = 0; i < 12; i++) c.Clear(int(48 * GleanPage.Dice(i, 1)), (int(48 * GleanPage.Dice(i, 2)) + t / (3 + i % 3)) % 48, int(48 * GleanPage.Dice(i, 1)) + 1, (int(48 * GleanPage.Dice(i, 2)) + t / (3 + i % 3)) % 48 + 1, 0xff8090c0);
				int step = t / 14 % 12, dx = step < 6 ? step : 12 - step, dead = t / 40 % 10;
				for (int i = dead; i < 9; i++) Mite(c, (i / 3 + t / 14) % 2, 6 + dx + i % 3 * 11, 7 + i / 3 * 8, i / 3 == 0 ? 0xff5080 : i / 3 == 1 ? 0xffb030 : 0x50e0a0);
				int sx = 24 + int(13 * sin(t * 3.1)), shot = 36 - t * 2 % 30;
				c.Clear(sx - 3, 40, sx + 4, 42, 0xffe8e8f0);
				c.Clear(sx, 38, sx + 1, 40, 0xffe8e8f0);
				c.Clear(sx, shot, sx + 1, shot + 3, 0xffffff60);
			}
			else if (n == 1)
			{
				// a road at night
				c.Clear(0, 0, SIDE, 20, 0xff1a1040);
				c.Clear(30, 7, 37, 14, 0xffffd070);
				for (int y = 20; y < SIDE; y++)
				{
					double z = 28. / (y - 18), mid = 24 + sin(t * 1.3) * 60 / (y - 14), wide = (y - 17) * 0.72;
					bool band = int(z * 9 + t * 0.35) % 2 == 0;
					c.Clear(0, y, SIDE, y + 1, band ? 0xff0c4a30 : 0xff083a26);
					c.Clear(int(mid - wide - 1), y, int(mid + wide + 2), y + 1, band ? 0xffe03030 : 0xffe8e8e8);
					c.Clear(int(mid - wide), y, int(mid + wide + 1), y + 1, 0xff34343c);
					if (band) c.Clear(int(mid), y, int(mid) + 1, y + 1, 0xffe8d060);
				}
				int cx = 24 + int(7 * sin(t * 2.3));
				c.Clear(cx - 5, 37, cx + 5, 42, 0xffd83028);
				c.Clear(cx - 3, 35, cx + 3, 38, 0xff70c0f0);
				c.Clear(cx - 6, 40, cx - 3, 43, 0xff101010);
				c.Clear(cx + 3, 40, cx + 6, 43, 0xff101010);
			}
			else
			{
				// a wall, a ball, and a paddle that has nothing else to do
				c.Clear(0, 0, SIDE, SIDE, 0xff061a28);
				static const int brick[] = { 0xe04848, 0xf0a030, 0xe8e050, 0x40c878 };
				for (int i = 0; i < 24; i++) if (GleanPage.Dice(i, t / 300) > 0.25) c.Clear(5 + i % 6 * 6 + 1, 9 + i / 6 * 3, 5 + i % 6 * 6 + 6, 9 + i / 6 * 3 + 2, brick[i / 6] | 0xff000000);
				int bx = 6 + abs(t * 5 / 8 % 68 - 34), by = 22 + abs(t * 7 / 8 % 34 - 17);
				c.Clear(bx, by, bx + 2, by + 2, 0xffffffff);
				c.Clear(clamp(bx - 4, 4, 34), 40, clamp(bx - 4, 4, 34) + 10, 42, 0xff60b0ff);
			}
			Tube(c, SIDE, SIDE, EDGE);
		}
	}

	// one picture, on two dozen of them
	private static void Big(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNBIG");
		if (!c) return;
		c.Clear(0, 0, 320, 360, 0xff040204);
		int e = mo.hopFightEnd > 0 ? mo.hopFight - mo.hopFightEnd - 176 : -1;
		if (e < 0) return;
		if (e < 3)
		{
			c.Clear(0, 0, 320, 360, 0xffffffff);
			return;
		}
		// hell behind him, in stripes that run up
		c.Clear(0, 0, 320, 360, 0xff3a0810);
		for (int i = 0; i < 12; i++)
		{
			int y = 360 - (i * 32 + e * 3) % 384;
			c.Clear(0, max(y, 0), 320, clamp(y + 12, 0, 360), i % 2 ? 0xff7a1408 : 0xffa03a08);
		}
		let t = Tex(e > 60 ? "GCBIGC" : e / 8 % 2 ? "GCBIGA" : "GCBIGB");
		double grow = 1 + e * 0.0035;
		if (t.IsValid())
		{
			Vector2 s = TexMan.GetScaledSize(t);
			double h = 372 * grow, w = h * s.x / max(1, s.y);
			for (int k = 0; k < 2; k++) c.DrawTexture(t, false, 160 - w / 2 + (k ? 0 : 5), 366 - h * 0.98, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_FillColor, k ? -1 : 0x140204);
		}
		if (e < 14) for (int i = 0; i < 6; i++) c.Dim(GleanArcade.Hue(e + i), 0.6, 0, random[PaneUi](0, 350), 320, 9);
		for (int y = 0; y < 360; y += 3) c.Dim(0, 0.22, 0, y, 320, 1);
	}

	// nobody plays. And then it is you
	private static void Desk(DoomPlayer mo, bool leaves)
	{
		let c = TexMan.GetCanvas("GNDESK");
		if (!c) return;
		c.Clear(0, 0, 96, 72, 0xff060608);
		if (mo.hopDesk == DoomPlayer.DESK_Off && !leaves)
		{
			Tube(c, 96, 72, 6, false);		// off
			return;
		}
		int t = Level.maptime - mo.hopDeskTic;
		if (leaves || mo.hopDesk == DoomPlayer.DESK_Demo) GleanDemo.Draw(c, 6, 6, 84, 60, leaves ? Level.maptime + GleanDemo.TITLE : t);
		else
		{
			let room = Tex("GNCAM");
			if (room.IsValid()) for (int i = 0; i < 2; i++) c.DrawTexture(room, false, 6, 6, DTA_TopLeft, true, DTA_DestWidthF, 84., DTA_DestHeightF, 60., DTA_Alpha, i ? 0.7 : 1., DTA_LegacyRenderStyle, i ? STYLE_Add : STYLE_Normal);
			// it cuts over, and at the end it breaks
			double bad = mo.hopDesk == DoomPlayer.DESK_Live ? max(0, 1 - t / 9.) : mo.hopDesk == DoomPlayer.DESK_Breaks ? min(0.8, 0.12 + t / 110.) : Level.maptime / 3 * 7919 % 97 < 5 ? 0.12 : 0;
			for (int i = 0; i < int(bad * 60); i++)
			{
				int x = random[PaneUi](4, 80), y = random[PaneUi](6, 65), g = random[PaneUi](30, 220);
				c.Clear(x, y, x + random[PaneUi](2, 26), y + random[PaneUi](1, 2), Color(255, g, g, g));
			}
		}
		Tube(c, 96, 72, 6);
	}

	// dark like all of them. But it asks
	// ---- Draco's glass is finer than the others: 96 dots, of which 80 are seen
	const FINE = 96;
	const RIM = 8;
	private static void Pic_(Canvas c, String what, double dx = 0, double dy = 0, double alpha = 1, Color tint = 0xffffff, double zoom = 1, bool fill = false)
	{
		double w = 80 * zoom, x = RIM + 40 + dx - w / 2, y = RIM + 40 + dy - w / 2;
		if (fill) c.DrawTexture(Tex(what), false, x, y, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, w, DTA_Alpha, alpha, DTA_FillColor, tint);
		else c.DrawTexture(Tex(what), false, x, y, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, w, DTA_Alpha, alpha, DTA_Color, Color(255, tint.r, tint.g, tint.b));
	}
	// words on it are as coarse as on the others
	private static void Text2(Canvas c, String text, double cx, int top, Color tint)
	{
		static const int looks[] = { 0x7927, 0x79A7, 0x7497, 0x6B6D, 0x7B6F, 0x7492, 0x5B6F, 0x6282, 0x388E, 0x6BAD, 0x2BED, 0x5BED, 0x4927, 0x6BA4, 0x5A92, 0x0002, 0x6B6E, 0x72CF, 0x73E7, 0x2C97 };
		String letters = "CEINOTU?SRAHLPY.D321";
		int x = int(cx - text.Length() * 2) * 2;
		for (int i = 0; i < int(text.Length()); i++, x += 8)
		{
			int at = letters.IndexOf(text.Mid(i, 1));
			if (at < 0) continue;
			for (int k = 0; k < 15; k++) if (looks[at] >> (14 - k) & 1) c.Clear(x + k % 3 * 2, (top + k / 3) * 2, x + k % 3 * 2 + 2, (top + k / 3) * 2 + 2, tint | 0xff000000);
		}
	}

	// fire from one to the other: little squares, hot in the middle
	private static void Fire(Canvas c, double x0, double y0, double x1, double y1, Color cold, double grown)
	{
		for (int i = 0; i < 34 * grown; i++)
		{
			double k = frandom[PaneUi](0, grown), wide = 1 + 6 * k;
			int x = int(RIM + x0 + (x1 - x0) * k + frandom[PaneUi](-2, 2)), y = int(RIM + y0 + (y1 - y0) * k + frandom[PaneUi](-wide, wide)), n = random[PaneUi](1, 3);
			c.Clear(x, y, x + n, y + n, (k < 0.4 ? Color(255, 255, 250, 220) : random[PaneUi](0, 2) ? cold : Color(255, 255, 214, 90)) | 0xff000000);
		}
	}

	// the window, the fight, and what comes of it. t: tics since the cloth went
	private static void Picture(Canvas c, DoomPlayer mo, bool see, int t)
	{
		int a = mo.hopHeroAt ? t - mo.hopHeroAt : -1;
		bool frozen = see || t < 40;
		int bp = 0, vp = 0;
		double bx = 0, vx = 0, shake = 0;
		Pic_(c, "GNWSKY");
		if (a >= 8) bp = vp = a >= 36 ? 4 : 3;
		else if (!frozen)
		{
			// blow by blow
			static const int B[] = { 1, 0, 2, 2, 0, 1, 1, 0 }; static const int V[] = { 2, 0, 1, 1, 0, 2, 0, 1 };
			int step = (t - 40) / 11, n = step % 8, since = (t - 40) % 11;
			bp = B[n];
			vp = V[n];
			double push = since < 4 ? since / 4. : 1 - (since - 4) / 14.;
			bx = bp == 1 ? 5 * push : bp == 2 ? -3 * push : 0;
			vx = vp == 1 ? -5 * push : vp == 2 ? 3 * push : 0;
			if (since == 4) shake = 1;
		}
		Pic_(c, "GNWB" .. bp, bx + frandom[PaneUi](-shake, shake), 0);
		Pic_(c, "GNWV" .. vp, vx + frandom[PaneUi](-shake, shake), 0);
		if (!frozen && a < 8)
		{
			int since = (t - 40) % 11, n = (t - 40) / 11 % 8;
			if (n == 0 || n == 5) Fire(c, 42 + bx, 28, 60, 22, Color(255, 120, 230, 40), since / 10.);
			if (n == 2 || n == 7) Fire(c, 38 + vx, 28, 20, 20, Color(255, 255, 120, 40), since / 10.);
		}
		if (a >= 8) Pic_(c, "GNWBEAM", 0, 0, clamp((a - 8) / 26., 0, 1));
		if (frozen)
		{
			Pic_(c, "GNWLEAD");
			// and it breaks
			if (!see && t > 34) for (int i = 0; i < 40; i++) c.Clear(random[PaneUi](8, 80), random[PaneUi](8, 80), random[PaneUi](8, 88), random[PaneUi](8, 88), Color(random[PaneUi](0, 26), 255, 250, 230));
			return;
		}
		if (mo.hopHero == 0) return;
		// he comes in at the bottom, a head first
		double y = 80 - 34 * mo.hopHero / double(DoomPlayer.HERO_STEPS);
		int h = mo.hopHero % 4;
		if (a >= 0) h = a < 6 ? 0 : a < 54 ? 0 : a < 80 ? 4 : a < 106 ? 5 : a < 118 ? 0 : a < 124 ? 6 : 7;
		c.DrawTexture(Tex("GNWH" .. h), false, RIM + 27, RIM + y, DTA_TopLeft, true, DTA_DestWidthF, 26, DTA_DestHeightF, 34, DTA_Color, a >= 8 ? 0xffffffff : 0xffb8b4d0);
	}

	private static void Draco(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNDRACO");
		if (!c) return;
		int t = mo.hopStageTic, st = mo.hopScene == DoomPlayer.SCENE_Rewind ? 99 : mo.hopScene == DoomPlayer.SCENE_Draco ? mo.hopStage : 0;
		bool see = st == DoomPlayer.STAGE_See;
		c.Clear(0, 0, FINE, FINE, st > DoomPlayer.STAGE_Sheet || mo.hopDark ? 0xff0a0a18 : 0xff060508);
		if (st == 0 || see && mo.hopWake < 0.04 || st == DoomPlayer.STAGE_In && t < DoomPlayer.SURGE_AT)
		{
			// dead; or it has swallowed it, and nothing
			c.Clear(0, 0, FINE, FINE, 0xff060508);
			Tube(c, FINE, FINE, RIM, false);
			return;
		}
		if (see || st == DoomPlayer.STAGE_Sheet && mo.hopDark == 0)
		{
			if (see && !mo.hopCatch)
			{
				// it can't hold it: a slice of something, askew
				int cut = random[PaneUi](20, 70);
				Pic_(c, "GNWSKY", random[PaneUi](-6, 6));
				Pic_(c, "GNWB0", random[PaneUi](-6, 6), 0, 0.7);
				Pic_(c, "GNWV0", random[PaneUi](-6, 6), 0, 0.7);
				c.Clear(0, cut, FINE, cut + random[PaneUi](6, 40), 0xff060508);
				for (int i = 0; i < 60; i++)
				{
					int x = random[PaneUi](8, 80), y = random[PaneUi](8, 86), g = random[PaneUi](60, 220);
					c.Clear(x, y, x + random[PaneUi](2, 12), y + 2, Color(255, g, g, g));
				}
			}
			else Picture(c, mo, see, t);
			if (see && mo.hopWake < 1) c.Dim(0, 1 - mo.hopWake, 0, 0, FINE, FINE);
			else if (see && mo.hopWake > 1) c.Dim(0xffffff, 0.5, 0, 0, FINE, FINE);
			Tube(c, FINE, FINE, RIM);
			return;
		}
		Color gold = Color(255, 214, 110), white = Color(255, 246, 214);
		if (st >= DoomPlayer.STAGE_In)
		{
			int life = st == 99 ? 99 : t - DoomPlayer.SURGE_AT;
			if (life > 30) for (int r = 0; r < 7; r++)
			{
				Color g = GleanArcade.Hue(Level.maptime / (life > 90 ? 1 : 3) + r);
				c.Clear(6 + r * 6, 6 + r * 6, 90 - r * 6, 90 - r * 6, Color(255, g.r, g.g, g.b));
			}
			if (st != 99 && !mo.hopOut)
			{
				// she wants out: closer to the glass with every blow, and more light than dragon
				double k = clamp(life / 200., 0, 1), j = 1 + 3 * k;
				String who = "GNWV" .. (life / 7 % 2 ? 1 : 0);
				double x = -14 - 14 * k + frandom[PaneUi](-j, j), y = 6 + 18 * k + frandom[PaneUi](-j, j);
				if (life > 30) Pic_(c, who, x, y, 1, 0x140408, 1.32 + 0.7 * k, true);
				Pic_(c, who, x, y, 1, 0xffffff, 1.25 + 0.7 * k);
				Pic_(c, who, x, y, max(k * k, mo.Jolted(0) * 0.6), 0xffe49a, 1.25 + 0.7 * k, true);
			}
			if (st != 99)
			{
				c.Dim(0, 0.75, 8, 36, 80, 22);
				Text2(c, "HOLD ON.", 24.5 + (life > 60 ? random[PaneUi](-1, 1) : 0), 21 + (life > 60 ? random[PaneUi](-1, 1) : 0), white);
			}
		}
		else if (st == DoomPlayer.STAGE_Sheet || st == DoomPlayer.STAGE_Ask)
		{
			int shown = st == DoomPlayer.STAGE_Sheet ? clamp((t - mo.hopDark - DoomPlayer.ASK_AT) / 3, 0, 9) : 9;
			String ask = "CONTINUE?";
			Text2(c, ask.Left(shown), 24.5 - (9 - shown) * 2, 21, gold);
		}
		else if (st == DoomPlayer.STAGE_Help)
		{
			// letter by letter, so that you can't miss that it means you
			int shown = (t - DoomPlayer.HELP_AT) / 6 + 1;
			String one = "I CAN", two = "HELP YOU.";
			if (t < DoomPlayer.HELP_AT)
			{
				if (t / 8 % 2) c.Clear(28, 32, 34, 42, 0xffffd66e);
			}
			else
			{
				Text2(c, one.Left(min(shown, 5)), 24.5 - (5 - min(shown, 5)) * 2, 16, gold);
				if (shown > 5) Text2(c, two.Left(min(shown - 5, 9)), 24.5 - (9 - min(shown - 5, 9)) * 2, 25, gold);
			}
		}
		else
		{
			// how many it still needs
			int n = st == DoomPlayer.STAGE_Insert ? 3 : st == DoomPlayer.STAGE_One ? 2 : 1;
			bool fresh = t < 12;
			double jolt = mo.Jolted(0);
			if (st == DoomPlayer.STAGE_One && t > 40)
			{
				// she breathes; every blow, and for a moment all of her is there
				double l = 0.26 + 0.05 * sin(t * 4) + 0.74 * jolt;
				int g = int(255 * l);
				Pic_(c, jolt > 0.5 ? "GNWV3" : "GNWV4", 0, sin(t * 4), 1, Color(255, g, g, g));
			}
			if (st == DoomPlayer.STAGE_Two && t > 30)
			{
				// awake: she looks for a way out. (Now and then she isn't in there at all, but out on the sides of the machine)
				double s = SideAt(t);
				bool away = t > 130 && s < 262;
				int g = int(255 * clamp(0.5 + 0.5 * jolt, 0, 1));
				if (!away)
				{
					double x = t > 130 ? (262 - s) * 0.7 + 34 : -8 + 8 * sin(t * 3);
					Pic_(c, "GNWV" .. (t / 9 % 3 == 0 ? 3 : t / 9 % 3 == 1 ? 0 : 1), x, 2 * sin(t * 11), 1, Color(255, g, g, g));
				}
			}
			if (fresh || t % 24 < 16)
			{
				Text2(c, "INSERT", 24.5, 8, gold);
				Word(c, String.Format("%d", n), 49, fresh ? 28 : 34, fresh ? 6 : 4, fresh ? Color(255, 255, 255) : white);
				Text2(c, n == 1 ? "COIN" : "COINS", 24.5, 35, gold);
			}
			double wild = mo.Charge();
			for (int i = 0; i < int(wild * 9); i++)
			{
				int y = random[PaneUi](8, 84);
				c.Clear(random[PaneUi](4, 60), y, random[PaneUi](36, 92), y + 2, GleanArcade.Hue(Level.maptime / 2 + i) | 0xff000000);
			}
			if (wild > 0) Flank(mo, t, st, jolt);
		}
		if (st == DoomPlayer.STAGE_In) Flank(mo, t, st, mo.Jolted(0));
		Tube(c, FINE, FINE, RIM);
	}

	// ---- The dragon painted on its sides. With the first coin it catches light, from the tail to the head; then it goes for a walk
	// (the strip is a side, the back, and the other side: see paint() in gen.py)
	private static double SideAt(int t) { double go = (max(0, t - 130) * 2.4) % 420; return go - 136; }
	private static void Flank(DoomPlayer mo, int t, int st, double jolt)
	{
		let c = TexMan.GetCanvas("GNSIDE");
		if (!c) return;
		c.Clear(0, 0, 250, 232, 0xff000000);
		if (mo.hopOut) return;
		if (st == DoomPlayer.STAGE_One || st == DoomPlayer.STAGE_Two && t < 130)
		{
			double k = st == DoomPlayer.STAGE_One ? clamp((t - 8) / 44., 0, 1) : 1;
			int upto = int(-39 + 136 * k), g = int(255 * clamp(0.5 + 0.12 * sin(t * 5) + 0.5 * jolt, 0, 1));
			if (upto <= 0) return;
			for (int i = 0; i < 2; i++)
			{
				if (i) c.SetClipRect(250 - upto, 0, upto, 232);
				else c.SetClipRect(0, 0, upto, 232);
				c.DrawTexture(Tex("GNSD0"), false, i ? 153 : -39, 60, DTA_TopLeft, true, DTA_DestWidthF, 136, DTA_DestHeightF, 122, DTA_FlipX, i == 1, DTA_Color, Color(255, g, g, g));
				if (k < 1) for (int y = 66; y < 178; y += 2) if (random[PaneUi](0, 2)) c.Clear(i ? 250 - upto : upto - 3, y, i ? 253 - upto : upto, y + 2, Color(255, 255, 230, 150));
			}
			c.ClearClipRect();
			return;
		}
		double x = st == DoomPlayer.STAGE_In ? (t * 7.) % 420 - 136 : SideAt(t);
		int g = int(255 * clamp(0.75 + 0.5 * jolt, 0, 1));
		for (int i = 3; i >= 0; i--)
		{
			int l = g / (1 + i * 2);
			c.DrawTexture(Tex("GNSD" .. ((t - i * 3) / 5 % 4)), false, x - i * 9, 60 + 12 * sin((t - i * 3) * 4), DTA_TopLeft, true, DTA_DestWidthF, 136, DTA_DestHeightF, 122, DTA_Color, Color(255, l, l, l));
		}
	}
}
