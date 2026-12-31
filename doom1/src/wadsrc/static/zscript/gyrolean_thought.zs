// Doom Zoom: Draco teaches. She has no voice and she writes nothing. For a moment it gets quiet around you, something golden runs up from the
// stone on your bar, and in the middle of your head an eye opens that isn't yours. It looks at you. Then its pupil gets wide, and in it you
// see what hasn't happened yet: you, doing it. A few words are simply there, all at once, the way a thought is.
// (Dracea types, letter by letter, green, on your glass, and breaks it. Nothing of hers ever breaks anything.)

extend class DoomPlayer
{
	enum EDream { DREAM_None, DREAM_Hop, DREAM_Door, DREAM_Barrel, DREAM_Hole, DREAM_Ult }
	int hopDream, hopDreamTic, hopDreamGone;	// what she shows you, since when; tics that it has been going, 0 = it stays
	bool hopDreamGood;

	// THE WORDS OF HERS. Change them as you like; keep them short, they stand under the eye
	static clearscope String DreamWords(int what)
	{
		switch (what)
		{
		case DREAM_Hop: return "Touch the ground, and leave it again.";
		case DREAM_Door: return "No door is stronger than you.";
		case DREAM_Barrel: return "Everything can fly.";
		case DREAM_Hole: return "He remembers you. So do I.";
		case DREAM_Ult: return "All six. Now let me out.";
		}
		return "";
	}
	// ... and the buttons beside it
	static clearscope String, String DreamButtons(int what)
	{
		switch (what)
		{
		case DREAM_Hop: return "+jump", "+crouch";
		case DREAM_Door: case DREAM_Barrel: return "+user2", "";
		case DREAM_Ult: return "+user1", "";
		}
		return "", "";
	}

	void Dream(int what)
	{
		if (hopDream == what && hopDreamGone <= 0) return;
		hopDream = what;
		hopDreamTic = hopDreamGone = 0;
		A_StartSound("glean/thought", CHAN_AUTO, CHANF_UI, 0.75, ATTN_NONE);
	}
	void DreamEnd(int what, bool good)
	{
		if (hopDream != what || hopDreamGone > 0) return;
		hopDreamGone = 1;
		hopDreamGood = good;
		A_StartSound(good ? "glean/thoughtyes" : "glean/thoughtgone", CHAN_AUTO, CHANF_UI, good ? 0.8 : 0.5, ATTN_NONE);
	}
	void DreamThink()
	{
		if (hopDream == DREAM_None) return;
		hopDreamTic++;
		if (hopDreamGone > 0 && ++hopDreamGone > 26) hopDream = DREAM_None;
		if (health <= 0) hopDream = DREAM_None;
	}
	// the world steps back while she speaks, and then it comes again
	clearscope double DreamHush() const
	{
		if (hopDream == DREAM_None) return 0;
		double t = hopDreamTic, k = clamp(t / 16, 0, 1) * (1 - 0.72 * clamp((t - 60) / 50, 0, 1));
		return hopDreamGone > 0 ? k * clamp(1 - hopDreamGone / 14., 0, 1) : k;
	}
	const DREAM_LOOP = 88;			// how long one of her pictures runs
	const DREAM_WIDE = 52;			// from this tic on you see all of it
	clearscope int DreamAt() const { return hopDreamTic < DREAM_WIDE - 14 ? 0 : (hopDreamTic - DREAM_WIDE + 14) % DREAM_LOOP; }
	const DREAM_PRESS = 34;			// and in it the button is pressed
}

