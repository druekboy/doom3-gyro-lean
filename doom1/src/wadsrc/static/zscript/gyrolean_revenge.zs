// Gyro Lean: DRACO'S REVENGE. What you see in the one machine that somebody pushed into a corner: a sky you know, a castle with two
// towers, a black dragon on one side, a golden one on the other, and somebody between them. The picture stands. The only thing
// that is alive in it is the golden one, and only because you put something in

extend class DoomPlayer
{
	bool hopAlone;			// she is out of there, and so is he. Only the black one is left, and he has turned round

	// what the golden one does: which picture of her, and how far she stands from where it was made
	clearscope String, double, double Golden() const
	{
		int t = hopStageTic, at = Level.maptime;
		String rest = String.Format("GNZA%d", at / 9 % 6), look = String.Format("GNZB%d", at / 8 % 6), near = String.Format("GNZC%d", at / 8 % 6);
		if (hopScene != SCENE_Draco) return "", 0, 0;
		switch (hopStage)
		{
		case STAGE_One:
			// her head comes round to you
			if (t < 34) return rest, 0, 12;
			if (t < 50) return String.Format("GNZT%d", (t - 34) / 4), 0, 12;
			return look, 0, 12;
		case STAGE_Two:
			// and to him
			if (t < 36) return look, 0, 12;
			if (t < 84)
			{
				double k = (t - 36) / 48.;
				return String.Format("GNZG%d", (t - 36) / 6), 0, 12 - 11 * k;
			}
			return near, 0, 1;
		case STAGE_In:
			t -= SURGE_AT;
			if (t < 4) return "GNZC0", 0, 1;
			if (t < 88) return String.Format("GNZW%d", (t - 4) / 7), 0, 0;
			return String.Format("GNZH%d", at / 6 % 6), 0, 0;
		}
		return rest, 0, 12;
	}
	const WRAPPED = 88;
}

