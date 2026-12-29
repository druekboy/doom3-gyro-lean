// Gyro Lean: the end of a level. It is Doom's own, always. If there was an ult, one more line comes on under the
// numbers, like old tubes. If one still runs, the dragon comes through: its fire burns this very screen into the arcade, everything stays
// where it was, and Doom keeps tearing through from underneath.
class GleanClear ui
{
	bool full, line;			// the arcade came along, or only a trace of it
	bool knows;					// there was an ult, some day: it bleeds through a little
	int t;						// tics
	int gone;					// when it was over
	int lineAt;
	int combo, score;
	bool best;
	int kills[4];
	const PASS = 74;			// tics that it takes to cross the screen
	const EVERY = 40;			// one comes every so often

	void Start()
	{
		full = DoomPlayer.ShowNote(3) > 0 && !multiplayer;
		line = !full && DoomPlayer.ShowNote(0) > 0 && DoomPlayer.ShowNote(2) > 0 && !multiplayer;
		knows = !full && DoomPlayer.ShowNote(5) > 0 && glean_arcade_world && !multiplayer;
		combo = DoomPlayer.ShowNote(1);
		score = DoomPlayer.ShowNote(2);
		best = score > 0 && score > DoomPlayer.ShowNote(4);
		if (full || line) DoomPlayer.ShowNote(4, score);
		DoomPlayer.ShowNote(3, 0);
	}

	static Sound Named(String what) { return what; }

	Sound Voice(Sound what)
	{
		if (!full || t < 30) return what;
		if (what == Named("intermission/tick")) return "glean/tally";
		if (what == Named("intermission/nextstage")) return "glean/stamp";
		return what;
	}