struct GleanDreamer ui
{
	private static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	// ---- what is in the pupil. 168 by 98, on a canvas of its own
	private static void Pic(Canvas c, String called, double x, double y, double w, double h, Color tint = 0xffffff, double alpha = 1, bool add = false)
	{
		let t = Tex(called);
		if (t.IsValid()) c.DrawTexture(t, false, x, y, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Color, tint | 0xff000000, DTA_Alpha, alpha, DTA_LegacyRenderStyle, add ? STYLE_Add : STYLE_Translucent);
	}
	// something that stands on the ground, by its feet
	private static void Stands(Canvas c, String called, double x, double y, double k, Color tint = 0xffffff, double alpha = 1, bool add = false)
	{
		let t = Tex(called);
		if (!t.IsValid()) return;
		int w, h;
		[w, h] = TexMan.GetSize(t);
		Pic(c, called, x - w * k / 2, y - h * k, w * k, h * k, tint, alpha, add);
	}
	private static void Room(Canvas c, double horizon, String wall, String flat)
	{
		c.Clear(0, 0, 168, 98, 0xff120a04);
		let w = Tex(wall), f = TexMan.CheckForTexture(flat, TexMan.Type_Flat);
		for (int i = -1; i < 3; i++) Pic(c, wall, 20 + i * 64, horizon - 52, 64, 56, 0xb48a60);
		// the floor, in a few rows that get wider
		for (int i = 0; i < 9; i++)
		{
			double y = horizon + 4 + i * i * 0.62, y1 = horizon + 4 + (i + 1) * (i + 1) * 0.62, k = 0.35 + i * 0.22;
			c.SetClipRect(0, int(y), 168, int(y1) - int(y) + 1);
			if (f.IsValid()) for (int n = -4; n < 5; n++) c.DrawTexture(f, false, 84 + (n - 0.5) * 64 * k, y - (i % 3) * 11, DTA_TopLeft, true, DTA_DestWidthF, 64 * k, DTA_DestHeightF, 64 * k * 0.5, DTA_Color, Color(255, 110 + 16 * i, 90 + 13 * i, 66 + 10 * i));
			c.ClearClipRect();
		}
	}
	// your own leg. n: tics into the kick
	private static void Leg(Canvas c, int n)
	{
		if (n < 0 || n > 12) return;
		static const int frame[] = { 1, 2, 3, 4, 4, 4, 4, 4, 3, 2, 1, 0, 0 };
		let t = Tex(String.Format("GLK0%c0", 65 + frame[n]));
		if (t.IsValid()) c.DrawTexture(t, false, -44, -26, DTA_VirtualWidth, 230, DTA_VirtualHeight, 144, DTA_KeepRatio, true);
	}

	private static void DoorScene(Canvas c, int t)
	{
		double near_ = t < 30 ? 0.62 + 0.30 * (t / 30.) ** 1.4 : 0.92, up = t > 38 ? min(1, (t - 38) / 7.) : 0, shake = t >= 37 && t < 46 ? (t & 1 ? 2.5 : -2.5) * (46 - t) / 9. : 0;
		Room(c, 60, "STARTAN3", "FLOOR4_8");
		double w = 118 * near_, h = 92 * near_, x = 84 - w / 2 + shake, y = 82 - h + 10 * near_;
		// what is behind it is hers
		c.Clear(int(x), int(y), int(x + w), int(y + h), 0xff2a1604);
		Pic(c, "GNES1", 84 - 60 * up, y + h * 0.5 - 60 * up, 120 * up, 120 * up, 0xffffff, up, true);
		c.SetClipRect(int(x), int(y), int(w) + 1, int(h) + 1);
		Pic(c, "BIGDOOR2", x, y - (h - 6) * up, w, h, t == 38 || t == 39 ? 0xffffff : 0xf0c890);
		c.ClearClipRect();
		if (t >= 38 && t < 46) for (int i = 0; i < 9; i++)
		{
			double a = i * 40 + 13, d = (t - 37) * (3 + i % 3);
			Pic(c, "GNES0", 84 + cos(a) * d - 4, 58 + sin(a) * d * 0.7 - 4, 9, 9, 0xffffff, 1 - (t - 38) / 8., true);
		}
		Leg(c, t - DoomPlayer.DREAM_PRESS);
	}

