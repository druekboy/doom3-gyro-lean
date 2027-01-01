// Gyro Lean: three coins have bought your life back. What you get with it comes by itself: golden, out of the distance, once round in
// the air and right across your picture. Where she has been, six places are burnt into the glass. Then she comes down on the bar,
// breaks off what sits there as she passes, looks at you, and winds herself round your face. Her head goes down, her eyes close, and
// the stone closes over her (her pictures: sculpt/arrive.py, one for each tic; and hudreel.py, golden)

extend class DoomPlayer
{
	const GIFT_AT = 150;			// tics into the second run: she comes. From here on:
	const GIFT_RIGHT = 105;			// her head is on the right half of the bar
	const GIFT_LEFT = 155;			// ... and on the left one: she left on the right, like everybody does in these games
	const GIFT_LIES = 210;			// she is all the way there, and looks at you
	const GIFT_COILS = GIFT_LIES + 66;	// she goes round your face
	const GIFT_ROUND = GIFT_COILS + 53;	// there is her place. She looks about, once more
	const GIFT_LOWERS = GIFT_ROUND + 46;	// her head goes down
	const GIFT_SLEEPS = GIFT_LOWERS + 16;	// her eyes are closed
	const GIFT_STONE = GIFT_SLEEPS + 42;	// and it begins at her tail
	const GIFT_REST = GIFT_STONE + 52;
	const GIFT_DONE = GIFT_REST + 10;

	// when her tail has left it
	clearscope static int GiftBurn(int i)
	{
		static const int at[] = { 119, 122, 125, 128, 132, 135 };
		return GIFT_AT + at[clamp(i, 0, 5)];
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
		ReturnThink();
		GiftThink(hopSceneTic - GIFT_AT);
	}

	private void GiftThink(int t)
	{
		if (t == 0) A_StartSound("glean/ladycomes", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		if (t == GIFT_RIGHT || t == GIFT_LEFT)
		{
			A_StartSound("glean/ladybreaks", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, t == GIFT_LEFT ? 0.92 : 1);
			A_StartSound("glean/slither", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, t == GIFT_LEFT ? 0.95 : 1.05);
		}
		if ((t > GIFT_RIGHT && t < GIFT_RIGHT + 24 || t > GIFT_LEFT && t < GIFT_LEFT + 22) && t % 6 == 0) A_QuakeEx(1, 1, 1.5, 7, 0, 64, "", QF_SCALEDOWN);
		if (t == GIFT_COILS) A_StartSound("glean/slither", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.9);
		if (t == GIFT_LOWERS - 6) A_StartSound("glean/ladyrests", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
		if (t == GIFT_STONE) A_StartSound("glean/ladyhardens", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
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
		double creeps = mo.hopSceneTic + frac - 40, eaten = t - DoomPlayer.GIFT_LEFT - 1;
		if (creeps > 0 && eaten < 5)
		{
			double way = creeps * 0.36 + 2 * sin(creeps * 11), zx = way < 60 ? 62 - way : 3, zy = way < 60 ? 122 : min(148, 122 + (way - 60)), s = 0.8 * (eaten > 0 ? 1 - eaten / 5 : 1);
			if (eaten > -14) zx += random[HallUi](-1, 1) * 0.6;		// (it knows)
			p.Plain("GNBIT0", zx - 2 * s, zy - 3 * s, s, min(1, creeps / 10), eaten > 0 ? Color(255, 214, 70) : (int(p.time) * 7919 % 31) < 2 ? Color(255, 255, 255) : Color(110, 255, 130));
		}
	}
}
