// Gyro Lean: "CONTINUE?" One machine, alone in a corner that somebody has blocked. Another light falls on it than on all the
// rest. You have no coin; whoever that light belongs to has three.

extend class DoomPlayer
{
	native static void SecondRun(int which);	// level one from the start: 2 = with everything you can do, 3 = the way back
	native static void HallGo(String where = "GLWH");
	native static clearscope Vector3 OnScreen(Vector3 p);	// x, y: -1 to 1, z: how deep
	native static clearscope void CanvasGame(int which = 0);		// CONFRONT (0) or CYBERTRON (1) has just been painted
	native static double, double, double, double, int TwinHands();
	native static void TwinOver();
	native static clearscope double, double TwinPeek();
	native static void LookFree(bool on);		// for the room editor: Doom has no up and down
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
	int hopTick;					// tic at which it may try again
	double hopRock;					// how far the box leans, in degrees
	int hopRocked;
	int hopLash;					// its cord, like a tail
	int hopOut;						// tic at which she left the glass
	double hopKnight, hopKnightStep;	// how far he has come into the light, 0 to 1; and his steps

	void DracoClear()
	{
		hopStage = hopStageTic = hopStageBeat = hopPut = 0;
		hopFlash = hopWake = hopRock = 0;
		hopCatch = hopTick = hopRocked = hopLash = hopOut = hopCoinDown = hopCaught = 0;
		hopKnight = hopKnightStep = 0;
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
		hopHall.draco.frame = 0;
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
		for (int i = 0; i < hopHall.gate.Size(); i++) hopHall.gate[i].SetOrigin(hopHall.gate[i].home, false);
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
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		Array<Actor> gone;
		while (m = Inventory(it.Next())) if (m.owner) gone.Push(m.owner);
		let ti = ThinkerIterator.Create("GleanCrawler");
		Actor c;
		while (c = Actor(ti.Next())) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			if (gone[i].bIsMonster) { GleanFlees.On(gone[i], self); continue; }
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
		hopBig = null;
	}

	// Two of three are in. He has shouted, and that didn't help: now he throws whatever he has left, out of every glass there is
	// in the long way behind you, and out of the hall behind that. It is a lot, and there is nothing behind it
	const SPILL_AT = 196;
	const POUR_MOST = 16;			// so many at once
	int hopPourNext;
	// all of them come down the long way, so that is where you look
	private bool PoursFrom(WhCab c) const { return c && !c.broken && c.pitch == 0 && c.pos.z < 1 && c.pos.y > 300 && c.pos.x > GleanHall.MOUTH_X + 20 && c.pos.x < 2400; }
	private void Pour()
	{
		int t = hopStage == STAGE_In ? 999 : hopStageTic - SPILL_AT;
		if (t == 1)
		{
			Laugh("glean/panic", 62);
			A_QuakeEx(4, 4, 4, 30, 0, 64, "", QF_SCALEDOWN);
			if (hopGap) hopGap.flags &= ~Line.ML_BLOCKMONSTERS;
			for (int i = 0; i < hopHall.front.Size(); i++) if (PoursFrom(hopHall.front[i]))
			{
				hopHall.front[i].Show(WhCab.GLASS_Hall);
				hopHall.front[i].pressed = 30 + random[Hall](0, 40);
			}
		}
		// one, and another, and soon there is no counting them. It doesn't help him: see Pulse
		if (t < 18 || Level.maptime < hopPourNext || SwarmCount() >= POUR_MOST) return;
		hopPourNext = Level.maptime + max(7, 24 - (t - 18) / 8);
		Array<WhCab> ok;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (!PoursFrom(c) || Distance2D(c) < 160 || c.pressed > 0 && t > 80) continue;
			ok.Push(c);
			if (c.pos.x < 2100) ok.Push(c);		// sooner where you can see it
		}
		if (ok.Size() == 0) return;
		let c = ok[random[Hall](0, ok.Size() - 1)];
		c.Show(WhCab.GLASS_Hall);
		static const class<Actor> who[] = { "Zombieman", "DoomImp", "ShotgunGuy", "DoomImp", "Demon", "LostSoul", "Demon", "ShotgunGuy" };
		GleanCrawler.Begin(c, who[random[Hall](0, 7)]);
	}

	// they come again when it is loud in here, right outside the gap; or when you go back to look for them
	private void DracoCrowd()
	{
		// with the third coin in it is quiet, for as long as nothing happens. And then he sends whoever he can
		if (hopStage == STAGE_In)
		{
			if (!hopOut && hopStageTic > SURGE_AT + 6 && hopStageTic % 11 == 0) Pour();
			return;
		}
		bool pours = hopStage == STAGE_Two && hopStageTic > SPILL_AT && hopPut <= PUT_WAIT;
		if (pours)
		{
			Pour();
			return;
		}
		if (hopSceneTic % 14 || SwarmCount() >= 12 || pos.x < 2190) return;
		Array<WhCab> ok;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.pressed > 0 || c.broken) continue;
			if (c.pos.x > 2200) ok.Push(c);
		}
		if (ok.Size() == 0) return;
		static const class<Actor> who[] = { "Zombieman", "DoomImp", "Demon", "ShotgunGuy", "DoomImp", "Demon" };
		let c = ok[random[Hall](0, ok.Size() - 1)];
		c.Show(WhCab.GLASS_Hall);
		GleanCrawler.Begin(c, who[random[Hall](0, 5)]);
	}

	// the slot, out in the world
	private Vector3 SlotAt(double off = 0) { double a = hopHall.draco.angle; return ((GleanHall.DRACO_X, GleanHall.DRACO_Y) + AngleToVector(a, 12.2 + off) + AngleToVector(a - 90, 3.3), 15.7); }

	private void CoinFall(double x, double y)
	{
		Vector3 at = (hopHall.draco.pos.xy + AngleToVector(hopHall.draco.angle, x) + AngleToVector(hopHall.draco.angle + 90, y), 230);
		hopCoin = WhCoin(Spawn("WhCoin", at, NO_REPLACE));
		hopCoin.vel = (frandom[Hall](-0.4, 0.4), frandom[Hall](-0.4, 0.4), -1);
		hopCoin.spin = 21;
		hopCoin.home = at.xy;
		hopCoin.angle = frandom[Hall](0, 360);
		hopCoins.Push(hopCoin);
		A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE, 0.9 + 0.12 * (hopCoins.Size() + (hopStage == STAGE_One)));
	}

	// You walk over them, and they are what you hold: a weapon like any other, with as many shots. You throw it (and fetch it), or you
	// stand before the slot and press. true = it is in
	const PUT_WAIT = 16;			// the coin is at the slot, and waits for the other one to have said its piece
	Weapon hopGunWas;
	int hopToss;					// when it was flicked into the air
	bool hopPutAsk, hopCoinWas;
	// thrown at it, it finds its way by itself
	clearscope bool AimsSlot() const { return hopHall && hopHall.draco && Distance2D(hopHall.draco) < 330 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < max(7, atan2(26, Distance2D(hopHall.draco))); }
	private bool Wants() const { return hopStage == STAGE_Insert && hopCoins.Size() == 0 || hopStage == STAGE_One && hopStageTic > 40 || hopStage == STAGE_Two && hopStageTic > 40; }
	clearscope bool AtSlot() const { return hopHall && hopHall.draco && Distance2D(hopHall.draco) < 92 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < 50; }
	// When you stand right under the light you don't see it fall. So it falls past your eyes: in at the top of the screen, and into your hand
	const DROP_LONG = 17;
	int hopCoinDown, hopCaught;
	private void CoinHeld()
	{
		if (!(player.ReadyWeapon is "GleanCoinHand")) hopGunWas = player.ReadyWeapon;
		if (!FindInventory("GleanCoinHand")) GiveInventory("GleanCoinHand", 1);
		SetInventory("GleanCoinShot", hopPurse);
		if (hopPut == 0) player.PendingWeapon = Weapon(FindInventory("GleanCoinHand"));
	}
	private void CoinDrops()
	{
		if (hopCoinDown > 0)
		{
			if (Level.maptime - hopCoinDown < DROP_LONG) return;
			hopCoinDown = 0;
			hopCaught = Level.maptime;
			hopPurse++;
			hopToss = 0;
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.94 + 0.06 * hopPurse);
			CoinHeld();
			return;
		}
		for (int i = 0; i < hopCoins.Size(); i++)
		{
			let c = hopCoins[i];
			if (!c || c.by || c.how != 0 || c.vel.z > 0 || Distance2D(c) > 46 || c.pos.z > player.viewz + 62 || c.pos.z < player.viewz - 10) continue;
			if (hopCoin == c) hopCoin = null;
			c.Destroy();
			hopCoins.Delete(i);
			hopCoinDown = Level.maptime;
			// (what you hold has to be out of the way until it is there)
			CoinHeld();
			return;
		}
	}
	ui static void DrawDrop(DoomPlayer mo, double frac)
	{
		// (it is there before what you held is away: it waits)
		bool waits = mo.hopCoinDown <= 0 && mo.hopCaught > 0 && Level.maptime - mo.hopCaught < 40 && mo.hopPurse > 0 && !(mo.player.ReadyWeapon is "GleanCoinHand");
		if (mo.hopCoinDown <= 0 && !waits) return;
		double t = waits ? DROP_LONG : Level.maptime - mo.hopCoinDown + frac, q = clamp(t / DROP_LONG, 0, 1);
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		double x = p.wide * 0.5, y = -34 + 180 * (0.25 * q + 0.75 * q * q);
		// the light it comes from: it is above you
		if (!waits) for (int i = 0; i < 14; i++)
		{
			double wide = 13 + 34 * i / 14., deep = 200 * (1 - i / 17.);
			Screen.Dim(0xffdf90, 0.030 * sin(180 * min(1, q * 0.8 + 0.12)), int(p.ox + (x - wide) * p.k), int(p.oy), int(2 * wide * p.k), int(deep * p.k));
		}
		// and what it leaves behind it in the air
		if (!waits) for (int i = 0; i < 16; i++)
		{
			double far = y - 6 - i * (3 + 7 * q), aside = (GleanPage.Dice(i, mo.hopCoinDown % 97) - 0.5) * (14 + i);
			if (far < 0) continue;
			double k = (i < 5 ? 2 : 1) * p.k;
			Screen.Dim(i < 4 ? 0xfffbe0 : 0xffd050, 0.9 - i * 0.05, int(p.ox + (x + aside) * p.k), int(p.oy + far * p.k), int(k), int(k * 2));
		}
		double caught = Level.maptime - mo.hopCaught + frac;
		if (waits) y += 17 * exp(-caught / 6) * sin(caught * 24 + 14);
		double turn = waits ? 0 : (DROP_LONG - t) * 47, nx = waits ? 0.1 : 0.25 * sin(t * 21), nod = sin(turn) + 0.16, nz = max(0.05, abs(cos(turn))), l = sqrt(nx * nx + nod * nod + nz * nz);
		DrawCoin(p.ox + x * p.k, p.oy + y * p.k, p.k * 0.5, 41 * (1.25 - 0.25 * q), nx / l, nod / l, nz / l, 0, p.time, true);
	}
	private bool CoinDeal(int slow, bool may)
	{
		CoinDrops();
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
			CoinHeld();
		}
		// You may take a gun again: the coin is in your pocket. Before the machine it is out again by itself; and nothing goes
		// in there that you have not seen in your hand
		bool close = Wants() && Distance2D(hopHall.draco) < 170 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < 60;
		if (hopPurse > 0 && hopPut == 0 && !(player.ReadyWeapon is "GleanCoinHand") && !(player.PendingWeapon is "GleanCoinHand") && (hopPutAsk || close && !hopCoinNear))
		{
			if (player.ReadyWeapon) hopGunWas = player.ReadyWeapon;
			player.PendingWeapon = Weapon(FindInventory("GleanCoinHand"));
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE, 1.1);
		}
		hopCoinNear = close;
		if (hopPutAsk && hopPurse > 0 && hopPut == 0)
		{
			let psp = player.FindPSprite(PSP_WEAPON);
			if (!(player.ReadyWeapon is "GleanCoinHand") || !(player.PendingWeapon == WP_NOCHANGE) || !psp || psp.y > 46) return false;		// (it is on its way up, and then it goes in)

			hopPut = 1;				// (what you hold stays down until it is in: this you want to see)
			hopPurse--;
			hopCoinTic = Level.maptime;
			SetInventory("GleanCoinShot", hopPurse);
			if (player.ReadyWeapon is "GleanCoinHand") player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Put"));
			hopCoin = WhCoin(Spawn("WhCoin", (pos.xy + AngleToVector(angle, 17), player.viewz - 7), NO_REPLACE));
			hopCoin.how = 3;
			hopCoin.angle = angle;
			hopCoin.roll = 90;
			hopCoinFrom = hopCoin.pos;
			A_StartSound("glean/coinflick", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 0.8);
		}
		hopPutAsk = false;
		if (hopPut == 0) return false;
		// at arm's length, so that you see where it goes
		if (Distance2D(hopHall.draco) < 58) vel.xy += AngleToVector(hopHall.draco.AngleTo(self), 0.45);
		// It leaves your hand, floats over, and turns its edge to the slot. There it hangs (and with the last one, for as long as he
		// can bear it). Then it touches the metal, half of it is in, and gone; and you hear where it goes
		int hang = slow > 40 ? slow - 40 : 0, t = hopPut <= PUT_WAIT ? hopPut : max(PUT_WAIT, hopPut - hang);
		Vector3 near_ = SlotAt(9), touch = SlotAt(2.5), half = SlotAt(0.4), inside = SlotAt(-4);
		if (hopCoin)
		{
			Vector3 to;
			double turned = 1, size = 0.42;
			if (t <= PUT_WAIT)
			{
				double k = t / double(PUT_WAIT), e = k * k * (3 - 2 * k);
				to = hopCoinFrom + (near_ - hopCoinFrom) * e;
				to.z += sin(180 * e) * 7 + (k >= 1 ? 0.5 * sin(hopPut * 9) : 0);
				turned = clamp(e * 1.25 - 0.25, 0, 1);
				size = 0.8 - 0.38 * e;
				if (hopPut > PUT_WAIT) to += (AngleToVector(hopHall.draco.angle + 90, sin(hopPut * 97) * 0.35), sin(hopPut * 131) * 0.35);		// it trembles
			}
			else if (t <= PUT_WAIT + 5) to = near_ + (touch - near_) * ((t - PUT_WAIT) / 5.) ** 2;
			else if (t <= PUT_WAIT + 11) to = touch + (half - touch) * ((t - PUT_WAIT - 5) / 6.);
			else if (t <= PUT_WAIT + 17) to = half;
			else to = half + (inside - half) * clamp((t - PUT_WAIT - 17) / 3., 0, 1);
			hopCoin.SetOrigin(to, true);
			// it spins, and the last of its turns ends edge on
			hopCoin.angle = hopHall.draco.angle + (1 - turned) * 540;
			hopCoin.roll = 90;
			hopCoin.pitch = t > PUT_WAIT + 5 ? 0 : hopPut * 6 * (1 - turned);
			hopCoin.scale = (size, size);
			if (hopPut % 2 == 0 && t < PUT_WAIT + 5) GleanArcade.Bits(to, 1, 0.4, 0.6, 2, 9, 1);
		}
		if (hopPut == PUT_WAIT && !may) { hopCoin.AddZ(0.5 * sin(Level.maptime * 9)); return false; }
		if (t == PUT_WAIT + 5 && hopPut > PUT_WAIT) hopHall.draco.A_StartSound("glean/slotclick", CHAN_AUTO, CHANF_DEFAULT, 1, 0.4);
		if (t == PUT_WAIT + 17) hopHall.draco.A_StartSound("glean/slotpush", CHAN_AUTO, CHANF_DEFAULT, 1, 0.4);
		if (t == PUT_WAIT + 21)
		{
			hopHall.draco.A_StartSound("glean/slotroll", CHAN_AUTO, CHANF_DEFAULT, 1, 0.4);
			if (hopCoin) hopCoin.Destroy();
			hopCoin = null;
		}
		hopPut++;
		if (t < PUT_WAIT + 21 + 36) return false;
		// it has landed. The little window knows
		GleanArcade.Bits(SlotAt(1.5), 9, 1.2, 1.6, 6, 16, 2);
		GleanArcade.Flare(SlotAt(6), 1, 60, 6);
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
		if (player.ReadyWeapon is "GleanCoinHand" || player.PendingWeapon is "GleanCoinHand") player.PendingWeapon = hopGunWas ? hopGunWas : Weapon(FindInventory(CountInv("Clip") > 0 ? "Pistol" : "Fist"));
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
		if (hopPut > 0) player.cmd.buttons &= ~(BT_ATTACK | BT_USE);
		else if (AtSlot() || fire && AimsSlot() && Wants())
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
	bool hopCoinNear;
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
		// and whoever is left comes, too
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		int n = 0;
		while (m = Inventory(it.Next())) if (m.owner && m.owner.health > 0 && m.owner != hopBig)
		{
			let a = m.owner;
			a.target = self;
			if (a.SeeSound && n++ < 4) a.A_StartSound(a.SeeSound, CHAN_VOICE);
		}
	}

	clearscope double StarLight() const { return Starred() + 0.9 * Jolted(0); }
	private clearscope double Starred() const
	{
		if (hopScene == SCENE_Rewind) return 1.6;
		if (!InHall() || hopTries <= 1 && hopScene != SCENE_Draco) return 0;		// (the first time there is nothing to see)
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
		for (int i = 0; i < hopHall.front.Size(); i++) if (hopHall.front[i].Distance2D(hopHall.draco) < 800 && random[HallFx](0, 9) < 5 * hard) hopHall.front[i].pressed = 20;
	}

	// ---- What is in there doesn't let anybody near it, or near you. Every beat of it is a wall that goes through the room: it throws them back to
	// where they came from, and most of them don't survive that. You don't have to do anything. Watch
	const PULSE_FAR = 760.;
	const PULSE_EVERY = 58;			// so many tics from one to the next, with two coins in it
	const PULSE_RISES = 30;			// ... and with three
	int hopPulse;
	private void PulseThink()
	{
		bool two = hopStage == STAGE_Two && hopStageTic > SPILL_AT + 30, three = hopStage == STAGE_In && hopStageTic >= SURGE_AT;
		if (!two && !three || Level.maptime < hopPulse) return;
		hopPulse = Level.maptime + (three ? PULSE_RISES : PULSE_EVERY);
		Pulse(three ? 1 : 0.6);
	}
	private void Pulse(double hard)
	{
		Vector2 from = hopHall.draco.pos.xy;
		Shock(0.35 + 0.4 * hard);
		Lash();
		hopHall.draco.A_StartSound("glean/pulse", CHAN_AUTO, CHANF_DEFAULT, min(1, 0.7 + 0.3 * hard), 0.3, frandom[HallFx](0.95, 1.05) + (hard < 1 ? 0.1 : 0));
		hopPulseTic = Level.maptime;
		hopPulseHard = hard;
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory i;
		Array<Actor> all;
		while (i = Inventory(it.Next())) if (i.owner && i.owner.health > 0 && i.owner != hopBig) all.Push(i.owner);
		int cries = 0;
		for (int k = 0; k < all.Size(); k++)
		{
			let m = all[k];
			Vector2 off = m.pos.xy - from;
			double d = max(1, off.Length());
			if (d > PULSE_FAR * max(1, hard)) continue;
			double near_ = clamp(1.25 - d / PULSE_FAR, 0.25, 1);
			m.vel.xy = off / d * (9 + 13 * hard) * near_;
			m.vel.z += 2 + 4 * near_ * hard;
			GleanArcade.Bits(m.pos + (0, 0, m.height * 0.5), 3, 4, 3, 8, 16, 4);
			if (cries++ < 3) m.A_StartSound(m.PainSound, CHAN_VOICE, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.1);
			m.DamageMobj(hopHall.draco, self, hard > 1.5 ? 4000 : int((34 + 46 * hard) * near_), 'Draco');
		}
		// and what they have thrown
		let ti = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		Array<Actor> gone;
		while (a = Actor(ti.Next())) if (a.bMissile && a.target && a.target != self && (a.pos.xy - from).Length() < PULSE_FAR) gone.Push(a);
		for (int k = 0; k < gone.Size(); k++)
		{
			GleanArcade.Bits(gone[k].pos, 3, 3, 2, 3, 14, 3);
			gone[k].Destroy();
		}
		// the wall itself: a ring over the floor, and one that stands in the air
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.lifetime = 26;
		p.fadestep = 1 / 26.;
		double fast = 20 + 9 * hard;
		for (int k = 0; k < 150; k++)
		{
			double way = k * 2.4 + frandom[HallFx](-1, 1);
			p.color1 = k % 4 ? (k % 2 ? 0xffc040 : 0xff9020) : 0xfff4c8;
			p.size = frandom[HallFx](4, 8) * (0.7 + 0.5 * hard);
			p.pos = (from + AngleToVector(way, 18), 3 + (k % 3) * (k % 3) * 9 + frandom[HallFx](0, 5));
			p.vel = (AngleToVector(way, fast * frandom[HallFx](0.97, 1.02)), 0);
			Level.SpawnParticle(p);
		}
	}
	int hopPulseTic;
	double hopPulseHard;

	// ---- And while she comes out of the glass he has nobody left but himself. You hear him before you see him: he comes round the corner, out of
	// the hall, and all the way down the aisle, against every beat of it. He has nearly got you when time stops
	const CYBER_X = 2320.;
	const CYBER_Y = 230.;
	const CYBER_WAITS = 1880.;		// no further than that until she is out
	private void CyberComes()
	{
		if (hopStage != STAGE_In || hopStageBeat < 2) return;
		if (!hopBig)
		{
			if (hopOut && hopStageTic > hopOut + 2) return;
			let m = Spawn("Cyberdemon", (CYBER_X, CYBER_Y, 0), NO_REPLACE);
			if (!m) return;
			m.ClearCounters();
			m.bNoInfighting = m.bInvulnerable = m.bNoPain = true;
			m.target = self;
			m.angle = 110;
			if (m.SeeState) m.SetState(m.SeeState);
			hopBig = m;
			m.A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, 0.2, 0.75);
			return;
		}
		// (he doesn't look for a way. He comes)
		double push = Level.maptime - hopPulseTic < 9 ? 7 * (1 - (Level.maptime - hopPulseTic) / 9.) : 0;
		Vector2 at = hopBig.pos.xy, corner = (GleanHall.GAP_X + 90, GleanHall.GAP_Y + 4), to = at.x > corner.x + 6 ? corner : (hopOut ? DRACO_NEAR : CYBER_WAITS, GleanHall.GAP_Y + 6), off = to - at;
		double left = off.Length() + (at.x > corner.x + 6 ? corner.x - DRACO_NEAR : 0);
		// (in time for it, wherever he is)
		double fast = hopOut ? clamp(left / max(12, 88 - (hopStageTic - hopOut)) + (push > 0 ? 1.5 : 0), 3, 11) : 5.6;
		if (off.Length() > fast) hopBig.SetOrigin((at + off.Unit() * fast + (at.x < corner.x ? push : 0, 0), 0), true);
		hopBig.vel = (0, 0, 0);
		hopBig.A_SetAngle(hopBig.angle + clamp(deltaangle(hopBig.angle, VectorAngle(off.x, off.y)), -8, 8), SPF_INTERPOLATE);
		if (hopStageTic % 15 == 0)
		{
			hopBig.A_StartSound("cyber/hoof", CHAN_BODY, CHANF_DEFAULT, 1, 0.25);
			A_QuakeEx(3, 3, 3, 9, 0, 64, "", QF_SCALEDOWN);
		}
		if (push > 5) GleanArcade.Bits(hopBig.pos + (-30, 0, 60), 6, 5, 5, 30, 18, 5);
	}
	const DRACO_NEAR = 1430.;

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
		RockThink();
		double j = c > 0 ? 0.25 + 2.6 * wild + 2 * Jolted(0) : 0;
		d.SetOrigin((GleanHall.DRACO_X + frandom[HallFx](-j, j), GleanHall.DRACO_Y + frandom[HallFx](-j, j), 0), true);
		d.roll = hopRock + frandom[HallFx](-j, j) * 1.2;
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

	// Somebody moves in there. With the first coin the box wiggles, quick and small; with the second it goes from one foot to the
	// other, and you hear each of them come down; with the third there is no telling any more
	private void RockThink()
	{
		int t = hopStageTic - 30;
		double was = hopRock, want = 0;
		if (hopStage == STAGE_One && t >= 0) want = (t < 46 ? 3.4 * (1 - t / 46.) : 0) * sin(t * 47) + (t > 46 && t % 150 > 116 ? 1.5 * sin(t * 50) : 0);
		else if (hopStage == STAGE_Two && t >= 0)
		{
			double much = t < 110 ? 7.5 - 0.035 * t : 3.4 + 0.8 * sin(t * 1.7);
			want = much * sin(t * 13.5);
		}
		else if (hopStage == STAGE_In && hopStageTic > SURGE_AT && !hopOut) want = 5.5 * sin((hopStageTic - SURGE_AT) * 24) * (0.5 + 0.5 * Jolted(0));
		hopRock += (want - hopRock) * 0.7;
		// a foot comes down
		if (was * hopRock < 0 || was > 0.4 && hopRock <= 0.4 && hopStage == STAGE_One)
		{
			double hard = clamp(abs(was - hopRock) / 3.2, 0.1, 1);
			if (Level.maptime < hopRocked + 5) return;
			hopRocked = Level.maptime;
			hopHall.draco.A_StartSound("glean/boxfoot", CHAN_AUTO, CHANF_DEFAULT, 0.35 + 0.65 * hard, 0.5, frandom[HallFx](0.92, 1.08) * (hopStage == STAGE_One ? 1.35 : 1));
			if (hopStage != STAGE_One) A_QuakeEx(1 + 2 * hard, 1 + 2 * hard, 1 + 3 * hard, 6, 0, 600, "", QF_SCALEDOWN);
			Vector2 side = AngleToVector(hopHall.draco.angle + (was > 0 ? 90 : -90), 15);
			for (int i = 0; i < int(2 + 6 * hard); i++) GleanArcade.Bits(hopHall.draco.pos + (side + (frandom[HallFx](-9, 9), frandom[HallFx](-9, 9)), 1), 0, 1.4, 1, 6, 12, 1);
		}
	}

	private void DracoThink()
	{
		int t = ++hopStageTic;
		if (hopTries > 1 && hopStrip < STRIP_LONG + 2) StripThink();			// (you were quicker than he was: then he does it now)
		HallSteps();
		DracoCrowd();
		ChargeThink();
		PulseThink();
		CyberComes();
		switch (hopStage)
		{
		case STAGE_See:
			// the light, the dust, and nobody comes after you
			GlassWakes(t);
			if (hopCatch && t > hopCatch + 16) Stage(STAGE_Sheet);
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
			KnightThink(t);
			PictureThink(hopStageTic);
			break;
		case STAGE_Ask:
			if (hopStageBeat == 0 && t > 24) Line_(SAY_TurnedOn);
			else if (hopStageBeat == 1 && Quiet(100)) Line_(SAY_Coins);
			else if (hopStageBeat == 2 && Quiet(22))
			{
				Line_(SAY_Laugh);
				Laugh("glean/snicker", 46);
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
			// one. Only one: see what it does
			if (t == 2) CoinFall(64, 6);
			if (hopStageBeat == 0 && t > 84) Line_(SAY_Where);
			if (CoinDeal(16, t > 100 && (hopStageBeat > 0 && Quiet(0, false)))) Power(STAGE_One, 1);
			break;
		case STAGE_One:
			if (t == 30) hopHall.draco.A_StartSound("glean/hum1", CHAN_BODY, CHANF_LOOPING, 0.55, 0.5);
			// it has taken that one, and he thinks that was it. There are more where it came from
			if (hopStageBeat == 0 && t == 40) Line_(SAY_Ha);
			if (t == 84) CoinFall(58, -30);
			if (t == 110) CoinFall(72, 28);
			if (hopStageBeat == 1 && t > 132) Line_(SAY_Who);
			if (CoinDeal(16, hopStageBeat > 1 && Quiet(0, false))) Power(STAGE_Two, 2);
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
			else if (hopStageBeat == 1 && (hopPurse > 0 && AtSlot() || hopPut > 0) && Quiet(12, false)) Line_(SAY_Slot);
			if (hopPut == PUT_WAIT + 10) Say(SAY_Dont, true);
			if (CoinDeal(105, hopStageBeat == 2 && Quiet(26, false)))
			{
				// everything stops
				hopHall.draco.A_StopSound(CHAN_BODY);
				SayStop();
				Pane(PANE_Off);
				Stage(STAGE_In);
			}
			break;
		case STAGE_In:
			if (t < 60) Unmade();
			SurgeThink(t - SURGE_AT);
			break;
		}
	}
	const HELP_AT = 40;

	// the third one is in: whoever he has thrown at you comes apart, the closest first. You are meant to see what happens now
	private void Unmade()
	{
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		Actor best;
		double least = 1e9;
		while (m = Inventory(it.Next())) if (m.owner && m.owner != self && Distance2D(m.owner) < least)
		{
			best = m.owner;
			least = Distance2D(best);
		}
		if (!best) return;
		if (best.health > 0) HallKill(best);
		best.ClearCounters();
		best.Destroy();
	}

	// Under the cloth it is dead. You come closer, and something in it tries; you go away, and it gives up
	private void GlassWakes(int t)
	{
		double d = Distance2D(hopHall.draco);
		if (hopCatch)
		{
			int since = t - hopCatch;
			hopWake = since < 5 ? 1.2 : since < 9 ? 0.15 : since < 12 ? 0.9 : since < 15 ? 0.35 : 1;
		}
		else if (d < 226)
		{
			hopCatch = t;
			hopWake = 1.2;
			A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		}
		else
		{
			double close = clamp((300 - d) / 70, 0, 1);
			hopWake *= random[HallFx](0, 2) ? 0.86 : 0.4;
			if (close > 0 && t >= hopTick)
			{
				hopWake = 0.3 + 0.6 * close;
				hopTick = t + random[HallFx](5, 12) + int(26 * (1 - close) * frandom[HallFx](0.5, 1.4));
				hopHall.draco.A_StartSound("glean/neon", CHAN_BODY, CHANF_DEFAULT, 0.3 + 0.4 * close, 0.6, frandom[HallFx](0.9, 1.1));
			}
		}
		if (hopHall.through) hopHall.through.alpha = hopWake * 0.6;
	}

	// Two dragons, and somebody between them. Nobody asks for anything yet; then letters, one by one
	private void PictureThink(int t)
	{
		if (t >= WORDS_AT && t < WORDS_AT + 36 && (t - WORDS_AT) % 3 == 0) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.9 + 0.012 * (t - WORDS_AT));
		// (you have been here before: he has nothing to add)
		if (t >= WORDS_AT + (hopMet ? 70 : 110)) Stage(hopMet ? STAGE_Help : STAGE_Ask);
	}
	const WORDS_AT = 84;

	// He is as far from the light as you are. You stop, he stops; and when you stand before the machine, he stands in the light
	private void KnightThink(int t)
	{
		double d = Distance2D(hopHall.draco), want = t < 14 ? 0 : clamp((204 - d) / 116, 0, 1), was = hopKnight;
		if (hopKnight < 1)
		{
			hopKnight += clamp(want - hopKnight, 0, 0.02);
			if (hopKnight > 0.992) hopKnight = 1;
			int foot = int(hopKnightStep * 2);
			hopKnightStep += (hopKnight - was) * 4.6;
			if (int(hopKnightStep * 2) != foot) hopHall.draco.A_StartSound("glean/knightstep", CHAN_AUTO, CHANF_DEFAULT, 0.35 + 0.35 * hopKnight, 0.6, frandom[HallFx](0.92, 1.08));
			// nobody asks for anything before he is there
			hopStageTic = min(hopStageTic, WORDS_AT - 22);
			if (hopKnight >= 1) A_StartSound("glean/knightstop", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE);
		}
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
		double size = (0.1 + 0.24 * e + 0.24 * come * come) * 1.52;
		s.SetOrigin(h.draco.pos + (way * (15 + 5 * e + 8 * come), 36 + 11 * e - 6 * come + 1.5 * sin(since * 9)), true);
		s.scale = (size, size);
		s.alpha = min(1, 0.4 + since * 0.05);
		s.frame = left < 16 ? 8 : left < 24 ? 7 : left < 32 ? 6 : since / 5 % 6;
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
			Laugh("glean/panic", 44, 0.9);
			Line_(SAY_Over);
		}
		else if (hopStageBeat == 2 && Quiet(35)) Line_(SAY_ISaid);
		if (t > 74 && t % 9 == 0) Shock(0.5 + min(0.5, (t - 74) / 160.));
		if (hopStageBeat < 3) return;
		int left = hopSaying ? hopSaying.at[2] + 14 - hopSaying.tic : 0;
		if (!hopOut)
		{
			// she is out of the glass, and there is not one of them left. Only what he had kept back
			hopOut = hopStageTic;
			Pulse(2);
		}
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
			StillStart();
		}
	}

	// What you hold. It hangs in the air where your gun would be, turns, and shines
	ui static void DrawHeld(DoomPlayer mo, double frac)
	{
		let psp = mo.player ? mo.player.FindPSprite(PSP_WEAPON) : null;
		if (!psp || mo.hopPurse <= 0 || !(mo.player.ReadyWeapon is "GleanCoinHand")) return;
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		double down = mo.hopCaught > 0 && Level.maptime - mo.hopCaught < 40 ? 0 : psp.oldy + (psp.y - psp.oldy) * frac - 32, since = Level.maptime - mo.hopCoinTic + frac, step = min(mo.vel.xy.Length(), 12) * 0.5;
		let gun = mo.player.ReadyWeapon;
		bool swing = gun.InStateSequence(psp.CurState, gun.FindState("Fire"));
		if (gun.InStateSequence(psp.CurState, gun.FindState("Put")) || swing && mo.hopSwing >= 9) return;		// it is on its way
		// it breathes, it lags behind your steps, and it comes to you when you pull it back to throw
		double w = swing ? clamp(mo.hopSwing + frac, 0, 5) / 5 : 0;
		w = w * w * (3 - 2 * w);
		double x = p.wide * 0.5 + sin(p.time * 9) * step, y = 146 + down * 0.8 + 2.4 * sin(p.time * 4.2) + abs(cos(p.time * 9)) * step * 0.6 + 12 * w, big = 1 + 0.22 * w;
		double t = mo.hopToss ? Level.maptime - mo.hopToss + frac : 99, h = t < 28 ? 4 * (t / 28) * (1 - t / 28) : 0, turn = t < 28 ? t / 28 * 360 * 5 : 0;
		y -= 92 * h;
		double caught = Level.maptime - mo.hopCaught + frac;
		if (mo.hopCaught > 0 && caught < 24) y += 17 * exp(-caught / 6) * sin(caught * 24 + 14);			// it has a weight
		// round and round, slower while its face is to you; and it nods
		double a = p.time * 4.4, yaw = a - 26 * sin(2 * a), nod = 0.16 + 0.10 * sin(p.time * 2.3) + sin(turn), nx = sin(yaw) * (1 - 0.7 * w), nz = cos(yaw) * (t < 28 ? cos(turn) : 1);
		if (nz < 0) { nx = -nx; nz = -nz; }
		nz = max(nz, 0.04);
		double l = sqrt(nx * nx + nod * nod + nz * nz);
		DrawCoin(p.ox + x * p.k, p.oy + y * p.k, p.k * 0.5, 41 * big, nx / l, nod / l, nz / l, 0, p.time, true);
		// now and then a spark comes off its edge
		for (int i = 0; i < 5; i++)
		{
			double life = (p.time + i * 9.4) % 47;
			int n = int((p.time + i * 9.4) / 47);
			if (life > 16) continue;
			double way = 360 * GleanPage.Dice(n, i), r = (18 + life * 0.5) * big, k = (life < 8 ? 1 : 0.5) * p.k;
			Screen.Clear(int(p.ox + (x + cos(way) * r) * p.k), int(p.oy + (y + sin(way) * r) * p.k), int(p.ox + (x + cos(way) * r) * p.k + k + 0.5), int(p.oy + (y + sin(way) * r) * p.k + k + 0.5), life < 5 ? 0xfffffbe0 : 0xffffd050);
		}
	}
	int hopSwing;
}

