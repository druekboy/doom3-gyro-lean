// Gyro Lean: the machines in the warehouse still work. Whoever stops at one and presses "use" can play it, until it is taken
// away from him. Three small games on a glass of 48 by 48 dots. Nobody tells you; somebody notices, though.

class GleanGame
{
	const LOW = 5.;					// the field on the glass
	const TOP = 11.;
	const FAR = 43.;
	const DEEP = 43.;
	enum EState { GAME_Ready, GAME_On, GAME_Over }
	int kind, phase, tic, score, seed;
	bool good, isOff;				// it went well; somebody has pulled the plug
	int goodTic;
	double x, bx, by, vx, vy;		// you; the ball or the shot
	bool shot;
	int alive;						// critters, bricks: a bit for each
	double rowX, rowY, rowV, bombX, bombY;
	double bend, bendTo, went, speed;
	double carX[3], carY[3];

	static GleanGame Make(int kind)
	{
		let g = new("GleanGame");
		g.kind = kind;
		g.Begin();
		return g;
	}

	private double Roll(double a, double b) { return frandom[HallFx](a, b); }

	void Begin()
	{
		phase = GAME_Ready;
		tic = score = 0;
		x = 24;
		shot = false;
		rowX = 0;
		rowY = 0;
		rowV = 0.13;
		bombY = -1;
		alive = kind == 0 ? (1 << 12) - 1 : (1 << 24) - 1;
		bx = 24;
		by = 30;
		vx = 0.42;
		vy = -0.62;
		bend = bendTo = went = 0;
		speed = 0.5;
		for (int i = 0; i < 3; i++)
		{
			carY[i] = -0.3 - i * 0.45;
			carX[i] = Roll(-0.7, 0.7);
		}
	}

	private void Lose(DoomPlayer mo)
	{
		phase = GAME_Over;
		tic = 0;
		mo.A_StartSound("glean/gover", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE);
	}

