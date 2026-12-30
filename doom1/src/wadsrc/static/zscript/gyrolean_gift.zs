// Gyro Lean: three coins have bought your life back. The fourth is a present: it has a dragon's head on it, and what it
// buys is written on the old machines' own switches. FREE PLAY. It melts in your hand and burns six places into the glass
// in front of you, and the stone face opens its eyes.

extend class DoomPlayer
{
	const GIFT_AT = 176;			// tics into the second run
	const GIFT_LANDS = 66;			// it has come down, and hangs there
	const GIFT_NAME = 74;
	const GIFT_TAKE = 128;			// it drops into your hand
	const GIFT_MELT = 142;
	const GIFT_DONE = 186;

	clearscope static int GiftBurn(int i) { return GIFT_AT + GIFT_MELT + 14 + i * 4; }

	// 2 = its eyes are shut, 1 = it peeks
	clearscope int GiftSleeps() const
	{
		if (hopScene != SCENE_Second) return 0;
		int t = hopSceneTic - GiftBurn(5);
		return t < 4 ? 2 : t < 16 ? 1 : 0;
	}

	// --- level one, again
	void SecondStart()
	{
		SceneSet(SCENE_Second);
		A_StartSound("glean/reborn", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		A_SetPitch(0);
	}

	void SecondThink()
	{
		LessonThink();
		GiftThink(hopSceneTic - GIFT_AT);
	}

	private void GiftThink(int t)
	{
		if (t == 0) A_StartSound("glean/gift", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.8);
		if (t == 24 || t == 40 || t == 54) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.2 + 0.006 * t);
		if (t == GIFT_NAME) A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 0.8);
		if (t == GIFT_NAME + 9) A_StartSound("glean/credit", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		if (t == GIFT_MELT)
		{
			A_StartSound("glean/cointake", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
			A_StartSound("glean/whoosh", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 0.8);
			Inventory.PrintPickupMessage(true, "Picked up a second chance.");
			A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_DEFAULT, 0.8);
			player.bonuscount = 6;
		}
		for (int i = 0; i < HOP_MOST; i++) if (t + GIFT_AT == GiftBurn(i)) A_StartSound(String.Format("glean/lock%d", i + 1), CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE);
		if (t + GIFT_AT == GiftBurn(5) + 6) A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, 0.8);
	}
}

class GleanGift ui
{
	private static double mid_(GleanPage p) { return p.wide / 2; }

