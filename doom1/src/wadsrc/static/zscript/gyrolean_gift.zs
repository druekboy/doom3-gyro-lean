// Gyro Lean: three coins have bought your life back. What you get with it was there all the time: the stone face at the bottom of
// your picture cracks and comes off, and underneath lies she. She opens an eye, looks round once, all across your picture; and
// where she passes, six places burn into the glass

extend class DoomPlayer
{
	const GIFT_AT = 150;			// tics into the second run: it cracks. From here on:
	const GIFT_EYE = 128;			// she looks
	const GIFT_GOES = 152;			// she leaves her ring, at the left
	const GIFT_FLIES = 160;
	const GIFT_FLIGHT = 92;
	const GIFT_BACK = 246;			// ... and is back, like everybody who leaves on the right in these games
	const GIFT_REST = 282;			// then she goes to sleep
	const GIFT_DONE = 300;

	clearscope static int GiftBurn(int i) { return GIFT_AT + GIFT_FLIES + 38 + i * 4; }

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
		if (t == 0 || t == 24 || t == 44)
		{
			A_StartSound("glean/stonecrack", CHAN_AUTO, CHANF_DEFAULT, 0.7 + 0.004 * t, ATTN_NONE, 1.1 - 0.004 * t);
			A_QuakeEx(1, 1, 1.5, 6, 0, 64, "", QF_SCALEDOWN);
		}
		if (t == 50) A_StartSound("glean/stonefall", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		if (t == GIFT_EYE) A_StartSound("glean/ladywakes", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		if (t == GIFT_GOES) A_StartSound("glean/slither", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE);
		if (t == GIFT_FLIES) A_StartSound("glean/spirit", CHAN_AUTO, CHANF_DEFAULT, 0.55, ATTN_NONE, 1.15);
		if (t == GIFT_BACK) A_StartSound("glean/slither", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 1.1);
		for (int i = 0; i < HOP_MOST; i++) if (t + GIFT_AT == GiftBurn(i)) A_StartSound(String.Format("glean/lock%d", i + 1), CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE);
		if (t + GIFT_AT == GiftBurn(5) + 6)
		{
			A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, 0.8);
			Inventory.PrintPickupMessage(true, "Picked up a second chance.");
			A_StartSound("misc/i_pkup", CHAN_AUTO, CHANF_DEFAULT, 0.8);
			player.bonuscount = 6;
		}
	}
}

class GleanGift ui
{
	static void Draw(DoomPlayer mo, double frac)
	{
		double t = mo.hopSceneTic + frac - DoomPlayer.GIFT_AT;
		if (t > DoomPlayer.GIFT_DONE) return;
		GleanPage p;
		p.Screen_(mo.hopSceneTic + frac);
		// one nought of its words has been left behind. It creeps along the edge, until she comes past
		double creeps = mo.hopSceneTic + frac - 40, eaten = t - DoomPlayer.GIFT_GOES - 5;
		if (creeps > 0 && eaten < 5)
		{
			double way = creeps * 0.36 + 2 * sin(creeps * 11), zx = way < 60 ? 62 - way : 3, zy = way < 60 ? 122 : min(148, 122 + (way - 60)), s = 0.8 * (eaten > 0 ? 1 - eaten / 5 : 1);
			if (eaten > -14) zx += random[HallUi](-1, 1) * 0.6;		// (it knows)
			p.Plain("GNBIT0", zx - 2 * s, zy - 3 * s, s, min(1, creeps / 10), eaten > 0 ? Color(255, 214, 70) : (int(p.time) * 7919 % 31) < 2 ? Color(255, 255, 255) : Color(110, 255, 130));
		}
	}
}