	private void Point(DoomPlayer mo, int n, int enough)
	{
		score += n;
		if (good || score < enough) return;
		good = true;
		goodTic = 20;
		mo.A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NONE);
	}

	// steer: -1 to 1
	void Step(DoomPlayer mo, double steer, bool fire, bool pressed)
	{
		tic++;
		if (goodTic > 0) goodTic--;
		if (isOff) return;
		if (phase == GAME_Ready)
		{
			if (tic == 1) mo.A_StartSound("glean/gstart", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NONE);
			if (tic > 34) { phase = GAME_On; tic = 0; }
			return;
		}
		if (phase == GAME_Over)
		{
			if (tic > 45 && pressed || tic > 150) Begin();
			return;
		}
		if (kind == 0) Critters(mo, steer, fire);
		else if (kind == 1) Road(mo, steer);
		else Bricks(mo, steer);
	}

	private void Critters(DoomPlayer mo, double steer, bool fire)
	{
		x = clamp(x + steer * 0.95, LOW + 3, FAR - 3);
		if (fire && !shot)
		{
			shot = true;
			bx = x;
			by = 38;
			mo.A_StartSound("glean/gshot", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE);
		}
		int left = 0;
		for (int i = 0; i < 12; i++) if (alive >> i & 1) left++;
		rowX += rowV * (1 + (12 - left) * 0.16);
		if (abs(rowX) > 4)
		{
			rowX = clamp(rowX, -4, 4);
			rowV = -rowV;
			rowY += 1;
		}
		if (shot)
		{
			by -= 1.5;
			if (by < TOP) shot = false;
			for (int i = 0; i < 12 && shot; i++) if (alive >> i & 1)
			{
				double cx = 9 + i % 4 * 10 + rowX, cy = 15 + i / 4 * 7 + rowY;
				if (abs(bx - cx) < 4.2 && abs(by - cy) < 3.6)
				{
					alive &= ~(1 << i);
					shot = false;
					left--;
					mo.A_StartSound("glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.9 + 0.05 * (12 - left));
					Point(mo, 10 * (3 - i / 4), 180);
				}
			}
		}
		if (left == 0)
		{
			alive = (1 << 12) - 1;
			rowX = rowY = 0;
			rowV = 0.2;
		}
		if (bombY >= 0)
		{
			bombY += 0.5;
			if (bombY > 38 && bombY < 42 && abs(bombX - x) < 3.4) { Lose(mo); return; }
			if (bombY > DEEP) bombY = -1;
		}
		else if (Roll(0, 1) < 0.03)
		{
			int i = random[HallFx](0, 11);
			if (alive >> i & 1)
			{
				bombX = 9 + i % 4 * 10 + rowX;
				bombY = 18 + i / 4 * 7 + rowY;
			}
		}
		for (int i = 0; i < 12; i++) if (alive >> i & 1 && 15 + i / 4 * 7 + rowY > 36) { Lose(mo); return; }
	}

	// the road is one wide, from -1 to 1. y: 0 at the horizon, 1 at your bumper
	private void Road(DoomPlayer mo, double steer)
	{
		speed = min(1.25, speed + 0.0016);
		went += speed;
		if (tic % 90 == 1) bendTo = Roll(-1, 1);
		bend += (bendTo - bend) * 0.02;
		x += steer * 0.95 - bend * speed * 0.42;
		x = clamp(x, LOW, FAR);
		if (tic % 7 == 0) mo.A_StartSound("glean/gshot", CHAN_AUTO, CHANF_DEFAULT, 0.07, ATTN_NONE, 0.22 + 0.16 * speed);
		if (abs(x - 24) > 17)
		{
			speed = max(0.35, speed - 0.03);
			if (tic % 5 == 0) mo.A_StartSound("glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.10, ATTN_NONE, 0.5);
		}
		for (int i = 0; i < 3; i++)
		{
			carY[i] += 0.008 * speed * (0.35 + max(0, carY[i]) * 2.4);
			if (carY[i] > 0.88 && carY[i] < 1.02 && abs(24 + carX[i] * 17 - x) < 7.2) { Lose(mo); return; }
			if (carY[i] > 1.15)
			{
				carY[i] = -Roll(0.05, 0.5);
				carX[i] = clamp((x - 24) / 17 + Roll(-0.7, 0.7), -0.75, 0.75);
				Point(mo, 10, 100);
				mo.A_StartSound("glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 1.4);
			}
		}
	}

	private void Bricks(DoomPlayer mo, double steer)
	{
		x = clamp(x + steer * 1.25, LOW + 5, FAR - 5);
		bx += vx;
		by += vy;
		if (bx < LOW + 1 || bx > FAR - 1)
		{
			bx = clamp(bx, LOW + 1, FAR - 1);
			vx = -vx;
			mo.A_StartSound("glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 0.8);
		}
		if (by < TOP)
		{
			by = TOP;
			vy = abs(vy);
			mo.A_StartSound("glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 0.8);
		}
		int c = int(floor((bx - 6) / 6)), w = int(floor((by - 12) / 3));
		if (c >= 0 && c < 6 && w >= 0 && w < 4 && alive >> (w * 6 + c) & 1)
		{
			alive &= ~(1 << (w * 6 + c));
			vy = -vy;
			mo.A_StartSound("glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.5 - w * 0.12);
			Point(mo, 10, 140);
			if (alive == 0) alive = (1 << 24) - 1;
		}
		if (vy > 0 && by > 39 && by < 41.5 && abs(bx - x) < 6.4)
		{
			double hard = min(1.15, (vx, vy).Length() * 1.02), off = clamp((bx - x) / 6.4, -1, 1);
			vx = hard * sin(off * 58);
			vy = -hard * cos(off * 58);
			mo.A_StartSound("glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.3, ATTN_NONE, 1.1);
		}
		if (by > DEEP + 2) Lose(mo);
	}
}

class GleanGameShow ui
{
	private static void Bit(Canvas c, double x, double y, double w, double h, Color tint) { c.Clear(int(x), int(y), int(x) + int(w), int(y) + int(h), tint | 0xff000000); }

	private static void Number(Canvas c, int n, double right, int top, Color tint)
	{
		static const int looks[] = { 0x7B6F, 0x2C97, 0x73E7, 0x72CF, 0x5BC9, 0x79CF, 0x79EF, 0x7292, 0x7BEF, 0x7BCF };
		int x = int(right) - 3;
		do
		{
			for (int k = 0; k < 15; k++) if (looks[n % 10] >> (14 - k) & 1) Bit(c, x + k % 3, top + k / 3, 1, 1, tint);
			n /= 10;
			x -= 4;
		} while (n > 0);
	}

	static void Draw(Canvas c, GleanGame g, int best)
	{
		int t = Level.maptime;
		if (g.isOff)
		{
			c.Clear(0, 0, 48, 48, 0xff060508);
			if (g.tic < 6) Bit(c, 4 + g.tic * 3, 23, 40 - g.tic * 6, 1, 0xffffff);
			GleanPanes.Glass(c, 48, 48, 4, false);
			return;
		}
		if (g.kind == 0)
		{
			c.Clear(0, 0, 48, 48, 0xff140a2c);
			for (int i = 0; i < 12; i++) Bit(c, 48 * GleanPage.Dice(i, 1), (int(48 * GleanPage.Dice(i, 2)) + t / (3 + i % 3)) % 48, 1, 1, 0x8090c0);
			for (int i = 0; i < 12; i++) if (g.alive >> i & 1) GleanPanes.Critter(c, (i / 4 + t / 14) % 2, int(9 + i % 4 * 10 + g.rowX) - 3, int(15 + i / 4 * 7 + g.rowY) - 3, i / 4 == 0 ? 0xff5080 : i / 4 == 1 ? 0xffb030 : 0x50e0a0);
			Bit(c, g.x - 3, 40, 7, 2, 0xe8e8f0);
			Bit(c, g.x, 38, 1, 2, 0xe8e8f0);
			if (g.shot) Bit(c, g.bx, g.by, 1, 3, 0xffff60);
			if (g.bombY >= 0) Bit(c, g.bombX, g.bombY, 1, 2, t % 2 ? 0xff4040 : 0xffffff);
		}
		else if (g.kind == 1)
		{
			c.Clear(0, 0, 48, 20, 0xff1a1040);
			Bit(c, 30 - g.bend * 6, 11, 6, 6, 0xffd070);
			for (int y = 20; y < 48; y++)
			{
				double far = (y - 19) / 28., z = 1 / far, mid = 24 + g.bend * 13 * (1 - far) ** 2, wide = 1 + 18 * far;
				bool band = int(z * 5 + g.went * 0.5) % 2 == 0;
				Bit(c, 0, y, 48, 1, band ? 0x0c4a30 : 0x083a26);
				Bit(c, mid - wide - 1, y, wide * 2 + 3, 1, band ? 0xe03030 : 0xe8e8e8);
				Bit(c, mid - wide, y, wide * 2 + 1, 1, 0x34343c);
				if (band) Bit(c, mid, y, 1, 1, 0xe8d060);
			}
			for (int n = 0; n < 3; n++)
			{
				double far = g.carY[n];
				if (far < 0.04 || far > 1.1) continue;
				double y = 19 + 28 * far * 0.86, mid = 24 + g.bend * 13 * (1 - far) ** 2 + g.carX[n] * 17 * far, k = 1 + 4.6 * far;
				Color paint = n == 0 ? 0x30a0f0 : n == 1 ? 0xf0c030 : 0xb060f0;
				Bit(c, mid - k, y - k, k * 2 + 1, k + 1, paint);
				Bit(c, mid - k, y, max(1, k * 0.5), 1, 0x101010);
				Bit(c, mid + k - max(1, k * 0.5) + 1, y, max(1, k * 0.5), 1, 0x101010);
			}
			Bit(c, g.x - 5, 37, 10, 5, 0xd83028);
			Bit(c, g.x - 3, 35, 6, 3, 0x70c0f0);
			Bit(c, g.x - 6, 40, 3, 3, 0x101010);
			Bit(c, g.x + 3, 40, 3, 3, 0x101010);
		}
		else
		{
			c.Clear(0, 0, 48, 48, 0xff061a28);
			static const int brick[] = { 0xe04848, 0xf0a030, 0xe8e050, 0x40c878 };
			for (int i = 0; i < 24; i++) if (g.alive >> i & 1) Bit(c, 6 + i % 6 * 6, 12 + i / 6 * 3, 5, 2, brick[i / 6]);
			Bit(c, g.bx - 1, g.by - 1, 2, 2, 0xffffff);
			Bit(c, g.x - 5, 40, 11, 2, 0x60b0ff);
		}
		c.Clear(0, 0, 48, 10, 0xff000000);
		Number(c, g.score, 24, 4, 0xffffff);
		if (best > 0) Number(c, best, 44, 4, 0xffb030);
		if (g.phase == GleanGame.GAME_Ready && g.tic / 6 % 2 == 0) GleanPanes.Small(c, "READY", 24.5, 25, 0xffffff);
		if (g.phase == GleanGame.GAME_Over)
		{
			c.Dim(0, 0.6, 0, 10, 48, 38);
			GleanPanes.Word(c, "GAME", 24, 18, 1, 0xff3a22);
			GleanPanes.Word(c, "OVER", 24, 27, 1, 0xff3a22);
		}
		if (g.goodTic > 0)
		{
			// for a blink. It isn't his
			c.Clear(0, 0, 48, 48, 0xff0a0a18);
			GleanPanes.Small(c, "CONTINUE?", 24.5, 21, 0xffd66e);
		}
		GleanPanes.Glass(c, 48, 48, 4);
	}
}

extend class DoomPlayer
{
	const PLAY_IN = 16;				// tics to lean in
	const PLAY_HOLD = 1600;			// it lets you, for so long
	WhCab hopCab;					// the one you play at
	GleanGame hopGame;
	GleanEye hopLean;
	int hopLeanTic, hopGamed, hopBest[3];	// since when; how long, in all
	bool hopLeaning, hopUseWas, hopFireWas;
	int hopNotice, hopNoticeTic;	// somebody has seen it

	clearscope bool Gaming() const { return hopCab != null; }

	// the machine in front of you
	private WhCab CabHere()
	{
		if (!hopHall) return null;
		WhCab best;
		double least = 66;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			double d = Distance2D(c);
			if (d >= least || c.broken || c.pitch != 0 || abs(deltaangle(angle, AngleTo(c))) > 38 || abs(deltaangle(c.angle, c.AngleTo(self))) > 60) continue;
			least = d;
			best = c;
		}
		return best;
	}

	// before the buttons do what they always do
	private void GameButtons()
	{
		bool use = !!(player.cmd.buttons & BT_USE), fire = !!(player.cmd.buttons & BT_ATTACK), pressUse = use && !hopUseWas, pressFire = fire && !hopFireWas;
		hopUseWas = use;
		hopFireWas = fire;
		if (!hopCab)
		{
			if (!pressUse || health <= 0) return;
			let c = CabHere();
			if (!c || c.glass == WhCab.GLASS_Dark) return;
			player.cmd.buttons &= ~BT_USE;
			if (hopScene == SCENE_Hall && hopPlaying && c.glass == WhCab.GLASS_Play) GameStart(c);
			else
			{
				// they are his now
				c.pressed = 14;
				c.A_StartSound("glean/gnope", CHAN_AUTO, CHANF_DEFAULT, 0.6, 0.6);
			}
			return;
		}
		double steer = clamp(player.cmd.sidemove / 6000. - player.cmd.yaw / 420., -1, 1);
		bool away = pressUse || player.cmd.forwardmove < -3000;
		player.cmd.buttons = 0;
		player.cmd.sidemove = player.cmd.forwardmove = 0;
		player.cmd.yaw = player.cmd.pitch = 0;
		if (!hopLeaning) return;
		if (away && hopLeanTic > PLAY_IN) GameLeave();
		else if (hopLeanTic >= PLAY_IN) hopGame.Step(self, steer, fire, pressFire);
	}

	private void GameStart(WhCab c)
	{
		hopCab = c;
		hopGame = GleanGame.Make(c.frame % 3);
		c.Show(WhCab.GLASS_Game);
		hopLeaning = true;
		hopLeanTic = 0;
		vel = (0, 0, 0);
		player.vel = (0, 0);
		if (hopLean) hopLean.Destroy();
		hopLean = GleanEye(Spawn("GleanEye", (pos.xy, player.viewz), NO_REPLACE));
		hopLean.angle = angle;
		hopLean.pitch = pitch;
		hopLean.CameraFOV = player.FOV;
		player.camera = hopLean;
		CabWebs(false);
		A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.2);
	}

	// you wipe the cobwebs out of your face
	private void CabWebs(bool on)
	{
		let it = ThinkerIterator.Create("WhWeb");
		Actor w;
		while (w = Actor(it.Next())) if (w.Distance2D(hopCab) < 60) w.bInvisible = !on;
	}

	private void GameLeave()
	{
		if (!hopLeaning) return;
		hopLeaning = false;
		hopLeanTic = PLAY_IN;
		int k = hopGame.kind;
		hopBest[k] = max(hopBest[k], hopGame.score);
	}

	// no matter what: you stand there again
	void GameClear()
	{
		if (hopCab && hopCab.glass == WhCab.GLASS_Game) hopCab.Show(hopScene == SCENE_Hall ? WhCab.GLASS_Play : WhCab.GLASS_Hall);
		if (player && player.camera == hopLean) player.camera = self;
		if (hopCab) CabWebs(true);
		if (hopLean) hopLean.Destroy();
		hopLean = null;
		hopCab = null;
		hopGame = null;
		hopLeaning = false;
	}

	private void GameThink()
	{
		Notice();
		if (!hopCab) return;
		if (hopScene != SCENE_Hall || health <= 0 || !hopLean)
		{
			GameClear();
			return;
		}
		if (hopLeaning)
		{
			hopLeanTic++;
			hopGamed++;
			// the plug
			if (!hopPlaying && !hopGame.isOff)
			{
				hopGame.isOff = true;
				hopGame.tic = 0;
			}
			if (hopGame.isOff && ++hopGame.tic > 46) GameLeave();
		}
		else if (--hopLeanTic <= 0)
		{
			GameClear();
			return;
		}
		double k = clamp(hopLeanTic / double(PLAY_IN), 0, 1), e = k * k * (3 - 2 * k);
		// where the glass of each of the eight is, and how far it leans back (warehouse/gen.py)
		static const double front[] = { 9.6, 11.8, 8.6, 12.6, 11, 10.2, 10.1, 7.4 };
		static const double high[] = { 41.4, 45.4, 39.9, 47.6, 42.7, 49.5, 38.9, 44.2 };
		static const double side[] = { -0.3, 1.2, -1.8, -1.3, 2.3, -0.9, 1.1, -2.5 };
		static const double back[] = { 17.1, 11.6, 22.5, 8.2, 16.7, 12.3, 20, 21.4 };
		int n = hopCab.frame % 8;
		Vector3 from = (pos.xy, player.viewz), to = (hopCab.pos.xy + AngleToVector(hopCab.angle, front[n] * hopCab.scale.x + 17 * cos(back[n])) + AngleToVector(hopCab.angle + 90, side[n]), high[n] * hopCab.scale.y + 17 * sin(back[n]));
		hopLean.SetOrigin(from + (to - from) * e, true);
		hopLean.A_SetAngle(angle + deltaangle(angle, hopCab.angle + 180) * e, SPF_INTERPOLATE);
		hopLean.CameraFOV = player.FOV + (90 - player.FOV) * e;
		hopLean.A_SetPitch(pitch + (back[n] + 8 - pitch) * e, SPF_INTERPOLATE);
	}

	// Somebody plays. It takes a while until it believes that
	private void Notice()
	{
		if (hopNotice == 0)
		{
			if (!hopCab || !hopLeaning || hopLeanTic < 90 || hopSaying && !hopSaying.Over()) return;
			hopNotice = 1;
			hopNoticeTic = 0;
			Say(SAY_Dots, true);
			return;
		}
		if (hopNotice >= 3 || hopScene != SCENE_Hall) return;
		if (hopSaying && !hopSaying.Over()) return;
		if (++hopNoticeTic < 61) return;
		hopNoticeTic = 0;
		Say(++hopNotice == 2 ? SAY_Playing : SAY_Dots, true);
	}

	// it has the next thing to say, and doesn't
	private bool GameHolds() { return hopCab && hopGamed < PLAY_HOLD || hopNotice > 0 && hopNotice < 3 || hopNotice == 3 && hopSaying && hopSayWhich == SAY_Dots && !hopSaying.Over(); }
}
