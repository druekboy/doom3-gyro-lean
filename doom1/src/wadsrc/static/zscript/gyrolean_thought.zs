// Doom Zoom: Draco teaches. She has no voice and she writes nothing. For a moment it gets quiet around you, on her
// forehead a third eye opens, and out of it comes what it sees: it rises, on a thread of light, and stands before you. It looks at you. Then its pupil gets wide, and in it you
// see what hasn't happened yet: you, doing it. A few words are simply there, all at once, the way a thought is.
// (Dracea types, letter by letter, green, on your glass, and breaks it. Nothing of hers ever breaks anything.)

extend class DoomPlayer
{
	enum EDream { DREAM_None, DREAM_Hop, DREAM_Door, DREAM_Barrel, DREAM_Hole, DREAM_Ult, DREAM_Duck, DREAM_Jump, DREAM_Kick }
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
		case DREAM_Duck: return "+crouch", "";
		case DREAM_Jump: return "+jump", "";
		case DREAM_Kick: case DREAM_Door: case DREAM_Barrel: return "+user2", "";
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
		if (hopDreamTic == EYE_GOES) A_StartSound("glean/lightdraws", CHAN_AUTO, CHANF_UI, 0.35, ATTN_NONE, 1.25);
		if (hopDreamGone == 8) A_StartSound("glean/lightlets", CHAN_AUTO, CHANF_UI, 0.3, ATTN_NONE, 1.3);
		if (hopDreamGone > 0 && ++hopDreamGone > 32) hopDream = DREAM_None;
		if (health <= 0) hopDream = DREAM_None;
	}
	// the world steps back while she speaks, and then it comes again
	clearscope double DreamHush() const
	{
		if (hopDream == DREAM_None) return 0;
		double t = hopDreamTic, k = clamp(t / 16, 0, 1) * (1 - 0.72 * clamp((t - 60) / 50, 0, 1));
		return hopDreamGone > 0 ? k * clamp(1 - hopDreamGone / 14., 0, 1) : k;
	}
	const EYE_GOES = 11;			// so long it is only on her forehead
	const DREAM_LOOP = 105;			// how long one of her pictures runs
	const DREAM_WIDE = 52;			// from this tic on you see all of it
	const DREAM_FROM = 35;			// ... and from this one on they run. (All of it in beats: gyrolean_song.zs)
	clearscope int DreamAt() const { return hopDreamTic < DREAM_FROM ? 0 : (hopDreamTic - DREAM_FROM) % DREAM_LOOP; }
	const DREAM_PRESS = 35;			// and in it the button is pressed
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

	// ---- the long way between the machines, as you see it. eyes: how high they are (1 = as always)
	private static void Aisle(Canvas c, double eyes, double ahead)
	{
		c.Clear(0, 0, 168, 98, 0xff0c0602);
		double mid = 46;
		// floor and walls, in slices that come towards you
		for (int i = 9; i >= 0; i--)
		{
			double z = i + 1 - ahead % 1., w = 128 / z, low = mid + 62 * eyes / z, high = mid - 96 / z;
			int l = int(clamp(210 - z * 21, 12, 200));
			for (int s = -1; s <= 1; s += 2)
			{
				double x = 84 + s * w, zn = max(z - 0.86, 0.12), xn = 84 + s * 128 / zn, x0 = min(x, xn), x1 = max(x, xn);
				int hue = (i + int(ahead)) % 3;
				c.Clear(int(x0), int(max(0, high)), int(x1), int(min(98, mid + 62 * eyes / z)), Color(255, l * (hue == 1 ? 7 : 5) / 9, l * 4 / 9, l / 5));
				c.Clear(int(x0), int(max(0, mid - 34 / z)), int(x1), int(mid - 8 / z), Color(255, l, l * 7 / 9, l * 3 / 9));
			}
			c.Clear(0, int(low), 168, int(low) + 1, Color(255, l / 2, l / 3, l / 8));
		}
	}
	private static void Box_(Canvas c, double x, double y, double w, double h, int hue) { c.Clear(int(x), int(y), int(x + w), int(y + h), 0xff000000 | hue); }
	// a machine, standing: from its front
	private static void Cabinet(Canvas c, double x, double low, double k, int hue)
	{
		Box_(c, x - 20 * k, low - 84 * k, 40 * k, 84 * k, 0x3a2208);
		Box_(c, x - 18 * k, low - 82 * k, 36 * k, 13 * k, hue);
		Box_(c, x - 16 * k, low - 64 * k, 32 * k, 26 * k, 0x120802);
		Box_(c, x - 13 * k, low - 61 * k, 26 * k, 20 * k, 0x6a4010);
		Box_(c, x - 20 * k, low - 36 * k, 40 * k, 6 * k, 0x8a5a18);
		Box_(c, x - 8 * k, low - 24 * k, 16 * k, 14 * k, 0x1c0e04);
	}
	private static void DuckScene(Canvas c, int t)
	{
		// it lies right across, on two others. You go down, and it goes over you
		double down = clamp((t - DoomPlayer.DREAM_PRESS) / 7., 0, 1) * clamp((74 - t) / 7., 0, 1), eyes = 1 - 0.48 * down, far = max(0.10, 3.2 - t * 0.055);
		Aisle(c, eyes, t * 0.02);
		if (far < 0.24) return;
		double mid = 46, low = mid + 62 * eyes / far, under = mid + (62 * eyes - 47) / far, over = mid + (62 * eyes - 96) / far, w = 92 / far;
		for (int i = -1; i <= 1; i += 2)
		{
			double x = i < 0 ? 84 - w : 84 + 50 / far;
			Box_(c, x, under, w - 50 / far, low - under, 0x3a2208);
			Box_(c, x, under, w - 50 / far, max(1, 3 / far), 0xa06818);
		}
		Box_(c, 84 - w, over, 2 * w, under - over, 0x4a2c0a);
		Box_(c, 84 - w * 0.7, over + 9 / far, w * 0.5, (under - over) * 0.55, 0x140a02);
		Box_(c, 84 + w * 0.15, over + 9 / far, w * 0.5, (under - over) * 0.5, 0xa06818);
		Box_(c, 84 - w, under - max(1, 4 / far), 2 * w, max(1, 4 / far), 0xffc860);
	}
	private static void JumpScene(Canvas c, int t)
	{
		double up = sin(180 * clamp((t - DoomPlayer.DREAM_PRESS) / 26., 0, 1)), far = max(0.10, 2.7 - t * 0.045), eyes = 1 + 0.75 * up;
		Aisle(c, eyes, t * 0.03);
		// one of them, on its side
		double low = 46 + 62 * eyes / far, h = 34 / far, w = 76 / far;
		if (far > 0.35)
		{
			Box_(c, 84 - w, low - h, 2 * w, h, 0x4a2c0a);
			Box_(c, 84 - w, low - h, 2 * w, max(1, h * 0.14), 0xffc860);
			Box_(c, 84 - w * 0.62, low - h * 0.74, w * 0.5, h * 0.52, 0x140a02);
			Box_(c, 84 + w * 0.5, low - h * 0.80, w * 0.34, h * 0.62, 0xa06818);
		}
	}
	private static void KickScene(Canvas c, int t)
	{
		double go = clamp((t - 38) / 16., 0, 1), near_ = t < 30 ? 0.62 + 0.30 * (t / 30.) ** 1.4 : 0.92, shake = t >= 37 && t < 41 ? (t & 1 ? 2.5 : -2.5) : 0, k = near_ * (1 - 0.72 * go);
		Aisle(c, 1, t < 30 ? t * 0.02 : 0.6);
		if (go < 1) Cabinet(c, 84 + shake + 20 * go, 92 - 34 * go - 30 * sin(180 * go), k, 0xe09a30);
		if (t >= 38 && t < 46) for (int i = 0; i < 9; i++)
		{
			double a = i * 40 + 13, d = (t - 37) * (3 + i % 3);
			Pic(c, "GNES0", 84 + cos(a) * d - 4, 52 + sin(a) * d * 0.7 - 4, 9, 9, 0xffffff, 1 - (t - 38) / 8., true);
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
		case DoomPlayer.DREAM_Duck: DuckScene(c, t); break;
		case DoomPlayer.DREAM_Jump: JumpScene(c, t); break;
		case DoomPlayer.DREAM_Kick: KickScene(c, t); break;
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
		// her third eye. What you see comes out of it, and goes home into it
		let bar = DoomStatusBar(StatusBar);
		Vector2 brow = (52, 158);
		bool hers = bar && bar.ladyBrowTic >= gametic - 3;
		if (hers) brow = bar.ladyBrow;
		double way = Ease((t - DoomPlayer.EYE_GOES) / 15);
		if (gone > 0) way *= 1 - Ease((gone - 8) / 14);
		Vector2 mid = (brow.x + (x - brow.x) * 0.12, y + (brow.y - y) * 0.12), end = (x, y);
		Vector2 at = brow * (1 - way) * (1 - way) + mid * 2 * way * (1 - way) + end * way * way;
		x = at.x;
		y = at.y;
		s *= 0.10 + 0.90 * way * way;
		Thread(p, brow, (x - 116 * s, y), t, gone);
		if (hers) Third(p, brow, t, gone, bar.ladyBrowHolds);
		// it opens, looks at you, blinks once, and lets you in
		double o = Ease((t - 6) / 12);
		if (t > 33 && t < 39) o *= abs(t - 36) / 3;
		if (gone > 0) o *= 1 - 0.75 * Ease((gone - (mo.hopDreamGood ? 4 : 0)) / 9);
		static const double open[] = { 0.03, 0.28, 0.60, 0.86, 1. };
		int n = o < 0.12 ? 0 : o < 0.44 ? 1 : o < 0.73 ? 2 : o < 0.93 ? 3 : 4;
		double seen = clamp((t - DoomPlayer.EYE_GOES + 2) / 3, 0, 1) * (gone > 0 ? clamp(1 - (gone - 19) / 4, 0, 1) : 1), wide = Ease((t - 40) / 13) * (gone > 0 ? 1 - Ease((gone - 5) / 5) : 1);
		if (seen <= 0) { Words(p, mo, t, gone, x, y, s); return; }
		if (gone > 0 && mo.hopDreamGood && gone < 10) { double r = 60 + gone * 12; p.Plain("GNRING", x - r, y - r * 0.6, r / 28, 0.5 * (1 - gone / 10), Color(255, 200, 80), true, 0.6); }
		Inside(p, x, y, s, open[n], wide, seen, t);
		p.Plain(String.Format("GNEL%d", n), x - 115 * s, y - 65 * s, s, seen);
		// its light on your glass
		p.Plain("GNES1", x - 115, y - 80, 10, 0.10 * seen * o * way, Color(255, 190, 90), true, 0.7);
		// (on its way it is mostly light)
		if (way < 1) { double g = 0.5 + 2.6 * way; p.Plain("GNES1", x - 11.5 * g, y - 11.5 * g, g, seen * (1 - way) * 0.9, 0xffffff, true); }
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

	// On her forehead, small, and the same as the big one. As long as she shows you something it stays open, and glows
	private static void Third(GleanPage p, Vector2 at, double t, double gone, bool holds)
	{
		double o = Ease(t / 9) * (gone > 0 ? 1 - Ease((gone - 21) / 9) : 1) * (holds ? 1 : 0.5), s = 0.057, breath = 0.86 + 0.14 * sin(p.time * 6);
		if (o <= 0) return;
		// it flares when something comes out, and when it comes home
		double flare = max(0, 1 - abs(t - DoomPlayer.EYE_GOES - 2) / 9) + (gone > 0 ? max(0, 1 - abs(gone - 21) / 6) : 0);
		double g = 1.5 + 0.9 * flare;
		p.Plain("GNES1", at.x - 11.5 * g, at.y - 11.5 * g, g, o * breath * (0.42 + 0.5 * flare), Color(255, 210, 120), true);
		if (holds)
		{
			static const double open[] = { 0.03, 0.28, 0.60, 0.86, 1. };
			int n = o < 0.12 ? 0 : o < 0.44 ? 1 : o < 0.73 ? 2 : o < 0.93 ? 3 : 4;
			Inside(p, at.x, at.y, s, open[n], 0, o, p.time);
			p.Plain(String.Format("GNEL%d", n), at.x - 115 * s, at.y - 65 * s, s, o);
			p.Plain(String.Format("GNEL%d", n), at.x - 115 * s, at.y - 65 * s, s, o * 0.7 * breath, 0xffffff, true);
		}
		// light stands out from it, thin as hairs
		for (int i = 0; i < 9; i++)
		{
			double a = -180 + 22.5 * i + 5 * sin(p.time * 2.3 + i * 77), far = (7 + 5 * GleanPage.Dice(i, 191) + 3 * sin(p.time * 5 + i * 130)) * (1 + 1.2 * flare) * o;
			for (int n = 0; n < 12; n++)
			{
				double d = 5 + far * n / 12, q = 0.09;
				p.Plain("GNPHO", at.x + cos(a) * d * 1.15 - 8 * q, at.y + sin(a) * d * 0.9 - 8 * q, q, 0.55 * o * breath * (1 - n / 12.), 0xffffff, true);
			}
		}
	}

	// ---- and out of it into the world: from her forehead, over the bar, to where she wants you to look
	static void ThreadOut(DoomPlayer mo, double frac)
	{
		if (automapactive) return;
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		// where that is on your screen
		int vx, vy, vw, vh;
		[vx, vy, vw, vh] = Screen.GetViewWindow();
		Vector3 on = DoomPlayer.OnScreen(mo.hopThreadTo);
		double sx = (vx + vw * (0.5 + 0.5 * on.x)) / p.k, sy = (vy + vh * (0.5 - 0.5 * on.y)) / p.k;
		sx = clamp(sx, -60, p.wide + 60);
		sy = clamp(sy, -40, 240);
		let bar = DoomStatusBar(StatusBar);
		bool hers = bar && bar.ladyBrowTic >= gametic - 3;
		Vector2 from = hers ? bar.ladyBrow : (52, 158), to = (sx, sy);
		double far = (to - from).Length(), much = mo.hopThreadMuch;
		// up out of her, and down to it
		Vector2 mid = (from.x + (to.x - from.x) * 0.38, min(from.y, to.y) - 14 - far * 0.16);
		int many = 30 + int(far * 1.1);
		for (int line = 0; line < 2; line++) for (int i = 0; i <= many * much; i++)
		{
			double k = i / double(many), sway = (line ? 2.4 : -1.8) * sin(k * 400 + p.time * (line ? 2.6 : -2.1)) * sin(180 * k);
			Vector2 at = from * (1 - k) * (1 - k) + mid * 2 * k * (1 - k) + to * k * k + (sway * 0.6, sway);
			double run = (k * 2 - p.time * 0.033 + line * 0.5) % 1.;
			if (run < 0) run += 1;
			double hot = run > 0.92 ? (run - 0.92) / 0.08 : 0, q = 0.085 + 0.13 * hot;
			p.Plain("GNPHO", at.x - 8 * q, at.y - 8 * q, q, (line ? 0.30 : 0.55) + 0.45 * hot, 0xffffff, true);
		}
		if (hers && !mo.hopDream) Third(p, from, 9 * min(1, much * 2), 0, bar.ladyBrowHolds);
		if (much < 1) return;
		// and where it ends it glows
		double g = 0.9 + 0.25 * sin(p.time * 9);
		p.Plain("GNES1", to.x - 11.5 * g, to.y - 11.5 * g, g, 0.5, Color(255, 210, 120), true);
	}

	// from there to the big one: light, hardly thicker than what it is made of, and now and then something runs along it
	private static void Thread(GleanPage p, Vector2 from, Vector2 to, double t, double gone)
	{
		double come = clamp((t - DoomPlayer.EYE_GOES + 1) / 5, 0, 1);
		if (gone > 0) come *= clamp(1 - (gone - 14) / 8, 0, 1);
		if (come <= 0) return;
		if (t > 90) come *= max(0.45, 1 - (t - 90) / 60);
		Vector2 mid = (from.x + (to.x - from.x) * 0.06, to.y + (from.y - to.y) * 0.22);
		int many = 40 + int((to - from).Length() * 0.9);
		for (int line = 0; line < 2; line++) for (int i = 0; i <= many; i++)
		{
			double k = i / double(many), sway = (line ? 2.2 : -1.6) * sin(k * 260 + p.time * (line ? 2.1 : -1.7)) * sin(180 * k);
			Vector2 at = from * (1 - k) * (1 - k) + mid * 2 * k * (1 - k) + to * k * k + (sway, sway * 0.6);
			double run = (k * 2 - p.time * 0.028 + line * 0.5) % 1.;
			if (run < 0) run += 1;
			double hot = run > 0.94 ? (run - 0.94) / 0.06 : 0, q = 0.075 + 0.11 * hot;
			p.Plain("GNPHO", at.x - 8 * q, at.y - 8 * q, q, come * ((line ? 0.20 : 0.40) + 0.6 * hot), 0xffffff, true);
		}
	}

	// they are not written, they are there. And for a moment they are there more than once
	static void Words(GleanPage p, DoomPlayer mo, double t, double gone, double x, double y0, double s)
	{
		double come = clamp((t - 44) / 16, 0, 1), leave = gone > 0 ? clamp(1 - gone / 14, 0, 1) : t > 330 ? clamp(1 - (t - 330) / 50, 0, 1) : 1;
		if (come <= 0 || leave <= 0 || mo.hopScene == DoomPlayer.SCENE_Still) return;		// (the first time she only shows you)
		String say = DoomPlayer.DreamWords(mo.hopDream);
		if (say.Length() == 0) return;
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

// ---- and what she draws into the world. All of it is light, hardly thicker than what it is made of (thought/thread.py)
struct GleanRay
{
	// one of them. Laid close enough together they are a line
	static void Photon(LevelLocals l, Vector3 at, double size, int life, double alpha = 1, Vector3 go = (0, 0, 0), Vector3 bends = (0, 0, 0), bool thins = false)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.texture = TexMan.CheckForTexture("GNPHO", TexMan.Type_Any);
		p.color1 = 0xffffff;
		p.pos = at;
		p.vel = go;
		p.accel = bends;
		p.startalpha = alpha;
		p.lifetime = life;
		p.fadestep = life > 3 ? alpha / life : 0;
		p.size = size;
		if (thins) p.sizestep = -size * 0.6 / life;
		l.SpawnParticle(p);
	}
	// the line lets go of them: they drift, each its own way, and go out. A few are in a hurry
	static void Lets(LevelLocals l, Vector3 at, Vector3 go, double loose)
	{
		Vector3 any = (frandom[Dream](-1, 1), frandom[Dream](-1, 1), frandom[Dream](-1, 1));
		bool quick = random[Dream](0, 11) == 0;
		double k = quick ? 2.6 : 1;
		Photon(l, at, quick ? 4 : frandom[Dream](1.3, 3), quick ? random[Dream](14, 26) : random[Dream](26, 80), 1.6, go * frandom[Dream](0.05, 1) * k + any * loose * k, (-go * 0.012 + (any.y, -any.x, 0.5) * 0.022), true);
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
		RenderStyle "Add";
		Alpha 0;
		Scale 0.115;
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
		GBOT ABCDEFGHIJKL 2;			// she draws it into the air
	Glimmer:
		GBOT MNOPQRST 3;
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
	// the line lets go of all of it
	void Bursts()
	{
		// (the print, in dots of 192: thread.py, OUT and HEEL; two numbers that are the same begin anew)
		static const double bx[] = { 84, 64, 55, 57, 67, 70, 114, 118, 126, 126, 115, 99, 84, -1, 69, 115, 117, 110, 93, 76, 68, 69, -1, 69, 91, 113, -1, 62, 91, 120, -1, 67, 91, 115, -1, 75, 91, 107 };
		static const double by[] = { 20, 27, 52, 78, 100, 116, 116, 100, 74, 48, 27, 19, 20, -1, 127, 127, 154, 173, 178, 173, 152, 127, -1, 45, 35, 45, -1, 77, 67, 77, -1, 93, 83, 93, -1, 149, 138, 149 };
		Vector2 aside = AngleToVector(angle + 90), out_ = AngleToVector(angle + 180);
		double k = scale.x * 224 / 192;
		for (int i = 0; i < 37; i++)
		{
			if (bx[i] < 0 || bx[i + 1] < 0) continue;
			int many = int((bx[i + 1] - bx[i], by[i + 1] - by[i]).Length() * 1.0) + 2;
			for (int n = 0; n < many; n++)
			{
				double q = n / double(many), x = bx[i] + (bx[i + 1] - bx[i]) * q - 96, y = 96 - by[i] - (by[i + 1] - by[i]) * q;
				GleanRay.Lets(Level, pos + (aside * x * k, y * k), (out_ * 4 + aside * x * 0.02, y * 0.02 + 0.4), 0.42);
			}
		}
		A_StartSound("glean/lightlets", CHAN_AUTO, CHANF_DEFAULT, 1, 0.5);
		Destroy();
	}
}
