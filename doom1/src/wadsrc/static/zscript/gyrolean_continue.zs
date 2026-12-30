// Gyro Lean: "CONTINUE?" You have no coin. The machine has one.

extend class DoomPlayer
{
	native static void SecondRun();		// this level from the start, as it is now

	const CONT_WORD = 36;			// after a second of nothing
	const CONT_EVERY = 38;			// tics for each number
	const CONT_FALL = 26;			// how long the coin falls, until it is in
	const CONT_LIFE = 40;			// from the chin up
	const CONT_ROAR = 82;
	int hopCount, hopCountTic;		// 9 to 0, -1 = "NO?"
	int hopCoinTic;					// tics since the coin began to fall
	int hopCredit;
	int hopLifeTic;					// tics since you pressed it
	bool hopHeldFire;

	private bool ScenePress()
	{
		bool now = !!(player.cmd.buttons & (BT_ATTACK | BT_USE)), fresh = now && !hopHeldFire;
		hopHeldFire = now;
		return fresh;
	}

	void ContinueStart()
	{
		SceneSet(SCENE_Continue);
		hopCount = 9;
		hopCountTic = hopCoinTic = hopCredit = hopLifeTic = 0;
		hopHeldFire = true;
		hopArcade = false;
		hopArcadeLeft = 0;
		LeakStop();
		hopTube = 0;
		TapeClear();
		hopTaped = true;			// and no song
		hopTapeRate = 0;
		HushAll();
	}

	// what is still sounding in the level behind the black
	private void HushAll()
	{
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(it.Next())) if (a != self) a.A_StopAllSounds();
	}

	void ContinueThink()
	{
		int t = hopSceneTic - CONT_WORD;
		if (t < 0)
		{
			ScenePress();
			return;
		}
		if (hopLifeTic > 0)
		{
			hopLifeTic++;
			if (hopLifeTic == CONT_LIFE + 6) A_StartSound("glean/roar", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			if (hopLifeTic == CONT_ROAR) A_StartSound("glean/tube", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
			if (hopLifeTic == CONT_ROAR + 12) SecondRun();
			return;
		}
		// the word, letter by letter, like tubes
		if (t % 3 == 0 && t < 27) A_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 0.7, ATTN_NONE, 0.9 + 0.02 * t);
		if (t < 34) return;
		bool press = ScenePress();
		if (hopCredit == 0 && press && hopCoinTic == 0)
		{
			// there is no coin in your pocket. It only gets impatient
			A_StartSound("glean/deadsw", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
			hopCountTic += 14;
		}
		if (hopCountTic == 0) A_StartSound("glean/count", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE, 0.7 + 0.035 * hopCount);
		hopCountTic++;
		if (hopCountTic >= (hopCount < 0 ? 64 : CONT_EVERY))
		{
			hopCount = hopCount < 0 ? 9 : hopCount - 1;
			hopCountTic = 0;
			if (hopCount < 0)
			{
				A_StartSound("glean/countno", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
				hopCountTic = 1;
			}
		}
		// nobody put it there
		if (hopCount == 5 && hopCountTic == 8 && hopCoinTic == 0 && hopCredit == 0) hopCoinTic = 1;
		if (hopCoinTic > 0 && hopCredit == 0)
		{
			hopCoinTic++;
			if (hopCoinTic == 14) A_StartSound("glean/coinin", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			if (hopCoinTic == 14 + CONT_FALL)
			{
				hopCredit = 1;
				A_StartSound("glean/credit", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
			}
		}
		if (hopCredit > 0 && press)
		{
			hopLifeTic = 1;
			A_StartSound("glean/revive", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		}
	}

	// --- and again
	const SECOND_DARK = 14;			// until the dot is there
	const SECOND_OPEN = 34;
	void SecondStart()
	{
		SceneSet(SCENE_Second);
		hopHeavy = 1;
		hopGrewTic = Level.maptime;
	}

	void SecondThink()
	{
		if (hopSceneTic == SECOND_DARK) A_StartSound("glean/tube", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 1.3);
		if (hopSceneTic == SECOND_OPEN + 40)
		{
			SaidPickup("Picked up a second chance.");
			A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_DEFAULT, 1);
			player.bonuscount = 6;
		}
	}

	private void SaidPickup(String what)
	{
		Inventory.PrintPickupMessage(true, what);
	}

	// for the picture: see tube.fp. The way it went, backwards
	clearscope double SecondStage(double frac) const
	{
		if (hopScene != SCENE_Second) return -1;
		double t = hopSceneTic + frac;
		if (t < SECOND_DARK) return 4;
		if (t >= SECOND_OPEN) return -1;
		double left = (SECOND_OPEN - t) / (SECOND_OPEN - SECOND_DARK);		// 1 to 0
		return left > 0.6 ? 2 + (left - 0.6) * 2.5 : left > 0.3 ? 1 + (left - 0.3) / 0.3 : left / 0.3 * 0.9;
	}
}

class GleanContinue ui
{
	static void Eyes(GleanPage p, double t, int many)
	{
		// it is dark, but it is not empty
		for (int i = 0; i < many; i++)
		{
			double beat = t / 90. + GleanPage.Dice(i, 5) * 9, f = beat - floor(beat);
			int turn = int(floor(beat));
			if (f < 0.12 || f > 0.72 || f > 0.4 && f < 0.43) continue;
			double x = 10 + (p.wide - 24) * GleanPage.Dice(turn * 13 + i, 61), y = 24 + 140 * GleanPage.Dice(turn * 7 + i, 62), mid = p.wide / 2;
			if (abs(x - mid) < 62) x += x < mid ? -58 : 58;
			double seen = min(1, min(f - 0.12, 0.72 - f) * 12) * 0.75;
			Color c = GleanArcade.Hue(turn + i * 2);
			int s = GleanPage.Dice(i, 9) > 0.6 ? 2 : 1, gap = 4 + 2 * s;
			p.Box(int(x), int(y), s, s, Color(int(255 * seen), c.r, c.g, c.b));
			p.Box(int(x) + gap, int(y), s, s, Color(int(255 * seen), c.r, c.g, c.b));
		}
	}

	static void Center(GleanPage p, String text, double y, double size, double shown = 99, double wave = 0)
	{
		p.Big(text, p.wide / 2 - GleanPage.BigWidth(text, size) / 2, y, size, shown, wave);
	}

	static void Draw(DoomPlayer mo, double frac)
	{
		int W = Screen.GetWidth(), H = Screen.GetHeight();
		Screen.ClearClipRect();
		Screen.Dim(0, 1, 0, 0, W, H);
		double t = mo.hopSceneTic + frac - DoomPlayer.CONT_WORD;
		if (t < 0) return;
		GleanPage p;
		p.Screen_(mo.hopSceneTic + frac);
		double mid = p.wide / 2, life = mo.hopLifeTic > 0 ? mo.hopLifeTic + frac : 0, jolt = 0;
		if (life > DoomPlayer.CONT_LIFE + 6 && life < DoomPlayer.CONT_LIFE + 26)
		{
			jolt = (DoomPlayer.CONT_LIFE + 26 - life) / 20 * 3;
			p.ox += int(frandom[Arcade](-jolt, jolt)) * p.k;
			p.oy += int(frandom[Arcade](-jolt, jolt)) * p.k;
		}
		if (life > DoomPlayer.CONT_ROAR)
		{
			// one white dot is left of it
			double f = clamp((life - DoomPlayer.CONT_ROAR) / 9, 0, 1), wide = p.wide * (1 - f) ** 3, high = max(2, 200 * (1 - min(1, f * 2.6)) ** 2);
			if (f < 1) p.Box(mid - max(1.5, wide / 2), 100 - high / 2, max(3, wide), high, 0xffffffff);
			return;
		}
		if (life <= 0) Eyes(p, t, 2 + clamp(9 - mo.hopCount, 0, 9));
		bool gone = life > 8;

		if (!gone) Center(p, "CONTINUE?", 9, 1.3, t / 3, life > 0 ? 0 : 1);

		// him: grey and dead. What comes back into him comes from the chin
		double fs = 2.5, fw = 24 * fs, fh = 29 * fs, fx = mid - fw / 2, fy = gone ? 62 - 6 * min(1, (life - 8) / 10) : 43, up = life > 0 ? clamp(life / DoomPlayer.CONT_LIFE, 0, 1) : 0;
		double seen = clamp((t - 26) / 10, 0, 1);
		if (gone)
		{
			// light in his back
			double grow = clamp((life - DoomPlayer.CONT_LIFE) / 8, 0, 1);
			if (grow > 0) DoomPlayer.DrawRays(p.ox + mid * p.k, p.oy + (fy + fh / 2) * p.k, p.k, 30 + 90 * grow, p.time, 0.9);
		}
		if (seen > 0)
		{
			let dead = TexMan.CheckForTexture("STFDEAD0", TexMan.Type_Any), alive = TexMan.CheckForTexture(life > DoomPlayer.CONT_LIFE + 4 ? "STFEVL0" : "STFGOD0", TexMan.Type_Any);
			double breathe = mo.hopCountTic < 5 && life <= 0 ? 0.25 * (1 - mo.hopCountTic / 5.) : 0;
			int cut = int(p.oy + (fy + fh * (1 - up)) * p.k);
			if (dead.IsValid() && up < 1)
			{
				Screen.SetClipRect(0, 0, W, max(1, cut));
				Vector2 o = TexMan.GetScaledOffset(dead), s = TexMan.GetScaledSize(dead);
				Screen.DrawTexture(dead, false, p.ox + (fx + 0) * p.k, p.oy + fy * p.k, DTA_DestWidthF, s.x * fs * p.k, DTA_DestHeightF, s.y * fs * p.k, DTA_TopLeft, true, DTA_Alpha, seen, DTA_Desaturate, 255, DTA_Color, int(155 + 60 * breathe) * 0x010101 | 0xff000000);
				Screen.ClearClipRect();
			}
			if (alive.IsValid() && up > 0)
			{
				Screen.SetClipRect(0, cut, W, H - cut);
				DoomPlayer.DrawArcade(alive, p.ox + fx * p.k, p.oy + fy * p.k, fs * p.k, fs * p.k, 2, 1, p.time);
				Screen.ClearClipRect();
				if (up < 1) for (int i = 0; i < 24; i++)
				{
					// the edge of it boils
					Color c = i % 4 == 0 ? Color(255, 255, 255, 255) : GleanArcade.Hue(i + int(p.time / 2));
					p.Box(fx + i * fs, fy + fh * (1 - up) - 2 - 3 * GleanPage.Dice(i, int(p.time)), fs, 3, c);
				}
			}
		}
		if (gone)
		{
			double r = life - DoomPlayer.CONT_LIFE - 4;
			if (r > 0)
			{
				// and somebody else is awake, too
				double e = min(1, r / 7), size = 0.6 + 0.9 * e * e;
				p.Lit(String.Format("GNDR%s%d", r > 3 && r < 30 ? "B" : "A", int(r / 3) % 4), mid - 62 * size, 100 - 56 * size - (r < 30 ? 0 : (r - 30) * 1.2), size);
			}
			Glass(p);
			return;
		}

		// the number
		if (t > 34)
		{
			double hit = mo.hopCountTic + frac, pop = hit < 6 ? 1 + 0.55 * (1 - hit / 6) ** 2 : 1, size = 1.75 * pop;
			String say = mo.hopCount < 0 ? "NO?" : String.Format("%d", mo.hopCount);
			if (mo.hopCount < 0) size = 1.6 + 0.05 * sin(p.time * 30);
			Center(p, say, 144 - 12 * size, size);
			if (hit < 3 && mo.hopCount >= 0) Screen.Dim(GleanArcade.Hue(mo.hopCount), 0.16 * (1 - hit / 3), 0, 0, W, H);
		}
		// the slot, the coin, and who pays
		double sy = 174;
		if (mo.hopCredit == 0)
		{
			if (mo.hopCoinTic > 0)
			{
				double c = mo.hopCoinTic + frac, y = c < 14 ? -14 + (sy - 6 + 14) * (c / 14) ** 2 : sy - 6 + (c - 14) * 1.3, dx = c < 14 ? 0 : 0;
				p.Box(mid - 9, sy + 8, 18, 3, Color(255, 60, 60, 84));
				p.Box(mid - 7, sy + 9, 14, 1, Color(255, 0, 0, 0));
				Screen.SetClipRect(0, 0, W, int(p.oy + (sy + 9) * p.k));
				p.Lit(String.Format("GNOB%s0", String.Format("%c", 65 + int(c * 0.9) % 8)), mid - 6 + dx, y);
				Screen.ClearClipRect();
				if (c >= 14 && c < 20) for (int i = 0; i < 8; i++) p.Box(mid + (i - 3.5) * (c - 13) * 1.5, sy + 6 - 2.2 * (c - 14) + 0.5 * (c - 14) ** 2 * (0.4 + 0.1 * (i % 3)), 1, 1, i % 2 ? Color(255, 255, 232, 28) : Color(255, 255, 255, 255));
			}
			else if (t > 40 && int(p.time / 13) % 2 == 0) p.Small("INSERT COIN", mid, sy, Font.CR_YELLOW, 1.5, 1, 1);
		}
		else if (int(p.time / 8) % 3) p.Small("PRESS FIRE", mid, sy, Font.CR_WHITE, 1.7, 1, 1);
		if (t > 40) p.Small(String.Format("CREDIT %d", mo.hopCredit), p.wide - 8, 188, mo.hopCredit > 0 && int(p.time / 4) % 2 ? Font.CR_WHITE : Font.CR_CYAN, 1, 1, 2);
		Glass(p);
	}

	// an old tube
	static void Glass(GleanPage p)
	{
		for (double y = 0; y < 200; y += 2) p.Box(-4, y + 1, p.wide + 8, 0.5, Color(70, 0, 0, 0));
		double roll = (p.time * 1.6) % 260 - 40;
		for (int i = 0; i < 6; i++) p.Box(-4, roll + i * 5, p.wide + 8, 5, Color(3 + 2 * (i < 3 ? i : 5 - i), 255, 255, 255));
	}
}
