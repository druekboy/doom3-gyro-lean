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
		hopCoinHeld = false;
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
	private Vector3 SlotAt() { return (hopHall.draco.pos.xy + AngleToVector(hopHall.draco.angle, 25), 30); }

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

	// you walk over it, and it is yours. You stand before the slot, and it goes in, once the other one has said its piece.
	// true = it is in
	private bool CoinDeal(int slow, bool may)
	{
		if (hopCoin && !hopCoinHeld && hopPut == 0 && hopCoin.how > 0 && (hopCoin.how == 2 || hopCoin.since > 40) && Distance2D(hopCoin) < 42)
		{
			hopCoinHeld = true;
			hopCoinTic = Level.maptime;
			hopCoin.Destroy();
			hopCoin = null;
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		}
		if (hopCoinHeld && may && Distance2D(hopHall.draco) < 82 && abs(deltaangle(angle, AngleTo(hopHall.draco))) < 45)
		{
			hopCoinHeld = false;
			hopPut = 1;
			hopCoinTic = Level.maptime;
			hopCoin = WhCoin(Spawn("WhCoin", pos + (AngleToVector(angle - 40, 20), 34), NO_REPLACE));
			hopCoin.how = 3;
			hopCoinFrom = hopCoin.pos;
		}
		if (hopPut == 0) return false;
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
		if (hopPut++ < slow) return false;
		if (hopCoin) hopCoin.Destroy();
		hopCoin = null;
		hopPut = 0;
		A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		return true;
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

	clearscope double StarLight() const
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

	// how hard it is beating in him, and with that how much of him, and of the glass he looks through, has its colours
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

	private void Shock(double hard)
	{
		A_QuakeEx(2 + 3 * hard, 2 + 3 * hard, 2 + 3 * hard, 12, 0, 64, "", QF_SCALEDOWN);
		A_SetBlend(GleanArcade.Hue(random[Hall](0, 5)), 0.35 + 0.3 * hard, 16);
		GleanArcade.Flare(pos + (0, 0, 34), random[Hall](0, 5), 170 + 90 * hard, 12);
		GleanArcade.Bits(pos + (AngleToVector(angle, 26), 30), 8 + int(10 * hard), 4, 6, 12, 20, 4);
		player.bonuscount = 0;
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
				hopHall.cloth.SetOrigin(hopHall.draco.pos + (AngleToVector(hopHall.draco.angle + 90, 44 * k), -118 * k), true);
				hopHall.cloth.roll = 34 * k;
				if (t % 3 == 0) GleanArcade.Bits(hopHall.cloth.pos + (0, 0, 100), 0, 1, 1, 10, 10, 1);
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
			if (hopStageBeat == 1 && ++hopBeatWait > (hopCoinHeld ? 70 : 175)) Line_(SAY_Where);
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
			if (hopCoinHeld && hopStageBeat == 1 && Quiet(12)) Line_(SAY_Slot);
			if (hopPut == 1) Pane(PANE_Off);		// nothing counts any more
			if (hopPut == 14) Say(SAY_Dont, true);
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

	// what you hold, between two fingers
	ui static void DrawHeld(DoomPlayer mo, double frac)
	{
		double since = Level.maptime - mo.hopCoinTic + frac, up = mo.hopCoinHeld ? clamp(since / 7, 0, 1) : mo.hopPut > 0 ? 1 - clamp(since / 8, 0, 1) : 0;
		if (up <= 0) return;
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		up = up * up * (3 - 2 * up);
		// his other hand: the fist that Doom has for him, seen from the other side
		double step = mo.vel.xy.Length() * 0.5, x = p.wide * 0.335 + sin(p.time * 9) * step, y = 131 + 90 * (1 - up) + abs(cos(p.time * 9)) * step;
		DrawCoin(p.ox + x * p.k, p.oy + y * p.k, p.k * 0.5, 26, 0.35 * sin(p.time * 3), 0.1, 1, 0, p.time, true);
		let fist = TexMan.CheckForTexture("PUNGA0", TexMan.Type_Any);
		if (fist.IsValid())
		{
			Vector2 s = TexMan.GetScaledSize(fist);
			double k = 1.18;
			int lit = clamp(int(120 + 100 * mo.StarLight()), 0, 255);
			Screen.SetClipRect(0, 0, int((x + 27) * p.k), Screen.GetHeight());		// only this one
			Screen.DrawTexture(fist, false, p.ox + (x - s.x * k * 0.45) * p.k, p.oy + (y + 9) * p.k, DTA_TopLeft, true, DTA_DestWidthF, s.x * k * p.k, DTA_DestHeightF, s.y * k * 1.2 * p.k, DTA_FlipX, true, DTA_Color, Color(255, lit, lit, lit));
			Screen.ClearClipRect();
		}
	}
}

// ---- what is on the glass: every machine shows one of a few pictures, painted here
class GleanPanes ui
{
	private static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	static void Word(Canvas c, String text, double cx, double base, double s, Color tint, double shake = 0)
	{
		double x = cx - text.Length() * 8.5 * s;
		for (int i = 0; i < int(text.Length()); i++, x += 17 * s)
		{
			int b = text.ByteAt(i);
			if (b == 32) continue;
			c.DrawTexture(Tex(String.Format("GNV%02X", b)), false, x - 2 * s + frandom[PaneUi](-shake, shake), base - 21 * s + frandom[PaneUi](-shake, shake), DTA_TopLeft, true, DTA_DestWidthF, 21 * s, DTA_DestHeightF, 24 * s, DTA_Color, tint | 0xff000000);
		}
	}

	private static void Tube(Canvas c, int w, int h)
	{
		for (int y = 0; y < h; y += 2) c.Dim(0, 0.30, 0, y, w, 1);
		c.Dim(0xffffff, 0.06, 0, (Level.maptime * 2) % (h + 30) - 20, w, 14);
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
		c.Clear(0, 0, 128, 128, 0xff0a0406);
		Color red = Color(255, 58, 34);
		switch (mo.hopPane)
		{
		case DoomPlayer.PANE_Over:
			if (mo.HallBlink())
			{
				Word(c, "GAME", 64, 60, 1.55, red);
				Word(c, "OVER", 64, 104, 1.55, red);
			}
			break;
		case DoomPlayer.PANE_Tremble:
			{
				double k = min(1, t / 70.);
				Word(c, "GAME", 64, 60, 1.55, red, 1 + 3 * k);
				Word(c, "OVER", 64, 104, 1.55, red, 1 + 3 * k);
				// hands, from inside: the glass gives way like skin
				for (int i = 0; i < 3; i++)
				{
					int life = (t + i * 23) % 70, turn = (t + i * 23) / 70;
					double x = 18 + 74 * GleanPage.Dice(turn, i + 3), y = 26 + 56 * GleanPage.Dice(turn, i + 8), push = sin(180 * life / 70.), s = (1.9 + 1.1 * push);
					for (int n = 3; n >= 0; n--) c.DrawTexture(Tex("GNHANDA"), false, x - 11 * (s + n * 0.16), y - 10 * (s + n * 0.16), DTA_TopLeft, true, DTA_DestWidthF, 24 * (s + n * 0.16), DTA_DestHeightF, 24 * (s + n * 0.16),
						DTA_FillColor, n == 0 ? 0xff6a4a : n == 1 ? 0xc02818 : n == 2 ? 0x701008 : 0x380604, DTA_Alpha, push);
				}
			}
			break;
		case DoomPlayer.PANE_Try:
			Word(c, "TRY", 64, 52, 1.5, Color(255, 214, 90));
			Word(c, String.Format("%d", mo.hopPaneN), 64, 112, 2.6, Color(255, 246, 210));
			break;
		case DoomPlayer.PANE_Count:
			{
				double s = t < 6 ? 5.2 + 3 * (1 - t / 6.) ** 2 : 5.2;
				Word(c, String.Format("%d", mo.hopPaneN), 66, 116, s, t < 3 ? Color(255, 255, 255) : red);
			}
			break;
		case DoomPlayer.PANE_Face:
			{
				Color h = GleanArcade.Hue(Level.maptime / 4), g = GleanArcade.Hue(Level.maptime / 4 + 2);
				c.Clear(0, 0, 128, 128, h);
				for (int i = 0; i < 8; i++) c.Dim(g, 1, ((i * 32 + t * 3) % 160) - 32, 0, 14, 128);
				let f = Tex(t < 24 ? "STFOUCH0" : "STFGOD0");
				if (f.IsValid()) c.DrawTexture(f, false, 10, 4, DTA_TopLeft, true, DTA_DestWidthF, 108., DTA_DestHeightF, 122.);
			}
			break;
		case DoomPlayer.PANE_Shout:
			{
				int n = (t * 5 + t / 3 * 7) % 9;
				if (n < 3) c.Clear(0, 0, 128, 128, 0xffff3a22);
				Word(c, "GAME", 64 + random[PaneUi](-6, 6), 60, 1.6, n < 3 ? 0x100404 : 0xff3a22, 2);
				Word(c, "OVER", 64 + random[PaneUi](-6, 6), 104, 1.6, n < 3 ? 0x100404 : 0xffffff, 2);
			}
			break;
		}
		if (mo.hopSaying && mo.hopSaying.laughs && mo.hopPane != DoomPlayer.PANE_Tremble && mo.hopPane != DoomPlayer.PANE_Off && Level.maptime / 5 % 2)
		{
			c.Clear(0, 0, 128, 128, 0xff0a0406);
			Word(c, "HA", 64, 90, 3, Color(255, 150, 40));
		}
		Tube(c, 128, 128);
	}

	// they play to nobody: critters come down, somebody at the bottom shoots
	private static void Plays(bool on)
	{
		static const String who[] = { "GCEYE", "GCSPI", "GCPIG" };
		static const int back[] = { 0x180830, 0x06203a, 0x2c0a14 };
		for (int n = 0; n < 3; n++)
		{
			let c = TexMan.GetCanvas(String.Format("GNPLAY%d", n));
			if (!c) continue;
			if (!on)
			{
				c.Clear(0, 0, 96, 96, 0xff060508);
				continue;
			}
			int t = Level.maptime + n * 311;
			c.Clear(0, 0, 96, 96, back[n] | 0xff000000);
			for (int i = 0; i < 26; i++) c.Clear(int(96 * GleanPage.Dice(i, 1)), (int(96 * GleanPage.Dice(i, 2)) + t * (1 + i % 3) / 2) % 96, int(96 * GleanPage.Dice(i, 1)) + 1, (int(96 * GleanPage.Dice(i, 2)) + t * (1 + i % 3) / 2) % 96 + 1, i % 3 ? 0xff8090c0 : 0xffffffff);
			int step = t / 12 % 24, dx = step < 12 ? step * 2 : 48 - step * 2, dead = t / 40 % 13;
			for (int r = 0; r < 3; r++) for (int k = 0; k < 4; k++)
			{
				if (r * 4 + k < dead) continue;
				let tex = Tex(who[(n + r) % 3]..(t / 12 % 2 ? "A" : "B"));
				if (tex.IsValid()) c.DrawTexture(tex, false, dx - 2 + k * 18, 18 + r * 17 + dead / 2, DTA_TopLeft, true, DTA_DestWidthF, 17., DTA_DestHeightF, 16.);
			}
			double sx = 48 + 34 * sin(t * 3.1);
			Color h = GleanArcade.Hue(n * 2 + 1);
			c.Clear(int(sx) - 6, 86, int(sx) + 6, 90, h | 0xff000000);
			c.Clear(int(sx) - 1, 82, int(sx) + 2, 90, 0xffffffff);
			int shot = 80 - t * 5 % 70;
			c.Clear(int(sx), shot, int(sx) + 1, shot + 6, 0xffffff80);
			c.DrawText(SmallFont, Font.CR_WHITE, 3, 2, String.Format("%05d", t * 10), DTA_ScaleX, 0.8, DTA_ScaleY, 0.8);
			if (t / 24 % 2) Word(c, "1UP", 78, 13, 0.55, h);
			Tube(c, 96, 96);
		}
	}

	// one picture, on twenty of them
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
		c.Clear(0, 0, 128, 96, 0xff060608);
		if (mo.hopDesk == 0 && !leaves) return;		// off
		let room = Tex("GNCAM");
		if (room.IsValid())
		{
			c.DrawTexture(room, false, 0, 0, DTA_TopLeft, true, DTA_DestWidthF, 128., DTA_DestHeightF, 96.);
			c.DrawTexture(room, false, 0, 0, DTA_TopLeft, true, DTA_DestWidthF, 128., DTA_DestHeightF, 96., DTA_Alpha, 0.5, DTA_LegacyRenderStyle, STYLE_Add);
		}
		if (mo.hopDesk == 0) return;
		int t = Level.maptime - mo.hopDeskTic;
		static const String view[] = { "1", "2A8", "3A7", "4A6", "5", "4A6", "3A7", "2A8" };
		bool walks = mo.vel.xy.Length() > 0.6, flip = false;
		double x = 64, foot = 84, tall = 50;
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
			double k = tall / 56;
			c.DrawTexture(man, false, x - s.x * k / 2, foot - s.y * k, DTA_TopLeft, true, DTA_DestWidthF, s.x * k, DTA_DestHeightF, s.y * k, DTA_FlipX, flip);
		}
		Tube(c, 128, 96);
	}

	// white, and one question
	private static void Draco(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNDRACO");
		if (!c) return;
		int t = mo.hopStageTic, st = mo.hopScene == DoomPlayer.SCENE_Rewind ? 99 : mo.hopScene == DoomPlayer.SCENE_Draco ? mo.hopStage : 0;
		bool white = st > DoomPlayer.STAGE_Sheet || st == DoomPlayer.STAGE_Sheet && (t > 74 && t < 80 || t > 92 && t < 97 || t > 110);
		c.Clear(0, 0, 128, 128, white ? 0xfff0f2ff : 0xff14121a);
		if (!white) return;
		for (int i = 0; i < 40; i++)
		{
			int x = random[PaneUi](0, 120), y = random[PaneUi](0, 127);
			c.Clear(x, y, x + random[PaneUi](2, 12), y + 1, 0xffd8dcf0);
		}
		Color ink = Color(40, 26, 84);
		if (st == DoomPlayer.STAGE_Sheet && t < 116) return;
		int shown = st == DoomPlayer.STAGE_Sheet ? (t - 116) / 3 : 99;
		String ask = "CONTINUE?";
		Word(c, ask.Left(min(shown, 9)), 64 - (9 - min(shown, 9)) * 8.5 * 0.8, 58, 0.8, ink);
		if (st == DoomPlayer.STAGE_Ask && t / 18 % 2 || st >= DoomPlayer.STAGE_One && st < DoomPlayer.STAGE_In && t / 14 % 2)
		{
			Word(c, "INSERT", 64, 90, 0.85, Color(214, 52, 32));
			Word(c, "COIN", 64, 116, 0.85, Color(214, 52, 32));
		}
		if (st == DoomPlayer.STAGE_Count) Word(c, String.Format("%d", max(mo.hopCount, 0)), 65, 119, 2.4, Color(214, 52, 32));
		if (st >= DoomPlayer.STAGE_In)
		{
			// its answer
			Color h = GleanArcade.Hue(Level.maptime / 3);
			if (t > DoomPlayer.SURGE_AT) for (int r = 0; r < 5; r++)
			{
				Color g = GleanArcade.Hue(Level.maptime / 3 + r);
				c.Clear(24 + r * 8, 60 + r * 6, 104 - r * 8, 120 - r * 6, g);
			}
		}
		for (int y = 0; y < 128; y += 2) c.Dim(0x8088b0, 0.16, 0, y, 128, 1);
	}
}