// What was after you sees where you have got to, and that she is in there. None of them wants to go in: they turn, and run back into the hall.
// Where you can't see them any more they are gone
class GleanFlees : Thinker
{
	Actor who;
	DoomPlayer from;
	int t, wait, unseen;
	static void On(Actor m, DoomPlayer mo)
	{
		let f = new("GleanFlees");
		f.who = m;
		f.from = mo;
		f.wait = random[Hall](4, 30);
		m.TakeInventory("GleanSwarmed", 99);			// (he can't count on that one)
		m.MissileState = m.MeleeState = null;
		m.bSkullFly = false;
	}
	override void Tick()
	{
		if (!who || who.health <= 0 || !from) { Destroy(); return; }
		if (Level.isFrozen()) return;
		if (++t == wait)
		{
			who.target = from;
			who.bFrightened = true;
			if (random[Hall](0, 1)) who.A_StartSound(who.PainSound ? who.PainSound : who.ActiveSound, CHAN_VOICE, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.2);
			if (who.SeeState) who.SetState(who.SeeState);
		}
		if (t > wait && !who.bFrightened) who.bFrightened = true;
		double d = who.Distance2D(from);
		bool seen = abs(Actor.deltaangle(from.angle, from.AngleTo(who))) < 62 && from.CheckSight(who, SF_IGNOREVISIBILITY);
		// (and quicker than they came)
		if (t > wait && t % 2) { Vector2 off = (who.pos.xy - from.pos.xy).Unit() * 3; who.TryMove(who.pos.xy + off, 0); }
		unseen = seen ? 0 : unseen + 1;
		if (unseen < 12 && t < 420) return;
		if (seen)
		{
			// (the last one, who has found no way: he goes as they all go)
			GleanArcade.Blast(who.pos + (0, 0, who.height * 0.5), clamp(who.height / 70, 0.5, 1), 10, 2);
			who.A_StartSound("glean/burst3", CHAN_AUTO, CHANF_DEFAULT, 0.4, 0.8);
		}
		who.ClearCounters();
		who.Destroy();
		Destroy();
	}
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
		Weapon.SlotNumber 1;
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
		TNT1 A 1 A_Lower(112);
		Loop;
	Select:
		TNT1 A 1 A_Raise(84);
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