	static void Draw(DoomPlayer mo, double frac)
	{
		double t = mo.hopSceneTic + frac - DoomPlayer.GIFT_AT;
		if (t > DoomPlayer.GIFT_DONE) return;
		GleanPage p;
		p.Screen_(mo.hopSceneTic + frac);
		// one nought of its words has been left behind. It creeps along the edge, until the gold comes for it
		double creeps = mo.hopSceneTic + frac - 40, eaten = t - DoomPlayer.GIFT_MELT - 9;
		if (creeps > 0 && eaten < 5)
		{
			double way = creeps * 0.62 + 2 * sin(creeps * 11), zx = way < 60 ? 62 - way : 3, zy = way < 60 ? 188 : max(24, 188 - (way - 60)), s = 0.8 * (eaten > 0 ? 1 - eaten / 5 : 1);
			p.Plain("GNBIT0", zx - 2 * s, zy - 3 * s, s, min(1, creeps / 10), eaten > 0 ? Color(255, 214, 70) : (int(p.time) * 7919 % 31) < 2 ? Color(255, 255, 255) : Color(110, 255, 130));
			if (eaten > -9)
			{
				double g = clamp((eaten + 9) / 9, 0, 1), px = mid_(p) + (zx - mid_(p)) * g, py = 153 + (zy - 153) * g;
				for (int i = 0; i < 6; i++) p.Box(px + (mid_(p) - zx) * i * 0.03 - 2, py + (153 - zy) * i * 0.03 - 2, 4 - i * 0.5, 4 - i * 0.5, i < 2 ? Color(255, 255, 250, 214) : Color(255, 255, 208, 62));
			}
		}
		if (t < 0) return;
		double mid = p.wide / 2, fall = clamp((t - 8) / (DoomPlayer.GIFT_LANDS - 8), 0, 1), drop = clamp((t - DoomPlayer.GIFT_TAKE) / (DoomPlayer.GIFT_MELT - DoomPlayer.GIFT_TAKE), 0, 1), gone = t - DoomPlayer.GIFT_MELT;
		// the same light that threw you the others: warm, and nothing of theirs
		double lit = min(1, t / 10) * clamp((DoomPlayer.GIFT_MELT + 8 - t) / 14, 0, 1);
		for (int n = 0; n < 10; n++) p.Box(mid - 5 - n * 4.4 * lit, 0, 10 + n * 8.8 * lit, 152 - n * 9, Color(int(15 * lit), 255, 226, 160));
		p.Box(mid - 16 * lit, 0, 32 * lit, 2.2, Color(int(255 * lit), 255, 250, 230));
		for (int i = 0; i < 16 && lit > 0; i++)
		{
			double f = (p.time * 0.006 * (1 + GleanPage.Dice(i, 2)) + GleanPage.Dice(i, 1)) % 1.;
			p.Box(mid + (GleanPage.Dice(i, 3) - 0.5) * 60 + sin(p.time * 2 + i * 50) * 3, 140 * f, 1, 1, Color(int(200 * lit * sin(180 * f)), 255, 236, 180));
		}
		double ease = 1 - (1 - fall) ** 2.2, y = -20 + 98 * ease + 74 * drop * drop + (fall >= 1 ? 1.5 * sin(p.time * 5) * (1 - drop) : 0), size = 13 + 5 * ease - 7 * drop;
		if (gone < 5)
		{
			// it tumbles, slower and slower, and then it looks at you
			double turn = (1 - ease) * 900 + (fall >= 1 ? sin((t - DoomPlayer.GIFT_LANDS) * 4) * 18 * (1 - drop) : 0), sway = sin(t * 5) * 9 * (1 - fall), melt = clamp(gone / 5, 0, 1);
			double halo = 1 - drop;
			if (fall >= 1) for (int i = 0; i < 12; i++)
			{
				double a = i * 30 + p.time * 1.2, r = size + 5 + 2.5 * sin(p.time * 9 + i * 90);
				p.Box(mid + cos(a) * r - 1, y + sin(a) * r - 1, 2, 2, Color(int(220 * halo), 255, 232, 150));
			}
			DoomPlayer.DrawCoin(p.ox + (mid + sway) * p.k, p.oy + y * p.k, p.k * 0.5, size * 2 * (1 - 0.6 * melt), sin(turn), 0.16 * (1 - drop), cos(turn), 0, p.time, true);
		}
		// what it is
		double said = t - DoomPlayer.GIFT_NAME;
		if (said > 0 && drop < 1)
		{
			DoomPlayer.ShowNote(8, 1);
			String say = "FREE PLAY";
			double s = 1.05, x = mid - GleanPage.BigWidth(say, s) / 2;
			p.oy += drop * drop * 60 * p.k;
			p.Big(say, x, 106, s, said / 2.2, 0.8);
			p.oy -= drop * drop * 60 * p.k;
			DoomPlayer.ShowNote(8, 0);
		}
		// gold runs up into the glass, a drop for each place
		if (gone > 0) for (int i = 0; i < 6; i++)
		{
			double leaves = i * 4 + 2, f = (gone - leaves) / 12, ex = mid + (i - 2.5) * 17, ey = 12;
			if (gone < leaves)
			{
				double w = 3 + 1.5 * sin(p.time * 20 + i * 60);
				p.Box(mid + (i - 2.5) * 4 - w / 2, 153 - w / 2 + sin(p.time * 15 + i * 70), w, w, Color(255, 255, 214, 70));
				continue;
			}
			if (f >= 1) continue;
			for (int k = 0; k < 9; k++)
			{
				double g = f - k * 0.045;
				if (g < 0) break;
				double q = g * g * (3 - 2 * g), bend = sin(180 * g) * (i - 2.5) * 16, w = (4.2 - k * 0.4) * (1 + 0.5 * sin(180 * g));
				Color c = k < 2 ? Color(255, 255, 250, 214) : k < 5 ? Color(255, 255, 208, 62) : GleanArcade.Hue(i);
				p.Box(mid + (i - 2.5) * 4 * (1 - q) + (ex - mid) * q + bend - w / 2, 153 + (ey - 153) * q - w / 2, w, w, c);
			}
		}
	}
}