extend class GleanPanes
{
	const FINE = 192;		// so many dots, of which 160 are seen
	const RIM = 16;
	private static void Dot_(Canvas c, double x, double y, double w, double h, Color tint) { c.Clear(int(RIM + x), int(RIM + y), int(RIM + x + w), int(RIM + y + h), tint | 0xff000000); }
	private static void All_(Canvas c, String what, double dx = 0, double dy = 0, double alpha = 1, int style = STYLE_Translucent, double lit = 1)
	{
		int g = int(255 * clamp(lit, 0, 1));
		c.DrawTexture(Tex(what), false, RIM + dx, RIM + dy, DTA_TopLeft, true, DTA_DestWidthF, 160., DTA_DestHeightF, 160., DTA_Alpha, alpha, DTA_LegacyRenderStyle, style, DTA_Color, Color(255, g, g, g));
	}
	private static void Fill_(Canvas c, String what, double dx, double dy, double alpha, Color tint, int style = STYLE_Stencil)
	{
		c.DrawTexture(Tex(what), false, RIM + dx, RIM + dy, DTA_TopLeft, true, DTA_DestWidthF, 160., DTA_DestHeightF, 160., DTA_Alpha, alpha, DTA_FillColor, tint, DTA_LegacyRenderStyle, style);
	}
	// a wall of Doom's, small. s: dots for one of its own
	private static void Wall_(Canvas c, String what, int x, int y, int w, int h, double s, double lit, int from = 0)
	{
		let t = Tex(what);
		Vector2 z = TexMan.GetScaledSize(t) * s;
		int g = int(255 * lit);
		c.SetClipRect(RIM + x, RIM + y, w, h);
		for (double b = 0; b < h; b += z.y) for (double a = -from; a < w; a += z.x)
			c.DrawTexture(t, false, RIM + x + a, RIM + y + b, DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, Color(255, g, g, g));
		c.ClearClipRect();
	}
	// a tower like the one of a chess set
	private static void Rook(Canvas c, int x, bool right)
	{
		Wall_(c, "MARBLE2", x, 46, 14, 76, 0.30, 0.72, x);
		Wall_(c, "MARBLE2", x - 3, 38, 20, 9, 0.30, 0.78, x + 7);
		for (int i = 0; i < 4; i++) Wall_(c, "MARBLE2", x - 3 + i * 5 + (i > 1 ? 1 : 0), 33, 4, 5, 0.30, 0.78, x + 7 + i * 5);
		for (int i = 0; i < 14; i++) c.Dim(0, 0.75 * (right ? i : 13 - i) / 13., RIM + x + i, RIM + 46, 1, 76);
		for (int i = 0; i < 20; i++) c.Dim(0, 0.7 * (right ? i : 19 - i) / 19., RIM + x - 3 + i, RIM + 33, 1, 14);
		Dot_(c, x - 3, 47, 20, 1, 0x0a090c);
		Dot_(c, x + 6, 54, 2, 6, 0x08060a);
	}
	private static void Guard(Canvas c, String what, double s, double x, double y)
	{
		let t = Tex(what);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * s;
		c.DrawTexture(t, false, RIM + x - z.x / 2, RIM + y - z.y, DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, Color(255, 118, 112, 118));
		if (Level.maptime / 7 % 23 == int(x) % 23) return;		// (they blink. That is all they do)
		Dot_(c, x - 1.5, y - z.y * 0.86, 1, 1, 0x70d030);
		Dot_(c, x + 0.5, y - z.y * 0.86, 1, 1, 0x70d030);
	}

	// where they are
	private static void Castle(Canvas c)
	{
		c.Clear(0, 0, FINE, FINE, 0xff140e18);
		c.SetClipRect(RIM, RIM, 160, 160);
		c.DrawTexture(Tex("SKY1"), false, RIM - 20, RIM, DTA_TopLeft, true, DTA_DestWidthF, 206., DTA_DestHeightF, 103., DTA_Color, Color(255, 158, 140, 191));
		c.ClearClipRect();
		Guard(c, "TROOA1", 0.16, 53, 34);
		Guard(c, "POSSA1", 0.16, 107, 34);
		Wall_(c, "MARBLE2", 0, 86, 160, 34, 0.30, 0.34);
		for (int x = -2; x < 160; x += 8) Wall_(c, "MARBLE2", max(x, 0), 82, x < 0 ? 3 : min(5, 160 - x), 4, 0.30, 0.34, x + 9);
		Rook(c, 46, false);
		Rook(c, 100, true);
		Wall_(c, "MARBLE1", 64, 80, 32, 42, 0.30, 0.45);
		for (int x = 64; x < 96; x += 8) Wall_(c, "MARBLE1", x, 76, 5, 4, 0.30, 0.45, x);
		c.DrawTexture(Tex("BIGDOOR7"), false, RIM + 71, RIM + 100, DTA_TopLeft, true, DTA_DestWidthF, 18., DTA_DestHeightF, 20., DTA_Color, Color(255, 107, 107, 107));
		Dot_(c, 70, 99, 20, 2, 0x0c0b0e);
		All_(c, "GNZGRND");
		Guard(c, "TROOA1", 0.24, 57, 122);
		Guard(c, "POSSA1", 0.24, 66, 121);
		Guard(c, "POSSA1", 0.24, 94, 121);
		Guard(c, "TROOA1", 0.24, 103, 122);
	}

	// its letters: three by five, each dot s big, and a dark line around them
	private static double Say_(Canvas c, String text, double cx, double top, int s, Color tint, int shown = 99)
	{
		static const int looks[] = { 0x7927, 0x79A7, 0x7497, 0x6B6D, 0x7B6F, 0x7492, 0x5B6F, 0x6282, 0x388E, 0x6BAD, 0x2BED, 0x5BED, 0x4927, 0x6BA4, 0x5A92, 0x0002, 0x6B6E, 0x72CF, 0x73E7, 0x2C97 };
		String letters = "CEINOTU?SRAHLPY.D321";
		int x0 = int(RIM + cx - (text.Length() * 4 - 1) * s / 2.), y0 = int(RIM + top);
		for (int pass = 0; pass < 2; pass++) for (int i = 0, x = x0; i < min(shown, int(text.Length())); i++, x += 4 * s)
		{
			int at = letters.IndexOf(text.Mid(i, 1));
			if (at < 0) continue;
			for (int k = 0; k < 15; k++) if (looks[at] >> (14 - k) & 1)
			{
				int a = x + k % 3 * s, b = y0 + k / 3 * s;
				if (pass == 0) c.Clear(a - 1, b - 1, a + s + 2, b + s + 2, 0xff12061e);
				else
				{
					c.Clear(a, b, a + s, b + s, tint | 0xff000000);
					if (k < 3) c.Clear(a, b, a + s, b + 1, 0xfffffbe8);
				}
			}
		}
		return y0;
	}

	// He comes when you come: out of the dark behind the glass, where you are, and as far as you are
	private static void Knight(Canvas c, DoomPlayer mo, double lit)
	{
		double k = mo.hopScene == DoomPlayer.SCENE_Draco && mo.hopStage <= DoomPlayer.STAGE_Sheet ? mo.hopKnight : 1;
		if (k <= 0) return;
		bool walks = k < 1;
		double far = 1 - k, s = 1 + 0.95 * far * far + 0.25 * far, g = 255 * lit * (0.22 + 0.78 * clamp(k * 1.5 - 0.45, 0, 1));
		// (his feet are at 80, 152)
		double w = 160 * s, x = 80 - 80 * s - 13 * far, y = 152 + 62 * far - 152 * s;
		c.SetClipRect(RIM, RIM, 160, 160);
		c.DrawTexture(Tex(walks ? "GNZN" .. int(mo.hopKnightStep * 8) % 8 : "GNZK0"), false, RIM + x, RIM + y, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, w, DTA_Color, Color(255, int(g), int(g), int(g)));
		c.ClearClipRect();
	}

	// what is in it, without a word
	private static void Tableau(Canvas c, DoomPlayer mo)
	{
		int at = Level.maptime, st = mo.hopStage, t = mo.hopStageTic - DoomPlayer.SURGE_AT;
		bool goes = mo.hopScene == DoomPlayer.SCENE_Draco && st == DoomPlayer.STAGE_In;
		Castle(c);
		if (mo.hopAlone)
		{
			c.Dim(0, 0.45, RIM, RIM, 160, 160);
			double b = 0.75 + 0.25 * sin(at * 3.1);
			All_(c, String.Format("GNZV%d", at / 12 % 4), 0, 2);
			All_(c, "GNZHATE", 0, 0, b, STYLE_Add);
			All_(c, "GNZEDGE");
			return;
		}
		double grown = goes ? clamp((t - 10) / 80., 0, 1) : 0, left = goes && mo.hopOut ? mo.hopStageTic - mo.hopOut : -1;
		if (goes && t < 0) at = mo.hopStageTic - DoomPlayer.SURGE_AT - t;		// not a breath
		if (left < 0) All_(c, "GNZPOOL", 0, 0, 0.92 + 0.08 * sin(at * 5), STYLE_Add);
		All_(c, String.Format("GNZX%d", at / 13 % 4), 0, 12);
		if (left > 26)
		{
			// a place where somebody stood
			All_(c, "GNZEDGE");
			c.Dim(0, 0.35, RIM, RIM, 160, 160);
			return;
		}
		if (grown > 0)
		{
			c.Dim(0, 0.25 * grown, RIM, RIM, 160, 160);
			All_(c, String.Format("GNZRAY%d", Level.maptime / 3 % 4), 0, 0, grown * (left < 0 ? 1 : 1 - left / 27.), STYLE_Add);
		}
		String who;
		double dx, dy;
		[who, dx, dy] = mo.Golden();
		bool both = goes && t >= 4;
		if (!both) Knight(c, mo, st >= DoomPlayer.STAGE_Two ? 1 : 0.86);
		if (left >= 0)
		{
			// up, and thinner, and nothing but light
			double k = left / 27., w = 160 * (1 - k * k * 0.92), h = 160 * (1 + 2.4 * k * k);
			for (int i = 0; i < 2; i++) c.DrawTexture(Tex(who), false, RIM + 80 - w / 2 * (i ? 0.7 : 1), RIM + 150 - h * 0.94, DTA_TopLeft, true, DTA_DestWidthF, w * (i ? 0.7 : 1), DTA_DestHeightF, h, DTA_FillColor, i ? 0xfffdf0 : 0xffd060, DTA_LegacyRenderStyle, STYLE_Stencil, DTA_Alpha, (i ? 1 : 0.8) * (1 - k * k));
		}
		else
		{
			if (both || st == DoomPlayer.STAGE_Two && mo.hopStageTic > 60)
			{
				double g = both ? 0.35 + 0.65 * grown : 0.22 + 0.1 * sin(at * 7);
				for (int i = 0; i < 4; i++) Fill_(c, who, dx + (i == 0 ? 1 : i == 1 ? -1 : 0), dy + (i == 2 ? 1 : i == 3 ? -1 : 0), g, 0xffc446);
			}
			All_(c, who, dx, dy);
			double hot = max(mo.Jolted(0) * 0.45, both ? 0.12 * grown : 0);
			if (hot > 0.03) Fill_(c, who, dx, dy, hot, 0xffe49a);
		}
		if (grown > 0)
		{
			// what it carries off, dot by dot: from his feet up
			int n = int(120 * grown);
			for (int i = 0; i < n; i++)
			{
				int life = (Level.maptime + i * 7) % 44, turn = (Level.maptime + i * 7) / 44;
				double x = 80 + 46 * (GleanPage.Dice(turn, i) - 0.5) * (1.2 - life / 60.), y = 156 - life * (1.6 + 2.4 * GleanPage.Dice(turn, i + 200));
				if (y < 1) continue;
				Dot_(c, x, y, 1, 1 + i % 4, i % 3 ? 0xffe28c : 0xfffce8);
			}
		}
		All_(c, "GNZEDGE");
	}

	private static void Draco(DoomPlayer mo)
	{
		let c = TexMan.GetCanvas("GNDRACO");
		if (!c) return;
		int t = mo.hopStageTic, st = mo.hopScene == DoomPlayer.SCENE_Rewind ? 99 : mo.hopScene == DoomPlayer.SCENE_Draco ? mo.hopStage : 0;
		bool see = st == DoomPlayer.STAGE_See;
		Color gold = 0xffc43c, white = 0xfff6d6;
		if (!mo.hopAlone && (st == 0 || see && mo.hopWake < 0.04))
		{
			c.Clear(0, 0, FINE, FINE, 0xff060508);
			Tube(c, FINE, FINE, RIM, false);
			return;
		}
		if (st == 99)
		{
			for (int r = 0; r < 14; r++)
			{
				Color g = GleanArcade.Hue(Level.maptime + r);
				c.Clear(6 + r * 6, 6 + r * 6, 186 - r * 6, 186 - r * 6, Color(255, g.r, g.g, g.b));
			}
			Tube(c, FINE, FINE, RIM);
			return;
		}
		Tableau(c, mo);
		if (mo.hopAlone)
		{
			Tube(c, FINE, FINE, RIM);
			return;
		}
		double jolt = mo.Jolted(0), wild = mo.Charge();
		if (see)
		{
			if (!mo.hopCatch)
			{
				// it can't hold it: a slice of something
				int cut = random[PaneUi](RIM, 130);
				c.Clear(0, cut, FINE, cut + random[PaneUi](20, 90), 0xff060508);
				for (int i = 0; i < 90; i++)
				{
					int x = random[PaneUi](RIM, 168), y = random[PaneUi](RIM, 174), g = random[PaneUi](60, 220);
					c.Clear(x, y, x + random[PaneUi](4, 26), y + 2, Color(255, g, g, g));
				}
			}
			if (mo.hopWake < 1) c.Dim(0, 1 - mo.hopWake, 0, 0, FINE, FINE);
			else if (mo.hopWake > 1) c.Dim(0xffffff, 0.5, 0, 0, FINE, FINE);
		}
		else if (st == DoomPlayer.STAGE_Help)
		{
			// letter by letter, so that you can't miss that it means you
			int shown = t < DoomPlayer.HELP_AT ? 0 : (t - DoomPlayer.HELP_AT) / 6 + 1;
			if (shown == 0)
			{
				if (t / 8 % 2) Dot_(c, 75, 62, 9, 15, 0xffd66e);
			}
			else
			{
				Say_(c, "I CAN", 80, 58, 3, gold, shown);
				if (shown > 5) Say_(c, "HELP YOU.", 80, 80, 3, white, shown - 5);
			}
		}
		else if (st == DoomPlayer.STAGE_In)
		{
			// everything stops
			if (t < DoomPlayer.SURGE_AT) c.Dim(0, clamp(t / 6., 0, 1) * 0.72, RIM, RIM, 160, 160);
			else if (mo.hopOut && t - mo.hopOut < 8) c.Dim(0xfff4d0, 1 - (t - mo.hopOut) / 8., RIM, RIM, 160, 160);
		}
		else
		{
			// how many it still needs
			int n = st == DoomPlayer.STAGE_One ? 2 : st == DoomPlayer.STAGE_Two ? 1 : 3, since = st == DoomPlayer.STAGE_Sheet ? t - DoomPlayer.WORDS_AT : 99;
			bool fresh = st >= DoomPlayer.STAGE_Insert && t < 12;
			// (she comes past there)
			double cx = n == 1 ? 66 : 80, y = (n == 1 ? 46 : 64) + 1.6 * sin(Level.maptime * 4);
			if (n == 1 && t < 44) { cx = 80; y += 18; }
			if (since >= 0 && (fresh || since < 36 || st == DoomPlayer.STAGE_Ask || t % 30 < 23))
			{
				Say_(c, "INSERT", cx, y, 2, gold, since / 3);
				if (since >= 18) Say_(c, String.Format("%d", n), cx, y + 13 - (fresh ? 5 : 0), fresh ? 6 : 4, fresh ? 0xffffff : white);
				if (since >= 21) Say_(c, n == 1 ? "COIN" : "COINS", cx, y + 36, 2, gold, (since - 18) / 3);
			}
		}
		if (st >= DoomPlayer.STAGE_One)
		{
			for (int i = 0; i < int(wild * 7) + int(jolt * 5); i++)
			{
				int y = random[PaneUi](RIM, 172), x = random[PaneUi](4, 110);
				Color h = GleanArcade.Hue(Level.maptime / 2 + i);
				c.Dim(h, 0.55, x, y, random[PaneUi](20, 80), random[PaneUi](1, 3));
			}
			if (wild > 0 || mo.hopOut) Flank(mo, t, st, jolt);
		}
		Tube(c, FINE, FINE, RIM);
	}
}