	private static void BarrelScene(Canvas c, int t)
	{
		Room(c, 46, "STARTAN3", "FLOOR4_8");
		double go = clamp((t - 38) / 15., 0, 1);
		bool boom = t >= 53;
		for (int i = 0; i < 3; i++)
		{
			double x = 84 + (i - 1) * 24, fly = boom ? min(t - 53, 24) : 0;
			if (boom && fly > 20) continue;
			Stands(c, boom ? String.Format("POSS%c0", 78 + min(7, int(fly / 3))) : String.Format("POSS%c1", 65 + t / 8 % 4), x + (i - 1) * fly * 0.8, 56 - fly * 0.4 + fly * fly * 0.02, 0.62, boom ? 0xc08850 : 0xffe0b0, boom ? 0.8 : 1);
		}
		// where it will go
		if (t < 40) for (int i = 0; i < 6; i++)
		{
			double k = (i + (t % 6) / 6.) / 6;
			Pic(c, "GNES0", 84 - 4, 80 - 24 * k - 14 * sin(180 * k) - 4, 9 - 4 * k, 9 - 4 * k, 0xffffff, 0.9, true);
		}
		if (!boom) Stands(c, t / 6 & 1 ? "BAR1A0" : "BAR1B0", 84, 94 - 36 * go - 20 * sin(180 * go), 1.7 - 1.05 * go, 0xf0c090);
		else if (t < 72) Stands(c, String.Format("MISL%c0", 66 + min(2, (t - 53) / 6)), 84, 66, 1.3, 0xffffff, 1, true);
		if (t == 53 || t == 54) c.Clear(0, 0, 168, 98, 0xffffe0a0);
		Leg(c, t - DoomPlayer.DREAM_PRESS);
	}

	// the hall behind the hole. In the dark of it something black turns its head
	private static void HoleScene(Canvas c, int t)
	{
		double k = t / 88.;
		Pic(c, "GNTHALL", -20 - 26 * k, -12 - 15 * k, 208 + 52 * k, 122 + 30 * k, 0xb08050);
		c.Dim(0x000000, 0.35 + 0.35 * sin(180 * k), 0, 0, 168, 98);
		int turn = t < 26 ? 5 : t < 34 ? 4 : t < 42 ? 3 : t < 50 ? 2 : 1;
		static const String heads[] = { "", "DRKHA1", "DRKHA2A8", "DRKHA3A7", "DRKHA4A6", "DRKHA5" };
		bool mad = t > 60 && t < 82;
		Stands(c, mad ? "DRKHB1" : heads[turn], 84 + (mad ? (t & 1) * 2 - 1 : 0), 92, 1.1 + (mad ? 0.25 : 0), 0xffffff, clamp(t / 14., 0, 1));
	}

	// six stars; then what they are for
	private static void UltScene(Canvas c, int t)
	{
		c.Clear(0, 0, 168, 98, 0xff0c0602);
		bool out_ = t >= 40;
		double go = clamp((t - 40) / 22., 0, 1);
		Stands(c, out_ && t < 74 ? "DRKHB1" : "DRKHA1", 84 + (out_ && t < 74 ? (t & 1 ? 2 : -2) : 0), 92, 1.25, out_ ? Color(255, 255, 230, 150) : Color(255, 110, 90, 110));
		if (out_)
		{
			for (int i = 0; i < 3; i++)
			{
				double r = 180 * go - 26 * i;
				if (r > 0) Pic(c, "GNRING", 84 - r, 49 - r * 0.8, 2 * r, 1.6 * r, i == 1 ? 0xffffff : 0xffc040, 1 - go, true);
			}
			for (int i = 0; i < 26; i++)
			{
				double a = i * 77 + 20, d = (4 + i % 5 * 1.4) * (t - 40);
				Pic(c, "GNES0", 84 + cos(a) * d - 4, 52 + sin(a) * d * 0.8 - 4, 9, 9, 0xffffff, clamp(1 - (t - 40) / 26., 0, 1), true);
			}
			if (t < 43) c.Clear(0, 0, 168, 98, 0xfffff0c0);
			return;
		}
		int lit = clamp(t / 5, 0, 6);
		for (int i = 0; i < 6; i++)
		{
			double a = -150 + 24 * i, s = i < lit ? 23 + (i == lit - 1 ? 8 - t % 5 * 2 : 0) + (lit == 6 ? 4 * sin(t * 60) : 0) : 9, x = 84 + cos(a) * 66, y = 88 + sin(a) * 74;
			Pic(c, i < lit ? "GNES1" : "GNES0", x - s / 2, y - s / 2, s, s, 0xffffff, i < lit ? 1 : 0.4, true);
		}
	}