	// the same, but it is only light. q: 0 to 1, from when it comes to when it has gone
	static void Gleam(Canvas c, String text, double cx, int top, double q)
	{
		static const int looks[] = { 0x7927, 0x79A7, 0x7497, 0x6B6D, 0x7B6F, 0x7492, 0x5B6F, 0x6282, 0x388E, 0x6BAD, 0x2BED, 0x5BED, 0x4927, 0x6BA4, 0x5A92, 0x0002, 0x6B6E, 0x72CF, 0x73E7, 0x2C97 };
		String letters = "CEINOTU?SRAHLPY.D321";
		int x = int(cx - text.Length() * 2);
		for (int i = 0; i < int(text.Length()); i++, x += 4)
		{
			int at = letters.IndexOf(text.Mid(i, 1));
			if (at < 0) continue;
			for (int k = 0; k < 15; k++) if (looks[at] >> (14 - k) & 1)
			{
				// a light runs along it, twice; what it has touched glows, and you see through it
				int px = x + k % 3, py = top + k / 3;
				double lit = sin(180 * q) * 0.52, run = abs((q * 2.4) % 1. * 70 - 11 - px);
				if (run < 7) lit += 0.45 * (1 - run / 7) * sin(180 * q);
				c.Dim(run < 3 ? 0xfff2c4 : 0xffb83c, lit, px, py, 1, 1);
			}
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
			if (g && mo.hopCabHis) Hall(mo, g);
			else if (g) GleanGameShow.Draw(g, mo.hopGame, mo.hopHigh[mo.hopGame.title]);
		}
		Hall(mo);
		Plays(mo, mo.hopPlaying || mo.Visited() || mo.hopScene == DoomPlayer.SCENE_Rewind || mo.hopScene == DoomPlayer.SCENE_Back || mo.hopScene == DoomPlayer.SCENE_Still);
		if (mo.hopHall && mo.hopHall.big && mo.hopHall.big.frame < 2) Big(mo);
		Draco(mo);
	}