	void Tick(DoomStatusScreen s)
	{
		t++;
		if (full)
		{
			if (s.CurState != StatusScreen.StatCount && gone == 0)
			{
				gone = t;
				S_StartSound("glean/tube", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
			}
			if (gone == 0)
			{
				if (t == 6) S_StartSound("glean/roar", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
				if (t == 14)
				{
					DoomPlayer.ShowNote(7, 2300);
					S_StartSound("glean/clear", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
				}
				if (t > 14) DoomPlayer.ShowNote(6, 1);
				if (t > PASS + 20 && Burst(t) > 0 && Burst(t - 1) <= 0) S_StartSound("glean/glitch", CHAN_AUTO, CHANF_UI, 0.14, ATTN_NONE);
				int at = Marcher(t);
				if (at == POP) S_StartSound(String.Format("glean/burst%d", 1 + (t / EVERY) % 8), CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE);
				if (at == POP + 16) S_StartSound("glean/coin", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE);
			}
		}
		if (line && s.sp_state >= 9 && lineAt == 0)
		{
			lineAt = t;
			Wire(score / 50 + s.cnt_time * 7 + combo);
		}
		if (line && lineAt > 0 && s.CurState == StatusScreen.StatCount) LampSounds(t - lineAt);
	}

	// a letter of light under Doom's numbers
	void Under(DoomStatusScreen s)
	{
		if (knows && s.CurState == StatusScreen.StatCount && t > 40) Bleed(s);
		if (!line || lineAt == 0 || s.CurState != StatusScreen.StatCount) return;
		GleanPage p;
		p.Screen_(t);
		Lamps(p);
	}

	// one of the letters that Doom writes its red words with, and its own numbers
	static TextureID Glyph(int c)
	{
		TextureID tex;
		if (c >= 48 && c <= 57) tex = TexMan.CheckForTexture(String.Format("WINUM%d", c - 48), TexMan.Type_MiscPatch);
		if (!tex.IsValid()) tex = TexMan.CheckForTexture(String.Format("fonts/bigfont/%04X.lmp", c), TexMan.Type_Any);
		return tex;
	}

	static double Wide(int c)
	{
		let tex = c == 32 ? TextureID(-1) : Glyph(c);
		if (c == 32 || !tex.IsValid()) return 8;
		Vector2 size = TexMan.GetScaledSize(tex);
		return size.x - (c >= 48 && c <= 57 ? 0 : 1);
	}

	// Doom writes them in red, like the rest. Then somebody finds the switch, and they come on like old tubes on a ceiling:
	// one after the other, each with a tink. There is always one that has to think about it. When that one is on too, they
	// all take a breath, and stay
	String lampText[3];
	int lampEnd[3];					// letters up to the end of that word
	Array<int> lampOn;				// when, in tics after the switch
	int lampLast;					// who comes last
	int lampFull;					// and then they swell

	void Wire(int seed)
	{
		lampText[0] = String.Format("COMBO %d", combo);
		lampText[1] = String.Format("%06d", score);
		lampText[2] = best ? "NEW HI-SCORE" : "";
		int n = 0;
		for (int w = 0; w < 3; w++)
		{
			for (int i = 0; i < int(lampText[w].Length()); i++) if (lampText[w].ByteAt(i) != 32) n++;
			lampEnd[w] = n;
		}
		int late = 0, most = 0;
		for (int i = 0; i < n; i++)
		{
			int on = 16 + int((36 + 1.9 * n) * GleanPage.Dice(i + 3, seed));
			lampOn.Push(on);
			if (on > most) { most = on; late = i; }
		}
		lampLast = late;
		if (GleanPage.Dice(seed, 77) < 0.88) lampOn[late] = most + 26 + int(26 * GleanPage.Dice(seed, 78));
		lampFull = lampOn[late] + 8;
	}

	bool LampLit(int i, int age) const
	{
		int mine = age - lampOn[i];
		if (mine >= 4) return true;
		if (mine >= 0) return mine != 1 && mine != 2;
		// it tries. The last one tries for longer
		if (i == lampLast) return mine > -30 && mine < -7 && GleanPage.Dice(age / 2, 60) < 0.2;
		return mine > -14 && mine < -3 && GleanPage.Dice(age, i + 30) < 0.14;
	}

	void LampSounds(int age)
	{
		if (age == 0) S_StartSound("glean/switch", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
		for (int i = 0; i < int(lampOn.Size()); i++)
		{
			if (age == lampOn[i])
			{
				if (i == lampLast) S_StartSound("glean/tinklast", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
				else S_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 0.42, ATTN_NONE, 0.9 + 0.3 * GleanPage.Dice(i, 12));
			}
			else if (age < lampOn[i] && LampLit(i, age) && !LampLit(i, age - 1)) S_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, i == lampLast ? 0.22 : 0.10, ATTN_NONE, 1.5);
		}
		if (age == lampFull) S_StartSound("glean/swell", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
	}

	void Lamps(GleanPage p)
	{
		int age = t - lineAt;
		static const int left[] = { 50, 270, 160 };
		static const int top[] = { 118, 118, 138 };
		double f = clamp((age - lampFull) / 38., 0, 1), swell = f <= 0 || f >= 1 ? 0 : f < 0.3 ? sin(f * 300) : 0.5 + 0.5 * cos((f - 0.3) / 0.7 * 180);
		DoomPlayer.ShowNote(8, 1);			// every colour there is
		// the red ones, the ink, the light: whole layers, so that nobody's edge lies on his neighbour
		for (int layer = 0; layer < 4; layer++) for (int w = 0, n = 0; w < 3; w++)
		{
			String text = lampText[w];
			double sum = 0;
			for (int i = 0; i < int(text.Length()); i++) sum += Wide(text.ByteAt(i));
			double x = int(left[w] - sum * w * (w == 1 ? 1 : 0.25));
			for (int i = 0; i < int(text.Length()); i++)
			{
				int c = text.ByteAt(i);
				double at = x;
				x += Wide(c);
				if (c == 32) continue;
				Lamp(p, Glyph(c), at, top[w], 1 + 0.2 * swell, swell, layer, LampLit(n, age), age - lampOn[n], n, c >= 48 && c <= 57);
				n++;
			}
		}
		DoomPlayer.ShowNote(8, 0);
	}

	void Lamp(GleanPage p, TextureID tex, double x, double y, double size, double glow, int layer, bool on, int mine, int n, bool red)
	{
		if (!tex.IsValid()) return;
		Vector2 o = TexMan.GetScaledOffset(tex), s = TexMan.GetScaledSize(tex);
		double k = p.k * size, kx = k / 1.2, sx = Screen.GetWidth() / 2. + (x - o.x - 160) * kx, sy = 134 * p.k + (y - o.y - 134) * k;
		if (layer == 0 && !on) Screen.DrawTexture(tex, false, sx, sy, DTA_DestWidthF, s.x * kx, DTA_DestHeightF, s.y * k, DTA_TopLeft, true, DTA_Color, red ? Color(255, 255, 255, 255) : Color(255, 236, 0, 0));
		if (layer == 1 && on) for (int i = 0; i < 9; i++) if (i != 4)
			Screen.DrawTexture(tex, false, sx + (i % 3 - 1) * kx, sy + (i / 3 - 1) * k, DTA_DestWidthF, s.x * kx, DTA_DestHeightF, s.y * k, DTA_TopLeft, true, DTA_FillColor, 0x0e061a);
		if (layer == 2 && on)
		{
			DoomPlayer.DrawArcade(tex, sx, sy, kx, k, 3, 1, t);
			double flash = max(glow * 0.45, mine >= 0 && mine < 9 ? 1 - mine / 9. : 0);
			if (flash > 0) Screen.DrawTexture(tex, false, sx, sy, DTA_DestWidthF, s.x * kx, DTA_DestHeightF, s.y * k, DTA_TopLeft, true, DTA_FillColor, 0xffffff, DTA_Alpha, flash);
		}
		// it spits as it strikes, in Doom's own pixels
		if (layer == 3 && mine >= 0 && mine < 12) for (int i = 0; i < (n == lampLast ? 12 : 5); i++)
		{
			double way = GleanPage.Dice(n, i + 100) * 360, far = n == lampLast ? 1.7 : 1.;
			double bx = p.wide / 2 + (x + s.x / 2 - 160) / 1.2 + cos(way) * mine * 1.3 * far, by = y + 6 + sin(way) * mine * 0.7 * far + 0.08 * mine * mine;
			p.Box(int(bx), int(by), 1, 1, mine < 3 ? Color(255, 255, 255, 255) : GleanArcade.Hue(n + i));
		}
	}

	// The arcade behind Doom's screen: a thin strip of it for a moment, and it is gone again
	void Bleed(DoomStatusScreen s)
	{
		GleanPage p;
		p.Screen_(t);
		bool hard = Burst(t + 60) > 0;
		for (int i = 0; i < 3; i++)
		{
			double h, x, y, w;
			[h, x, y, w] = Tear(t + 60, i, hard, p.wide);
			if (h <= 0) continue;
			int l = int(x * p.k), u = int(y * p.k);
			Screen.SetClipRect(l, u, int(w * p.k), max(2, int(h * p.k)));
			DoomPlayer.DrawNight(t);
			DoomPlayer.ShowNote(8, 1);
			Numbers(s, p, true);
			DoomPlayer.ShowNote(8, 0);
			Screen.ClearClipRect();
		}
	}

	// ---------------------------------------------------------------- the whole of it
	// 0 to 1 while Doom breaks through harder than usual: a moment, every five or six seconds
	static double Burst(int at)
	{
		int turn = at / 190, from = 20 + int(GleanPage.Dice(turn, 3) * 150);
		int b = at % 190 - from;
		return b >= 0 && b < 5 ? 1 - b / 7. : 0;
	}

	// One quiet strip, now and then two. Returns how high it is, 0 for none
	static double, double, double, double Tear(int at, int i, bool hard, double wide)
	{
		int slot = at / 5;
		if (!hard && (i > 0 || GleanPage.Dice(slot, i + 50) > 0.09)) return 0, 0, 0, 0;
		double h = 1.6 + (hard ? 7 : 3) * GleanPage.Dice(slot, i + 70), w = wide * (0.14 + 0.34 * GleanPage.Dice(slot, i + 95));
		return h, (wide - w) * GleanPage.Dice(slot, i + 90), 12 + 170 * GleanPage.Dice(slot, i + 60), w;
	}

	// how far the fire has come in this strip
	double Front(double y, double wide)
	{
		return (t - 10) * (wide + 150) / PASS - 40 - 26 * GleanPage.Dice(int(y / 14), 8) - 10 * sin(y * 5 + t * 20);
	}

	// Doom, in one piece of the screen
	void Real(DoomStatusScreen s, GleanPage p, double x, double y, double w, double h)
	{
		int l = max(0, int(x * p.k)), u = max(0, int(y * p.k)), r = min(Screen.GetWidth(), int((x + w) * p.k) + 1), b = min(Screen.GetHeight(), int((y + h) * p.k));
		if (r - l < 2 || b - u < 1) return;
		Screen.SetClipRect(l, u, r - l, b - u);
		s.bg.drawBackground(StatusScreen.StatCount, false, false);
		s.RealStats();
		Screen.ClearClipRect();
	}

	bool Over(DoomStatusScreen s)
	{
		if (!full) return false;
		GleanPage p;
		p.Screen_(t);
		if (gone > 0)
		{
			// and out: the picture falls into a line, and behind it is Doom
			double f = (t - gone) / 7.;
			if (f >= 1.6) return false;
			double open = clamp(f, 0, 1) ** 2, half = 100 * (1 - open);
			s.bg.drawBackground(s.CurState, true, s.snl_pointeron);
			if (f < 1)
			{
				Screen.SetClipRect(0, int((100 - half) * p.k), Screen.GetWidth(), max(1, int(2 * half * p.k)));
				DoomPlayer.DrawNight(t);
				Screen.ClearClipRect();
				p.Box(0, 100 - half - 1, p.wide, 2, 0xffffffff);
				p.Box(0, 100 + half - 1, p.wide, 2, 0xffffffff);
			}
			else p.Box(p.wide / 2 * (f - 1) / 0.6, 99.5, p.wide * (1 - (f - 1) / 0.6), 1, 0xffffffff);
			return true;
		}
		double edge = Front(100, p.wide) + 40;
		if (t < 10)
		{
			s.bg.drawBackground(StatusScreen.StatCount, false, false);
			s.RealStats();
			Dragon(p);
			Breath(p);
			return true;
		}
		DoomPlayer.DrawNight(t);
		Numbers(s, p);
		if (t > PASS) March(p);
		// where the fire has not been yet
		if (Front(0, p.wide) < p.wide + 40) for (double y = 0; y < 200; y += 14)
		{
			double x = Front(y, p.wide);
			if (x < p.wide) Real(s, p, x, y, p.wide - x, 14);
		}
		if (Front(0, p.wide) < p.wide + 40) for (double y = 0; y < 200; y += 14)
		{
			// it burns along the seam, one small fire above the other
			int n = int(y / 14);
			double x = Front(y, p.wide);
			Fire(p, x - 13, y + 11, 2 + (n + t / 6) % 2, n * 0.45, n);
			Fire(p, x, y + 16, 3 + (n * 3 + t / 5) % 2, n * 0.45 + 0.6, n + 3);
		}
		else
		{
			// Doom underneath
			for (int i = 0; i < 3; i++)
			{
				double h, x, y, w;
				[h, x, y, w] = Tear(t, i, Burst(t) > 0, p.wide);
				if (h > 0) Real(s, p, x, y, w, h);
			}
		}
		Dragon(p);
		Breath(p);
		return true;
	}

	// one of Doom's own pictures, in Doom's own place
	void Doom(TextureID tex, double x, double y, int style = 3)
	{
		if (!tex.IsValid()) return;
		double k = Screen.GetHeight() / 200., kx = k / 1.2;
		Vector2 o = TexMan.GetScaledOffset(tex);
		DoomPlayer.DrawArcade(tex, Screen.GetWidth() / 2. + (x - o.x - 160) * kx, (y - o.y) * k, kx, k, style, 1, t);
	}

	double Digits(String text, double right, double y)
	{
		for (int i = text.Length() - 1; i >= 0; i--)
		{
			String c = text.Mid(i, 1);
			let tex = TexMan.CheckForTexture(c == "%" ? "WIPCNT" : c == ":" ? "WICOLON" : "WINUM" .. c, TexMan.Type_MiscPatch);
			if (!tex.IsValid()) continue;
			Vector2 size = TexMan.GetScaledSize(tex);
			right -= size.x;
			Doom(tex, right, y);
		}
		return right;
	}

	void Row(GleanPage p, DoomStatusScreen s, TextureID label, String name, double y, int count, int most, int hue)
	{
		if (label.IsValid()) Doom(label, 50, y);
		int part = count < 0 ? 0 : most > 0 ? count * 100 / most : 100;
		double cx = p.wide / 2, x = cx - 22, w = 56;
		// a tube like those for health and armor, lying down
		p.Box(x - 3, y - 1, w + 6, 13, 0xff0c051a);
		p.Box(x - 2, y, w + 4, 11, 0xffffc424);
		p.Box(x - 2, y, w + 4, 1, 0xfffff0b4);
		p.Box(x - 2, y + 10, w + 4, 1, 0xff9e6014);
		p.Box(x - 1, y + 1, w + 2, 9, 0xff0c051a);
		for (int i = 0; i < 14; i++)
		{
			bool on = part * 14 > i * 100;
			Color c = part >= 100 ? GleanArcade.Hue(i / 2 + t / 4) : GleanArcade.Hue(hue);
			double gleam = 1 - min(abs(t * 0.3 % 20 - i), 1.6) / 1.6;
			if (!on) p.Box(x + i * 4, y + 2, 3.2, 7, 0xff2a1454);
			else
			{
				p.Box(x + i * 4, y + 2, 3.2, 7, Color(255, int(c.r + (255 - c.r) * gleam * 0.7), int(c.g + (255 - c.g) * gleam * 0.7), int(c.b + (255 - c.b) * gleam * 0.7)));
				p.Box(x + i * 4, y + 2, 3.2, 1.6, Color(150, 255, 255, 255));
			}
		}
		if (count >= 0) Digits(String.Format("%d%%", part), 270, y);
	}

	static String Clock(int sec) { return String.Format("%d:%02d", sec / 60, sec % 60); }

	void Numbers(DoomStatusScreen s, GleanPage p, bool trace = false)
	{
		double cx = p.wide / 2;
		if (s.wbs.LName0.IsValid())
		{
			Vector2 size = TexMan.GetScaledSize(s.wbs.LName0), o = TexMan.GetScaledOffset(s.wbs.LName0);
			Doom(s.wbs.LName0, 160 - size.x / 2 + o.x, 5 + o.y);
			size.y += size.y / 4;
			let f = s.finishedPatch;
			if (f.IsValid())
			{
				Vector2 fs = TexMan.GetScaledSize(f), fo = TexMan.GetScaledOffset(f);
				Doom(f, 160 - fs.x / 2 + fo.x, 5 + size.y + fo.y);
			}
		}
		else p.Small(s.lnametexts[0].MakeUpper(), cx, 8, Font.CR_YELLOW, 2, 1, 1);
		double lh = IntermissionFont.GetHeight() * 3 / 2;
		Row(p, s, s.Kills, "KILLS", 50, s.cnt_kills[0], s.wbs.maxkills, 0);
		Row(p, s, s.Items, "ITEMS", 50 + lh, s.cnt_items[0], s.wbs.maxitems, 2);
		Row(p, s, s.P_secret, "SECRET", 50 + 2 * lh, s.cnt_secret[0], s.wbs.maxsecret, 5);
		Doom(s.Timepic, 8, 168);
		if (s.cnt_time >= 0) Digits(Clock(s.cnt_time), 152, 168);
		if (s.wbs.partime > 0)
		{
			Doom(s.Par, 168, 168);
			if (s.cnt_par >= 0) Digits(Clock(s.cnt_par), 312, 168);
		}
		if (trace) return;
		// what it was all worth, on the screen that every machine has
		double up = clamp((t - PASS) / 60., 0, 1);
		p.Box(cx - 98, 186, 196, 12, 0xff0c051a);
		p.Box(cx - 97, 187, 194, 10, 0xff1a0a3e);
		for (double y = 187; y < 197; y += 2) p.Box(cx - 97, y, 194, 0.8, 0x50000010);
		static const int cr[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
		p.Small(String.Format("COMBO x%d", combo), cx - 92, 188, Font.CR_CYAN);
		if (best && up >= 1 && t % 20 < 12) p.Small("NEW HI-SCORE!", cx, 188, Font.CR_YELLOW, 1, 1, 1);
		else p.Small(String.Format("HI %06d", max(DoomPlayer.ShowNote(4), score)), cx, 188, Font.CR_GRAY, 1, 1, 1);
		p.Small(String.Format("%06d", int(score * up)), cx + 92, 188, up < 1 ? Font.CR_WHITE : cr[t / 5 % 6], 1, 1, 2);
		if (s.sp_state >= 9) Rank(s, p, cx + 97, 44);
	}

	// how it went, struck into its gold
	int rankAt;
	void Rank(DoomStatusScreen s, GleanPage p, double x, double y)
	{
		if (rankAt == 0) rankAt = t;
		double a = t - rankAt, size = a < 5 ? 3.4 - 0.4 * a : a < 8 ? 1.4 : 1.5;
		int k = s.wbs.maxkills > 0 ? s.cnt_kills[0] * 100 / s.wbs.maxkills : 100, i = s.wbs.maxitems > 0 ? s.cnt_items[0] * 100 / s.wbs.maxitems : 100, q = s.wbs.maxsecret > 0 ? s.cnt_secret[0] * 100 / s.wbs.maxsecret : 100;
		int all = (k * 2 + i + q) / 4;
		String grade = k >= 100 && q >= 100 ? "S" : all >= 80 ? "A" : all >= 55 ? "B" : "C";
		double mx = x + 25.5, my = y + 25.5;
		if (a >= 5) DoomPlayer.DrawRays(mx * p.k, my * p.k, p.k, min(46, (a - 4) * 9), t, grade == "S" ? 1 : 0.55);
		if (a >= 5 && a < 14) for (int n = 0; n < 12; n++)
		{
			Color c = GleanArcade.Hue(n);
			p.Box(mx + cos(n * 30) * (20 + 5 * (a - 5)), my + sin(n * 30) * (20 + 5 * (a - 5)), 3, 3, Color(int(255 * (14 - a) / 9), c.r, c.g, c.b));
		}
		p.Lit("GNMEDAL", mx - 19 * size, my - 19 * size, size);
		p.Lit(String.Format("GNW%02X", grade.ByteAt(0)), mx - 10 * size, my - 11 * size, size);
	}

	// ---------------------------------------------------------------- the dragon
	// where its mouth is
	Vector2 Mouth(GleanPage p, double at)
	{
		Vector2 d = Place(p, at);
		return d + (110, 42);
	}

	Vector2 Place(GleanPage p, double at)
	{
		if (at < PASS + 12) return (-128 + (at - 4) * (p.wide + 170) / PASS, 34 + 14 * sin(at * 4));
		// back again, and this time it stays
		double come = clamp((at - PASS - 12) / 26, 0, 1);
		come = 1 - (1 - come) ** 3;
		return (-128 + 72 * come, 62 + 3 * sin(at * 7));
	}

	void Dragon(GleanPage p)
	{
		Vector2 d = Place(p, t);
		bool pass = t < PASS + 12, open = pass || Fires();
		static const int flap[] = { 0, 1, 2, 3, 2, 1 };
		if (d.x < p.wide) p.Lit(String.Format("GNDR%s%d", open ? "B" : "A", flap[t / (pass ? 3 : 5) % 6]), d.x, d.y);
	}

	// One small fire, standing upright: the same as on the horns of the bar. size 0 to 4, x and y are where it stands
	void Fire(GleanPage p, double x, double y, int size, double hue, int beat)
	{
		static const int wide[] = { 9, 13, 15, 21, 25 };
		static const int high[] = { 12, 16, 21, 27, 34 };
		p.time = t + hue * 6.25;
		p.Lit(String.Format("GNFR%d%d", size, (t / 3 + beat) % 4), int(x) - wide[size] / 2, int(y) - high[size] + 1);
		p.time = t;
	}

	// What it spits: one fire after the other. They leave small, grow on their way, and burn out where they come down
	const EACH = 2;
	void Breath(GleanPage p)
	{
		for (int from = (t - 26) / EACH * EACH + EACH; from <= t; from += EACH)
		{
			int age = t - from, n = from / EACH;
			if (from < 4) continue;
			if (from < PASS + 12)
			{
				if (t >= PASS + 12) continue;
				static const int grow[] = { 0, 1, 2, 3, 3, 4, 4, 4, 3, 2, 1, 0 };
				if (age > 21) continue;
				Vector2 m = Mouth(p, t);
				Fire(p, m.x + 2 + age * 4.6, m.y + 6 + age * 1.1 + 0.035 * age * age + (n % 3 - 1) * age * 0.55, grow[age / 2], n * 0.45, n);
				continue;
			}
			int at = Marcher(from);
			if (at < -15 || at > 2) continue;
			static const int size[] = { 0, 1, 2, 3, 3, 4, 4, 4, 3, 2, 1, 0 };
			double f = min(age / 12., 1);
			Vector2 m = Mouth(p, from), to = (152 + (n % 3 - 1) * 11, GROUND + 1 + n % 2 * 2);
			Fire(p, m.x + 2 + (to.x - m.x - 2) * f, m.y + 6 + (to.y - m.y - 6) * f * (0.45 + 0.55 * f), size[min(age / 2, 11)], n * 0.45, n);
		}
	}

	// ---------------------------------------------------------------- they still come. In Doom they are Doom's, in the fire they are not
	const POP = 9;				// tics after the fire has them
	const GROUND = 160;

	// tics since the fire got the one that is on now
	int Marcher(int at) const
	{
		if (at < PASS + 44) return -999;
		return (at - PASS - 44) % EVERY - 30;
	}

	bool Fires() const
	{
		int m = Marcher(t);
		return m > -16 && m < 4;
	}

	void March(GleanPage p)
	{
		static const String who[] = { "POSS", "TROO", "SPOS", "SARG", "TROO", "BOSS" };
		static const String made[] = { "GRU", "IMP", "SHO", "PIG", "IMP", "BAR" };
		double spot = 152;		// where the fire gets them
		// three of them on their way at once
		for (int n = 2; n >= 0; n--)
		{
			int at = Marcher(t);
			if (at < -900) return;
			int turn = (t - PASS - 44) / EVERY + n;
			at -= n * EVERY;
			double x = spot - min(at, 0) * 2.1;
			if (x > p.wide + 40) continue;
			int kind = turn % 6;
			if (at < 0)
			{
				static const String step[] = { "A3A7", "B3B7", "C3C7", "D3D7" };
				let tex = TexMan.CheckForTexture(who[kind] .. step[t / 5 % 4], TexMan.Type_Sprite);
				if (!tex.IsValid()) tex = TexMan.CheckForTexture(who[kind] .. step[t / 5 % 4].Left(2), TexMan.Type_Sprite);
				if (!tex.IsValid()) continue;
				Vector2 size = TexMan.GetScaledSize(tex);
				double s = 0.74;
				Screen.DrawTexture(tex, false, (x - size.x * s / 2) * p.k, (GROUND - size.y * s) * p.k, DTA_DestWidthF, size.x * s * p.k, DTA_DestHeightF, size.y * s * p.k, DTA_TopLeft, true);
				continue;
			}
			if (at < POP)
			{
				String name = String.Format("GC%s%s", made[kind], at % 4 < 2 ? "A" : "C");
				let tex = TexMan.CheckForTexture(name, TexMan.Type_Any);
				if (!tex.IsValid()) continue;
				int w, h;
				[w, h] = TexMan.GetSize(tex);
				double s = (h > 100 ? 0.5 : h > 80 ? 0.52 : 0.55) * (1 + 0.04 * at), jump = 4 * abs(sin(at * 40));
				p.Lit(name, spot - w * s / 2, GROUND - h * s - jump, s);
				if (at < 2) p.Box(spot - w * s / 2, GROUND - h * s, w * s, h * s, Color(200, 255, 255, 255));
				continue;
			}
			int b = at - POP;
			if (b < 12)
			{
				// up in blocks
				for (int i = 0; i < 34; i++)
				{
					double way = i * 137.5, go = (2 + 4.5 * GleanPage.Dice(i, turn)) * b ** 0.75, s = (4 - b * 0.25) * (0.5 + GleanPage.Dice(i, turn + 1));
					Color c = GleanArcade.Hue(i + b / 2);
					p.Box(spot + cos(way) * go * 1.3, GROUND - 20 + sin(way) * go + 0.12 * b * b, s, s, b < 3 && i % 2 ? Color(255, 255, 255, 255) : Color(int(255 * (1 - b / 12.)), c.r, c.g, c.b));
				}
			}
			// what it was worth goes to the counter
			if (b < 16)
			{
				double f = b / 16., cx = p.wide / 2 + 70;
				p.Lit(String.Format("GNOB%s0", String.Format("%c", 65 + b % 8)), spot + (cx - spot) * f - 6, GROUND - 26 + (190 - GROUND + 26) * f - 60 * sin(f * 180) - 6);
			}
		}
	}
}