	static void Paint(DoomPlayer mo)
	{
		if (!mo || mo.hopDream == DoomPlayer.DREAM_None) return;
		let c = TexMan.GetCanvas("GNVIS");
		if (!c) return;
		int t = mo.DreamAt();
		switch (mo.hopDream)
		{
		case DoomPlayer.DREAM_Door: DoorScene(c, t); break;
		case DoomPlayer.DREAM_Barrel: BarrelScene(c, t); break;
		case DoomPlayer.DREAM_Hole: HoleScene(c, t); break;
		case DoomPlayer.DREAM_Ult: UltScene(c, t); break;
		case DoomPlayer.DREAM_Hop:
			c.Clear(0, 0, 168, 98, 0xff000000);
			if (mo.hopGhost)
			{
				double shown = mo.hopGhost.fade;
				Pic(c, "GNCAM", 0, 0, 168, 98, 0xffffff, shown);
				Pic(c, "GNCAM", 0, 0, 168, 98, 0xffffff, shown * 0.55, true);
			}
			break;
		}
		// all of it is warm: it isn't there
		c.Dim(0xffb040, 0.16, 0, 0, 168, 98);
		// and the keys, on black, for they are only light
		c = TexMan.GetCanvas("GNPRS");
		if (!c) return;
		c.Clear(0, 0, 256, 64, 0xff000000);
		String b[2];
		[b[0], b[1]] = DoomPlayer.DreamButtons(mo.hopDream);
		bool pad = DoomPlayer.PadUsed();
		for (int i = 0; i < 2; i++)
		{
			if (b[i] == "") continue;
			String part, called;
			[part, called] = GleanScreen.Where(b[i], pad);
			bool on = mo.hopDream == DoomPlayer.DREAM_Hop ? mo.hopGhost && mo.hopGhost.does & GleanScreen.Means(b[i]) : t >= DoomPlayer.DREAM_PRESS && t < DoomPlayer.DREAM_PRESS + 9;
			if (part != "") called = PadName(part);
			if (called == "") continue;
			called = called.MakeUpper();
			double w = max(26, SmallFont.StringWidth(called) + 14), x = i ? 192 : 64, big = on ? 2 : 1;
			let k = Tex(on ? "GNKEYL" : "GNKEY");
			c.DrawTexture(k, false, x - w * 0.8, 10 + (on ? 3 : 0), DTA_TopLeft, true, DTA_DestWidthF, w * 1.6, DTA_DestHeightF, 42., DTA_Color, on ? 0xffffe090 : 0xffc89040);
			c.DrawText(SmallFont, on ? Font.CR_DARKBROWN : Font.CR_GOLD, (x - SmallFont.StringWidth(called) * 0.8), 21 + (on ? 3 : 0), called, DTA_ScaleX, 1.6, DTA_ScaleY, 1.6);
		}
	}
	private static String PadName(String part)
	{
		if (part == "DU") return "PAD UP";
		if (part == "DD") return "PAD DOWN";
		if (part == "DL") return "PAD LEFT";
		if (part == "DR") return "PAD RIGHT";
		return part;
	}

	// ---- the eye itself
	private static double Ease(double k) { k = clamp(k, 0, 1); return k * k * (3 - 2 * k); }

