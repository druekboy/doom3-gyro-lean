// Gyro Lean: Draco on your bar. She has always been in that stone: the face that was there before was only on top of her. Without
// arrows she sleeps, in a ring round your face. With each arrow she comes out further; with six she can't keep still. And when
// you let it all go, the stone goes too

extend class DoomStatusBar
{
	int ladyAt, ladyTail;			// how far she has come along herself, 0 to 14; and what of her is on the other side, 0 to 8
	int ladyStep, ladyLoud, ladyFlinch, ladyTap, ladyHealth, ladyFree, ladyWhole, ladyBack, ladyChain;
	bool ladyGold;					// she is, or was when it all went off
	double ladyFrac;

	// is it her, or still the thing that lay on her?
	private bool Lady(DoomPlayer mo)
	{
		return mo && !mo.Plain() && (mo.hopScene != DoomPlayer.SCENE_Second || mo.hopSceneTic >= DoomPlayer.GIFT_AT);
	}

	private void LadySound(Sound what, double loud, double high = 1) { CPlayer.mo.A_StartSound(what, CHAN_AUTO, CHANF_DEFAULT, loud, ATTN_NONE, high); }

	private void LadyTick(DoomPlayer mo, int chain)
	{
		int gift = mo.hopScene == DoomPlayer.SCENE_Second ? mo.hopSceneTic - DoomPlayer.GIFT_AT : 9999;
		if (ladyLoud > 0) ladyLoud--;
		if (ladyFlinch > 0) ladyFlinch--;
		if (CPlayer.health < ladyHealth) ladyFlinch = 9;
		ladyHealth = CPlayer.health;
		bool wild = mo.hopArcade && ArcadeShown(0) > 0;
		if (wild) ladyFree++;
		else ladyFree = 0;
		if (ladyFree == 1) LadySound("glean/ladyfreed", 0.8);
		// six: she is out of the stone. She stays out while your shot winds up; and if you lose them, it closes over her again
		bool whole = !wild && chain >= HOP_MOST;
		if (!whole && ladyWhole > 0 && !wild)
		{
			ladyBack = 14;
			LadySound("glean/stonecrack", 0.4, 0.8);
		}
		else if (ladyBack > 0) ladyBack--;
		if (whole && ladyAt < 14) ladyAt = min(14, ladyAt + 1);
		ladyWhole = whole && ladyAt == 14 ? min(ladyWhole + 1, 1000) : 0;
		ladyGold = ladyWhole > 0 || wild && ladyGold;
		if (ladyWhole == 1)
		{
			LadySound("glean/stonecrack", 0.6);
			LadySound("glean/stonefall", 0.5, 1.35);
			LadySound("glean/ladywakes", 0.3, 0.8);
		}
		if (gift < DoomPlayer.GIFT_REST) { ladyAt = ladyTail = 0; if (gift >= DoomPlayer.GIFT_BACK) ladyAt = 14; ladyTail = gift >= DoomPlayer.GIFT_BACK ? 8 : 0; return; }
		static const int goal[] = { 0, 0, 0, 10, 10, 14, 14 };		// she comes out in two goes
		int want = wild ? 14 : goal[clamp(chain, 0, 6)], tail = want >= 8 ? 8 : 0;
		if (ladyChain == 0 && chain == 1 && !wild) LadySound("glean/ladywakes", 0.35);
		ladyChain = chain;
		if (want != ladyAt)
		{
			// (a chain can grow faster than stone likes to move: then she hurries)
			if (++ladyStep >= (want - ladyAt > 5 || want < ladyAt ? 1 : 2) || abs(want - ladyAt) > 9)
			{
				if (ladyLoud == 0)
				{
					LadySound(want > ladyAt ? "glean/slither" : "glean/slitherback", 0.4, 0.95 + 0.02 * (Level.maptime % 6));
					ladyLoud = 26;
				}
				ladyAt += want > ladyAt ? 1 : -1;
				ladyStep = 0;
			}
		}
		else if (ladyAt == 0 && chain == 0 && gift == 9999 && Level.maptime % 1423 == 700) LadySound("glean/slither", 0.12, 0.7);		// she turns over
		if (Level.maptime & 1) ladyTail += clamp(tail - ladyTail, -1, 1);
		// there is nearly nothing left in it: she knocks on the glass
		Inventory a = GetCurrentAmmo();
		if (ladyTap > 0) ladyTap--;
		if (a && ladyTail == 8 && a.Amount > 0 && a.Amount * 9 <= a.MaxAmount && Level.maptime % 58 == 0)
		{
			ladyTap = 12;
			LadySound("glean/tink", 0.25, 0.6);
		}
	}

	private String LadyLeft(DoomPlayer mo, int chain)
	{
		int t = Level.maptime, gift = mo.hopScene == DoomPlayer.SCENE_Second ? mo.hopSceneTic - DoomPlayer.GIFT_AT : 9999;
		if (gift < DoomPlayer.GIFT_REST)
		{
			if (gift >= DoomPlayer.GIFT_BACK + 10) return "GHL5" .. t / 12 % 4;
			if (gift >= DoomPlayer.GIFT_BACK) return "GHNN" .. clamp((gift - DoomPlayer.GIFT_BACK) / 2 + 1, 1, 5);
			if (gift >= DoomPlayer.GIFT_GOES) return "GHNX" .. clamp((gift - DoomPlayer.GIFT_GOES) / 2 + 1, 1, 8);
			if (gift >= DoomPlayer.GIFT_EYE) return "GHLB" .. t / 11 % 4;
			return "GHLA" .. t / 17 % 3;
		}
		if (ladyGold && ladyAt == 14)
		{
			// she turns to you, and then she looks at you, and waits. She knows that you will
			if (ladyWhole > 0 && ladyWhole < 40) return "GHLT" .. clamp((ladyWhole - 20) / 5, 0, 3);
			return t % 137 < 5 ? "GHLE6" : "GHLE" .. t / 9 % 6;
		}
		int want = chain >= 5 ? 5 : chain >= 3 ? 3 : 0;
		if (ladyAt == 0) return chain > 0 ? "GHLB" .. t / 11 % 4 : "GHLA" .. t / 17 % 3;
		if (want && ladyAt == 4 + want * 2) return String.Format("GHL%d%d", want, t / 12 % 4);
		return String.Format("GHLM%02d", ladyAt);
	}
	private String LadyRight(DoomPlayer mo)
	{
		int t = Level.maptime;
		if (ladyTail == 0) return "GHRA" .. t / 17 % 3;
		if (ladyTail < 8) return "GHRM" .. ladyTail;
		if (ladyTap > 0) return "GHRT" .. (ladyTap > 8 ? 0 : ladyTap > 4 ? 1 : 2);
		return ladyGold ? "GHRE" .. t / 9 % 6 : "GHRC" .. t / 12 % 4;
	}
	private TextureID LadyArt(String called) { return TexMan.CheckForTexture("graphics/glean/" .. called .. ".png", TexMan.Type_Any); }

	private void LadyPic(TextureID tex, double x, double y, double shown, double alpha = 1, int tint = -1, bool add = false)
	{
		if (!tex.IsValid()) return;
		double w = 130, h = 72;
		if (shown > 0)
		{
			if (shown < 1 && tint < 0) ArcadePic(tex, x, y, 5, shown);
			return;
		}
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		if (tint < 0) Screen.DrawTexture(tex, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, alpha);
		else Screen.DrawTexture(tex, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Alpha, alpha, DTA_FillColor, tint, DTA_LegacyRenderStyle, add ? STYLE_AddStencil : STYLE_Stencil);
	}

	// blood runs down over her, further with everything you lose
	private void LadyBlood(TextureID tex, double left, int side)
	{
		if (carveBlood <= 0 || !tex.IsValid()) return;
		double x, y, w, h;
		[x, y, w, h] = StatusbarToRealCoords(left, 128, 130, 72);
		let red = Translate.GetID("GleanBlood");
		for (int i = 0; i < 43; i++)
		{
			double much = GleanPage.Dice(i / 2 + side * 60, 4) * 0.75 + GleanPage.Dice(i + side * 60, 9) * 0.45, runs = (carveBlood / 31. - much * 0.72) * 100;
			if (runs <= 0) continue;
			SetClipRect(left + i * 3, 132, 3, min(68, 22 + runs));
			Screen.DrawTexture(tex, false, x, y, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_TranslationIndex, red);
			Screen.ClearClipRect();
		}
	}

	private TextureID LadyFlame(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	// all of her that is stone
	private void LadyBar(DoomPlayer mo, double left, double right, double shown)
	{
		int chain = hopShown, gift = mo.hopScene == DoomPlayer.SCENE_Second ? mo.hopSceneTic - DoomPlayer.GIFT_AT : 9999;
		double jx = 0, jy = 0, now = Level.maptime + hopFrac;
		if (ladyFlinch > 0) { jx = (Level.maptime & 1 ? 1 : -1) * ladyFlinch * 0.25; jy = ladyFlinch * 0.22; }
		else if (CPlayer.health > 0 && CPlayer.health <= 25 && Level.maptime % 34 < 6) jx = Level.maptime & 1 ? 0.7 : -0.7;		// she feels it, too
		let l = LadyArt(LadyLeft(mo, chain)), r = LadyArt(LadyRight(mo));
		double lx = left + jx, rx = right - 128 + jx, y = 128 + jy;
		// (as long as it is still on her, nothing of her looks out)
		bool under = gift < 70;
		if (under) SetClipRect(left - 20, 150 - 22 * clamp((gift + hopFrac - 52) / 14, 0, 1), right - left + 40, 60);
		LadyPic(l, lx, y, shown);
		LadyPic(r, rx, y, shown);
		if (under) Screen.ClearClipRect();
		if (shown > 0) return;
		LadyBlood(l, lx, 0);
		LadyBlood(r, rx, 1);
		double fed = mo.hopFed > 0 ? 1 - (Level.maptime - mo.hopFed) / 16. : 0;
		if (ladyWhole > 0 && ladyAt == 14)
		{
			// it cracks off
			double t = ladyWhole + hopFrac;
			if (t < 48)
			{
				LadyPeel(LadyArt("GHPL"), LadyArt("GHPL"), lx, y, 130, 72, 0, t, 4, 15);
				LadyPeel(LadyArt("GHPR"), LadyArt("GHPR"), rx, y, 130, 72, 1, t, 9, 15);
			}
			if (fed > 0 && fed <= 1) { LadyPic(l, lx, y, 0, fed * 0.25, 0xffb040, true); LadyPic(r, rx, y, 0, fed * 0.25, 0xffb040, true); }
		}
		else if (ladyBack > 0)
		{
			// it closes over her
			double still = (ladyBack - hopFrac) / 14.;
			LadyPic(LadyArt("GHLT0"), lx, y, 0, clamp(still, 0, 1));
			LadyPic(LadyArt("GHRE0"), rx, y, 0, clamp(still, 0, 1));
		}
		else if (fed > 0 && fed <= 1) { LadyPic(l, lx, y, 0, fed * 0.25, 0xff6018, true); LadyPic(r, rx, y, 0, fed * 0.25, 0xff6018, true); }
		if (gift < 130) LadyBuried(left, right, gift);
	}

	// the face that was there comes off, piece by piece
	private void LadyBuried(double left, double right, int gift)
	{
		static const int cracks[] = { 0, 24, 44 };
		double t = gift + hopFrac;
		for (int side = 0; side < 2; side++)
		{
			let tex = LadyFlame((side ? "GLNCR" : "GLNCL") .. carveBlood / 2);
			let lids = side ? tex : LadyFlame("GLNCS" .. (carveBlood / 2 * 5 + 8) / 15);
			LadyPeel(tex, lids, side ? right - 128 : left, 150, 128, 50, side, t, side ? 62 : 50, 34, t >= 44 ? 3 : t >= 24 ? 2 : 1, t - cracks[t >= 44 ? 2 : t >= 24 ? 1 : 0]);
		}
		// dust
		for (int i = 0; i < 40; i++)
		{
			double when = 48 + 40 * GleanPage.Dice(i, 21), since = t - when;
			if (since < 0 || since > 40) continue;
			double x = (i % 2 ? left + 112 * GleanPage.Dice(i, 22) : right - 128 + 128 * GleanPage.Dice(i, 22)) + (GleanPage.Dice(i, 23) - 0.5) * since, y = 158 + 30 * GleanPage.Dice(i, 24) - since * 0.3 + since * since * 0.01, s = 1 + int(3 * GleanPage.Dice(i, 25));
			Fill(Color(int(150 * (1 - since / 40)), 118, 116, 92), x, y, s, s);
		}
	}

	// a stone picture in pieces of eight by eight, one row pushed against the next. from: when they start to fall, and for how long
	private void LadyPeel(TextureID tex, TextureID over_, double x0, double y0, int wide, int high, int side, double t, double from, double lasts, int cracked = 2, double hit = 0)
	{
		for (int j = 0; j * 8 < high; j++) for (int i = 0; i * 8 < wide + 8; i++)
		{
			double sx = i * 8 - (j % 2) * 4, sy = j * 8, tall = min(8, high - sy), cx = max(0, sx), cw = min(wide, sx + 8) - cx;
			if (cw <= 0 || tall <= 0) continue;
			double when = from + lasts * GleanPage.Dice(i + side * 20, j + 3) - j * lasts * 0.04, since = t - when, x = x0 + cx, y = y0 + sy;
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

	// The first time she is awake, she looks at where she is: once across everything. Where she passes, six places burn into the glass
	private void LadyFlight(DoomPlayer mo)
	{
		double t = mo.hopSceneTic + hopFrac - DoomPlayer.GIFT_AT - DoomPlayer.GIFT_FLIES;
		if (t < 0 || t > DoomPlayer.GIFT_FLIGHT) return;
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		double wide = 320 + 2 * rx * 320 / unit, k = t / DoomPlayer.GIFT_FLIGHT, x = 160 - wide / 2 - 132 + (wide + 140) * k, y = -28 + 46 * (1 - sin(180 * clamp(k * 1.05, 0, 1))) + 7 * sin(t * 6);
		for (int i = 3; i >= 0; i--)
		{
			let tex = LadyArt("GHSW" .. int((t - i * 3 + 90) / 3) % 8);
			double ax, ay, aw, ah;
			[ax, ay, aw, ah] = StatusbarToRealCoords(x - i * 5, y + i * 1.5, 132, 132);
			if (i) Screen.DrawTexture(tex, false, ax, ay, DTA_DestWidthF, aw, DTA_DestHeightF, ah, DTA_Alpha, 0.075, DTA_FillColor, 0xffb83c, DTA_LegacyRenderStyle, STYLE_AddStencil);
			else Screen.DrawTexture(tex, false, ax, ay, DTA_DestWidthF, aw, DTA_DestHeightF, ah);
		}
		for (int i = 0; i < 46; i++)
		{
			double born = i * DoomPlayer.GIFT_FLIGHT / 46., since = t - born;
			if (since < 0 || since > 30) continue;
			double bk = born / DoomPlayer.GIFT_FLIGHT, bx = 160 - wide / 2 - 40 + (wide + 140) * bk - 20 * GleanPage.Dice(i, 31), by = 20 + 46 * (1 - sin(180 * bk)) + 24 * GleanPage.Dice(i, 32);
			Fill(Color(int(255 * (1 - since / 30)), 255, since < 9 ? 236 : 178, since < 9 ? 160 : 50), bx, by + since * since * 0.03, 1 + (since < 6), 1 + (since < 6));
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
		let l = ArcadeArt("GHXL" .. n), r = ArcadeArt("GHXR" .. n);
		double now = Level.maptime + hopFrac, free = ladyFree + hopFrac, burst = mo.hopArcade ? clamp(1 - (free - 18) / 24, 0, 1) : 0;
		if (cover >= 1)
		{
			// it stands around her like fire: every colour, straight up, and more of it when she has just come free
			double far = 1;
			for (int k = 5; k > 0; k--)
			{
				Color c = GleanArcade.Hue(Level.maptime / 3 + k);
				int tint = c.r << 16 | c.g << 8 | c.b;
				double up = k * (1.0 + 3.4 * burst * burst) * (0.9 + 0.2 * sin(now * 31 + k * 70)), side = sin(now * 23 + k * 130) * (0.3 + 0.12 * k);
				for (int s = 0; s < 2; s++) LadyPic(s ? r : l, (s ? right - 128 : left) + side, 128 - up, 0, (0.50 - 0.06 * k) * far, tint);
			}
			for (int i = 0; i < 26; i++)
			{
				// tongues of it
				double life = 13 + 8 * GleanPage.Dice(i, 61), t = (now + i * 5) % life, x = (i % 2 ? left + 104 * GleanPage.Dice(i + int((now + i * 5) / life) * 26, 62) : right - 128 + 126 * GleanPage.Dice(i + int((now + i * 5) / life) * 26, 62)), w = (2.2 + 3 * burst) * (1 - t / life);
				Color c = i % 4 == 0 ? Color(255, 255, 250, 220) : GleanArcade.Hue(i + Level.maptime / 5);
				Fill(Color(int(230 * far * (1 - t / life)), c.r, c.g, c.b), x - w / 2, 156 - t * (0.9 + 1.8 * burst + 0.6 * GleanPage.Dice(i, 63)), w, w * 2.2);
			}
		}
		ArcadePic(l, left, 128, 4, cover);
		ArcadePic(r, right - 128, 128, 4, cover);
		if (free >= 18 && free < 24 && mo.hopArcade) { LadyPic(l, left, 128, 0, 0.8 * (1 - (free - 18) / 6), 0xfffff0); LadyPic(r, right - 128, 128, 0, 0.8 * (1 - (free - 18) / 6), 0xfffff0); }
		if (free < 7 && mo.hopArcade) { LadyPic(l, left, 128, 0, 1 - free / 7, 0xfffff0); LadyPic(r, right - 128, 128, 0, 1 - free / 7, 0xfffff0); }
	}
}