	private static void Hall(DoomPlayer mo, Canvas on = null)
	{
		let c = on ? on : TexMan.GetCanvas("GNHALL");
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
			if (t > 3 && random[PaneUi](0, 11) > 0) 
			{
				int x = random[PaneUi](-1, 1);
				Small(c, "INSERT", 24.5 + x, 14, Color(255, 214, 110));
				Small(c, "1", 24.5 + x, 21, Color(255, 246, 214));
				Small(c, "COIN", 24.5 + x, 28, Color(255, 214, 110));
			}
			for (int i = 0; i < 3; i++) if (random[PaneUi](0, 2) == 0)
			{
				int y = random[PaneUi](4, 40);
				c.Clear(random[PaneUi](0, 24), y, random[PaneUi](20, SIDE), y + random[PaneUi](1, 3), GleanArcade.Hue(Level.maptime + i) | 0xff000000);
			}
			break;
		case DoomPlayer.PANE_Eye:
			Eye(c, t);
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

	// he. On all of the glass at once, and whichever you run past, he looks at you. When he says it he opens it wide
	private static void Eye(Canvas c, int t)
	{
		c.Clear(0, 0, SIDE, SIDE, 0xff040a06);
		int blink = t % 97;
		double open = t < 6 ? t / 6. : blink > 91 ? abs(blink - 94) / 3. : 1, x = 24 + 7 * sin(t * 3.1), high = 12 * open;
		for (int row = -13; row < 13; row++)
		{
			double k = row / max(0.5, high);
			// (the upper lid is the straight one: he frowns)
			if (abs(k) >= 1) continue;
			double half = 19 * sqrt(1 - k * k);
			int left = int(24 - half), right = int(24 + half), y = 24 + row;
			if (row < -5) left += int((-5 - row) * 2.2);
			if (left >= right) continue;
			c.Clear(left, y, right, y + 1, 0xff0c4a1c);
			double iris = 10 * sqrt(max(0, 1 - (row / 11.) ** 2)), slit = 2.4 * (1 - (row / 12.) ** 2);
			c.Clear(max(left, int(x - iris)), y, min(right, int(x + iris)), y + 1, row & 1 ? 0xff58f070 : 0xffa8ffa0);
			c.Clear(max(left, int(x - iris * 0.55)), y, min(right, int(x + iris * 0.55)), y + 1, row & 1 ? 0xffd8ff60 : 0xffffff90);
			if (slit > 0.3) c.Clear(max(left, int(x - slit)), y, min(right, int(x + slit) + 1), y + 1, 0xff020402);
			c.Clear(left, y, left + 2, y + 1, 0xff8a40c0);
			c.Clear(right - 2, y, right, y + 1, 0xff8a40c0);
		}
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

	// eight games that play to nobody
	private static void Plays(DoomPlayer mo, bool on)
	{
		for (int n = 0; n < 8; n++)
		{
			let c = TexMan.GetCanvas(String.Format("GNPLAY%d", n));
			if (!c) continue;
			if (on && mo.hopShows[n]) GleanGameShow.Draw(c, mo.hopShows[n], 0);
			else
			{
				c.Clear(0, 0, SIDE, SIDE, 0xff060508);
				Tube(c, SIDE, SIDE, EDGE, false);
			}
		}
	}

	// The biggest of them. A road through hell, and somebody on it, a long way off. He takes his time
	const BIG_WALKS = 100;
	private static void Big(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNBIG");
		if (!c) return;
		c.Clear(0, 0, 320, 200, 0xff040204);
		int e = mo.hopFightEnd > 0 ? mo.hopFight - mo.hopFightEnd - 176 : -1;
		if (e < 0 || mo.hopHall.big.frame == 0)			// (off, or he has left it)
		{
			Tube(c, 320, 200, 16, false);
			return;
		}
		if (e < 3)
		{
			c.Clear(0, 0, 320, 200, 0xffffffff);
			return;
		}
		double k = clamp(e / double(BIG_WALKS), 0, 1);
		int sky = 88;
		for (int i = 0; i < 11; i++) c.Clear(0, i * 8, 320, i * 8 + 8, Color(255, 26 + i * 18, 4 + i * i, 14 + i));
		// (a sun that has been cut in slices)
		for (int y = 26; y < sky; y++)
		{
			double r = sqrt(max(0, 62. * 62 - (y - sky) * (y - sky)));
			if (y % 8 < 2 + (y - 26) / 16) continue;
			c.Clear(160 - int(r), y, 160 + int(r), y + 1, Color(255, 255, 210 - (y - 26) * 2, 60));
		}
		c.Clear(0, sky, 320, 200, 0xff1c0408);
		for (int i = 0; i < 15; i++)
		{
			// the lines run towards you, as fast as he walks
			double z = (i + 1 - (e * 0.11) % 1) / 15., y = sky + 112 * (1 - z) ** 2.6 + 1;
			c.Clear(0, int(y), 320, int(y) + 1 + int(3 * (1 - z) ** 2), 0xffe03a10);
		}
		for (int i = -9; i <= 9; i++) c.DrawLine(160 + i * 5, sky, 160 + i * 52, 200, 0xe03a10, 200);
		let t = Tex(e > 88 ? "GCBIGC" : e / 9 % 2 ? "GCBIGA" : "GCBIGB");
		if (t.IsValid() && !(mo.hopBigTic > 0 && mo.hopFight - mo.hopBigTic > 14))		// (then he is out here)
		{
			// from a dot on the horizon to more than the glass can hold
			double h = 26 / (1 - 0.93 * (k * k * (3 - 2 * k))), low = sky + 6 + (h - 26) * (0.42 + 0.43 * k * k * k), sway = sin(e * 20) * h * 0.02;
			Vector2 s = TexMan.GetScaledSize(t);
			double w = h * s.x / max(1, s.y);
			c.Dim(0, 0.55, int(160 - w * 0.4), min(198, int(low - h * 0.03)), int(w * 0.8), max(1, int(h * 0.05)));
			for (int i = 0; i < 2; i++) c.DrawTexture(t, false, 160 - w / 2 + sway + (i ? 0 : h * 0.02), low - h, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_FillColor, i ? -1 : 0x140204, DTA_ColorOverlay, i ? Color(int(200 * (1 - k)), 40, 6, 10) : Color(0, 0, 0, 0));
		}
		if (e < 16) for (int i = 0; i < 5; i++) c.Dim(GleanArcade.Hue(e + i), 0.6, 0, random[PaneUi](0, 190), 320, 6);
		if (e > 20 && e < 70 && e % 20 < 13) Word(c, "FINAL ROUND", 160, 14, 3, 0xffffe8a0);
		Tube(c, 320, 200, 16);
	}

	// nobody plays. And then it is you
	private static void Desk(DoomPlayer mo, bool leaves)
	{
		let c = TexMan.GetCanvas("GNDESK");
		if (!c) return;
		c.Clear(0, 0, 384, 288, 0xff060608);
		if (mo.hopDesk == DoomPlayer.DESK_Off && !leaves)
		{
			Tube(c, 384, 288, 24, false);		// off
			return;
		}
		int t = Level.maptime - mo.hopDeskTic;
		if (leaves || mo.hopDesk == DoomPlayer.DESK_Demo)
		{
			// (it is you: gyrolean_reel.zs)
			int at = leaves ? Level.maptime + GleanDemo.TITLE : t;
			if (!GleanReel.Shows(c, 24, 24, 336, 240, at)) GleanDemo.Draw(c, 24, 24, 336, 240, at);
		}
		else
		{
			let room = Tex("GNROOM");
			if (room.IsValid()) for (int i = 0; i < 2; i++) c.DrawTexture(room, false, 24, 24, DTA_TopLeft, true, DTA_DestWidthF, 336., DTA_DestHeightF, 240., DTA_Alpha, i ? 0.7 : 1., DTA_LegacyRenderStyle, i ? STYLE_Add : STYLE_Normal);
			// it cuts over, and at the end it breaks
			double bad = mo.hopDesk == DoomPlayer.DESK_Live ? max(0, 1 - t / 9.) : mo.hopDesk == DoomPlayer.DESK_Breaks ? min(0.8, 0.12 + t / 110.) : Level.maptime / 3 * 7919 % 97 < 5 ? 0.12 : 0;
			for (int i = 0; i < int(bad * 60); i++)
			{
				int x = random[PaneUi](16, 320), y = random[PaneUi](24, 260), g = random[PaneUi](30, 220);
				c.Clear(x, y, x + random[PaneUi](8, 104), y + random[PaneUi](2, 7), Color(255, g, g, g));
			}
		}
		Tube(c, 384, 288, 24);
	}

	// dark like all of them. But it asks
	// ---- The dragon painted on its sides. With the first coin it catches light, from the tail to the head; then it goes for a walk
	// (the strip is a side, the back, and the other side: see paint() in gen.py)
	private static double SideAt(int t) { double go = (max(0, t - 130) * 4.8) % 840; return go - 270; }
	private static void Flank(DoomPlayer mo, int t, int st, double jolt)
	{
		let c = TexMan.GetCanvas("GNSIDE");
		if (!c) return;
		c.Clear(0, 0, 500, 464, 0xff000000);
		if (mo.hopOut) return;
		if (st == DoomPlayer.STAGE_One || st == DoomPlayer.STAGE_Two && t < 130)
		{
			double k = st == DoomPlayer.STAGE_One ? clamp((t - 8) / 44., 0, 1) : 1;
			int upto = int(200 * k), g = int(255 * clamp(0.5 + 0.12 * sin(t * 5) + 0.5 * jolt, 0, 1));
			if (upto <= 0) return;
			for (int i = 0; i < 2; i++)
			{
				if (i) c.SetClipRect(500 - upto, 0, upto, 464);
				else c.SetClipRect(0, 0, upto, 464);
				c.DrawTexture(Tex("GNSDREST"), false, i ? 300 : 0, 0, DTA_TopLeft, true, DTA_DestWidthF, 200, DTA_DestHeightF, 464, DTA_FlipX, i == 1, DTA_Color, Color(255, g, g, g));
				if (k < 1) for (int y = 60; y < 300; y += 3) if (random[PaneUi](0, 2)) c.Clear(i ? 500 - upto : upto - 4, y, i ? 504 - upto : upto, y + 3, Color(255, 255, 230, 150));
			}
			c.ClearClipRect();
			return;
		}
		double x = st == DoomPlayer.STAGE_In ? (t * 14.) % 840 - 270 : SideAt(t);
		int g = int(255 * clamp(0.75 + 0.5 * jolt, 0, 1));
		for (int i = 2; i >= 0; i--)
		{
			int l = g / (1 + i * 3), at = t - i * 3;
			c.DrawTexture(Tex("GNSD" .. (at / (st == DoomPlayer.STAGE_In ? 2 : 4) % 8)), false, x - i * 22, 60 + 20 * sin(at * 4), DTA_TopLeft, true, DTA_DestWidthF, 264, DTA_DestHeightF, 264, DTA_LegacyRenderStyle, STYLE_Add, DTA_Color, Color(255, l, l, l));
		}
	}
}