	static void Draw(DoomPlayer mo, double frac)
	{
		if (!mo || mo.hopDream == DoomPlayer.DREAM_None || automapactive) return;
		GleanPage p;
		p.Screen_(Level.isFrozen() ? gametic + frac : Level.maptime + frac);
		double t = mo.hopDreamTic + (Level.isFrozen() ? 0 : frac), gone = mo.hopDreamGone > 0 ? mo.hopDreamGone + frac : 0, x = p.wide / 2;
		// when you have seen it once she steps back, so that you can see what you do
		double back = Ease((t - DoomPlayer.DREAM_WIDE - DoomPlayer.DREAM_LOOP) / 26), y = 43 - 13 * back + 0.8 * sin(p.time * 3), s = 0.56 - 0.18 * back;
		Thread(p, t, gone, x, y, s);
		// it opens, looks at you, blinks once, and lets you in
		double o = Ease((t - 14) / 12);
		if (t > 33 && t < 39) o *= abs(t - 36) / 3;
		if (gone > 0) o *= 1 - Ease((gone - (mo.hopDreamGood ? 4 : 0)) / 9);
		static const double open[] = { 0.03, 0.28, 0.60, 0.86, 1. };
		int n = o < 0.12 ? 0 : o < 0.44 ? 1 : o < 0.73 ? 2 : o < 0.93 ? 3 : 4;
		double seen = clamp((t - 11) / 5, 0, 1) * (gone > 0 ? clamp(1 - (gone - 12) / 8, 0, 1) : 1), wide = Ease((t - 40) / 13);
		if (seen <= 0) { Words(p, mo, t, gone, x, y, s); return; }
		if (gone > 0 && mo.hopDreamGood && gone < 10) { double r = 60 + gone * 12; p.Plain("GNRING", x - r, y - r * 0.6, r / 28, 0.5 * (1 - gone / 10), Color(255, 200, 80), true, 0.6); }
		Inside(p, x, y, s, open[n], wide, seen, t);
		p.Plain(String.Format("GNEL%d", n), x - 115 * s, y - 65 * s, s, seen);
		// its light on your glass
		p.Plain("GNES1", x - 115, y - 80, 10, 0.10 * seen * o, Color(255, 190, 90), true, 0.7);
		Words(p, mo, t, gone, x, y, s);
		if (t < DoomPlayer.DREAM_WIDE - 8 || gone > 6) return;
		let k = Tex("GNPRS");
		double w = 256 * 0.93 * s, h = 64 * 0.93 * s, seen_ = clamp((t - DoomPlayer.DREAM_WIDE + 8) / 10, 0, 1) * (gone > 0 ? 1 - gone / 6 : 1);
		String a, b;
		[a, b] = DoomPlayer.DreamButtons(mo.hopDream);
		if (a != "") Half(p, k, 0, x + 107 * s, y - h / 2, w, h, seen_);
		if (b != "") Half(p, k, 1, x - 107 * s - w / 2, y - h / 2, w, h, seen_);
	}
	private static void Half(GleanPage p, TextureID t, int which, double x, double y, double w, double h, double alpha)
	{
		Screen.SetClipRect(int(p.ox + x * p.k), int(p.oy + y * p.k), int(w / 2 * p.k), int(h * p.k) + 1);
		Screen.DrawTexture(t, false, p.ox + (x - which * w / 2) * p.k, p.oy + y * p.k, DTA_TopLeft, true, DTA_DestWidthF, w * p.k, DTA_DestHeightF, h * p.k, DTA_Alpha, alpha, DTA_LegacyRenderStyle, STYLE_Add);
		Screen.ClearClipRect();
	}

	// row by row: the white of it (it is black), the fire, and in its pupil what she means
	private static void Inside(GleanPage p, double x, double y, double s, double o, double wide, double seen, double t)
	{
		let vis = Tex("GNVIS"), iris = Tex("GNEI"), dark = Tex("GNEV");
		double breath = 1 + 0.06 * sin(t * 7), rx = 3.4 * breath + 97 * wide, ry = 27 + 26 * wide, dx = (1 - wide) * 5 * sin(t * 5), step = 2;
		for (double v = -46 * o; v < 40 * o; v += step)
		{
			double k = abs(v + step / 2) / (v < 0 ? 46 * o : 40 * o), c = k >= 1 ? 1 : k ** (v < 0 ? 1 / 0.72 : 1 / 0.8), half = 94 * (1 - c) ** (1 / 2.1) - 1;
			if (half < 1) continue;
			double u = v / ry, hole = abs(u) >= 1 ? 0 : min(half, rx * sqrt(1 - u * u));
			int top = int(p.oy + (y + v * s) * p.k), high = int(p.oy + (y + (v + step) * s) * p.k) - top, left = int(p.ox + (x - half * s) * p.k), right = int(p.ox + (x + half * s) * p.k);
			if (wide < 1)
			{
				Screen.SetClipRect(left, top, right - left, high);
				Screen.Dim(0x0a0502, seen, left, top, right - left, high);
				Screen.DrawTexture(iris, false, p.ox + (x + (dx - 50) * s) * p.k, p.oy + (y - 50 * s) * p.k, DTA_TopLeft, true, DTA_DestWidthF, 100 * s * p.k, DTA_DestHeightF, 100 * s * p.k, DTA_Alpha, seen);
			}
			if (hole > 0.4)
			{
				int l = int(p.ox + (x + (dx - hole) * s) * p.k), r = int(p.ox + (x + (dx + hole) * s) * p.k);
				l = max(l, left);
				r = min(r, right);
				Screen.SetClipRect(l, top, r - l, high);
				if (wide <= 0) Screen.Dim(0x000000, seen, l, top, r - l, high);
				else Screen.DrawTexture(vis, false, p.ox + (x - 97 * s) * p.k, p.oy + (y - 56 * s) * p.k, DTA_TopLeft, true, DTA_DestWidthF, 194 * s * p.k, DTA_DestHeightF, 113 * s * p.k, DTA_Alpha, seen, DTA_Color, Color(255, int(120 + 135 * wide), int(100 + 140 * wide), int(80 + 140 * wide)));
				if (wide > 0) Screen.DrawTexture(dark, false, p.ox + (x - 115 * s) * p.k, p.oy + (y - 65 * s) * p.k, DTA_TopLeft, true, DTA_DestWidthF, 230 * s * p.k, DTA_DestHeightF, 130 * s * p.k, DTA_Alpha, seen * 0.7);
			}
			Screen.ClearClipRect();
		}
	}

