// Gyro Lean: "CONTINUE?" You have no coin. The machine has one.

extend class DoomPlayer
{
	native static void SecondRun();		// this level from the start, as it is now

	const CONT_WORD = 36;			// after a second of nothing
	const CONT_EVERY = 38;			// tics for each number
	const CONT_FALL = 26;			// how long the coin falls, until it is in
	const CONT_LIFE = 40;			// from the chin up
	const CONT_SURGE = 58;			// from the first beat of his heart until it bursts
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
			if (hopLifeTic == CONT_LIFE) A_StartSound("glean/surge", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			if (hopLifeTic >= CONT_LIFE + CONT_SURGE) RewindStart();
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
	void SecondStart()
	{
		SceneSet(SCENE_Second);
		A_StartSound("glean/reborn", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		A_SetPitch(0);
	}

	void SecondThink()
	{
		int t = hopSceneTic;
		if (t == 24)
		{
			// it is in you now: once around, and back in
			hopPower = 6;
			GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 1.6);
			GleanArcade.Bits(pos + (AngleToVector(angle, 30), 30), 16, 5, 7, 14, 26, 4);
			GleanArcade.Flare(pos + (0, 0, 34), 4, 260, 16);
			hopArcadeLeft = 26;
			A_QuakeEx(1.2, 1.2, 1.2, 10, 0, 64, "", QF_SCALEDOWN);
		}
		if (t == 90)
		{
			Inventory.PrintPickupMessage(true, "Picked up a second chance.");
			A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_DEFAULT, 1);
			player.bonuscount = 6;
		}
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
		double surge = life > DoomPlayer.CONT_LIFE ? clamp((life - DoomPlayer.CONT_LIFE) / DoomPlayer.CONT_SURGE, 0, 1) : 0;
		if (surge > 0)
		{
			jolt = surge * surge * 4;
			p.ox += int(frandom[Arcade](-jolt, jolt)) * p.k;
			p.oy += int(frandom[Arcade](-jolt, jolt)) * p.k;
		}
		if (life <= 0) Eyes(p, t, 2 + clamp(9 - mo.hopCount, 0, 9));
		bool gone = life > 8;

		if (!gone) Center(p, "CONTINUE?", 9, 1.3, t / 3, life > 0 ? 0 : 1);

		// him: grey and dead. What comes back into him comes from the chin
		// his heart: he jumps a little with every beat, and they come faster
		static const double beat[] = { 0, 17, 30, 39, 46, 51, 55 };
		double pound = 0;
		if (surge > 0) for (int i = 0; i < 7; i++)
		{
			double since = life - DoomPlayer.CONT_LIFE - beat[i];
			if (since >= 0 && since < 9) pound = max(pound, (1 - since / 9) ** 2);
		}
		double rush = clamp((surge - 0.80) / 0.20, 0, 1), fs = 2.5 * (1 + 0.16 * pound + 0.35 * surge + 7 * rush ** 3), fw = 24 * fs, fh = 29 * fs, up = life > 0 ? clamp(life / DoomPlayer.CONT_LIFE, 0, 1) : 0;
		double fx = mid - fw / 2, fy = gone ? 79 + 21 * min(1, (life - 8) / 14) - fh / 2 : 43;
		double seen = clamp((t - 26) / 10, 0, 1);
		if (gone)
		{
			// light in his back, more with every beat
			if (surge > 0)
			{
				DoomPlayer.DrawRays(p.ox + mid * p.k, p.oy + 100 * p.k, p.k, 40 + 190 * surge + 26 * pound, p.time * (1 + surge), 0.55 + 0.45 * surge);
				for (int i = 0; i < 7; i++)
				{
					// a ring for each of them
					double since = life - DoomPlayer.CONT_LIFE - beat[i];
					if (since < 0 || since > 20) continue;
					double r = 26 + since * (7 + i);
					int parts = 40;
					for (int k = 0; k < parts; k++)
					{
						double a = k * 360. / parts;
						Color c = GleanArcade.Hue(i + k * 6 / parts);
						p.Box(mid + cos(a) * r - 1.5, 100 + sin(a) * r - 1.5, 3, 3, Color(int(255 * (1 - since / 20)), c.r, c.g, c.b));
					}
				}
				// it flows into him from everywhere
				for (int i = 0; i < 46; i++)
				{
					double f = (p.time * (0.02 + 0.035 * surge) + GleanPage.Dice(i, 1)) % 1., a = GleanPage.Dice(i, 2) * 360, r = (1 - f) ** 2 * 190 + 24;
					Color c = GleanArcade.Hue(i);
					double s = 1 + 2.5 * (1 - f);
					p.Box(mid + cos(a) * r * 1.3, 100 + sin(a) * r, s, s, Color(int(255 * min(1, f * 4)), c.r, c.g, c.b));
				}
			}
		}
		if (seen > 0)
		{
			let dead = TexMan.CheckForTexture("STFDEAD0", TexMan.Type_Any), alive = TexMan.CheckForTexture(surge > 0.8 ? "STFEVL0" : "STFGOD0", TexMan.Type_Any);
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
			if (rush > 0) Screen.Dim(0xffffff, rush * rush, 0, 0, W, H);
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

	// the time you spent, running back
	static void Clock(DoomPlayer mo, double frac)
	{
		double t = mo.hopSceneTic + frac, seen = clamp((t - 34) / 10, 0, 1) * clamp((DoomPlayer.BACK_RISE + DoomPlayer.BACK_LONG + 2 - t) / 6, 0, 1);
		if (seen <= 0) return;
		GleanPage p;
		p.Screen_(t);
		int tics = mo.BackClock(frac), s = tics / 35;
		DoomPlayer.ShowNote(8, 1);
		String say = String.Format("%d:%02d.%02d", s / 60, s % 60, (tics % 35) * 100 / 35);
		double x = p.wide / 2 - GleanPage.BigWidth(say, 1.2) / 2, y = 16 - 40 * (1 - seen);
		p.Big(say, x, y, 1.2);
		// two arrows to the left: back
		for (int i = 0; i < 2; i++) for (int k = 0; k < 7; k++)
		{
			Color c = GleanArcade.Hue(k + int(t / 3));
			p.Box(x - 26 + i * 9 + k, y + 13 - k, 1.01, 2 * k + 1, c);
		}
		DoomPlayer.ShowNote(8, 0);
	}

	// an old tube
	static void Glass(GleanPage p)
	{
		for (double y = 0; y < 200; y += 2) p.Box(-4, y + 1, p.wide + 8, 0.5, Color(70, 0, 0, 0));
		double roll = (p.time * 1.6) % 260 - 40;
		for (int i = 0; i < 6; i++) p.Box(-4, roll + i * 5, p.wide + 8, 5, Color(3 + 2 * (i < 3 ? i : 5 - i), 255, 255, 255));
	}
}
