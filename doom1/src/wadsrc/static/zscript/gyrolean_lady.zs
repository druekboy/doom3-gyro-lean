// Doom Zoom: Draco on your bar. Without arrows she is a stone, in a ring round your face, and nothing of it moves. The first arrow breaks her
// out of it. She is golden then, and as long as you have a single one she stays that way; with each more she comes out further, and with six she
// can't keep still. What she lies on stays what it is: Doom's stone. When you have lost all of it she goes home, lies down, and is stone again.
//
// She moves like the snake in the old game: one body, always all of it, and only ever forwards, head first. Out at the left edge and in at the
// right one the other way round; out at the bottom of one half and in at the bottom of the other. One round of hers begins and ends in
// the ring round your face, and there is a picture for every tic of it (doom1/sculpt/snake.py)

extend class DoomStatusBar
{
	const LADY_THIRD = 45;			// where she stops on her round, with three arrows, and with five
	const LADY_FIFTH = 58;
	const LADY_ROUND = 112;			// ... and there she is home again
	int ladyAt, ladyHome;			// how far she is on her round; how long she has been back
	int ladyLoud, ladyFlinch, ladyTap, ladyHealth, ladyFree, ladyWhole, ladyChain;
	int ladyOut;					// how long she has been out of the stone; 0 = she is one
	const LADY_HARD = 36;			// so long after she has come home it takes her
	const LADY_STONE = 92;			// ... and then it has her
	double ladyFrac;
	bool ladyGiven;

	// is it her, or still the thing that lay on her?
	private bool Lady(DoomPlayer mo)
	{
		return mo && !mo.Plain() && mo.GiftClock() >= 0;
	}

	private void LadySound(Sound what, double loud, double high = 1) { CPlayer.mo.A_StartSound(what, CHAN_AUTO, CHANF_DEFAULT, loud, ATTN_NONE, high); }

	private void LadyTick(DoomPlayer mo, int chain)
	{
		int gift = mo.GiftClock();
		if (ladyLoud > 0) ladyLoud--;
		if (ladyFlinch > 0) ladyFlinch--;
		if (CPlayer.health < ladyHealth) ladyFlinch = 9;
		ladyHealth = CPlayer.health;
		bool wild = mo.hopArcade && ArcadeShown(0) > 0;
		if (wild) ladyFree++;
		else ladyFree = 0;
		if (ladyFree == 1) LadySound("glean/ladyfreed", 0.8);
		// the first one: she breaks out. (Also when it has just begun to close over her)
		if (chain > 0 || wild)
		{
			if (ladyOut == 0 || ladyAt == 0 && ladyHome >= LADY_HARD)
			{
				ladyOut = 0;
				if (!wild)
				{
					LadySound("glean/stonecrack", 0.28);
					LadySound("glean/stonefall", 0.22, 1.35);
					LadySound("glean/ladywakes", 0.35);
				}
			}
			ladyOut = min(ladyOut + 1, 9999);
		}
		else if (ladyOut > 0)
		{
			ladyOut = min(ladyOut + 1, 9999);
			if (ladyAt == 0 && ladyHome == LADY_HARD) LadySound("glean/ladyhardens", 0.4);
			if (ladyAt == 0 && ladyHome >= LADY_STONE) ladyOut = 0;
		}
		// six: she turns to you
		bool whole = !wild && chain >= HOP_MOST;
		ladyWhole = whole && ladyAt == LADY_FIFTH ? min(ladyWhole + 1, 1000) : 0;
		if (ladyWhole == 1) LadySound("glean/ladywakes", 0.35, 0.8);
		if (gift < DoomPlayer.GIFT_REST)
		{
			// she is golden until the stone has her; then she sleeps, as she does without arrows
			ladyAt = ladyWhole = ladyOut = 0;
			ladyHome = 99;
			return;
		}
		// (in there she has never lain down: she is out, and looks at you)
		if (mo.hopScene == DoomPlayer.SCENE_Still && mo.hopGift >= DoomPlayer.GIFT_LIES && !ladyGiven)
		{
			ladyGiven = true;
			ladyAt = LADY_FIFTH;
			ladyOut = ladyWhole = 60;
			ladyHome = 0;
			return;
		}
		if (mo.hopScene != DoomPlayer.SCENE_Still) ladyGiven = false;
		ladyChain = chain;
		// (your sword: she has to be there in time, wherever she is)
		if (mo.hopWind > 0 && mo.hopWindSteel && !wild)
		{
			int left = max(0, DoomPlayer.WindOver(mo.hopWindOf, true) - 9 - mo.hopWind);
			ladyAt = ladyAt > LADY_FIFTH || left == 0 ? LADY_FIFTH : min(LADY_FIFTH, ladyAt + max(1, (LADY_FIFTH - ladyAt + left - 1) / left));
			ladyHome = 0;
			ladyOut = max(ladyOut, 40);
			return;
		}
		// Where she is going: always to something that lies ahead of her. With fewer arrows she stays where she is; without any she goes home,
		// and the way home is the rest of the round
		int want = chain >= 5 ? LADY_FIFTH : chain >= 3 ? LADY_THIRD : 0, to = 0;
		if (wild) ladyAt = LADY_FIFTH;
		else
		{
			if (ladyAt == 0 && want > 0 || ladyAt > 0 && ladyAt <= want) to = want;
			else if (chain == 0 && ladyAt > 0) to = LADY_ROUND;
			else if (ladyAt > 0) to = ladyAt <= LADY_THIRD ? LADY_THIRD : ladyAt <= LADY_FIFTH ? LADY_FIFTH : LADY_ROUND;
			if (to > ladyAt)
			{
				if (ladyLoud == 0)
				{
					LadySound(to == LADY_ROUND ? "glean/slitherback" : "glean/slither", 0.4, 0.95 + 0.02 * (Level.maptime % 6));
					ladyLoud = 26;
				}
				// (a chain can grow faster than stone likes to move: then she hurries)
				ladyAt = min(to, ladyAt + (chain >= 5 && ladyAt < LADY_THIRD ? 2 : 1));
				if (ladyAt == LADY_ROUND) ladyAt = 0;
				ladyHome = 0;
			}
		}
		if (ladyAt == 0) ladyHome = chain > 0 ? 0 : min(99, ladyHome + 1);
		// there is nearly nothing left in it: she knocks on the glass
		Inventory a = GetCurrentAmmo();
		if (ladyTap > 0) ladyTap--;
		if (a && ladyAt == LADY_FIFTH && a.Amount > 0 && a.Amount * 9 <= a.MaxAmount && Level.maptime % 58 == 0)
		{
			ladyTap = 12;
			LadySound("glean/tink", 0.25, 0.6);
		}
	}

	// what of her there is to see where she is now
	private String LadyWhere(int chain)
	{
		int t = Level.maptime;
		if (ladyOut == 0) return "S";
		if (ladyAt == LADY_THIRD) return "T" .. t / 12 % 4;
		if (ladyAt > 0) return String.Format("%03d", ladyAt);
		return chain > 0 || ladyHome < 12 ? "W" .. t / 11 % 4 : ladyHome < 20 ? "D0" : ladyHome < 28 ? "D1" : "S";
	}
	// golden: only she. In stone: and what she lies on
	private TextureID LadyHalf(int side, String where, bool golden = false)
	{
		let tex = LadyArt((golden ? "GJ" : "GK") .. (side ? "R" : "L") .. where);
		return tex.IsValid() || golden ? tex : LadyArt(side ? "GHBR" : "GHBL");			// (she isn't on that side)
	}
	// your sword is up: she rears up and takes a breath. -1: she doesn't. (The fire comes when she is the other one: LadyArcade)
	private int LadyBlows(DoomPlayer mo)
	{
		if (mo.hopWind <= 0 || !mo.hopWindSteel) return -1;
		int left = DoomPlayer.WindOver(mo.hopWindOf, true) - mo.hopWind;
		return left > 9 ? -1 : left > 3 ? 0 : 1;
	}
	private TextureID LadyLeft(DoomPlayer mo, int chain)
	{
		int t = Level.maptime, blows = LadyBlows(mo);
		if (blows >= 0) return LadyArt("GHLF" .. blows);
		if (mo.hopWind > 0 && mo.hopWindSteel && ladyAt == LADY_FIFTH) return LadyArt(ladyWhole > 0 && mo.hopWind < 9 ? "GHLT" .. 2 - (mo.hopWind - 1) / 3 : "GHG5" .. t / 6 % 4);			// (she looks up at it)
		if (ladyAt != LADY_FIFTH) return LadyHalf(0, LadyWhere(chain), ladyOut > 0);
		// it shuts, and behind it is where she has come from. She turns her head, once; then she is with you again
		int shuts = mo.hopHole == 3 && mo.hopScene == DoomPlayer.SCENE_Second ? mo.hopHoleTic : 0;
		if (shuts > 14 && shuts < 176) return LadyArt(shuts < 20 ? "GHLT2" : shuts < 26 ? "GHLT1" : shuts > 170 ? "GHLT2" : shuts > 164 ? "GHLT1" : "GHG5" .. t / 12 % 4);
		if (ladyWhole == 0 && !mo.hopArcade) return LadyArt("GHG5" .. t / 12 % 4);
		// she turns to you, and then she looks at you, and waits. She knows that you will
		if (ladyWhole > 0 && ladyWhole < 24) return LadyArt("GHLT" .. clamp((ladyWhole - 4) / 5, 0, 3));
		return LadyArt(t % 137 < 5 ? "GHLE6" : "GHLE" .. t / 9 % 6);
	}
	private TextureID LadyRight(DoomPlayer mo, int chain)
	{
		int t = Level.maptime;
		if (ladyAt != LADY_FIFTH) return LadyHalf(1, LadyWhere(chain), ladyOut > 0);
		if (ladyTap > 0) return LadyArt("GHGT" .. (ladyTap > 8 ? 0 : ladyTap > 4 ? 1 : 2));
		return LadyArt(ladyWhole > 0 ? "GHRE" .. t / 9 % 6 : "GHGC" .. t / 12 % 4);
	}
	private TextureID LadyArt(String called) { return TexMan.CheckForTexture("graphics/glean/" .. called .. ".png", TexMan.Type_Any); }

	private void LadyPic(TextureID tex, double x, double y, double shown, double alpha = 1, int tint = -1, bool add = false)
	{
		if (!tex.IsValid()) return;
		// (the pictures of her round are ten dots wider, towards the gun)
		double w = 130, h = 72;
		int wide, high;
		[wide, high] = TexMan.GetSize(tex);
		if (wide == 140)
		{
			w = 140;
			if (x > 100) x -= 10;
		}
		if (high == 104) { h = 104; y -= 32; }			// (her head is up)
		if (shown > 0)
		{
			if (shown < 1 && tint < 0) ArcadePic(tex, x, y, 5, shown);
			return;
		}
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		if (tint < 0) Screen.DrawTexture(tex, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, alpha);
		else Screen.DrawTexture(tex, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, alpha, DTA_FillColor, tint, DTA_LegacyRenderStyle, add ? STYLE_AddStencil : STYLE_Stencil);
	}

	// ---- her third eye: where on your screen her forehead is, in 200ths of its height (gyrolean_thought.zs opens it)
	Vector2 ladyBrow;
	int ladyBrowTic;				// when she was last seen at all
	bool ladyBrowHolds;				// she lies still, or nearly
	private void LadyBrows(DoomPlayer mo, int chain, double lx, double y)
	{
		Vector2 at = (54.5, 24.5);
		ladyBrowHolds = true;
		if (mo.hopArcade) at = (99, 14);
		else if (ladyOut == 0) at = (54.5, 24.5);
		else if (ladyAt == LADY_THIRD) at = (65, 20);
		else if (ladyAt == LADY_FIFTH) at = ladyWhole >= 24 ? (92, 11.5) : ladyWhole > 3 ? (95, 14) : (98, 18);
		else if (ladyAt > 0) ladyBrowHolds = false;
		else if (chain > 0 || ladyHome < 12) at = (54, 15.5);
		else if (ladyHome < 20) at = (54, 19.5);
		double rx, ry, w, h, k = 200. / Screen.GetHeight();
		[rx, ry, w, h] = StatusbarToRealCoords(lx + at.x, y + at.y, 1, 1);
		if (ladyBrowHolds) ladyBrow = ladyBrowTic < gametic - 3 ? (rx, ry) * k : ladyBrow + ((rx, ry) * k - ladyBrow) * 0.3;
		ladyBrowTic = gametic;
	}

	private TextureID LadyFlame(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	// ---- what she lies on
	private TextureID LadyBed(int side) { return LadyArt(side ? "GHBR" : "GHBL"); }

	// a piece of a picture, four by four, where it belongs. off: what the picture has more at its left
	private void LadyCut(TextureID tex, double x0, double y0, int i, int j, double off = 0, double alpha = 1, int tint = -1)
	{
		if (!tex.IsValid() || alpha <= 0) return;
		int wide, high;
		[wide, high] = TexMan.GetSize(tex);
		double sx = i * 4 + off, x = x0 + i * 4, y = y0 + j * 4, w = min(4, wide - sx), h = 4;
		if (sx < 0 || w <= 0 || j * 4 >= high) return;
		double sw = w;
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		if (tint < 0) Screen.DrawTexture(tex, false, x, y, DTA_TopLeft, true, DTA_DestWidthF, w + 0.5, DTA_DestHeightF, h + 0.5, DTA_SrcX, sx, DTA_SrcY, j * 4., DTA_SrcWidth, sw, DTA_SrcHeight, 4., DTA_Alpha, alpha);
		else Screen.DrawTexture(tex, false, x, y, DTA_TopLeft, true, DTA_DestWidthF, w + 0.5, DTA_DestHeightF, h + 0.5, DTA_SrcX, sx, DTA_SrcY, j * 4., DTA_SrcWidth, sw, DTA_SrcHeight, 4., DTA_FillColor, tint, DTA_Alpha, alpha, DTA_LegacyRenderStyle, STYLE_AddStencil);
	}

	private void LadyShade(TextureID tex, double x, double y)
	{
		// she lies on it, she doesn't float
		LadyPic(tex, x + 0.6, y + 2, 0, 0.38, 0x000000);
	}

	private void LadyBar(DoomPlayer mo, double left, double right, double shown)
	{
		int chain = hopShown, gift = mo.GiftClock();
		double jx = 0, jy = 0, now = Level.maptime + hopFrac;
		if (ladyFlinch > 0) { jx = (Level.maptime & 1 ? 1 : -1) * ladyFlinch * 0.25; jy = ladyFlinch * 0.22; }
		else if (ladyOut > 0 && CPlayer.health > 0 && CPlayer.health <= 25 && Level.maptime % 34 < 6) jx = Level.maptime & 1 ? 0.7 : -0.7;		// she feels it, too
		let l = LadyLeft(mo, chain), r = LadyRight(mo, chain);
		double lx = left + jx, rx = right - 128 + jx, y = 128 + jy;
		LadyBrows(mo, chain, lx, y);
		if (LadyBlows(mo) >= 0) ladyBrowHolds = false;
		if (gift < DoomPlayer.GIFT_LIES)
		{
			LadyComes(left, right, gift + hopFrac);
			return;
		}
		if (gift < DoomPlayer.GIFT_REST)
		{
			LadySettles(lx, rx, y, gift + hopFrac);
			return;
		}
		if (ladyOut == 0)
		{
			LadyPic(l, lx, y, shown);
			LadyPic(r, rx, y, shown);
			return;
		}
		if (shown > 0)
		{
			LadyPic(LadyBed(0), lx, y, shown);
			LadyPic(LadyBed(1), rx, y, shown);
			LadyPic(l, lx, y, shown);
			LadyPic(r, rx, y, shown);
			return;
		}
		if (ladyAt == 0 && chain == 0 && ladyHome >= LADY_HARD)
		{
			double t = ladyHome + hopFrac - LADY_HARD;
			LadyHardens(r, LadyHalf(1, "S"), rx, y, 1, t);
			LadyHardens(l, LadyHalf(0, "S"), lx, y, 0, t);
			return;
		}
		double t = ladyOut + hopFrac;
		LadyPic(LadyBed(0), lx, y, 0);
		LadyPic(LadyBed(1), rx, y, 0);
		LadyShade(l, lx, y);
		LadyShade(r, rx, y);
		LadyPic(l, lx, y, 0);
		LadyPic(r, rx, y, 0);
		// it cracks off her
		if (t < 40)
		{
			LadyPeel(LadyArt("GKPL"), LadyArt("GKPL"), lx, y, 140, 72, 0, t, 2, 12);
			LadyPeel(LadyArt("GKPR"), LadyArt("GKPR"), rx - 10, y, 140, 72, 1, t, 5, 12);
		}
		double fed = mo.hopFed > 0 ? 1 - (Level.maptime - mo.hopFed) / 16. : 0;
		if (fed > 0 && fed <= 1) { LadyPic(l, lx, y, 0, fed * 0.25, 0xffb040, true); LadyPic(r, rx, y, 0, fed * 0.25, 0xffb040, true); }
	}

	// She goes along the bar, from left to right on both halves, and what sat there comes off where she pushes through. What is
	// under it has always been hers
	private static double LadyHead(int side, double t) { return side ? (t - DoomPlayer.GIFT_RIGHT) / 0.185 : t < DoomPlayer.GIFT_LEFT + 15 ? (t - DoomPlayer.GIFT_LEFT) / 0.195 : 77 + (t - DoomPlayer.GIFT_LEFT - 15) * 4; }
	private void LadyComes(double left, double right, double t)
	{
		for (int side = 0; side < 2; side++)
		{
			double x0 = side ? right - 128 : left, head = LadyHead(side, t);
			if (head > 0)
			{
				SetClipRect(x0 - 2, 128, min(head + 2, 132), 74);
				LadyPic(LadyBed(side), x0, 128, 0);
				Screen.ClearClipRect();
			}
			let tex = LadyArt(side ? "GNOLDR" : "GNOLDL");
			if (head < -70) LadyPic(tex, x0, 128, 0);		// (whole, until she is close)
			else LadyPeel(tex, tex, side ? x0 - 10 : x0, 128, 140, 72, side, t, side ? DoomPlayer.GIFT_RIGHT : DoomPlayer.GIFT_LEFT, 5, 0, 0, side ? 0.185 : 0.2);
			// dust, where she is
			for (int i = 0; i < 44; i++)
			{
				double x = 128 * (i + GleanPage.Dice(i, 22 + side)) / 44., since = t - (side ? DoomPlayer.GIFT_RIGHT : DoomPlayer.GIFT_LEFT) - x * 0.19 - 5 * GleanPage.Dice(i, 21 + side);
				if (since < 0 || since > 34) continue;
				double dx = x0 + x + (GleanPage.Dice(i, 23) - 0.3) * since * 0.9, dy = 156 + 34 * GleanPage.Dice(i, 24) - since * 0.5 + since * since * 0.02, s = 1 + int(3 * GleanPage.Dice(i, 25));
				Fill(Color(int(170 * (1 - since / 34)), 128, 124, 98), dx, dy, s, s);
			}
		}
	}

	// She is here. A look at you; round your face, with everything she has; another look about. Then her head goes down, her eyes
	// close, she breathes out, and what is gold on her turns to stone, from her tail to her nose
	private void LadySettles(double lx, double rx, double y, double t)
	{
		int now = Level.maptime;
		double since = t - DoomPlayer.GIFT_LIES;
		if (t < DoomPlayer.GIFT_COILS)
		{
			String l = since < 24 ? "GHLT" .. clamp(int(since / 6), 0, 3) : since > 58 ? "GHLT" .. clamp(int((66 - since) / 2.7), 0, 2) : int(since) % 47 < 4 ? "GHLE6" : "GHLE" .. now / 9 % 6;
			let hl = LadyArt(l), hr = LadyArt("GHRE" .. now / 9 % 6);
			LadyPic(LadyBed(0), lx, y, 0);
			LadyPic(LadyBed(1), rx, y, 0);
			LadyShade(hl, lx, y);
			LadyShade(hr, rx, y);
			LadyPic(hl, lx, y, 0);
			LadyPic(hr, rx, y, 0);
			return;
		}
		since = t - DoomPlayer.GIFT_COILS;
		String l;
		if (t < DoomPlayer.GIFT_ROUND) l = String.Format("%03d", clamp(LADY_FIFTH + 1 + int(since), LADY_FIFTH + 1, LADY_ROUND - 1));		// (the rest of the round, for the first time)
		else l = t < DoomPlayer.GIFT_LOWERS ? "W" .. now / 11 % 4 : t < DoomPlayer.GIFT_SLEEPS ? "D" .. clamp(int((t - DoomPlayer.GIFT_LOWERS) / 8), 0, 1) : "S";
		let gl = LadyHalf(0, l, true), gr = LadyHalf(1, l, true);
		if (t < DoomPlayer.GIFT_STONE)
		{
			LadyPic(LadyBed(0), lx, y, 0);
			LadyPic(LadyBed(1), rx, y, 0);
			LadyShade(gl, lx, y);
			LadyShade(gr, rx, y);
			LadyPic(gl, lx, y, 0);
			LadyPic(gr, rx, y, 0);
			return;
		}
		LadyHardens(gr, LadyHalf(1, l), rx, y, 1, t - DoomPlayer.GIFT_STONE);
		LadyHardens(gl, LadyHalf(0, l), lx, y, 0, t - DoomPlayer.GIFT_STONE);
	}

	// She, in pieces of four by four: they go one after the other, along herself, and what has gone is stone. Where it has just
	// been she is hot for a moment, and only she
	private void LadyHardens(TextureID gold, TextureID stone, double x0, double y0, int side, double t)
	{
		// how it goes over her, along herself: in at the left edge, round your face, and up to her nose
		static const double hx[] = { 0, 13, 28, 43, 53, 58, 58, 51, 40, 29, 23, 22, 25, 33, 46, 62, 76 };
		static const double hy[] = { 164, 167, 166, 165, 168, 178, 192, 205, 209, 205, 193, 180, 168, 161, 157, 152, 152 };
		double off = side ? 10 : 0, goff = side && gold.IsValid() && TexMan.GetSize(gold) == 140 ? 10 : 0, soff = side && TexMan.GetSize(stone) == 140 ? 10 : 0;
		let bed = LadyBed(side);
		for (int j = 1; j < 18; j++) for (int i = 0; i < 33; i++)
		{
			// right: from the end of her, outwards
			double far = (i - 14) * 0.5;
			if (!side)
			{
				double least = 1e9;
				for (int k = 0; k < 17; k++)
				{
					double d = (hx[k] - i * 4 - 2) ** 2 + (hy[k] - 128 - j * 4 - 2) ** 2 - (k > 12 ? 120 : 0);
					if (d < least)
					{
						least = d;
						far = 9 + k * 2.0;
					}
				}
			}
			double left = far + 6 * GleanPage.Dice(i + side * 40, j + 50) - t;
			if (left > 0)
			{
				LadyCut(bed, x0, y0, i, j);
				LadyCut(gold, x0, y0, i, j, goff);
				continue;
			}
			LadyCut(stone, x0, y0, i, j, soff);
			if (left < -5) continue;
			LadyCut(gold, x0, y0, i, j, goff, 0.6 * (1 + left / 5), 0xfff0c0);
		}
	}

	// a stone picture in pieces of eight by eight, one row pushed against the next. from: when they start to fall, and for how long
	private void LadyPeel(TextureID tex, TextureID over_, double x0, double y0, int wide, int high, int side, double t, double from, double lasts, int cracked = 2, double hit = 0, double sweep = 0)
	{
		for (int j = 0; j * 8 < high; j++) for (int i = 0; i * 8 < wide + 8; i++)
		{
			double sx = i * 8 - (j % 2) * 4, sy = j * 8, tall = min(8, high - sy), cx = max(0, sx), cw = min(wide, sx + 8) - cx;
			if (cw <= 0 || tall <= 0) continue;
			double when = from + lasts * GleanPage.Dice(i + side * 20, j + 3) - j * lasts * 0.04, since = t - when, x = x0 + cx, y = y0 + sy;
			if (sweep > 0)
			{
				// not all at once: she comes past
				when = from + cx * sweep + lasts * GleanPage.Dice(i + side * 20, j + 3);
				since = t - when;
				cracked = int(3 * clamp((since + 12) / 9, 0, 1));
			}
			if (since > 0)
			{
				x += (GleanPage.Dice(i, j + 40 + side) - 0.5) * 1.6 * since;
				y += -0.9 * GleanPage.Dice(j, i + 9) * since + 0.14 * since * since;
			}
			else
			{
				// it gives, and gives
				double push = (cracked + 2 * clamp(1 - hit / 5, 0, 1)) * 0.35;
				x += (GleanPage.Dice(i, j + 70) - 0.5) * push;
				y += GleanPage.Dice(j, i + 90) * push;
			}
			if (y > 201) continue;
			double w = cw, h = tall;
			[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
			for (int k = 0; k < (tex == over_ ? 1 : 2); k++) Screen.DrawTexture(k ? over_ : tex, false, x, y, DTA_DestWidthF, w + 0.5, DTA_DestHeightF, h + 0.5, DTA_SrcX, cx, DTA_SrcY, sy, DTA_SrcWidth, cw, DTA_SrcHeight, tall, DTA_TopLeft, true);
		}
	}

	// Golden, from the left, across the places of your arrows, round, and down: a picture for every tic, as wide as the screen
	private void LadyFlight(DoomPlayer mo)
	{
		double t = mo.GiftClock() + hopFrac;
		if (t < 0 || t > DoomPlayer.GIFT_LIES + 40) return;
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		double wide = 320 + 2 * rx * 320 / unit, left = 160 - wide / 2, f = wide / 427;
		static const int hx[] = { -60, -17, 27, 72, 117, 155, 154, 111, 79, 95, 134, 178, 224, 269, 314, 347, 337, 304, 297, 331, 365, 398, 430, 463, -55, -23, 7, 38, 66, 84, 90 };
		static const int hy[] = { 40, 48, 47, 42, 52, 75, 115, 126, 97, 56, 33, 23, 20, 20, 30, 58, 96, 118, 151, 162, 161, 162, 161, 161, 163, 164, 165, 153, 159, 157, 158 };
		// the air she has flown through keeps a few clouds, of the kind that is carved into her bar
		static const int cloud[] = { 16, 27, 38, 50, 60, 74, 88, 98 };
		for (int i = 0; i < 8; i++)
		{
			double since = t - cloud[i] - 5;
			if (since < 0 || since > 62) continue;
			int k = cloud[i] / 6;
			double seen = min(clamp(since / 8, 0, 1), clamp((62 - since) / 34, 0, 1)) * 0.62, size = (0.72 + 0.4 * GleanPage.Dice(i, 41)) * (0.8 + 0.2 * clamp(since / 12, 0, 1));
			double cx = left + f * (hx[k] + 16 * (GleanPage.Dice(i, 42) - 0.5)) - since * 0.16, cy = hy[k] + 9 + 8 * (GleanPage.Dice(i, 43) - 0.5) - since * 0.03;
			let puff = LadyArt("GNWISP" .. i % 3);
			double ax, ay, aw, ah;
			[ax, ay, aw, ah] = StatusbarToRealCoords(cx - 23 * size, cy - 10 * size, 46 * size, 20 * size);
			if (puff.IsValid()) Screen.DrawTexture(puff, false, ax, ay, DTA_TopLeft, true, DTA_DestWidthF, aw, DTA_DestHeightF, ah, DTA_Alpha, seen, DTA_FlipX, i % 2 == 1);
		}
		if (t < DoomPlayer.GIFT_LIES)
		{
			let tex = LadyArt(String.Format("GHA%03d", int(t)));
			double ax, ay, aw, ah;
			[ax, ay, aw, ah] = StatusbarToRealCoords(left, 0, wide, 200);
			if (tex.IsValid()) Screen.DrawTexture(tex, false, ax, ay, DTA_TopLeft, true, DTA_DestWidthF, aw, DTA_DestHeightF, ah);
		}
		// gold dust falls out of where she has been
		for (int i = 0; i < 176; i++)
		{
			double born = 6 + i * 0.98, since = t - born;
			int k = int(born / 6);
			if (since < 0 || since > 38 || k == 23 || k > 29) continue;
			double m = born / 6 - k, bx = left + f * (hx[k] + (hx[k + 1] - hx[k]) * m + 26 * (GleanPage.Dice(i, 31) - 0.5)), by = hy[k] + (hy[k + 1] - hy[k]) * m + 20 * (GleanPage.Dice(i, 32) - 0.5);
			Fill(Color(int(255 * (1 - since / 38)), 255, since < 9 ? 236 : 178, since < 9 ? 160 : 50), bx + (GleanPage.Dice(i, 33) - 0.5) * since * 0.4, by + since * since * 0.022, 1 + (since < 5), 1 + (since < 5));
		}
	}

	// what held her
	private void LadyShards(double left, double right, double free)
	{
		if (free < 36) for (int i = 0; i < 72; i++)
		{
			int side = i % 3 == 2;
			double x = side ? right - 126 + 124 * GleanPage.Dice(i, 71) : left + 108 * GleanPage.Dice(i, 71), y = 150 + 18 * GleanPage.Dice(i, 72);
			x += (GleanPage.Dice(i, 73) - 0.5) * 6 * free;
			y += -(1.4 + 3.6 * GleanPage.Dice(i, 74)) * free + 0.14 * free * free;
			double s = 2 + int(5 * GleanPage.Dice(i, 75) ** 2);
			int g = 70 + int(80 * GleanPage.Dice(i, 76));
			if (y > 200) continue;
			Fill(Color(255, g, g, g * 4 / 5), x, y, s, s);
			Fill(Color(255, min(255, g * 5 / 3), min(255, g * 5 / 3), g * 4 / 3), x, y, s, 1);
			Fill(Color(255, g / 2, g / 2, g * 2 / 5), x, y + s - 1, s, 1);
		}
	}

	// ---- let go
	private void LadyArcade(DoomPlayer mo, double left, double right, double cover)
	{
		int n = Level.maptime / 5 % 8;
		LadyBrows(mo, HOP_MOST, left, 128);
		// As soon as she is this one she sets fire to your sword
		int f, begins = 1, over = 1;
		if (mo.hopFinal <= 0 && mo.UltOn() && mo.SwordUp() && mo.hopWind <= 0) { f = Level.maptime - mo.hopLitTic; begins = DoomPlayer.LIT_AT; over = DoomPlayer.LitOver(mo.hopUltOf); }
		bool blows = f >= begins - 4 && f < over + 4 && f > 0;
		let l = ArcadeArt(blows ? "GHXF" .. (f < begins || f >= over ? 1 : 2 + f / 2 % 3) : "GHXL" .. n), r = ArcadeArt("GHXR" .. n);
		double now = Level.maptime + hopFrac, free = ladyFree + hopFrac, burst = mo.hopArcade ? clamp(1 - (free - 18) / 24, 0, 1) : 0;
		if (cover >= 1)
		{
			// it stands around her like fire: every colour, straight up, and more of it when she has just come free
			double far = 1;
			for (int k = 5; k > 0; k--)
			{
				Color c = GleanArcade.Hue(int(GleanArcade.Clock(Level.maptime / 3.)) + k);
				int tint = c.r << 16 | c.g << 8 | c.b;
				double up = k * (1.0 + 3.4 * burst * burst) * (0.95 + 0.1 * sin(now * 7 + k * 70)), side = sin(now * 5 + k * 130) * (0.15 + 0.06 * k);
				for (int s = 0; s < 2; s++) LadyPic(s ? r : l, (s ? right - 128 : left) + side, 128 - up, 0, (0.50 - 0.06 * k) * far, tint);
			}
			for (int i = 0; i < 6 + int(20 * max(burst, GleanArcade.Lively())); i++)
			{
				// tongues of it
				double life = 13 + 8 * GleanPage.Dice(i, 61), t = (now + i * 5) % life, x = (i % 2 ? left + 104 * GleanPage.Dice(i + int((now + i * 5) / life) * 26, 62) : right - 128 + 126 * GleanPage.Dice(i + int((now + i * 5) / life) * 26, 62)), w = (2.2 + 3 * burst) * (1 - t / life);
				Color c = i % 4 == 0 ? Color(255, 255, 250, 220) : GleanArcade.Hue(i + int(GleanArcade.Clock(Level.maptime / 5.)));
				Fill(Color(int(170 * far * (1 - t / life)), c.r, c.g, c.b), x - w / 2, 156 - t * (0.9 + 1.8 * burst + 0.6 * GleanPage.Dice(i, 63)), w, w * 2.2);
			}
		}
		ArcadePic(l, left, blows ? 96 : 128, 4, cover);
		if (blows)
		{
			double mx, my, w_ = 1, h_ = 1;
			[mx, my, w_, h_] = StatusbarToRealCoords(left + 103, 142, w_, h_);
			ladyMouth = (mx, my);
			ladyMouthTic = gametic;
		}
		ArcadePic(r, right - 128, 128, 4, cover);
		if (free >= 18 && free < 24 && mo.hopArcade) { LadyPic(l, left, 128, 0, 0.8 * (1 - (free - 18) / 6), 0xfffff0); LadyPic(r, right - 128, 128, 0, 0.8 * (1 - (free - 18) / 6), 0xfffff0); }
		if (free < 7 && mo.hopArcade) { LadyPic(l, left, 128, 0, 1 - free / 7, 0xfffff0); LadyPic(r, right - 128, 128, 0, 1 - free / 7, 0xfffff0); }
	}
}