	// from the stone on your bar up to it: a few stars, one after the other, and they stay
	private static void Thread(GleanPage p, double t, double gone, double x, double y, double s)
	{
		int many = 22;
		for (int i = 0; i < many; i++)
		{
			double k = i / double(many - 1), at = t - 1 - i * 0.62;
			if (at < 0) break;
			double sx = 52 + (x - 118 * s - 52) * k + 9 * sin(k * 200 + p.time * 2.2) * sin(180 * k), sy = 158 + (y - 158) * (k ** 0.7) + 3 * sin(k * 420 + p.time * 3) * sin(180 * k);
			double lit = at < 6 ? 1 : 0.30 + 0.22 * sin(p.time * 9 - i * 40), size = at < 6 ? 0.55 + 0.35 * (1 - at / 6) : 0.36;
			if (t > 70) lit *= max(0.35, 1 - (t - 70) / 60);
			if (gone > 0) lit *= clamp(1 - (gone - (1 - k) * 10) / 8, 0, 1);
			p.Plain("GNES1", sx - 11.5 * size, sy - 11.5 * size, size, clamp(lit, 0, 1), 0xffffff, true);
		}
	}

	// they are not written, they are there. And for a moment they are there more than once
	static void Words(GleanPage p, DoomPlayer mo, double t, double gone, double x, double y0, double s)
	{
		double come = clamp((t - 44) / 16, 0, 1), leave = gone > 0 ? clamp(1 - gone / 14, 0, 1) : t > 330 ? clamp(1 - (t - 330) / 50, 0, 1) : 1;
		if (come <= 0 || leave <= 0) return;
		String say = DoomPlayer.DreamWords(mo.hopDream);
		double size = 0.20 + 0.39 * s, w = Wide(say) * size, y = y0 + 59 * s;
		for (int i = 2; i >= 1; i--)
		{
			double far = (1 - come) * 13 * i + 1.1 * i * sin(p.time * 2.1 + i * 90);
			Line_(p, say, x - w / 2 - far, y - 0.3 * i, size, 0.17 * leave * come);
			Line_(p, say, x - w / 2 + far, y + 0.3 * i, size, 0.17 * leave * come);
		}
		Line_(p, say, x - w / 2, y, size, come * leave * (0.90 + 0.10 * sin(p.time * 4)));
	}
	private static double Wide(String say)
	{
		double w = 0;
		for (int i = 0; i < int(say.Length()); i++) w += One(say.ByteAt(i));
		return w;
	}
	private static double One(int c)
	{
		if (c == 32) return 7;
		let t = Tex(String.Format("GNY%02X", c));
		if (!t.IsValid()) return 7;
		int w, h;
		[w, h] = TexMan.GetSize(t);
		return w - 8;
	}
	private static void Line_(GleanPage p, String say, double x, double y, double size, double alpha)
	{
		for (int i = 0; i < int(say.Length()); i++)
		{
			int c = say.ByteAt(i);
			if (c != 32) p.Plain(String.Format("GNY%02X", c), x - 4 * size, y, size, alpha, 0xffffff, true);
			x += One(c) * size;
		}
	}
}

