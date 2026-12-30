// Gyro Lean: "CONTINUE?" One machine, alone in a corner that somebody has blocked. Another light falls on it than on all the
// rest. You have no coin; whoever that light belongs to has three.

extend class DoomPlayer
{
	native static void SecondRun(int which);	// level one from the start: 2 = with everything you can do, 3 = the way back
	native static void HallGo();
	native static clearscope void DrawCoin(double x, double y, double cell, double radius, double nx, double ny, double nz, double roll, double time, bool dragon = false);

	enum EStage { STAGE_None, STAGE_See, STAGE_Sheet, STAGE_Ask, STAGE_Count, STAGE_One, STAGE_Shock, STAGE_Two, STAGE_Nearly, STAGE_Three, STAGE_Quiet, STAGE_In }
	const COUNT_EVERY = 46;			// tics for each number
	const COUNT_SLOW = 80;			// ... while there is a coin to be fetched
	const SURGE_AT = 105;			// nothing happens, for so long
	int hopStage, hopStageTic, hopStageBeat;
	bool hopMet;					// the first coin has fallen, some time
	int hopCount, hopCountTic;
	WhCoin hopCoin;
	bool hopCoinHeld;					// it is in your hand
	int hopPut;						// tics that it has been on its way into the slot
	Line hopGap;					// what keeps them out
	int hopGapWas;
	int hopFightWas;

	void DracoClear()
	{
		hopStage = hopStageTic = hopStageBeat = hopCountTic = hopPut = 0;
		if (hopCoinHeld) CoinGone();
		if (hopCoin) hopCoin.Destroy();
		hopCoin = null;
		if (hopGap) hopGap.flags = hopGapWas;
		if (!hopHall) return;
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
		if (hopBig) hopBig.target = self;
	}

	// they stand outside, and there are always enough of them
	private void DracoCrowd()
	{
		if (hopSceneTic % 18 || SwarmCount() >= 14) return;
		Array<WhCab> ok;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.pressed <= 0 && !c.broken && c.pos.x > 2200 && c.pos.x < 2480 && c.pos.y > 850 && c.pos.y < 1560) ok.Push(c);
		}
		if (ok.Size() == 0) return;
		static const class<Actor> who[] = { "Zombieman", "DoomImp", "Demon", "ShotgunGuy", "DoomImp", "Demon" };
		let c = ok[random[Hall](0, ok.Size() - 1)];
		c.Show(WhCab.GLASS_Hall);
		GleanCrawler.Begin(c, who[random[Hall](0, 5)]);
	}

	// the slot, out in the world
	private Vector3 SlotAt() { return (hopHall.draco.pos.xy + AngleToVector(hopHall.draco.angle, 21), 18); }

	private void CoinFall(double x, double y)
	{
		Vector3 at = (hopHall.draco.pos.xy + AngleToVector(hopHall.draco.angle, x) + AngleToVector(hopHall.draco.angle + 90, y), 230);
		hopCoin = WhCoin(Spawn("WhCoin", at, NO_REPLACE));
		hopCoin.vel = (frandom[Hall](-0.4, 0.4), frandom[Hall](-0.4, 0.4), -1);
		hopCoin.spin = 21;
		hopCoin.home = at.xy;
		hopCoin.angle = frandom[Hall](0, 360);
		A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE);
	}

	// You walk over it, and it is what you hold: a weapon like any other, with one shot. You throw it (and fetch it), or you
	// stand before the slot and press. true = it is in
	const PUT_WAIT = 12;			// the coin is at the slot, and waits for the other one to have said its piece
	Weapon hopGunWas;
	int hopToss;					// when it was flicked into the air
	bool hopPutAsk, hopCoinWas;
	clearscope bool AtSlot() const { return hopHall && hopHall.draco && Distance2D(hopHall.draco) < 92 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < 50; }
	private bool CoinDeal(int slow, bool may)
	{
		if (hopCoin && !hopCoinHeld && hopPut == 0 && (hopCoin.how == 2 || hopCoin.since > (hopCoin.by ? 24 : 40) && (hopCoin.how > 0 || hopCoin.by && hopCoin.pos.z < pos.z + 60)) && Distance2D(hopCoin) < 42)
		{
			hopCoinHeld = true;
			hopCoinTic = Level.maptime;
			hopToss = 0;
			hopCoin.Destroy();
			hopCoin = null;
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			if (!(player.ReadyWeapon is "GleanCoinHand")) hopGunWas = player.ReadyWeapon;
			if (!FindInventory("GleanCoinHand")) GiveInventory("GleanCoinHand", 1);
			SetInventory("GleanCoinShot", 1);
			player.PendingWeapon = Weapon(FindInventory("GleanCoinHand"));
		}
		if (hopPutAsk && hopCoinHeld && AtSlot())
		{
			hopPut = 1;				// (your gun stays down until it is in: this you want to see)
			CoinGone();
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
		A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		return true;
	}

	// your hand is empty: the gun comes back
	void CoinGone()
	{
		hopCoinHeld = false;
		SetInventory("GleanCoinShot", 0);
		if (hopPut > 0)
		{
			hopCoinTic = Level.maptime;
			if (player.ReadyWeapon is "GleanCoinHand") player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Put"));
			return;
		}
		if (player.ReadyWeapon is "GleanCoinHand" || player.PendingWeapon is "GleanCoinHand") player.PendingWeapon = hopGunWas ? hopGunWas : Weapon(FindInventory("Pistol"));
	}

	// it flies, it rings on whatever it hits, and it lies there until you come for it
	void CoinThrow()
	{
		if (!hopCoinHeld || health <= 0) return;
		CoinGone();
		hopCoinTic = Level.maptime;
		hopCoin = WhCoin(Spawn("WhCoin", pos + (AngleToVector(angle, 26), 34), NO_REPLACE));
		hopCoin.by = self;
		hopCoin.okay = pos.xy;
		hopCoin.home = pos.xy;
		hopCoin.vel = (AngleToVector(angle, 15) + vel.xy * 0.6, 4.4);
		hopCoin.spin = 33;
		hopCoin.angle = angle;
		hopStageTic = min(hopStageTic, 120);		// it is patient while you play
		A_StartSound("glean/coinflick", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
	}

	// what the buttons do while you hold it
	private void CoinButtons()
	{
		if (!hopCoinHeld)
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

	// a number, on every machine there is. true = it has just changed
	private bool CountDown(int every)
	{
		if (++hopCountTic < every) return false;
		hopCountTic = 0;
		CountSet(hopCount - 1);
		return true;
	}

	private void CountSet(int n)
	{
		hopCount = n;
		hopCountTic = 0;
		Pane(PANE_Count, max(n, 0));
		A_StartSound("glean/count", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7 + 0.035 * max(n, 0));
		A_QuakeEx(n == 9 ? 3 : 1, n == 9 ? 3 : 1, 1, 8, 0, 64, "", QF_SCALEDOWN);
		// they pull at what stands in their way
		for (int i = 0; i < hopHall.gate.Size(); i++)
		{
			let c = hopHall.gate[i];
			c.pressed = 26;
			c.SetOrigin(c.pos + (3, i ? 5 : -5, 0), true);
			c.A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.8, 1.4);
		}
		if (n < 0) GapOpen();
	}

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
					a.vel.xy = AngleToVector(a.AngleTo(self), 13);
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
		if (hopScene != SCENE_Draco || hopStage < STAGE_One) return base * bad;
		if (hopStage == STAGE_One) return t < 24 ? base + (1.1 - base) * t / 24. : 1.1;
		if (hopStage == STAGE_Two) return 1.1 + 0.4 * sin(180 * clamp(t / 60., 0, 1));
		if (hopStage >= STAGE_Three) return hopStage == STAGE_Three ? 1.1 + 1.1 * clamp(t / 60., 0, 1) : 2.2;
		return 1.1;
	}

	// how hard it is beating in him, 0 to 1
	static const int Strokes[] = { 0, 17, 31, 42, 51, 58, 64, 69 };
	clearscope double Jolted(double frac) const
	{
		if (hopScene != SCENE_Draco) return 0;
		double t = hopStageTic + frac;
		if (hopStage == STAGE_Shock) return t < 20 ? 0 : clamp((t - 20) / 3, 0, 1) * clamp((62 - t) / 22, 0, 1);
		if (hopStage == STAGE_Nearly) return t < 20 ? 0 : clamp((t - 20) / 3, 0, 1) * clamp((158 - t) / 14, 0, 1) * (t > 40 && int(t / 3) % 7 == 0 ? 0.7 : 1);
		if (hopStage != STAGE_In || t < SURGE_AT) return 0;
		double life = t - SURGE_AT, kick = 0;
		for (int i = 0; i < 8; i++)
		{
			double since = life - Strokes[i];
			if (since >= 0) kick = max(kick, since < 2 ? since / 2 : max(0, 1 - (since - 2) / 13));
		}
		return max(kick, clamp((life - 40) / 34, 0, 1));
	}

	// it goes through you. Nothing of it shows on your glass: that power isn't yours yet. But the light beats with you
	private void Shock(double hard)
	{
		A_QuakeEx(2 + 3 * hard, 2 + 3 * hard, 2 + 3 * hard, 12, 0, 64, "", QF_SCALEDOWN);
		A_SetBlend(0xffe2b4, 0.10 + 0.22 * hard, 14);
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffdc96;
		p.startalpha = 1;
		for (int i = 0; i < 10 + int(14 * hard); i++)
		{
			p.pos = SlotAt();
			p.vel = (AngleToVector(hopHall.draco.angle + frandom[HallFx](-70, 70), frandom[HallFx](0.8, 3.4)), frandom[HallFx](-0.5, 3));
			p.accel = (0, 0, -0.16);
			p.lifetime = random[HallFx](10, 28);
			p.size = frandom[HallFx](1, 2.6);
			p.sizestep = -p.size / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	private void DracoThink()
	{
		int t = ++hopStageTic;
		HallSteps();
		if (hopStage >= STAGE_Sheet) DracoCrowd();
		else if (hopFight > 0) DracoCrowd();
		bool late = hopStage == STAGE_One || hopStage == STAGE_Two || hopStage == STAGE_Three;
		switch (hopStage)
		{
		case STAGE_See:
			// the light, the dust, and nobody comes after you
			if (t > 60 && Distance2D(hopHall.draco) < 130 || t > 700) Stage(STAGE_Sheet);
			break;
		case STAGE_Sheet:
			if (t == 1) A_StartSound("glean/sheet", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			if (t <= 46)
			{
				// it slides off to one side
				double k = (t / 46.) ** 2;
				hopHall.cloth.SetOrigin(hopHall.draco.pos + (AngleToVector(hopHall.draco.angle + 90, 40 * k), -76 * k), true);
				hopHall.cloth.roll = 34 * k;
				if (t % 3 == 0) GleanArcade.Bits(hopHall.cloth.pos + (0, 0, 64), 0, 1, 1, 10, 10, 1);
			}
			if (t == 74 || t == 92) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.7);
			if (t == 116) A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
			if (t > 116 && t < 144 && t % 3 == 0) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.9 + 0.01 * (t - 116));
			if (hopMet && t >= 170)
			{
				// you have been here before: it has nothing to add
				CountSet(6);
				Stage(STAGE_One);
			}
			else if (t >= 256) Stage(STAGE_Ask);
			break;
		case STAGE_Ask:
			if (hopStageBeat == 0 && t > 24) Line_(SAY_TurnedOn);
			else if (hopStageBeat == 1 && Quiet(140)) Line_(SAY_Fine);
			else if (hopStageBeat == 2 && Quiet(70)) Line_(SAY_Everyone);
			else if (hopStageBeat == 3 && Quiet(70))
			{
				Stage(STAGE_Count);
				CountSet(9);
			}
			break;
		case STAGE_Count:
			// it waits for what it has to say, but not for you
			if (hopStageBeat == 0 && t > 16) Line_(SAY_Nine);
			else if (hopStageBeat == 1 && Quiet(12) && CountDown(COUNT_EVERY) && hopCount == 7) Line_(SAY_Coins);
			else if (hopStageBeat == 2 && Quiet(70)) Line_(SAY_Kind);
			else if (hopStageBeat == 3 && Quiet(35))
			{
				Line_(SAY_Laugh);
				A_StartSound("glean/halllaugh", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE);
			}
			else if (hopStageBeat == 4 && ++hopBeatWait > 88)
			{
				CountSet(6);
				Stage(STAGE_One);
			}
			break;
		case STAGE_One:
			hopMet = true;
			if (t == 30) CoinFall(64, 16);
			if (hopStageBeat == 0 && hopCoin && hopCoin.how == 0 && hopCoin.vel.z > 0)
			{
				// clink. It stops dead
				SayStop();
				A_StopSound(CHAN_7);
				hopStageBeat = 1;
				hopBeatWait = 0;
				Pane(PANE_Count, 6);
			}
			if (hopStageBeat == 1 && ++hopBeatWait > (hopCoinHeld || hopPut > 0 ? 24 : 175)) Line_(SAY_Where);
			if (CoinDeal(16, hopStageBeat == 2 && Quiet(24))) Stage(STAGE_Shock);
			break;
		case STAGE_Shock:
			if (t == 20)
			{
				A_StartSound("glean/jolt1", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
				Shock(0.4);
			}
			if (hopStageBeat == 0 && t == 125)
			{
				CountSet(5);
				Line_(SAY_Ha);
			}
			if (hopStageBeat == 1 && Quiet(70)) Stage(STAGE_Two);
			break;
		case STAGE_Two:
			if (t == 30) CoinFall(58, -34);
			if (hopStageBeat == 0 && t == 74) Line_(SAY_Who);
			if (CoinDeal(16, hopStageBeat == 1 && Quiet(24))) Stage(STAGE_Nearly);
			break;
		case STAGE_Nearly:
			if (t == 20 || t == 31)
			{
				if (t == 20) A_StartSound("glean/jolt2", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
				Shock(t == 20 ? 0.6 : 0.8);
				Pane(PANE_Face);
			}
			if (t == 160)
			{
				A_StartSound("glean/unplug", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE);
				CountSet(4);
			}
			if (t == 190) Stage(STAGE_Three);
			break;
		case STAGE_Three:
			if (t == 56) CoinFall(44, 0);
			if (hopStageBeat == 0 && t == 96) Line_(SAY_Stop);
			if ((hopCoinHeld || hopPut > 0) && hopStageBeat == 1 && Quiet(12)) Line_(SAY_Slot);
			if (hopPut == PUT_WAIT + 1) Pane(PANE_Off);		// nothing counts any more
			if (hopPut == PUT_WAIT + 14) Say(SAY_Dont, true);
			if (CoinDeal(105, hopStageBeat == 2 && Quiet(60))) Stage(STAGE_In);
			break;
		case STAGE_In:
			SurgeThink(t - SURGE_AT);
			break;
		}
		// there is time to fetch it, but not for ever
		if (late && hopPut == 0 && !hopCoinHeld && t > 420 && Quiet(0) && hopCount >= 0) CountDown(COUNT_SLOW);
		if (hopCount < 0 && hopDoomed && late && hopSceneTic % 35 == 0 && health > 0) DamageMobj(null, null, 40, 'Melee');		// they have you
	}

	// nothing happens. Then his heart turns over
	private void SurgeThink(int t)
	{
		if (t == 0) A_StartSound("glean/surge", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		for (int i = 0; i < 8; i++) if (t == Strokes[i]) Shock(0.3 + 0.09 * i);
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
		if (hopStageBeat == 3 && hopSaying && hopSaying.tic == hopSaying.at[2] - 10)
		{
			GapOpen();
			hopDoomed = false;
		}
		if (hopStageBeat == 3 && (!hopSaying || hopSaying.tic > hopSaying.at[2] + 14)) RewindStart();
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
		double w = swing ? mo.hopCoinHeld ? clamp(mo.hopSwing + frac, 0, 5) / 5 : 1 + clamp(since / 4, 0, 1) : 0;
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
		if (mo.hopCoinHeld)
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
class GleanCoinShot : Ammo { Default { Inventory.MaxAmount 1; Inventory.Amount 1; Ammo.BackpackAmount 0; Ammo.BackpackMaxAmount 1; +INVENTORY.IGNORESKILL } }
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
	action void A_CoinThrow() { let mo = DoomPlayer(self); if (mo) mo.CoinThrow(); }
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
		TNT1 A 9 A_CoinThrow;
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

	// three by five, for a long word: C E I N O T U ? S R
	static void Small(Canvas c, String text, double cx, int top, Color tint)
	{
		static const int looks[] = { 0x7927, 0x79A7, 0x7497, 0x6B6D, 0x7B6F, 0x7492, 0x5B6F, 0x6282, 0x388E, 0x6BAD };
		String letters = "CEINOTU?SR";
		int x = int(cx - text.Length() * 2);
		for (int i = 0; i < int(text.Length()); i++, x += 4)
		{
			int at = letters.IndexOf(text.Mid(i, 1));
			if (at < 0) continue;
			for (int k = 0; k < 15; k++) if (looks[at] >> (14 - k) & 1) c.Clear(x + k % 3, top + k / 3, x + k % 3 + 1, top + k / 3 + 1, tint | 0xff000000);
		}
	}

	// its lines, a brighter one that rolls through, a window that shines in it, and the black around it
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
		case DoomPlayer.PANE_Count:
			Word(c, String.Format("%d", mo.hopPaneN), 24, t < 3 ? 4 : 8, t < 3 ? 5 : 4, t < 3 ? Color(255, 255, 255) : red);
			break;
		case DoomPlayer.PANE_Face:
			{
				Color h = GleanArcade.Hue(Level.maptime / 4), g = GleanArcade.Hue(Level.maptime / 4 + 2);
				c.Clear(0, 0, SIDE, SIDE, h);
				for (int i = 0; i < 5; i++) c.Dim(g, 1, (i * 12 + t) % 60 - 12, 0, 6, SIDE);
				let f = Tex(t < 24 ? "STFOUCH0" : "STFGOD0");
				if (f.IsValid()) c.DrawTexture(f, false, 12, 9, DTA_TopLeft, true);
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

	// the level that you have come from, and your little marine in it
	private static void Desk(DoomPlayer mo, bool leaves)
	{
		let c = TexMan.GetCanvas("GNDESK");
		if (!c) return;
		c.Clear(0, 0, 96, 72, 0xff060608);
		if (mo.hopDesk == 0 && !leaves)
		{
			Tube(c, 96, 72, 6, false);		// off
			return;
		}
		let room = Tex("GNCAM");
		if (room.IsValid()) for (int i = 0; i < 2; i++) c.DrawTexture(room, false, 6, 6, DTA_TopLeft, true, DTA_DestWidthF, 84., DTA_DestHeightF, 60., DTA_Alpha, i ? 0.5 : 1., DTA_LegacyRenderStyle, i ? STYLE_Add : STYLE_Normal);
		if (mo.hopDesk == 0) return;
		int t = Level.maptime - mo.hopDeskTic;
		static const String view[] = { "1", "2A8", "3A7", "4A6", "5", "4A6", "3A7", "2A8" };
		bool walks = mo.vel.xy.Length() > 0.6, flip = false;
		double x = 64, foot = 84, tall = 50;		// on a picture of 128 by 96
		int side = 4;
		if (mo.hopDesk == 1)
		{
			// he stands the way you stand, and goes where you go
			side = int(floor(-mo.angle / 45 + 4.5 + 16)) % 8;
			x += clamp(-mo.pos.y * 0.16, -34, 34);
			foot -= clamp((mo.pos.x - 2500) * 0.05, -8, 10);
			tall = 50 * (foot - 44) / 40;
		}
		else if (mo.hopDesk == 2)
		{
			side = t < 14 ? 4 : t < 22 ? 3 : t < 30 ? 2 : t < 38 ? 1 : 0;
			walks = false;
			// nearer, until he fills it
			double k = clamp((t - 60) / 50., 0, 1);
			tall = 50 + 34 * k * k * (3 - 2 * k);
			foot = 84 + 26 * k;
		}
		else
		{
			side = 0;
			walks = t < 90;
			tall = max(30, 84 - t * 0.6);
			foot = max(70, 110 - t * 0.45);
		}
		String f = walks ? String.Format("%c", 65 + Level.maptime / 4 % 4) : "A";
		flip = side > 4;
		String v = view[side];
		String called = "PLAY"..f..v.Left(1);
		if (v.Length() > 1) called = String.Format("PLAY%s%s%s%s", f, v.Left(1), f, v.Mid(2));
		let man = Tex(called);
		if (man.IsValid())
		{
			Vector2 s = TexMan.GetScaledSize(man);
			double k = tall / 56 * 0.66;
			c.DrawTexture(man, false, 6 + x * 0.66 - s.x * k / 2, 6 + foot * 0.63 - s.y * k, DTA_TopLeft, true, DTA_DestWidthF, s.x * k, DTA_DestHeightF, s.y * k, DTA_FlipX, flip);
		}
		Tube(c, 96, 72, 6);
	}

	// dark like all of them. But it asks
	private static void Draco(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNDRACO");
		if (!c) return;
		int t = mo.hopStageTic, st = mo.hopScene == DoomPlayer.SCENE_Rewind ? 99 : mo.hopScene == DoomPlayer.SCENE_Draco ? mo.hopStage : 0;
		bool on = st > DoomPlayer.STAGE_Sheet || st == DoomPlayer.STAGE_Sheet && (t > 74 && t < 80 || t > 92 && t < 97 || t > 110);
		c.Clear(0, 0, SIDE, SIDE, on ? 0xff0a0a18 : 0xff060508);
		if (!on)
		{
			Tube(c, SIDE, SIDE, EDGE, false);
			return;
		}
		if (st == DoomPlayer.STAGE_Sheet && t < 116)
		{
			// it wakes up
			for (int i = 0; i < 30; i++)
			{
				int x = random[PaneUi](4, 40), y = random[PaneUi](4, 43), g = random[PaneUi](60, 220);
				c.Clear(x, y, x + random[PaneUi](1, 6), y + 1, Color(255, g, g, g));
			}
			Tube(c, SIDE, SIDE, EDGE);
			return;
		}
		if (st >= DoomPlayer.STAGE_In && t > DoomPlayer.SURGE_AT) for (int r = 0; r < 7; r++)
		{
			// its answer
			Color g = GleanArcade.Hue(Level.maptime / 3 + r);
			c.Clear(3 + r * 3, 3 + r * 3, 45 - r * 3, 45 - r * 3, Color(255, g.r, g.g, g.b));
		}
		Color gold = Color(255, 214, 110);
		int shown = st == DoomPlayer.STAGE_Sheet ? (t - 116) / 3 : 9;
		bool coin = st == DoomPlayer.STAGE_Ask && t / 18 % 2 || st >= DoomPlayer.STAGE_One && st < DoomPlayer.STAGE_In && t / 14 % 2, number = st == DoomPlayer.STAGE_Count;
		String ask = "CONTINUE?";
		Small(c, ask.Left(min(shown, 9)), 24.5 - (9 - min(shown, 9)) * 2, number || st >= DoomPlayer.STAGE_Ask && st < DoomPlayer.STAGE_In ? 16 : 21, gold);
		if (coin)
		{
			Small(c, "INSERT", 24.5, 27, Color(255, 246, 214));
			Small(c, "COIN", 24.5, 34, Color(255, 246, 214));
		}
		if (number) Word(c, String.Format("%d", max(mo.hopCount, 0)), 24.5, 23, 3, Color(255, 246, 214));
		Tube(c, SIDE, SIDE, EDGE);
	}
}
