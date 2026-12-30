// Gyro Lean: "CONTINUE?" You have no coin. The machine has one.

extend class DoomPlayer
{
	native static void SecondRun();		// this level from the start, as it is now

	native static clearscope double, double Hand();	// where your hand is: 0 in the middle, 200 at the bottom
	native static void HandPut(double x, double y);
	native static clearscope void DrawCoin(double x, double y, double cell, double radius, double nx, double ny, double nz, double roll, double time);

	const CONT_WORD = 36;			// after a second of nothing
	const CONT_EVERY = 42;			// tics for each number
	const JOLT_AT = 26;				// from the slot to his heart
	const CONT_SURGE = 74;			// from the first stroke until it bursts
	const COINS = 3;
	const COIN_FLOOR = 186.;
	const COIN_WIDE = 130.;			// walls
	const COIN_BIG = 10.;			// radius
	const SLOT_Y = 128.;
	const COIN_THICK = 0.15;
	enum EHow { HOW_Air, HOW_Roll, HOW_Spin, HOW_Flat }	// it tumbles, runs on its edge, spins down, lies
	enum ECoin { COIN_None, COIN_Light, COIN_Loose, COIN_Held, COIN_In }
	int hopCount, hopCountTic;		// 9 to 0, -1 = "NO?"
	int hopCredit;
	int hopLifeTic;					// tics since you pressed it
	bool hopHeldFire;
	int hopCoinIs[3], hopCoinTic[3];	// what each is doing, and for how long
	double hopCoinX[3], hopCoinY[3], hopCoinVX[3], hopCoinVY[3], hopCoinPX[3], hopCoinPY[3];
	Vector3 hopCoinN[3], hopCoinPN[3], hopCoinWN[3], hopCoinW[3];	// the way its head looks, now and a moment ago, how that swings, what it tumbles about
	double hopCoinRoll[3], hopCoinPRoll[3], hopCoinTurn[3];
	int hopCoinHow[3], hopCoinHowTic[3], hopCoinSide[3];
	int hopJolt, hopJoltTic;		// how many have gone through him, and since when the last one
	int hopCoinsIn, hopCoinInTic;	// how many are in, and since when the last one is
	int hopHandTic;					// it closed, or opened
	bool hopHandStuck;				// taken with a button that can't be held
	double hopHandX, hopHandY;
	int hopCoinBot;					// tests only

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
		hopCountTic = hopCredit = hopLifeTic = hopCoinsIn = 0;
		hopCoinInTic = hopHandTic = hopJoltTic = 999;
		hopJolt = 0;
		hopHandStuck = false;
		for (int i = 0; i < COINS; i++) hopCoinIs[i] = hopCoinTic[i] = 0;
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

	// how much life is in him, 0 to 1, and how hard it shakes him
	static const int Strokes[] = { 0, 17, 31, 42, 51, 58, 64, 69 };
	clearscope double, double Alive(double frac) const
	{
		double life = hopLifeTic > 0 ? hopLifeTic - 1 + frac : -1;
		if (life >= 0)
		{
			// it chugs. Between the strokes it sinks back, less each time, until it holds
			double base = clamp((life - 20) / 44, 0, 1) ** 1.3, kick = 0;
			for (int i = 0; i < 8; i++)
			{
				double since = life - Strokes[i];
				if (since >= 0) kick = max(kick, since < 2 ? since / 2 : max(0, 1 - (since - 2) / 13));
			}
			return max(base, kick), kick;
		}
		double t = hopJoltTic + frac;
		if (hopJolt < 1) return 0, 0;
		if (hopJolt == 1) return t < 2 ? t / 2 : max(0, 1 - (t - 2) / 20), max(0, 1 - t / 9);
		// two strokes, his eyes are open - and no
		double seen = t < 2 ? t / 2 : t < 30 ? 1 - 0.35 * sin(clamp((t - 2) / 8, 0, 1) * 180) : max(0, 1 - (t - 30) / 16);
		return seen, max(max(0, 1 - t / 9), t > 11 ? max(0, 1 - (t - 11) / 9) : 0);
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
			if (hopLifeTic >= CONT_SURGE) RewindStart();
			return;
		}
		// the word, letter by letter, like tubes
		if (t % 3 == 0 && t < 27) A_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 0.7, ATTN_NONE, 0.9 + 0.02 * t);
		if (t < 34) return;
		bool press = ScenePress();
		// the clock
		if (hopCountTic == 0) A_StartSound("glean/count", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE, 0.7 + 0.035 * hopCount);
		if (hopCredit == 0) hopCountTic++;
		if (hopCountTic >= (hopCount < 0 ? 64 : CONT_EVERY))
		{
			hopCount = hopCount < 0 ? 9 : hopCount - 1;
			hopCountTic = 0;
			if (hopCount < 0)
			{
				// it doesn't let you go like that. Everything jumps
				A_StartSound("glean/countno", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
				hopCountTic = 1;
				for (int i = 0; i < COINS; i++) if (hopCoinIs[i] == COIN_Loose)
				{
					hopCoinVY[i] = -frandom[Coin](4.5, 7);
					hopCoinVX[i] += frandom[Coin](-3, 3);
					CoinTumble(i, 1.2);
				}
			}
		}
		CoinsThink(press);
	}

	// somebody up there opens a little light and lets one fall
	private void CoinGive(int i, double x)
	{
		hopCoinIs[i] = COIN_Light;
		hopCoinTic[i] = 0;
		hopCoinX[i] = hopCoinPX[i] = x;
		hopCoinY[i] = hopCoinPY[i] = 6;
		hopCoinVX[i] = x > 0 ? -frandom[Coin](0.3, 1.6) : frandom[Coin](0.3, 1.6);
		hopCoinVY[i] = 0;
		hopCoinN[i] = hopCoinPN[i] = (frandom[Coin](-0.5, 0.5), 0.3, 1).Unit();
		CoinTumble(i, 1);
		A_StartSound("glean/gift", CHAN_AUTO, CHANF_UI, 0.75, ATTN_NONE, 1. + 0.12 * i);
	}

	// through the air, about whatever it likes
	private void CoinTumble(int i, double wild)
	{
		hopCoinHow[i] = HOW_Air;
		hopCoinHowTic[i] = 0;
		double a = frandom[Coin](0, 360);
		hopCoinW[i] = (cos(a), sin(a) * 0.6, sin(a) * 0.5).Unit() * frandom[Coin](12, 24) * wild;
		hopCoinTurn[i] = frandom[Coin](-9, 9);
	}

	private void CoinHow(int i, int how)
	{
		hopCoinHow[i] = how;
		hopCoinHowTic[i] = 0;
	}

	static Vector3 Around(Vector3 v, Vector3 axis, double by)
	{
		return v * cos(by) + (axis cross v) * sin(by) + axis * ((axis dot v) * (1 - cos(by)));
	}

	// how far its middle is above what it stands on
	double CoinTall(int i)
	{
		double up = clamp(hopCoinN[i].y, -1, 1);
		return COIN_BIG * (sqrt(1 - up * up) + COIN_THICK * abs(up));
	}

	private void CoinTink(double hard)
	{
		if (hard > 0.7) A_StartSound("glean/coinhit", CHAN_AUTO, CHANF_UI, clamp(hard * 0.13, 0.05, 0.8), ATTN_NONE, frandom[Coin](0.94, 1.06));
	}

	private void CoinIn(int i)
	{
		hopCoinIs[i] = COIN_In;
		hopCoinTic[i] = 0;
		hopCoinsIn++;
		hopCoinInTic = 0;
		hopHandStuck = false;
		A_StartSound("glean/coinin", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE, 1. + 0.06 * hopCoinsIn);
	}

	private void CoinsThink(bool press)
	{
		double hx, hy;
		if (hopCoinBot) HandBot();
		[hx, hy] = Hand();
		double throwX = hx - hopHandX, throwY = hy - hopHandY;
		hopHandX = hx;
		hopHandY = hy;
		hopHandTic++;
		hopCoinInTic++;
		if (hopCoinInTic == 24 && hopCoinsIn > 0 && hopCoinsIn < COINS) A_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE, 0.9 + 0.12 * hopCoinsIn);	// a lamp
		// one goes through him, and it is not enough. The second nearly is
		// each has its turn, however fast you are
		hopJoltTic++;
		if (hopCoinsIn > hopJolt && (hopCoinInTic >= JOLT_AT || hopCoinsIn > hopJolt + 1) && (hopJolt == 0 || hopJoltTic > (hopJolt == 1 ? 30 : 50)))
		{
			hopJolt++;
			hopJoltTic = 0;
			if (hopJolt < COINS) A_StartSound(hopJolt == 1 ? "glean/jolt1" : "glean/jolt2", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			else
			{
				// and the third one catches
				hopCredit = 1;
				hopLifeTic = 1;
				A_StartSound("glean/surge", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			}
		}
		// nothing at all, for a while. Then one. And when you have understood, the other two
		if (hopCoinIs[0] == COIN_None && (hopCount == 6 && hopCountTic == 10 || hopCount < 6)) CoinGive(0, random[Coin](0, 1) ? 74 : -74);
		if (hopCoinsIn >= 1 && hopCoinInTic > 74 && hopCoinIs[1] == COIN_None) CoinGive(1, hopCoinX[0] > 0 ? -96 : 96);
		if (hopCoinIs[1] != COIN_None && hopCoinTic[1] + (hopCoinIs[1] > COIN_Light ? 30 : 0) > 24 && hopCoinIs[2] == COIN_None) CoinGive(2, hopCoinX[1] > 0 ? -58 : 58);

		bool fire = !!(player.cmd.buttons & BT_ATTACK);
		int held = -1;
		for (int i = 0; i < COINS; i++) if (hopCoinIs[i] == COIN_Held) held = i;
		if (held >= 0 && (hopHandStuck ? press : !fire && hopCoinBot != 1))
		{
			// let go, with the swing of your hand
			hopCoinIs[held] = COIN_Loose;
			hopCoinTic[held] = 0;
			hopCoinVX[held] = clamp(throwX * 0.8, -9, 9);
			hopCoinVY[held] = clamp(throwY * 0.8, -9, 9);
			CoinTumble(held, 0.3 + min(1.4, abs(throwX) * 0.2));
			hopHandTic = 0;
			hopHandStuck = false;
			held = -1;
		}
		else if (held < 0 && (press || hopCoinBot == 1))
		{
			// the nearest one, a generous hand
			double best = 25;
			for (int i = 0; i < COINS; i++) if (hopCoinIs[i] == COIN_Loose)
			{
				double d = ((hopCoinX[i], hopCoinY[i]) - (hx, hy)).Length();
				if (d >= best) continue;
				best = d;
				held = i;
			}
			if (held >= 0)
			{
				hopCoinIs[held] = COIN_Held;
				hopCoinWN[held] = (frandom[Coin](-0.3, 0.3), frandom[Coin](-0.3, 0.3), frandom[Coin](-0.3, 0.3));
				hopHandStuck = !fire;
				A_StartSound("glean/cointake", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
			}
			if (hopCredit == 0) hopHandTic = 0;
		}
		for (int i = 0; i < COINS; i++)
		{
			hopCoinPX[i] = hopCoinX[i];
			hopCoinPY[i] = hopCoinY[i];
			hopCoinPN[i] = hopCoinN[i];
			hopCoinPRoll[i] = hopCoinRoll[i];
			hopCoinHowTic[i]++;
			hopCoinTic[i]++;
			if (hopCoinIs[i] == COIN_Light)
			{
				if (hopCoinTic[i] < 18) continue;
				hopCoinIs[i] = COIN_Loose;
				hopCoinTic[i] = 0;
			}
			else if (hopCoinIs[i] == COIN_Held)
			{
				hopCoinX[i] = hx;
				hopCoinY[i] = hy - 7;
				// it wriggles in your fingers until it stands the way the slot does
				double near = clamp(1 - (abs(hx) + abs(hopCoinY[i] - SLOT_Y)) / 75, 0, 1);
				Vector3 want = (1, 0.10 * (1 - near), 0.42 * (1 - near) + 0.02).Unit();
				if ((hopCoinN[i] dot want) < 0) want = -want;
				hopCoinWN[i] = (hopCoinWN[i] + (want - hopCoinN[i]) * 0.24 + (0, throwX * 0.004, throwX * 0.012)) * 0.80;
				hopCoinN[i] = (hopCoinN[i] + hopCoinWN[i]).Unit();
				hopCoinRoll[i] += hopCoinWN[i].y * 14;
				if (abs(hx) < 15 && abs(hopCoinY[i] - SLOT_Y) < 17) CoinIn(i);
			}
			else if (hopCoinIs[i] == COIN_Loose) CoinFly(i);
		}
	}

	private void CoinFly(int i)
	{
		int how = hopCoinHow[i], since = hopCoinHowTic[i];
		double x = hopCoinX[i], y = hopCoinY[i], vx = hopCoinVX[i], vy = hopCoinVY[i], hard = 0;
		double toDeg = 57.29578;
		if (how == HOW_Air)
		{
			vy += 0.42;
			x += vx;
			y += vy;
			double fast = hopCoinW[i].Length();
			if (fast > 0.01) hopCoinN[i] = Around(hopCoinN[i], hopCoinW[i] / fast, fast).Unit();
			hopCoinRoll[i] += hopCoinTurn[i];
			// thrown right into it
			if (abs(x) < 9 && abs(y - SLOT_Y) < 11 && hopCoinTic[i] > 3)
			{
				hopCoinX[i] = 0;
				hopCoinY[i] = SLOT_Y;
				CoinIn(i);
				return;
			}
			double tall = CoinTall(i);
			if (y > COIN_FLOOR - tall)
			{
				y = COIN_FLOOR - tall;
				hard = abs(vy);
				if (hard > 1.5)
				{
					// up again, about another axis
					vy = -vy * 0.60;
					vx = vx * 0.92 + frandom[Coin](-0.35, 0.35);
					hopCoinW[i] = (hopCoinW[i] * 0.55 + (-hopCoinW[i].z, 0, hopCoinW[i].x) * 0.35 + (frandom[Coin](-5, 5), frandom[Coin](-3, 3), frandom[Coin](-5, 5)));
				}
				else
				{
					vy = 0;
					CoinHow(i, abs(vx) > 0.7 || random[Coin](0, 1) ? HOW_Roll : HOW_Spin);
					if (abs(vx) < 0.7) vx = random[Coin](0, 1) ? 1.1 : -1.1;
					hopCoinSide[i] = hopCoinN[i].y >= 0 ? 1 : -1;
				}
			}
		}
		else if (how == HOW_Roll)
		{
			// on its edge, the face to you; slower and slower, and it begins to sway
			vx *= 0.978;
			x += vx;
			double sway = clamp(1 - abs(vx) / 1.6, 0, 1);
			Vector3 want = (0.42 * sin(since * 7.) * (0.4 + sway), 0.34 * sway * sin(since * 13.), hopCoinN[i].z >= 0 ? 1 : -1).Unit();
			hopCoinN[i] = (hopCoinN[i] + (want - hopCoinN[i]) * 0.22).Unit();
			hopCoinRoll[i] -= vx / COIN_BIG * toDeg * (hopCoinN[i].z >= 0 ? 1 : -1);
			y += (COIN_FLOOR - CoinTall(i) - y) * 0.6;
			vy = 0;
			if (abs(vx) < 0.34) CoinHow(i, HOW_Spin);
		}
		else if (how == HOW_Spin)
		{
			// lower and lower, round and round, and the lower the faster: until it lies
			double u = clamp(since / 58., 0, 1), lean = 90 * (1 - u) ** 0.75, turn = hopCoinTurn[i];
			if (since == 1) turn = VectorAngle(hopCoinN[i].x, hopCoinN[i].z) * 1.;
			double was = turn;
			turn += 13 + 62 * u * u;
			hopCoinTurn[i] = turn;
			Vector3 want = (sin(lean) * cos(turn), cos(lean) * hopCoinSide[i], sin(lean) * sin(turn));
			hopCoinN[i] = (hopCoinN[i] + (want - hopCoinN[i]) * min(1, 0.25 + since * 0.05)).Unit();
			vx *= 0.9;
			x += vx + 0.16 * cos(turn) * (1 - u);
			y += (COIN_FLOOR - CoinTall(i) - y) * 0.7;
			vy = 0;
			// it strikes with every half turn: the rattle that gets faster
			if (int(was / 180) != int(turn / 180)) A_StartSound("glean/coinhit", CHAN_AUTO, CHANF_UI, 0.26 * (1 - u * 0.65), ATTN_NONE, 0.85 + 0.5 * u);
			if (u >= 1) CoinHow(i, HOW_Flat);
		}
		else
		{
			hopCoinN[i] = (hopCoinN[i] + ((0, double(hopCoinSide[i]), 0.) - hopCoinN[i]) * 0.5).Unit();
			vx *= 0.8;
			x += vx;
			y = COIN_FLOOR - CoinTall(i);
			vy = 0;
		}
		if (abs(x) > COIN_WIDE - COIN_BIG)
		{
			x = (COIN_WIDE - COIN_BIG) * (x > 0 ? 1 : -1);
			hard = max(hard, abs(vx));
			vx *= -0.7;
		}
		// the coin box is of steel
		double wide = 23 + COIN_BIG, top = 106 - COIN_BIG, low = 152 + COIN_BIG;
		if (abs(x) < wide && y > top && y < low)
		{
			double side = wide - abs(x), up = y - top, down = low - y;
			if (side < up && side < down)
			{
				x = x > 0 ? wide : -wide;
				hard = max(hard, abs(vx));
				vx = abs(vx) * 0.6 * (x > 0 ? 1 : -1);
			}
			else if (up < down)
			{
				y = top;
				hard = max(hard, vy);
				vy = -abs(vy) * 0.55;
				vx += x >= 0 ? 0.5 : -0.5;		// it doesn't stay up there
			}
			else
			{
				y = low;
				vy = abs(vy) * 0.4;
			}
		}
		// ... and so are the others
		for (int k = 0; k < COINS; k++) if (k != i && hopCoinIs[k] == COIN_Loose)
		{
			Vector2 d = (x - hopCoinX[k], y - hopCoinY[k]);
			double far = d.Length();
			if (far >= COIN_BIG * 1.9 || far < 0.01 || how == HOW_Flat && hopCoinHow[k] == HOW_Flat) continue;
			d /= far;
			double push = (vx - hopCoinVX[k]) * d.x + (vy - hopCoinVY[k]) * d.y;
			x += d.x * (COIN_BIG * 1.9 - far) * 0.5;
			if (push >= 0) continue;
			vx -= d.x * push * 0.9;
			vy -= d.y * push * 0.9;
			if (hopCoinHow[k] >= HOW_Spin && -push > 1.2) CoinTumble(k, 0.4);
			hopCoinVX[k] += d.x * push * 0.9;
			hopCoinVY[k] += d.y * push * 0.5;
			hard = max(hard, -push);
		}
		if (hard > 1.5 && how != HOW_Air && how != HOW_Roll) CoinTumble(i, 0.5);
		CoinTink(hard);
		hopCoinX[i] = x;
		hopCoinY[i] = y;
		hopCoinVX[i] = abs(vx) < 0.03 ? 0 : vx;
		hopCoinVY[i] = vy;
	}

	// tests only: it takes the nearest one and brings it there
	private void HandBot()
	{
		double hx, hy, tx = 60, ty = 150;
		[hx, hy] = Hand();
		for (int i = 0; i < COINS; i++) if (hopCoinIs[i] == COIN_Loose && hopCoinTic[i] > 40)
		{
			tx = hopCoinX[i];
			ty = hopCoinY[i];
		}
		for (int i = 0; i < COINS; i++) if (hopCoinIs[i] == COIN_Held)
		{
			tx = 0;
			ty = SLOT_Y + 6;
		}
		HandPut(hx + clamp((tx - hx) * 0.16, -7, 7), hy + clamp((ty - hy) * 0.16, -7, 7));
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
		LessonThink();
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
	static void Eyes(GleanPage p, double t, int many, double light)
	{
		// it is dark, but it is not empty
		for (int i = 0; i < many; i++)
		{
			double beat = t / 90. + GleanPage.Dice(i, 5) * 9, f = beat - floor(beat);
			int turn = int(floor(beat));
			if (f < 0.12 || f > 0.72 || f > 0.4 && f < 0.43) continue;
			double x = 10 + (p.wide - 24) * GleanPage.Dice(turn * 13 + i, 61), y = 24 + 140 * GleanPage.Dice(turn * 7 + i, 62), mid = p.wide / 2;
			if (abs(x - mid) < 62) x += x < mid ? -58 : 58;
			double seen = min(1, min(f - 0.12, 0.72 - f) * 12) * 0.75 * (1 - light);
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
		double mid = p.wide / 2, life = mo.hopLifeTic > 0 ? mo.hopLifeTic - 1 + frac : -1, jolt = 0;
		double surge = life > 0 ? clamp(life / DoomPlayer.CONT_SURGE, 0, 1) : 0, lives, kick;
		[lives, kick] = mo.Alive(frac);
		if (surge > 0 || kick > 0.05)
		{
			jolt = surge * surge * 4 + kick * (mo.hopJolt >= 2 ? 2.4 : 1.3);
			p.ox += int(frandom[Arcade](-jolt, jolt)) * p.k;
			p.oy += int(frandom[Arcade](-jolt, jolt)) * p.k;
		}
		double gift = 0;		// they don't like that light
		for (int i = 0; i < DoomPlayer.COINS; i++) if (mo.hopCoinIs[i] == DoomPlayer.COIN_Light) gift = min(1, (mo.hopCoinTic[i] + frac) / 5);
		else if (mo.hopCoinIs[i] == DoomPlayer.COIN_Loose && mo.hopCoinTic[i] < 40 && mo.hopCoinY[i] < 180) gift = max(gift, 1 - mo.hopCoinTic[i] / 40.);
		if (life < 0) Eyes(p, t, 2 + clamp(9 - mo.hopCount, 0, 9), max(gift, lives));
		bool gone = life >= 0;

		if (!gone) Center(p, "CONTINUE?", 5, 1.25, t / 3, 1);

		// him: grey and dead. What comes back into him comes from the chin
		// he jumps with every stroke
		double pound = kick;
		double come = gone ? min(1, life / 14) : 0, rush = clamp((surge - 0.86) / 0.14, 0, 1), fs = (2.1 + 0.5 * come) * (1 + 0.13 * pound + 0.35 * surge + 7 * rush ** 3), fw = 24 * fs, fh = 29 * fs;
		double fx = mid - 34 * (1 - come * come * (3 - 2 * come)) - fw / 2, fy = 70 + 30 * come - fh / 2, cx = fx + fw / 2, cy = fy + fh / 2;
		double seen = clamp((t - 26) / 10, 0, 1);
		if (lives > 0.02)
		{
			// light in his back, more with every stroke
			DoomPlayer.DrawRays(p.ox + cx * p.k, p.oy + cy * p.k, p.k, (gone ? 40 + 190 * surge : 34 + 10 * mo.hopJolt) * (0.5 + 0.5 * lives) + 26 * pound, p.time * (1 + surge), lives * (0.55 + 0.45 * surge));
			for (int i = 0; i < 8; i++)
			{
				// and a ring for each of them
				double since = gone ? life - DoomPlayer.Strokes[i] : i < mo.hopJolt ? mo.hopJoltTic + frac - 11 * i : -1;
				if (since < 0 || since > 20) continue;
				double r = 26 + since * (gone ? 7 + i : 4 + 2 * mo.hopJolt);
				for (int k = 0; k < 40; k++)
				{
					Color c = GleanArcade.Hue(i + k * 6 / 40);
					p.Box(cx + cos(k * 9.) * r - 1.5, cy + sin(k * 9.) * r - 1.5, 3, 3, Color(int(255 * (1 - since / 20)), c.r, c.g, c.b));
				}
			}
			if (gone) for (int i = 0; i < 46; i++)
			{
				// it flows into him from everywhere
				double f = (p.time * (0.02 + 0.035 * surge) + GleanPage.Dice(i, 1)) % 1., a = GleanPage.Dice(i, 2) * 360, r = (1 - f) ** 2 * 190 + 24, s = 1 + 2.5 * (1 - f);
				Color c = GleanArcade.Hue(i);
				p.Box(cx + cos(a) * r * 1.3, cy + sin(a) * r, s, s, Color(int(255 * min(1, f * 4) * lives), c.r, c.g, c.b));
			}
		}
		if (seen > 0)
		{
			// grey and dead - and for a moment, or for good, not
			double hx, hy;
			[hx, hy] = DoomPlayer.Hand();
			String look = gone ? (surge > 0.86 ? "STFEVL0" : lives > 0.95 && surge > 0.5 ? "STFGOD0" : "STFST01") : mo.hopJolt >= 2 ? String.Format("STFST4%d", hx < -30 ? 2 : hx > 30 ? 0 : 1) : "STFDEAD0";
			let dead = TexMan.CheckForTexture("STFDEAD0", TexMan.Type_Any), alive = TexMan.CheckForTexture(look, TexMan.Type_Any);
			double breathe = mo.hopCountTic < 5 && !gone ? 0.25 * (1 - mo.hopCountTic / 5.) : 0;
			if (alive.IsValid() && lives > 0.02) DoomPlayer.DrawArcade(alive, p.ox + fx * p.k, p.oy + fy * p.k, fs * p.k, fs * p.k, 2, 1, p.time);
			if (dead.IsValid() && lives < 1)
			{
				Vector2 s = TexMan.GetScaledSize(dead);
				Screen.DrawTexture(dead, false, p.ox + fx * p.k, p.oy + fy * p.k, DTA_DestWidthF, s.x * fs * p.k, DTA_DestHeightF, s.y * fs * p.k, DTA_TopLeft, true, DTA_Alpha, seen * (1 - lives), DTA_Desaturate, 255, DTA_Color, int(155 + 60 * breathe) * 0x010101 | 0xff000000);
			}
		}
		if (gone)
		{
			if (rush > 0) Screen.Dim(0xffffff, rush * rush, 0, 0, W, H);
			Glass(p);
			return;
		}

		// the number, beside him
		if (t > 34)
		{
			double hit = mo.hopCountTic + frac, pop = hit < 6 && mo.hopCredit == 0 ? 1 + 0.55 * (1 - hit / 6) ** 2 : 1, size = 2.3 * pop;
			String say = mo.hopCount < 0 ? "NO?" : String.Format("%d", mo.hopCount);
			if (mo.hopCount < 0) size = 1.35 + 0.05 * sin(p.time * 30);
			p.Big(say, mid + 36 - GleanPage.BigWidth(say, size) / 2, 70 - 12 * size, size);
			if (hit < 3 && mo.hopCount >= 0 && mo.hopCredit == 0) Screen.Dim(GleanArcade.Hue(mo.hopCount), 0.16 * (1 - hit / 3), 0, 0, W, H);
		}
		if (t > 30) Box_(p, mo, mid, frac, t);
		Coins(p, mo, mid, frac, t);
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

	// the steel box with the slot, three lamps, and what is written on it
	static void Box_(GleanPage p, DoomPlayer mo, double mid, double frac, double t)
	{
		double x = mid - 23, y = 106, since = mo.hopCoinInTic + frac, shake = since < 5 ? (5 - since) * 0.5 : 0;
		x += int(frandom[Arcade](-shake, shake));
		// the floor
		p.Box(mid - DoomPlayer.COIN_WIDE, DoomPlayer.COIN_FLOOR, DoomPlayer.COIN_WIDE * 2, 1, Color(255, 96, 84, 140));
		p.Box(mid - DoomPlayer.COIN_WIDE, DoomPlayer.COIN_FLOOR + 1, DoomPlayer.COIN_WIDE * 2, 1.5, Color(255, 40, 30, 72));
		for (int i = 0; i < 26; i++) p.Box(mid - 130 + i * 10 + (i % 3), DoomPlayer.COIN_FLOOR + 3, 5, 0.6, Color(150, 40, 30, 72));
		p.Box(x - 1, y - 1, 48, 48, Color(255, 10, 6, 20));
		p.Box(x, y, 46, 46, Color(255, 62, 58, 82));
		p.Box(x, y, 46, 1, Color(255, 146, 142, 178));
		p.Box(x, y, 1, 46, Color(255, 118, 112, 150));
		p.Box(x + 45, y, 1, 46, Color(255, 28, 24, 44));
		p.Box(x, y + 45, 46, 1, Color(255, 28, 24, 44));
		for (int i = 0; i < 4; i++)
		{
			double sx = x + 2 + 40 * (i % 2), sy = y + 2 + 40 * (i / 2);
			p.Box(sx, sy, 2, 2, Color(255, 160, 156, 190));
			p.Box(sx + 1, sy + 1, 1, 1, Color(255, 24, 20, 38));
		}
		// the slot glows, and it glows more while you bring one
		bool brings = false;
		for (int i = 0; i < DoomPlayer.COINS; i++) if (mo.hopCoinIs[i] == DoomPlayer.COIN_Held) brings = true;
		double beat = brings ? 0.7 + 0.3 * sin(p.time * 40) : mo.hopCredit > 0 ? 0.35 : 0.5 + 0.2 * sin(p.time * 8);
		p.Box(x + 15, y + 10, 16, 25, Color(255, 18, 12, 26));
		p.Box(x + 16, y + 11, 14, 23, Color(255, 86, 14, 18));
		p.Box(x + 17, y + 12, 12, 21, Color(int(255 * beat), 255, 60, 36));
		p.Box(x + 20, y + 14, 6, 17, Color(255, 40, 6, 12));
		p.Box(x + 21.5, y + 14, 3, 17, Color(255, 6, 2, 8));
		if (since < 8) p.Box(x + 15, y + 10, 16, 25, Color(int(220 * (1 - since / 8)), 255, 255, 220));
		// three lamps
		for (int i = 0; i < 3; i++)
		{
			bool on = mo.hopCoinsIn > i + 1 || mo.hopCoinsIn == i + 1 && since > 24;
			Color c = GleanArcade.Hue(i * 2);
			double lx = x + 11.5 + i * 9;
			p.Box(lx - 1, y + 38, 7, 5, Color(255, 20, 16, 32));
			p.Box(lx, y + 39, 5, 3, on ? Color(255, c.r, c.g, c.b) : Color(255, 44, 38, 60));
			if (on) p.Box(lx, y + 39, 2, 1, Color(255, 255, 255, 255));
			if (on && mo.hopCoinsIn == i + 1 && since < 34) p.Box(lx - 3, y + 36, 11, 9, Color(int(200 * (34 - since) / 10), c.r, c.g, c.b));
		}
		if (t > 40 && mo.hopCoinsIn < 3 && int(p.time / 13) % 2 == 0) p.Small(mo.hopCoinsIn == 0 ? "INSERT COIN" : mo.hopCoinsIn == 1 ? "2 MORE" : "1 MORE", mid, 158, Font.CR_YELLOW, 1.4, 1, 1);
		if (t > 40) p.Small(String.Format("CREDIT %d", mo.hopCredit), p.wide - 8, 190, mo.hopCredit > 0 && int(p.time / 4) % 2 ? Font.CR_WHITE : Font.CR_CYAN, 0.9, 1, 2);
	}

	static void Coins(GleanPage p, DoomPlayer mo, double mid, double frac, double t)
	{
		double hx, hy;
		[hx, hy] = DoomPlayer.Hand();
		bool holds = false;
		for (int i = 0; i < DoomPlayer.COINS; i++)
		{
			int is_ = mo.hopCoinIs[i];
			double age = mo.hopCoinTic[i] + frac, x = mid + mo.hopCoinPX[i] + (mo.hopCoinX[i] - mo.hopCoinPX[i]) * frac, y = mo.hopCoinPY[i] + (mo.hopCoinY[i] - mo.hopCoinPY[i]) * frac;
			if (is_ == DoomPlayer.COIN_Light || is_ == DoomPlayer.COIN_Loose && age < 26 && mo.hopCoinVY[i] != 0 && y < 180)
			{
				// it doesn't belong to them: warm, and not one of their colours
				double k = is_ == DoomPlayer.COIN_Light ? min(1, age / 8) : 1 - age / 26, gx = is_ == DoomPlayer.COIN_Light ? x : mid + mo.hopCoinX[i] - mo.hopCoinVX[i] * age;
				for (int n = 0; n < 9; n++) p.Box(gx - 2 - n * 2.2 * k, 0, 4 + n * 4.4 * k, 3 + (9 - n) * 13 * k, Color(int(20 * k), 255, 226, 160));
				p.Box(gx - 9 * k, 0, 18 * k, 2.4, Color(int(255 * k), 255, 250, 230));
			}
			if (is_ == DoomPlayer.COIN_Loose)
			{
				double low = clamp(1 - (DoomPlayer.COIN_FLOOR - y) / 90, 0, 1);
				p.Box(x - 9 * low, DoomPlayer.COIN_FLOOR, 18 * low, 1, Color(int(150 * low), 0, 0, 0));
				One(p, mo, i, x, y, frac);
			}
			if (is_ == DoomPlayer.COIN_In && age < 8)
			{
				// on edge, in it goes, and gone
				Screen.SetClipRect(0, 0, int(p.ox + (mid + 3 - age * 0.8) * p.k), Screen.GetHeight());
				DoomPlayer.DrawCoin(p.ox + mid * p.k, p.oy + (DoomPlayer.SLOT_Y + age * 0.5) * p.k, p.k * 0.5, DoomPlayer.COIN_BIG * 2 * (1 - age * 0.05), 1, 0, 0.02, age * 0.3, p.time);
				Screen.ClearClipRect();
			}
			if (is_ == DoomPlayer.COIN_Held) holds = true;
		}
		if (t < 40 || mo.hopCredit > 0 && mo.hopCoinInTic > 20) return;
		// the hand is where you are, not where it was a moment ago
		double x = mid + hx, y = hy, size = 1.45, reach = mo.hopHandTic < 5 ? 1 : 0;
		if (holds) for (int i = 0; i < DoomPlayer.COINS; i++) if (mo.hopCoinIs[i] == DoomPlayer.COIN_Held) One(p, mo, i, x, y - 7, frac);
		p.Plain(holds || reach > 0 ? "GNHANDB" : "GNHANDA", x - 11 * size, y - 9 * size, size);
	}

	static void One(GleanPage p, DoomPlayer mo, int i, double x, double y, double frac)
	{
		Vector3 n = mo.hopCoinPN[i] + (mo.hopCoinN[i] - mo.hopCoinPN[i]) * frac;
		double turn = mo.hopCoinPRoll[i] + (mo.hopCoinRoll[i] - mo.hopCoinPRoll[i]) * frac;
		if (n.Length() < 0.05) n = mo.hopCoinN[i];
		DoomPlayer.DrawCoin(p.ox + x * p.k, p.oy + y * p.k, p.k * 0.5, DoomPlayer.COIN_BIG * 2, n.x, n.y, n.z, turn / 57.29578, p.time);
	}

	// an old tube
	static void Glass(GleanPage p)
	{
		for (double y = 0; y < 200; y += 2) p.Box(-4, y + 1, p.wide + 8, 0.5, Color(70, 0, 0, 0));
		double roll = (p.time * 1.6) % 260 - 40;
		for (int i = 0; i < 6; i++) p.Box(-4, roll + i * 5, p.wide + 8, 5, Color(3 + 2 * (i < 3 ? i : 5 - i), 255, 255, 255));
	}
}