// ---- and what she draws into the world. All of it is one thread, and it is made of gold (thought/thread.py)
struct GleanThread
{
	// one bead of it. Laid close enough together, two rows round each other, it is a cord
	static void Bead(LevelLocals l, Vector3 at, double turn, double size, int life, double alpha = 1, Vector3 go = (0, 0, 0))
	{
		FSpawnParticleParams p;
		p.style = STYLE_Translucent;
		p.flags = SPF_FULLBRIGHT;
		p.texture = TexMan.CheckForTexture("GNTHR", TexMan.Type_Any);
		// which side of the cord it is on: there is no other light on it
		double k = 0.66 + 0.34 * sin(turn);
		p.color1 = Color(int(255 * k), int(255 * k * (0.90 + 0.10 * k)), int(255 * k * (0.72 + 0.28 * k)));
		p.pos = at;
		p.vel = go;
		p.startalpha = alpha;
		p.lifetime = life;
		p.size = size;
		if (life > 3) p.sizestep = -size * 0.75 / life;
		l.SpawnParticle(p);
	}
	// both strands of it at this place. to: where it runs. far: how far along it that is
	static void Twist(LevelLocals l, Vector3 at, Vector3 to, double far, double thick, int life, double alpha = 1)
	{
		Vector2 aside = (-to.y, to.x);
		double n = aside.Length();
		aside = n < 0.01 ? (1, 0) : aside / n;
		Vector3 s = (aside, 0), u = to cross s;
		for (int i = 0; i < 2; i++)
		{
			double turn = far * 105 / thick + 180 * i;
			Bead(l, at + (s * cos(turn) + u * sin(turn)) * thick * 0.5, turn, thick * 1.55, life, alpha);
		}
	}
	// it tears: bits of it, and they turn while they fall
	static void Tears(LevelLocals l, Vector3 at, double wide, int many, Vector3 go, double loose = 3)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Translucent;
		p.flags = SPF_FULLBRIGHT | SPF_ROLL;
		p.color1 = 0xffffff;
		for (int i = 0; i < many; i++)
		{
			p.texture = TexMan.CheckForTexture("GNTHS" .. random[Dream](0, 2), TexMan.Type_Any);
			p.pos = at + (frandom[Dream](-wide, wide), frandom[Dream](-wide, wide), frandom[Dream](-wide, wide));
			p.vel = go * frandom[Dream](0.2, 1.1) + (frandom[Dream](-loose, loose), frandom[Dream](-loose, loose), frandom[Dream](-loose * 0.5, loose));
			p.accel = (-p.vel.xy * 0.03, -0.09);
			p.lifetime = random[Dream](24, 56);
			p.startalpha = 1.3;
			p.fadestep = 1.3 / p.lifetime;
			p.size = frandom[Dream](7, 17);
			p.startroll = frandom[Dream](0, 360);
			p.rollvel = frandom[Dream](-14, 14);
			l.SpawnParticle(p);
		}
	}
}

class GleanSign : Actor
{
	double want;
	bool isGoing;
	Default
	{
		Radius 1;
		Height 1;
		RenderStyle "Translucent";
		Alpha 0;
		Scale 0.31;
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
	}
	States
	{
	Spawn:
		WTHR ABCDEFGHIJKL 2;			// she sews it into the air
	Glimmer:
		WTHR MNOPQRST 3;
		Loop;
	Star:
		WTHS A -1;
		Stop;
	}
	override void Tick()
	{
		Super.Tick();
		if (isFrozen()) return;
		alpha += clamp(want - alpha, -0.07, 0.2);
		if (isGoing && alpha <= 0.01) Destroy();
	}
	// it comes apart into the thread it is made of
	void Bursts()
	{
		for (int i = 0; i < 6; i++) GleanThread.Tears(Level, pos + (AngleToVector(angle + 90, frandom[Dream](-22, 22) * scale.x / 0.31), frandom[Dream](-22, 22) * scale.x / 0.31), 6, 8, (AngleToVector(angle + 180, 5), 1), 3.4);
		A_StartSound("glean/threadtears", CHAN_AUTO, CHANF_DEFAULT, 1, 0.5);
		Destroy();
	}
}
