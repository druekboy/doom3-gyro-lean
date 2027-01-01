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
	const GOOD_LONG = 96;
	double x, bx, by, vx, vy;		// you; the ball or the shot
	bool shot;
	int alive;						// critters, bricks: a bit for each
	double rowX, rowY, rowV, bombX, bombY;
	double bend, bendTo, went, speed;
	double carX[3], carY[3];

	static GleanGame Make(int title)
	{
		let g = new("GleanGame");
		g.title = title % 8;
		g.kind = Kind_(title);
		g.Begin();
		return g;
	}

	// what it plays like. Eight signs, three kinds of game: 0 = shoot them, 1 = a road, 2 = a wall
	static int Kind_(int title)
	{
		static const int kinds[] = { 1, 2, 0, 0, 1, 2, 1, 2 };
		return kinds[title % 8];
	}
	int title;						// which of the eight it is
	bool demo;						// it plays with itself: no sound, and it can't lose

	static GleanGame Show(int title)
	{
		let g = Make(title);
		g.demo = true;
		g.phase = GAME_On;
		return g;
	}
	private static void Ring_(DoomPlayer mo, Sound what, int slot, int flags, double loud, double fades, double high = 0)
	{
		if (mo) mo.A_StartSound(what, slot, flags, loud, fades, high);
	}
	// nobody is there, and it plays
	void Alone()
	{
		tic++;
		phase = GAME_On;
		double want = x;
		if (kind == 0)
		{
			want = 24 + 13 * sin(tic * 2.3 + title * 70);
			if (bombY > 22 && abs(bombX - x) < 6) want = x + (bombX > x ? -9 : 9);
			Critters(null, clamp((want - x) * 0.4, -1, 1), tic % 19 == 0);
		}
		else if (kind == 1)
		{
			double worst = 0.3;
			want = 24;
			for (int i = 0; i < 3; i++) if (carY[i] > worst)
			{
				worst = carY[i];
				double at = 24 + carX[i] * 17;
				want = at > 24 ? at - 12 : at + 12;
			}
			Road(null, clamp((want - x) * 0.25, -1, 1));
		}
		else
		{
			want = bx + 3.5 * sin(tic * 3.7);
			Bricks(null, clamp((want - x) * 0.6, -1, 1));
		}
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
		if (demo) { Begin(); phase = GAME_On; return; }
		phase = GAME_Over;
		tic = 0;
		Ring_(mo, "glean/gover", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE);
	}

	private void Point(DoomPlayer mo, int n, int enough)
	{
		score += n;
		if (demo) return;
		if (good || score < enough) return;
		good = true;
		goodTic = GOOD_LONG;
		Ring_(mo, "glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NONE);
	}

	// steer: -1 to 1
	void Step(DoomPlayer mo, double steer, bool fire, bool pressed)
	{
		tic++;
		if (goodTic > 0) goodTic--;
		if (isOff) return;
		if (phase == GAME_Ready)
		{
			if (tic == 1) Ring_(mo, "glean/gstart", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NONE);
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
			Ring_(mo, "glean/gshot", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE);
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
					Ring_(mo, "glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.9 + 0.05 * (12 - left));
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
		if (tic % 7 == 0) Ring_(mo, "glean/gshot", CHAN_AUTO, CHANF_DEFAULT, 0.07, ATTN_NONE, 0.22 + 0.16 * speed);
		if (abs(x - 24) > 17)
		{
			speed = max(0.35, speed - 0.03);
			if (tic % 5 == 0) Ring_(mo, "glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.10, ATTN_NONE, 0.5);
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
				Ring_(mo, "glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 1.4);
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
			Ring_(mo, "glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 0.8);
		}
		if (by < TOP)
		{
			by = TOP;
			vy = abs(vy);
			Ring_(mo, "glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NONE, 0.8);
		}
		int c = int(floor((bx - 6) / 6)), w = int(floor((by - 12) / 3));
		if (c >= 0 && c < 6 && w >= 0 && w < 4 && alive >> (w * 6 + c) & 1)
		{
			alive &= ~(1 << (w * 6 + c));
			vy = -vy;
			Ring_(mo, "glean/gboom", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.5 - w * 0.12);
			Point(mo, 10, 140);
			if (alive == 0) alive = (1 << 24) - 1;
		}
		if (vy > 0 && by > 39 && by < 41.5 && abs(bx - x) < 6.4)
		{
			double hard = min(1.15, (vx, vy).Length() * 1.02), off = clamp((bx - x) / 6.4, -1, 1);
			vx = hard * sin(off * 58);
			vy = -hard * cos(off * 58);
			Ring_(mo, "glean/gbump", CHAN_AUTO, CHANF_DEFAULT, 0.3, ATTN_NONE, 1.1);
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

	// little pictures: a letter for each colour, a bar for each new line
	private static void Pic(Canvas c, String rows, double left, double top, double k = 1)
	{
		static const int paint[] = { 0x101014, 0xffffff, 0xe03028, 0xffd028, 0x40c850, 0x3078f0, 0x8a5a34, 0xb0b0b8, 0xf08020, 0xff70a0, 0x606068, 0x60e8ff, 0x9040e0, 0xf0c898, 0x1c6028, 0x701818 };
		String keys = "kwrygbnsoptczfdm";
		int x = 0, y = 0;
		for (int i = 0; i < int(rows.Length()); i++)
		{
			String one = rows.Mid(i, 1);
			if (one == "|") { x = 0; y++; continue; }
			int at = keys.IndexOf(one);
			if (at >= 0)
			{
				int a = int(left + x * k), b = int(top + y * k);
				c.Clear(a, b, max(a + 1, int(left + (x + 1) * k)), max(b + 1, int(top + (y + 1) * k)), paint[at] | 0xff000000);
			}
			x++;
		}
	}

	// VOLT ALLEY and GRUB HOTEL: they come down in rows
	private static void Shoot(Canvas c, GleanGame g, int t)
	{
		bool grub = g.title == 3;
		if (grub)
		{
			// the front of a hotel, at night. Somebody has left the lights on
			c.Clear(0, 0, 48, 48, 0xff4a121c);
			for (int y = 12; y < 40; y += 7) for (int x = 5; x < 43; x += 8) Bit(c, x, y, 5, 5, GleanPage.Dice(x * 7 + y, t / 90) > 0.55 ? 0x7a5a1c : 0x260a10);
			Bit(c, 0, 42, 48, 6, 0x2a0a10);
		}
		else
		{
			// roofs, wires, and every now and then a flash behind them
			bool flash = t % 113 < 3;
			c.Clear(0, 0, 48, 48, flash ? 0xff8a5ac0 : 0xff1c0a38);
			for (int i = 0; i < 9; i++)
			{
				int tall = 8 + int(14 * GleanPage.Dice(i, 5));
				Bit(c, i * 6 - 2, 44 - tall, 5, tall, 0x100620);
				if (GleanPage.Dice(i, 8) > 0.4) Bit(c, i * 6, 47 - tall, 1, 1, 0xffe13a);
			}
			for (int i = 0; i < 3; i++) for (int x = 0; x < 48; x++) Bit(c, x, 18 + i * 7 + g.rowY + 1.2 * sin(x * 7.5), 1, 1, 0x583080);
		}
		for (int i = 0; i < 12; i++) if (g.alive >> i & 1)
		{
			double x = int(9 + i % 4 * 10 + g.rowX) - 3, y = int(15 + i / 4 * 7 + g.rowY) - 3;
			if (grub) Pic(c, (i + t / 12) % 2 ? "..gwgw.|.ggkgk.|gdggdgg|dgggggd|.y.y.y." : "..gwgw.|..gkgk.|.gggggg|gdgdgdg|y.y.y..", x, y);
			else Pic(c, (i + t / 9) % 2 ? "z.....z|zz.k.zz|.zzzzz.|..rzr..|...y..." : ".......|...k...|.zzzzz.|zzrzrzz|z..y..z", x, y);
		}
		if (grub) Pic(c, "..rrr..|..yyy..|..fff..|.rrrrr.|.r.k.r.", g.x - 3, 38);
		else Pic(c, "...y...|..yyy..|...y...|..nnn..|.nnnnn.", g.x - 3, 38);
		if (g.shot)
		{
			if (grub) Pic(c, "s|s|y", g.bx, g.by);		// room keys
			else for (int i = 0; i < 5; i++) Bit(c, g.bx + ((t + i) % 2 ? 1 : 0), g.by - i, 1, 1, i < 2 ? 0xffffff : 0xffe13a);
		}
		if (g.bombY >= 0) Bit(c, g.bombX, g.bombY, grub ? 2 : 1, 2, grub ? 0xa0f040 : t % 2 ? 0x60e8ff : 0xffffff);
	}

	// TOMB TAXI, LAST EXIT and STAR MULE: a road, and what is on it
	private static void Drive(Canvas c, GleanGame g, int t)
	{
		int n = g.title;
		if (n == 0)
		{
			c.Clear(0, 0, 48, 20, 0xff101828);
			Pic(c, "..yyy..|.yyyyy.|yyyyyyy|yyyyyyy|yyyyyyy|.yyyyy.|..yyy..", 30 - g.bend * 6, 11);
			for (int i = 0; i < 7; i++) { double x = (i * 9 - g.bend * 10 + 90) % 54 - 4; Bit(c, x, 16 - i % 3, 1, 4 + i % 3, 0x05080e); Bit(c, x - 1, 17 - i % 3, 3, 1, 0x05080e); }		// crosses on the hill
		}
		else if (n == 4)
		{
			static const int sky[] = { 0x4a1458, 0x7a1c60, 0xb03058, 0xe05040, 0xf08030 };
			for (int i = 0; i < 5; i++) Bit(c, 0, 10 + i * 2, 48, 2, sky[i]);
			for (int y = 0; y < 8; y++) if (y % 3 != 2 || y < 3) { double w = sqrt(max(0., 49. - (y - 7) * (y - 7))); Bit(c, 24 - g.bend * 6 - w, 12 + y, w * 2, 1, y < 3 ? 0xffe880 : 0xffb040); }
		}
		else
		{
			c.Clear(0, 0, 48, 20, 0xff181040);
			for (int i = 0; i < 16; i++) if ((t / 8 + i) % 9) Bit(c, 48 * GleanPage.Dice(i, 1), 10 + 7 * GleanPage.Dice(i, 2), 1, 1, i % 3 ? 0xa8a0e0 : 0xffffff);
			for (int i = 0; i < 5; i++) { double x = (i * 13 - g.bend * 10 + 90) % 62 - 8, w = 7 + i % 3 * 2, h = 3 + i % 2 * 2; Bit(c, x, 20 - h, w, h, 0x7a3418); Bit(c, x, 20 - h, w, 1, 0xb05828); }		// table mountains
		}
		for (int y = 20; y < 48; y++)
		{
			double far = (y - 19) / 28., z = 1 / far, mid = 24 + g.bend * 13 * (1 - far) ** 2, wide = 1 + 18 * far;
			bool band = int(z * 5 + g.went * 0.5) % 2 == 0;
			Bit(c, 0, y, 48, 1, n == 0 ? band ? 0x18301c : 0x122616 : n == 4 ? band ? 0x401848 : 0x33123c : band ? 0xc07030 : 0xa85c26);
			if (n != 6) Bit(c, mid - wide - 1, y, wide * 2 + 3, 1, n == 0 ? band ? 0x707078 : 0x505058 : band ? 0xf05828 : 0xe8e8e8);
			Bit(c, mid - wide, y, wide * 2 + 1, 1, n == 0 ? 0x2c3034 : n == 4 ? 0x34303c : band ? 0xd89858 : 0xd09050);
			if (band && n != 6) Bit(c, mid, y, 1, 1, n == 0 ? 0x90a090 : 0xf0e060);
		}
		// what stands beside it, and goes by
		for (int i = 0; i < 6; i++)
		{
			double f = (i / 6. + g.went * 0.012) % 1., far = f * f;
			if (far < 0.03) continue;
			int side = i % 2 ? 1 : -1;
			double y = 19 + 28 * far, x = 24 + g.bend * 13 * (1 - far) ** 2 + side * (3 + 25 * far), k = 0.25 + 1.5 * far;
			if (n == 0) Pic(c, ".sss.|sssss|stkts|sskss|sssss", x - 2.5 * k, y - 5 * k, k);
			else if (n == 4) Pic(c, i % 3 ? "..s..|..s..|..s..|..s.." : "gggggg|gwwwwg|gggggg|..s...|..s...", x - 3 * k, y - 5 * k, k);
			else Pic(c, "..g..|g.g.g|ggggg|..g..|..g..", x - 2.5 * k, y - 5 * k, k);
		}
		for (int i = 0; i < 3; i++)
		{
			double far = g.carY[i];
			if (far < 0.04 || far > 1.1) continue;
			double y = 19 + 28 * far * 0.86, mid = 24 + g.bend * 13 * (1 - far) ** 2 + g.carX[i] * 17 * far, k = 0.25 + 1.2 * far;
			if (n == 0) Pic(c, t / 9 % 2 ? "..www..|.wwwww.|.wkwkw.|.wwwww.|wwwwwww|w.w.w.w" : "..www..|.wwwww.|.wkwkw.|.wwkww.|wwwwwww|.w.w.w.", mid - 3.5 * k, y - 5 * k + sin(t * 9 + i * 90), k);
			else if (n == 4) Pic(c, i == 0 ? "bbbbbbb|bbbbbbb|bbbbbbb|brbbbrb|kkbbbkk" : i == 1 ? ".sssss.|sccccss|yyyyyyy|yryyyry|kkyyykk" : ".ccccc.|zzzzzzz|zrzzzrz|kkzzzkk", mid - 3.5 * k, y - 4 * k, k);
			else Pic(c, i == 1 ? "..tttt.|.tssstt|tsstttt|ttttttt" : "...g...|.g.g.g.|.ggggg.|...g...|...g...|...g...", mid - 3.5 * k, y - 4 * k, k);
		}
		if (n == 0) Pic(c, "....yyyy....|...ssssss...|..sskssks...|..ssssssss..|yykyykyykyyk|yyyyyyyyyyyy|yryyyyyyyyry|kkk......kkk", g.x - 6, 35);
		else if (n == 4) Pic(c, "...cccccc...|..cccccccc..|rrrrrrrrrrrr|rorrrrrrrror|rrrrrrrrrrrr|kkk......kkk", g.x - 6, 37);
		else Pic(c, t / 4 % 2 ? "n......n|nn....nn|.nnnnnn.|.nnyynn.|.nnnnnn.|nnnnnnnn|nnnnnnnn|.nn..nn.|.k....k." : "n......n|nn....nn|.nnnnnn.|.nnyynn.|.nnnnnn.|nnnnnnnn|nnnnnnnn|.nn..nn.|..k..k..", g.x - 4, 33);
	}

	// MOON JANITOR, SALT COMET and MR. TEETH: a wall, and something that wants through
	private static void Wall(Canvas c, GleanGame g, int t)
	{
		int n = g.title;
		if (n == 7)
		{
			// a throat
			for (int y = 0; y < 48; y++) for (int i = 0; i < 1; i++) Bit(c, 0, y, 48, 1, (y / 4 + t / 16) % 2 ? 0x5a1428 : 0x4a1022);
			Bit(c, 21, 26, 6, 9 + sin(t * 4) * 1.5, 0x8a2040);
		}
		else
		{
			c.Clear(0, 0, 48, 48, n == 1 ? 0xff0c1434 : 0xff041420);
			for (int i = 0; i < 18; i++) Bit(c, 48 * GleanPage.Dice(i, 1), (int(48 * GleanPage.Dice(i, 2)) + (n == 5 ? t / (2 + i % 3) : 0)) % 48, 1, 1, i % 4 ? 0x5868a0 : 0xe8f0ff);
			if (n == 1) for (int y = 0; y < 17; y++)
			{
				// it gets cleaner
				double w = 20 * sqrt(max(0., 1 - ((y - 5) / 12.) ** 2));
				Bit(c, 24 - w, 10 + y, w * 2, 1, y < 6 ? 0xe8e4d4 : y < 12 ? 0xd4d0c0 : 0xb0ac9c);
			}
		}
		for (int i = 0; i < 24; i++) if (g.alive >> i & 1)
		{
			int x = 6 + i % 6 * 6, y = 12 + i / 6 * 3;
			if (n == 1)
			{
				Bit(c, x, y, 5, 2, i % 3 ? 0x4c4438 : 0x605040);		// dirt
				Bit(c, x + 1 + i % 3, y, 1, 1, 0x7a8a40);
			}
			else if (n == 5)
			{
				Bit(c, x, y, 5, 2, i / 6 % 2 ? 0x9ce0f8 : 0xe8f8ff);
				Bit(c, x + (i + t / 11) % 5, y, 1, 1, 0xffffff);
				Bit(c, x, y + 1, 5, 1, 0x4a9cc8);
			}
			else
			{
				static const int sweet[] = { 0xff5078, 0xffd040, 0x60d868, 0x58b0ff };
				Bit(c, x, y, 5, 2, sweet[(i + i / 6) % 4]);
				Bit(c, x + 1, y, 1, 1, 0xffffff);
			}
		}
		if (n == 1)
		{
			Pic(c, ".cc.|cw.c|c..c|.cc.", g.bx - 2, g.by - 2);
			Pic(c, "nnnnnrrnnnn|.wwwwwwwww.|w.w.w.w.w.w", g.x - 5, 40);
		}
		else if (n == 5)
		{
			for (int i = 5; i > 0; i--) Bit(c, g.bx - g.vx * i * 2.2, g.by - g.vy * i * 2.2, 1 + (i < 3), 1 + (i < 3), i < 3 ? 0x60e8ff : 0x2060d0);
			Pic(c, "ww|ww", g.bx - 1, g.by - 1);
			Pic(c, "....www....|.ccccccccc.|cbbbbbbbbbc", g.x - 5, 40);
		}
		else
		{
			Pic(c, "gr|rr", g.bx - 1, g.by - 1);			// an apple
			bool bites = g.by > 32 && g.vy > 0;
			Pic(c, bites ? "ppppppppppp|pwwwwwwwwwp|...........|pwwwwwwwwwp|ppppppppppp" : "ppppppppppp|pwwwwwwwwwp|pwwwwwwwwwp|ppppppppppp", g.x - 5, bites ? 38 : 39);
		}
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
		if (g.kind == 0) Shoot(c, g, t);
		else if (g.kind == 1) Drive(c, g, t);
		else Wall(c, g, t);
		c.Clear(0, 0, 48, 10, 0xff000000);
		Number(c, g.score, 22, 4, 0xffffff);
		if (best > 0) Number(c, best, 41, 4, 0xffb030);
		if (g.demo && t / 24 % 3 == 0) GleanPanes.Small(c, "PLAY", 34, 4, 0xffb030);
		if (g.phase == GleanGame.GAME_Ready && g.tic / 6 % 2 == 0) GleanPanes.Small(c, "READY", 24.5, 25, 0xffffff);
		if (g.phase == GleanGame.GAME_Over)
		{
			c.Dim(0, 0.6, 0, 10, 48, 38);
			GleanPanes.Word(c, "GAME", 24, 18, 1, 0xff3a22);
			GleanPanes.Word(c, "OVER", 24, 27, 1, 0xff3a22);
		}
		if (g.goodTic > 0 && g.phase != GleanGame.GAME_Over)
		{
			// It isn't his. It comes up out of the dark of the glass, in her gold, and goes again. Your game goes on
			double q = 1 - g.goodTic / double(GleanGame.GOOD_LONG);
			GleanPanes.Gleam(c, "INSERT", 24.5, 25, q);
			GleanPanes.Gleam(c, "1", 24.5, 31, q);
			GleanPanes.Gleam(c, "COIN", 24.5, 37, q);
		}
		GleanPanes.Glass(c, 48, 48, 4);
	}
}

extend class DoomPlayer
{
	const PLAY_IN = 16;				// tics to lean in
	const PLAY_LONG = 1050;			// you like this one: it has something to say about it
	const PLAY_HOLD = 1900;			// ... and it lets you, for so long, at each of them
	bool hopLongSaid[8];
	WhCab hopCab;					// the one you play at
	GleanGame hopGame;
	GleanEye hopLean;
	int hopLeanTic, hopGamed, hopHigh[8];	// since when; how long, in all
	bool hopLeaning, hopUseWas, hopFireWas;
	bool hopCabHis;					// it isn't yours any more. You can press what you like
	int hopCabGlass, hopCabHurt;
	int hopNotice, hopNoticeTic;	// somebody has seen it
	WhHeld hopGrip[5];				// the stick and the four buttons that are yours
	double hopPush[6], hopPushed[6];	// where they should be, and where they are: the stick (left, ahead), the buttons

	// how far the bar is out of the way: you have other things in your hands
	clearscope double BarAway(double frac) const
	{
		if (!hopCab) return 0;
		double k = clamp((hopLeanTic + (hopLeaning ? frac : -frac)) / PLAY_IN, 0, 1);
		return k * k * (3 - 2 * k);
	}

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
			// they are his now. You step up to it, as always; you press, and it clicks. That is all that happens
			else if (hopScene != SCENE_Back && hopScene != SCENE_Still) GameStart(c, true);
			return;
		}
		double steer = clamp(player.cmd.sidemove / 6000. - player.cmd.yaw / 420., -1, 1);
		bool away = pressUse || player.cmd.forwardmove < -3000;
		// your hands: what you press is pressed there, too
		int held = player.cmd.buttons;
		hopPush[0] = steer;
		hopPush[1] = clamp(player.cmd.forwardmove / 6000., -1, 1);
		hopPush[2] = fire;
		hopPush[3] = !!(held & (BT_ALTATTACK | BT_USER1));
		hopPush[4] = !!(held & (BT_JUMP | BT_USER2));
		hopPush[5] = !!(held & (BT_CROUCH | BT_RELOAD | BT_USE | BT_ZOOM));
		player.cmd.buttons = 0;
		player.cmd.sidemove = player.cmd.forwardmove = 0;
		player.cmd.yaw = player.cmd.pitch = 0;
		if (!hopLeaning) return;
		if (away && hopLeanTic > PLAY_IN) GameLeave();
		else if (hopLeanTic >= PLAY_IN && !hopCabHis) hopGame.Step(self, steer, fire, pressFire);
	}

	private void GameStart(WhCab c, bool his = false)
	{
		hopCab = c;
		hopCabHis = his;
		hopCabGlass = c.glass;
		hopCabHurt = health;
		hopGame = GleanGame.Make(c.frame % 8);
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
		bInvisible = true;				// (however close you stand: your own head is not in the way)
		CabWebs(false);
		for (int i = 0; i < 5; i++)
		{
			hopGrip[i] = WhHeld(Spawn("WhHeld", c.pos, NO_REPLACE));
			hopGrip[i].Belongs(c, i);
		}
		for (int i = 0; i < 6; i++) hopPush[i] = hopPushed[i] = 0;
		if (!his) A_StartSound("glean/coinin", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NONE, 1.2);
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
		if (hopCabHis) return;
		int k = hopGame.title;
		hopHigh[k] = max(hopHigh[k], hopGame.score);
	}

	// no matter what: you stand there again
	void GameClear()
	{
		if (hopCab && hopCab.glass == WhCab.GLASS_Game) hopCab.Show(hopCabHis ? hopCabGlass : hopScene == SCENE_Hall ? WhCab.GLASS_Play : WhCab.GLASS_Hall);
		if (player && player.camera == hopLean) player.camera = self;
		if (hopCab || hopLean) bInvisible = false;
		if (hopCab) CabWebs(true);
		if (hopLean) hopLean.Destroy();
		for (int i = 0; i < 5; i++) if (hopGrip[i]) hopGrip[i].Destroy();
		hopLean = null;
		hopCab = null;
		hopGame = null;
		hopLeaning = hopCabHis = false;
	}

	GleanGame hopShows[8];
	private void GameThink()
	{
		if (hopPlaying || hopScene == SCENE_Rewind || hopScene == SCENE_Still && !StillHolds()) for (int i = 0; i < 8; i++)
		{
			if (!hopShows[i]) hopShows[i] = GleanGame.Show(i);
			hopShows[i].Alone();
		}
		Notice();
		if (!hopCab) return;
		// (whoever hurts you has your attention; and when it goes dark, or somebody wants out of it, you let go)
		if (hopCabHis && (hopCab.glass == WhCab.GLASS_Hall || hopCab.glass == WhCab.GLASS_Play))
		{
			// (all of them have just been told what to show)
			hopCabGlass = hopCab.glass;
			hopCab.Show(WhCab.GLASS_Game);
		}
		if (hopCabHis && (health < hopCabHurt || hopCab.glass != WhCab.GLASS_Game)) GameLeave();
		if (hopScene != SCENE_Hall && !hopCabHis || !InHall() || hopScene == SCENE_Draco || hopScene == SCENE_Back || hopScene == SCENE_Still || health <= 0 || !hopLean)
		{
			GameClear();
			return;
		}
		if (hopLeaning)
		{
			hopLeanTic++;
			if (!hopCabHis) hopGamed++;
			// the plug
			if (!hopCabHis && !hopPlaying && !hopGame.isOff)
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
		if (!hopLeaning) for (int i = 0; i < 6; i++) hopPush[i] = 0;
		Hands();
		// only a little closer, and straight in front of it. You are as tall as you were: what you hold is at the bottom of what
		// you see, and the top of the glass is at the top of it
		int n = hopCab.frame % 8;
		Vector3 grip = WhHeld.Where(n, 1), top = WhHeld.Where(n, 6), to;
		double sx = hopCab.scale.x, sy = hopCab.scale.y, far = clamp(Distance2D(hopCab), 40, 48);
		to.xy = hopCab.pos.xy + AngleToVector(hopCab.angle, far) + AngleToVector(hopCab.angle + 90, top.y * sx);
		to.z = player.viewz;
		// (what you see is a fifth higher than the world: Doom's dots)
		double low = atan2(1.2 * (to.z - hopCab.pos.z - (grip.z - 1.2) * sy), far - (grip.x + 3.5) * sx), high = atan2(1.2 * (hopCab.pos.z + top.z * sy - to.z), far - top.x * sx), wide = 2 * atan(tan((low + high) / 2 + 0.8) * 4 / 3), down = atan(tan((low - high) / 2) / 1.2);
		Vector3 from = (pos.xy, player.viewz);
		hopLean.SetOrigin(from + (to - from) * e, true);
		hopLean.A_SetAngle(angle + deltaangle(angle, hopCab.angle + 180) * e, SPF_INTERPOLATE);
		hopLean.CameraFOV = player.FOV + (wide - player.FOV) * e;
		hopLean.A_SetPitch(pitch + (down - pitch) * e, SPF_INTERPOLATE);
	}

	// a stick clicks when it gets there and when it leaves, a button when it is down and when it is up again
	private void Hands()
	{
		for (int i = 0; i < 6; i++)
		{
			double was = hopPushed[i], want = hopPush[i];
			if (i < 2) hopPushed[i] += (want - was) * 0.55;
			else hopPushed[i] = want > was ? 1 : max(want, was - 0.5);
			bool isOn = abs(hopPushed[i]) > 0.45, wasOn = abs(was) > 0.45;
			if (isOn != wasOn && hopLeaning) A_StartSound(i < 2 ? "glean/cabstick" : "glean/cabbutton", CHAN_AUTO, CHANF_DEFAULT, (i < 2 ? 0.28 : 0.4) * (isOn ? 1 : 0.55), ATTN_NONE, (isOn ? 1 : 1.25) * (1 + 0.04 * i));
		}
		for (int i = 0; i < 5; i++) if (hopGrip[i])
		{
			if (i == 0)
			{
				hopGrip[0].A_SetRoll(-17 * hopPushed[0], SPF_INTERPOLATE);
				hopGrip[0].A_SetPitch(13 * hopPushed[1], SPF_INTERPOLATE);
			}
			else hopGrip[i].Down(hopPushed[i + 1]);
		}
	}

	// Somebody plays. It takes a while until it believes that
	private void Notice()
	{
		if (hopNotice == 0)
		{
			if (!hopCab || hopCabHis || !hopLeaning || hopLeanTic < 90 || hopSaying && !hopSaying.Over()) return;
			hopNotice = 1;
			hopNoticeTic = 0;
			Say(SAY_Dots, true);
			return;
		}
		if (hopNotice >= 3 && hopCab && !hopCabHis && hopLeaning && hopLeanTic > PLAY_LONG && !hopLongSaid[hopGame.title] && !hopSayNext.Size() && (!hopSaying || hopSaying.HasRead()))
		{
			hopLongSaid[hopGame.title] = true;
			Say(SAY_Long + hopGame.title);
		}
		if (hopNotice >= 3 || hopScene != SCENE_Hall) return;
		if (hopSaying && !hopSaying.Over()) return;
		if (++hopNoticeTic < 61) return;
		hopNoticeTic = 0;
		Say(++hopNotice == 2 ? SAY_Playing : SAY_Dots, true);
	}

	// it has the next thing to say, and doesn't
	private bool GameHolds() { return hopCab && !hopCabHis && hopLeanTic < PLAY_HOLD || hopNotice > 0 && hopNotice < 3 || hopNotice == 3 && hopSaying && hopSayWhich == SAY_Dots && !hopSaying.Over(); }
}

// what is yours of the machine you play at: a stick, and four buttons. They stand where the machine has a hole for them
class WhHeld : WhProp
{
	WhCab whose;
	int part;

	States
	{
	Spawn:
		WHE0 A -1;
		WHE1 A -1;
		WHE2 A -1;
		WHE3 A -1;
		WHE4 A -1;
		Stop;
	}

	// (from warehouse/gen.py, for each of the eight: how far in front of its middle, to its left, and how high. The stick; the
	// buttons; the way a button comes out; the top of the glass)
	static Vector3 Where(int n, int k)
	{
		static const double at[] = {
			18.0, -9.9, 24.5, 18.7, -5.7, 24.3, 16.8, -3.5, 24.8, 17.1, -1.2, 24.7, 12.8, -4.2, 25.7, 0.3, 0.0, 0.5, 3.9, -0.5, 41.7,
			19.7, -10.7, 26.8, 20.2, -5.7, 26.7, 18.3, -3.0, 27.1, 18.6, -0.3, 27.0, 14.3, -3.9, 28.2, 0.4, 0.0, 0.5, 6.8, 1.3, 45.7,
			17.9, -11.8, 23.6, 18.7, -7.2, 23.4, 16.7, -4.8, 23.9, 17.2, -2.4, 23.8, 12.5, -5.5, 24.8, 0.3, 0.0, 0.4, 1.8, -2.3, 40.1,
			19.0, -12.9, 28.1, 19.8, -7.9, 27.9, 18.1, -5.1, 28.5, 18.6, -2.4, 28.4, 14.2, -5.8, 29.5, 0.4, 0.0, 0.5, 8.3, -1.2, 47.9,
			20.2, -9.7, 25.3, 20.7, -4.8, 25.1, 18.6, -2.2, 25.6, 18.9, 0.4, 25.5, 14.3, -3.1, 26.5, 0.4, 0.0, 0.5, 4.9, 2.8, 43.0,
			18.3, -12.0, 29.3, 18.8, -6.9, 29.1, 16.9, -4.2, 29.6, 17.2, -1.5, 29.5, 13.1, -5.1, 30.7, 0.3, 0.0, 0.6, 5.1, -1.5, 49.8,
			19.6, -10.4, 23.0, 20.1, -5.4, 22.8, 17.9, -2.8, 23.3, 18.2, -0.1, 23.2, 13.7, -3.8, 24.1, 0.4, 0.0, 0.4, 3.7, 0.9, 39.1,
			16.6, -14.2, 26.1, 17.4, -8.8, 26.0, 15.6, -5.9, 26.4, 16.1, -3.1, 26.3, 11.5, -6.7, 27.4, 0.3, 0.0, 0.5, 0.7, -3.2, 44.5
		};
		int i = (n * 7 + k) * 3;
		return (at[i], at[i + 1], at[i + 2]);
	}

	void Belongs(WhCab c, int k)
	{
		static const Name called[] = { 'WHE0', 'WHE1', 'WHE2', 'WHE3', 'WHE4' };
		whose = c;
		part = k;
		scale = c.scale;
		angle = c.angle;
		sprite = GetSpriteIndex(called[k]);
		frame = c.frame % 8;
		Down(0, false);
		ClearInterpolation();
	}

	void Down(double k, bool smooth = true)
	{
		if (!whose) return;
		int n = whose.frame % 8;
		Vector3 p = Where(n, part) - Where(n, 5) * k * 0.55;
		SetOrigin((whose.pos.xy + AngleToVector(whose.angle, p.x * scale.x) + AngleToVector(whose.angle + 90, p.y * scale.x), whose.pos.z + p.z * scale.y), smooth);
	}
}
