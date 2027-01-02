// CYBERTRON: 2099. One room, black, with a wall of light around it, and all of them in there with you. One hand walks, the other one
// shoots, and there are people to be got out. What marches in there is the arcade's; what has leaked in among them is Doom's.
// The picture has 292 by 240 dots, as the machines of 1982 had, and is as wide as their screens were. The room is measured finer: three
// dots for every eight of its own. A place is the middle of somebody's body.

class CYBot play
{
	enum EKind { BOT_Grunt, BOT_Imp, BOT_Pinky, BOT_Soul, BOT_Hulk, BOT_Brain, BOT_Prog, BOT_Sphere, BOT_Hunter, BOT_Quark, BOT_Tank, BOT_Spark, BOT_Shell, BOT_Mine }
	int kind, tic, step, dir, wait, left, look, flash, seed, born;		// born: so long he is still coming
	double x, y, ox, oy, vx, vy, ax, ay;
	CYMan prey;
	bool dead;
}
class CYMan play
{
	int who, tic, dir, wait, held;
	double x, y, ox, oy, vx, vy;
	bool dead;
}
class CYBolt play { double x, y, ox, oy, vx, vy, turn; int tic, hue; }
class CYBit play
{
	enum EKind { BIT_Streak, BIT_Score, BIT_Skull, BIT_Dot, BIT_Ring, BIT_Corpse, BIT_Ghost }
	int kind, tic, life, col, row, cols, rows, look;
	double x, y, ox, oy, vx, vy, size;
	String pic;
	bool flip;
	Color tint;
}

class CYGame play
{
	const X0 = 11;
	const Y0 = 35;
	const X1 = 768;
	const Y1 = 605;
	const MX = 389;
	const MY = 320;
	const WALK = 6.4;
	const BOLT = 30;
	const READY = 58;			// the people first, then the mines, then the others one after the other, and he last
	const HIS = 43;				// from when on he comes
	const RINGS = 8;			// when a room is done: from when on it goes
	const HOLE = 26;
	const GONE = 46;
	enum EMode { CY_Title, CY_Play, CY_Dead, CY_Clear, CY_Over }
	int mode, modeTic, clock, wave, waveTic, score, lives, nextLife, hi, rescue, from, steerWas, whiteTic, beat, beatTic, beatLeft, foot, toll;
	bool demo;
	Array<CYBot> bots;
	Array<CYMan> people;
	Array<CYBolt> bolts;
	Array<CYBit> bits;
	double x, y, ox, oy, aimX, aimY;		// aim: where the cross is
	double face, shake;						// degrees; down is more
	bool walks, mouse, fireWas;
	int safe, hot, stepTic, hue, toCome, atFirst, late[4];		// late: who comes when half of them are gone
	double wx, wy, sx, sy;					// what he is told: where to go, and where to shoot
	bool fires;

	static CYGame Make()
	{
		let g = new("CYGame");
		g.hi = max(50000, CVar.FindCVar("glean_cyber_hi").GetInt());
		g.aimX = MX + 120; g.aimY = MY;
		g.Title();
		return g;
	}
	void Title()
	{
		demo = true;
		Begin(random[CY](1, 5));
		mode = CY_Title;
		modeTic = 0;
	}
	void Ring(Sound what, double loud = 1, double high = 1)
	{
		if (demo) return;
		S_StartSound(what, CHAN_AUTO, CHANF_UI | CHANF_OVERLAP, loud, ATTN_NONE, high);
	}
	// into it from outside: the way a room goes, without the room
	void Enter(int at)
	{
		Begin(at);
		wave = at - 1;
		mode = CY_Clear;
		modeTic = RINGS + 2;
	}
	void Begin(int at)
	{
		score = 0;
		lives = 2;
		nextLife = 25000;
		rescue = 0;
		NewWave(at);
	}
	static clearscope int Theme(int wave) { return (wave - 1) % 5; }
	// who comes. Five kinds of wave, one after the other, and then again with more of all of them
	void NewWave(int n)
	{
		wave = n;
		waveTic = 0;
		mode = demo ? CY_Title : CY_Play;
		if (!demo) modeTic = 0;
		bots.Clear(); people.Clear(); bolts.Clear(); bits.Clear();
		x = ox = MX; y = oy = MY;
		safe = 66;
		toll = 0;
		shake = 4;
		static const int table[] = {
			// grunts, imps, pinkies, souls, hulks, brains, spheres, quarks, mines, people
			24, 0, 0, 0, 0, 0, 0, 0, 14, 5,
			22, 3, 0, 0, 5, 0, 0, 0, 12, 7,
			9, 3, 0, 0, 0, 8, 0, 0, 6, 15,
			14, 2, 0, 0, 2, 0, 4, 0, 8, 7,
			9, 3, 0, 0, 3, 0, 0, 5, 8, 8 };
		int row = Theme(n) * 10, tier = (n - 1) / 5;
		double more = 1 + 0.26 * min(tier, 6);
		int c[10];
		for (int i = 0; i < 10; i++) c[i] = int(table[row + i] * more);
		if (tier)
		{
			c[1] += 2 + tier * 2;
			c[2] += 1 + tier;
			if (n % 2 == 0) c[3] += 2 + tier * 2;
			if (!c[4]) c[4] = tier;
			if (tier > 1 && !c[6] && n % 3 == 0) c[6] = tier - 1;
			if (tier > 1 && !c[7] && n % 3 == 1) c[7] = tier - 1;
		}
		c[0] = min(c[0], 44); c[4] = min(c[4], 9); c[9] = min(c[9], 20); c[1] = min(c[1], 16); c[2] = min(c[2], 9); c[3] = min(c[3], 12);
		late[0] = int(c[0] * 0.55) + 4; late[1] = 2 + int(c[1] * 0.5); late[2] = tier ? 1 + int(c[2] * 0.4) : 0; late[3] = (Theme(n) > 1 ? 1 : 0) + (tier > 1 ? 1 : 0);
		toCome = late[0] + late[1] + late[2] + late[3];
		static const int kinds[] = { CYBot.BOT_Grunt, CYBot.BOT_Imp, CYBot.BOT_Pinky, CYBot.BOT_Soul, CYBot.BOT_Hulk, CYBot.BOT_Brain, CYBot.BOT_Sphere, CYBot.BOT_Quark, CYBot.BOT_Mine };
		for (int i = 8; i >= 0; i--) for (int k = 0; k < c[i]; k++) Come(kinds[i]);
		for (int k = 0; k < c[9]; k++)
		{
			let m = new("CYMan");
			m.who = k % 3;
			[m.x, m.y] = Free(110, 46, 52);
			m.ox = m.x; m.oy = m.y;
			m.wait = random[CY](5, 40);
			m.dir = random[CY](0, 7);
			people.Push(m);
		}
		atFirst = 0;
		for (int i = 0; i < bots.Size(); i++) if (Mortal(bots[i].kind)) atFirst++;
		beat = max(4, 11 - tier);
		beatTic = READY;
		Ring("glean/cywave");
	}
	// the rest of them: along the wall, and never where he is
	private void More()
	{
		toCome = 0;
		static const int kinds[] = { CYBot.BOT_Grunt, CYBot.BOT_Imp, CYBot.BOT_Pinky };
		int boss = Theme(wave) == 2 ? CYBot.BOT_Brain : Theme(wave) == 3 ? CYBot.BOT_Sphere : CYBot.BOT_Quark;
		for (int i = 0; i < 4; i++) for (int k = 0; k < late[i]; k++)
		{
			let b = Come(i < 3 ? kinds[i] : boss);
			b.born = 20 + random[CY](0, 16);
			for (int q = 0; q < 30; q++)
			{
				double along = frandom[CY](0, 1), deep = frandom[CY](26, 74);
				int side = random[CY](0, 3);
				b.x = side == 0 ? X0 + deep : side == 1 ? X1 - deep : X0 + 30 + along * (X1 - X0 - 60);
				b.y = side == 2 ? Y0 + deep : side == 3 ? Y1 - deep : Y0 + 34 + along * (Y1 - Y0 - 68);
				if ((b.x - x) * (b.x - x) + (b.y - y) * (b.y - y) > 210 * 210) break;
			}
			b.ox = b.x; b.oy = b.y;
		}
		beatTic = max(beatTic, 4);
		shake = max(shake, 3);
		Ring("glean/cywave", 0.7, 1.19);
	}
	CYBot Come(int kind)
	{
		let b = new("CYBot");
		b.kind = kind;
		b.seed = random[CY](0, 999);
		b.look = random[CY](0, 2);
		if (kind == CYBot.BOT_Mine) [b.x, b.y] = Free(120, 40, 44);
		else if (kind == CYBot.BOT_Sphere || kind == CYBot.BOT_Quark)
		{
			b.x = random[CY](0, 1) ? X0 + 50 : X1 - 50;
			b.y = random[CY](Y0 + 50, Y1 - 50);
			double a = random[CY](0, 3) * 90 + 45;
			b.vx = cos(a) * 5; b.vy = sin(a) * 5;
			b.left = kind == CYBot.BOT_Sphere ? 5 : 4;
			b.wait = random[CY](90, 170);
		}
		else [b.x, b.y] = Free(kind == CYBot.BOT_Hulk ? 230 : 190, kind == CYBot.BOT_Hulk ? 54 : 30, 30);
		b.ox = b.x; b.oy = b.y;
		b.tic = kind == CYBot.BOT_Mine ? 0 : random[CY](0, 30);
		b.dir = random[CY](0, 3);
		bots.Push(b);
		return b;
	}
	// a place where nobody is: not near the middle, not near the others, and not in a corner behind mines
	double, double Free(double ring, double apart, double rim)
	{
		double bx = X0 + rim, by = Y0 + rim;
		for (int i = 0; i < 60; i++)
		{
			bx = frandom[CY](X0 + rim, X1 - rim);
			by = frandom[CY](Y0 + rim, Y1 - rim);
			double a = bx - MX, b = by - MY;
			if (a * a + b * b < ring * ring) continue;
			bool bad = false;
			double need = i < 35 ? apart : apart * 0.5;
			for (int k = 0; k < bots.Size() && !bad; k++) if (abs(bots[k].x - bx) < need && abs(bots[k].y - by) < need) bad = true;
			if (!bad) break;
		}
		return bx, by;
	}
	static clearscope bool Mortal(int kind) { return kind != CYBot.BOT_Hulk && kind != CYBot.BOT_Mine && kind != CYBot.BOT_Spark && kind != CYBot.BOT_Shell; }
	// half of how big they are
	static clearscope double, double Half(int kind)
	{
		switch (kind)
		{
		case CYBot.BOT_Grunt: return 12, 18;
		case CYBot.BOT_Imp: return 12, 21;
		case CYBot.BOT_Pinky: return 17, 20;
		case CYBot.BOT_Soul: return 12, 13;
		case CYBot.BOT_Hulk: return 22, 25;
		case CYBot.BOT_Brain: return 15, 23;
		case CYBot.BOT_Prog: return 8, 16;
		case CYBot.BOT_Sphere: return 17, 17;
		case CYBot.BOT_Hunter: return 14, 16;
		case CYBot.BOT_Quark: return 18, 18;
		case CYBot.BOT_Tank: return 18, 16;
		case CYBot.BOT_Spark: return 5, 5;
		case CYBot.BOT_Shell: return 8, 8;
		}
		return 11, 11;
	}

	// ---- one tic
	void Tick(double ax, double ay, double bx, double by, bool fire, double mdx, double mdy, int arrows, bool go)
	{
		clock++;
		modeTic++;
		if (whiteTic > 0) whiteTic--;
		shake = shake > 0.4 ? shake * 0.87 : 0;
		ox = x; oy = y;
		bool press = go && !fireWas;
		fireWas = go;
		if (mode == CY_Title)
		{
			int s = ax > 0.5 ? 1 : ax < -0.5 ? -1 : 0;
			if (s && s != steerWas) { from = clamp(from + s, 0, 14); demo = false; Ring("glean/cystep", 0.6); demo = true; }
			steerWas = s;
			if (press && modeTic > 12) { demo = false; Enter(from + 1); return; }
			if (s) modeTic = 0;			// back to the card, where one can see it
			Bot();
			Play_();
			return;
		}
		// where he goes: eight ways. Where he shoots: the other stick, the arrow keys, or the cross
		wx = abs(ax) > 0.1 ? (ax > 0 ? 1 : -1) : 0;
		wy = abs(ay) > 0.1 ? (ay > 0 ? 1 : -1) : 0;
		if (abs(mdx) + abs(mdy) > 0.01)
		{
			aimX = clamp(aimX + mdx, X0, X1);
			aimY = clamp(aimY + mdy, Y0, Y1);
			if (abs(mdx) + abs(mdy) > 2) mouse = true;
		}
		sx = sy = 0;
		fires = false;
		if (bx * bx + by * by > 0.16)
		{
			double a = floor(atan2(by, bx) / 45 + 0.5) * 45;
			sx = cos(a); sy = sin(a);
			fires = true;
			mouse = false;
		}
		else if (arrows)
		{
			sx = (arrows & 2 ? 1 : 0) - (arrows & 1 ? 1 : 0);
			sy = (arrows & 8 ? 1 : 0) - (arrows & 4 ? 1 : 0);
			fires = sx || sy;
			mouse = false;
		}
		else if (fire)
		{
			sx = aimX - x; sy = aimY - y;
			fires = abs(sx) + abs(sy) > 1;
			mouse = true;
		}
		switch (mode)
		{
		case CY_Play: Play_(); break;
		case CY_Dead:
			DoBits();
			if (modeTic == 24) Burst();
			if (modeTic == 52) Again();
			break;
		case CY_Clear:
			if (modeTic < RINGS) { Moves(); DoBolts(); DoBits(); }
			if (modeTic == RINGS + 3) Ring("glean/cyclear");
			if (modeTic >= GONE + 4) NewWave(wave + 1);
			break;
		case CY_Over:
			DoBits();
			if (press && modeTic > 20) Enter(from + 1);
			else if (modeTic > 35 * 14) Title();
			break;
		}
	}

	private void Play_()
	{
		waveTic++;
		if (waveTic < READY)
		{
			DoBits();
			return;
		}
		if (safe > 0) safe--;
		if (mode == CY_Dead) { DoBits(); return; }
		Moves();
		Shoot();
		DoBolts();
		March();
		DoBots();
		if (mode == CY_Dead) return;
		DoPeople();
		DoBits();
		// over, as soon as nobody is left who can die
		int left = 0;
		for (int i = 0; i < bots.Size(); i++) if (!bots[i].dead && Mortal(bots[i].kind)) left++;
		beatLeft = left;
		if (toCome && left <= atFirst / 2) { More(); return; }
		if (left) return;
		if (demo) { NewWave(wave % 5 + 1); return; }
		mode = CY_Clear;
		modeTic = 0;
		safe = 200;
	}
	private void Moves()
	{
		walks = wx || wy;
		if (walks)
		{
			double l = wx && wy ? 0.7071 : 1;
			x = clamp(x + wx * WALK * l, X0 + 15, X1 - 15);
			y = clamp(y + wy * WALK * l, Y0 + 22, Y1 - 26);
			stepTic++;
		}
		else stepTic = 0;
		if (fires) face = atan2(sy, sx);
		else if (mouse) face = atan2(aimY - y, aimX - x);
		else if (walks) face = atan2(wy, wx);
	}
	private void Shoot()
	{
		if (hot > 0) hot--;
		if (!fires || hot > 0) return;
		hot = 4;
		double a = atan2(sy, sx), cx = cos(a), cy = sin(a);
		let b = new("CYBolt");
		b.x = b.ox = x + cx * 20; b.y = b.oy = y - 4 + cy * 20;
		b.vx = cx * BOLT; b.vy = cy * BOLT;
		b.turn = a;
		b.hue = hue++;
		bolts.Push(b);
		Ring("glean/cyfire", 0.5, frandom[CY](0.97, 1.03));
	}
	private void DoBolts()
	{
		for (int i = bolts.Size() - 1; i >= 0; i--)
		{
			let b = bolts[i];
			b.ox = b.x; b.oy = b.y;
			b.x += b.vx; b.y += b.vy;
			b.tic++;
			bool gone = false;
			CYBot best;
			double near = 1e9;
			for (int k = 0; k < bots.Size(); k++)
			{
				let o = bots[k];
				if (o.dead || o.born) continue;
				double w, h;
				[w, h] = Half(o.kind);
				if (!RGGame.Crosses(b.ox, b.oy, b.x, b.y, o.x, o.y, w + 3, h + 3)) continue;
				double d = (o.x - b.ox) * (o.x - b.ox) + (o.y - b.oy) * (o.y - b.oy);
				if (d < near) { near = d; best = o; }
			}
			if (best)
			{
				gone = true;
				if (best.kind == CYBot.BOT_Hulk)
				{
					// it can't be killed. But it can be pushed
					best.x = clamp(best.x + b.vx * 0.32, X0 + 26, X1 - 26);
					best.y = clamp(best.y + b.vy * 0.32, Y0 + 32, Y1 - 34);
					best.flash = 3;
					best.wait = max(best.wait, 3);
					Ring("glean/cyclang", 0.5, frandom[CY](0.95, 1.05));
					for (int q = 0; q < 2; q++) Fleck(b.x - b.vx * 0.4, b.y - b.vy * 0.4, -b.vx * 0.15 + frandom[CY](-3, 3), -b.vy * 0.15 + frandom[CY](-3, 3), 9, 3, 0xffa0ffb0);
				}
				else Kill(best, b.vx, b.vy);
			}
			else if (b.x < X0 + 4 || b.x > X1 - 4 || b.y < Y0 + 4 || b.y > Y1 - 4)
			{
				gone = true;
				Fleck(clamp(b.x, X0 + 3, X1 - 3), clamp(b.y, Y0 + 3, Y1 - 3), 0, 0, 5, 7, 0xffffffff);
			}
			if (gone) bolts.Delete(i);
		}
	}
	void Points(int n)
	{
		if (demo) return;
		score += n;
		while (score >= nextLife)
		{
			nextLife += nextLife < 50000 ? 25000 : 50000;
			lives++;
			Ring("glean/cylife");
		}
	}
	void Kill(CYBot o, double vx, double vy)
	{
		if (o.dead) return;
		o.dead = true;
		static const int worth[] = { 100, 150, 250, 200, 0, 500, 100, 1000, 150, 1000, 200, 25, 50, 0 };
		Points(worth[o.kind]);
		Shatter(o, vx, vy);
		switch (o.kind)
		{
		case CYBot.BOT_Grunt: Ring("glean/cypop", 0.6, frandom[CY](0.9, 1.1)); break;
		case CYBot.BOT_Imp:
		case CYBot.BOT_Pinky: Ring("glean/rgcrunch", 0.6, frandom[CY](0.9, 1.1)); break;
		case CYBot.BOT_Mine:
		case CYBot.BOT_Spark:
		case CYBot.BOT_Shell: Ring("glean/cytick", 0.5, frandom[CY](0.9, 1.1)); break;
		default: Ring("glean/cyboom", 0.8, frandom[CY](0.92, 1.08)); break;
		}
		if (o.kind == CYBot.BOT_Brain && o.prey) o.prey.held = 0;
	}
	// it flies apart into what it was made of
	private void Shatter(CYBot o, double vx, double vy)
	{
		String n;
		bool flip;
		[n, flip] = Picture(o);
		if (o.kind == CYBot.BOT_Imp || o.kind == CYBot.BOT_Pinky)
		{
			// Doom's own die their own way. Only, here the floor keeps nothing
			let b = Add(CYBit.BIT_Corpse, o.x, o.y + 24, vx * 0.06, vy * 0.06, 42);
			if (b) b.look = o.kind == CYBot.BOT_Pinky;
			for (int i = 0; i < 6; i++) Fleck(o.x, o.y, vx * 0.10 + frandom[CY](-5, 5), vy * 0.10 + frandom[CY](-5, 5), 15, random[CY](3, 5), i % 3 ? 0xffe01810 : 0xff8c0804);
			return;
		}
		// torn into its own lines, straight across the shot
		let b = Add(CYBit.BIT_Streak, o.x, o.y, 0, 0, 14);
		if (!b) return;
		b.pic = n; b.flip = flip;
		double a = abs(vx), c = abs(vy);
		b.look = a < 0.1 && c < 0.1 || c < a * 0.42 ? 0 : a < c * 0.42 ? 1 : vx * vy > 0 ? 3 : 2;
	}
	CYBit Add(int kind, double px, double py, double vx, double vy, int life)
	{
		if (bits.Size() > 480) return null;
		let b = new("CYBit");
		b.kind = kind;
		b.x = b.ox = px; b.y = b.oy = py;
		b.vx = vx; b.vy = vy;
		b.life = life;
		b.size = 1;
		b.tint = 0xffffffff;
		bits.Push(b);
		return b;
	}
	void Fleck(double px, double py, double vx, double vy, int life, double size, Color tint)
	{
		let b = Add(CYBit.BIT_Dot, px, py, vx, vy, life);
		if (b) { b.size = size; b.tint = tint; }
	}
	private void DoBits()
	{
		for (int i = bits.Size() - 1; i >= 0; i--)
		{
			let b = bits[i];
			b.ox = b.x; b.oy = b.y;
			b.x += b.vx; b.y += b.vy;
			if (b.kind == CYBit.BIT_Dot) { b.vx *= 0.92; b.vy *= 0.92; }
			if (++b.tic > b.life) bits.Delete(i);
		}
	}

	// ---- them
	// the grunts go all at once, and the fewer are left, the faster
	private void March()
	{
		if (--beatTic > 0) return;
		int n = 0, tier = (wave - 1) / 5;
		for (int i = 0; i < bots.Size(); i++) if (!bots[i].dead && bots[i].kind <= CYBot.BOT_Imp) n++;
		int quick = waveTic / 260 + (n < 12 ? 1 : 0) + (n < 6 ? 2 : 0) + (n < 3 ? 1 : 0);
		beatTic = max(3, beat - quick);
		if (!n) { beatTic = 12; return; }
		foot++;
		Ring(foot % 2 ? "glean/cymarch1" : "glean/cymarch2", 0.8, 1 + quick * 0.045);
		double step = min(13, 8.5 + tier * 0.6);
		for (int i = 0; i < bots.Size(); i++)
		{
			let o = bots[i];
			if (o.dead || o.born || o.kind > CYBot.BOT_Imp) continue;
			double dx = x - o.x, dy = y - o.y, l = max(1, sqrt(dx * dx + dy * dy)), s = step;
			if (o.kind == CYBot.BOT_Imp)			// they don't march: they come in leaps, and not quite straight
			{
				if ((foot + o.seed) % 3 == 0) continue;
				s *= 1.6;
				double t = sin(foot * 40 + o.seed) * 0.7, q = dx;
				dx += dy * t; dy -= q * t;
				l = max(1, sqrt(dx * dx + dy * dy));
			}
			else if (random[CY](0, 9) == 0) continue;
			o.x += dx / l * s; o.y += dy / l * s;
			o.dir = abs(dx) > abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 0 : 2);
			o.step++;
		}
		// they don't stand in each other
		for (int i = 0; i < bots.Size(); i++)
		{
			let a = bots[i];
			if (a.dead || a.kind > CYBot.BOT_Imp) continue;
			for (int k = i + 1; k < bots.Size(); k++)
			{
				let b = bots[k];
				if (b.dead || b.kind > CYBot.BOT_Imp) continue;
				double dx = b.x - a.x, dy = b.y - a.y;
				if (abs(dx) > 22 || abs(dy) > 26) continue;
				double px = dx < 0 ? -1.8 : 1.8, py = dy < 0 ? -1.8 : 1.8;
				a.x -= px; b.x += px; a.y -= py; b.y += py;
			}
		}
	}
	private CYMan Nearest(double px, double py)
	{
		CYMan best;
		double near = 1e9;
		for (int i = 0; i < people.Size(); i++)
		{
			let m = people[i];
			if (m.dead) continue;
			double d = (m.x - px) * (m.x - px) + (m.y - py) * (m.y - py);
			if (d < near) { near = d; best = m; }
		}
		return best;
	}
	private void Bounce(CYBot o, double w, double h)
	{
		if (o.x < X0 + w) { o.x = X0 + w; o.vx = abs(o.vx); o.step++; }
		if (o.x > X1 - w) { o.x = X1 - w; o.vx = -abs(o.vx); o.step++; }
		if (o.y < Y0 + h) { o.y = Y0 + h; o.vy = abs(o.vy); o.step++; }
		if (o.y > Y1 - h) { o.y = Y1 - h; o.vy = -abs(o.vy); o.step++; }
	}
	private void DoBots()
	{
		int tier = (wave - 1) / 5;
		for (int i = bots.Size() - 1; i >= 0; i--)
		{
			let o = bots[i];
			if (o.dead) { bots.Delete(i); continue; }
			if (o.born) { o.born--; o.ox = o.x; o.oy = o.y; continue; }
			bool marches = o.kind <= CYBot.BOT_Imp && beatTic == (waveTic < READY + 2 ? 1 : beatTic);
			if (o.kind > CYBot.BOT_Imp) { o.ox = o.x; o.oy = o.y; }
			else { o.ox += (o.x - o.ox) * 0.5; o.oy += (o.y - o.oy) * 0.5; }
			o.tic++;
			if (o.flash > 0) o.flash--;
			double w, h, dx = x - o.x, dy = y - o.y, l = max(1, sqrt(dx * dx + dy * dy));
			[w, h] = Half(o.kind);
			switch (o.kind)
			{
			case CYBot.BOT_Pinky:
				// it stands, it stares, and then it runs: straight
				if (o.wait > 0) { if (--o.wait == 0) { o.vx = dx / l * (7.4 + tier * 0.3); o.vy = dy / l * (7.4 + tier * 0.3); o.left = 46; Ring("glean/cyroar", 0.5, frandom[CY](0.9, 1.1)); } }
				else if (o.left > 0) { o.left--; o.x += o.vx; o.y += o.vy; o.step++; if (o.x < X0 + w || o.x > X1 - w || o.y < Y0 + h || o.y > Y1 - h) { o.left = 0; o.wait = 40; } }
				else o.wait = random[CY](24, 60);
				break;
			case CYBot.BOT_Soul:
				o.vx = clamp(o.vx + dx / l * 0.26, -5.2, 5.2); o.vy = clamp(o.vy + dy / l * 0.26, -5.2, 5.2);
				o.x += o.vx; o.y += o.vy;
				Bounce(o, w, h);
				break;
			case CYBot.BOT_Hulk:
			{
				let m = Nearest(o.x, o.y);
				if (o.wait > 0) { o.wait--; break; }
				if (--o.left <= 0)
				{
					double tx = m && random[CY](0, 4) ? m.x : x, ty = m && random[CY](0, 4) ? m.y : y;
					if (abs(tx - o.x) > abs(ty - o.y)) o.dir = tx > o.x ? 1 : 3; else o.dir = ty > o.y ? 0 : 2;
					if (random[CY](0, 5) == 0) o.dir = random[CY](0, 3);
					o.left = random[CY](14, 40);
				}
				double s = 2.1 + tier * 0.25;
				o.x += o.dir == 1 ? s : o.dir == 3 ? -s : 0;
				o.y += o.dir == 0 ? s : o.dir == 2 ? -s : 0;
				if (o.x < X0 + 26 || o.x > X1 - 26 || o.y < Y0 + 32 || o.y > Y1 - 34) o.left = 0;
				break;
			}
			case CYBot.BOT_Brain:
			{
				if (o.prey && o.prey.held > 0)			// it has one
				{
					let m = o.prey;
					if (--m.held == 0)
					{
						m.dead = true;
						let p = Come(CYBot.BOT_Prog);
						p.x = p.ox = m.x; p.y = p.oy = m.y;
						p.look = m.who;
						Ring("glean/cyprog");
						for (int q = 0; q < 14; q++) Fleck(m.x, m.y, frandom[CY](-7, 7), frandom[CY](-7, 7), 14, 3, q % 2 ? 0xffff40ff : 0xff40ffff);
						o.prey = null;
					}
					break;
				}
				let m = Nearest(o.x, o.y);
				double tx = m ? m.x : x, ty = m ? m.y : y, a = tx - o.x, b = ty - o.y, q = max(1, sqrt(a * a + b * b)), s = (m ? 1.9 : 2.5) + tier * 0.2;
				o.x += a / q * s + sin(o.tic * 9 + o.seed) * 0.7; o.y += b / q * s;
				o.dir = abs(a) > abs(b) ? (a > 0 ? 1 : 3) : (b > 0 ? 0 : 2);
				if (m && m.held <= 0 && q < 38) { m.held = 42; o.prey = m; Ring("glean/cytether", 0.8); }
				break;
			}
			case CYBot.BOT_Prog:
				// along the lines, never across: what has become of somebody
				if (--o.left <= 0) { o.left = random[CY](5, 15); bool side = abs(dx) > abs(dy) ? random[CY](0, 3) > 0 : random[CY](0, 3) == 0; double s = 5.0 + tier * 0.25; o.vx = side ? (dx > 0 ? s : -s) : 0; o.vy = side ? 0 : (dy > 0 ? s : -s); o.dir = side ? (dx > 0 ? 1 : 3) : (dy > 0 ? 0 : 2); }
				o.x += o.vx; o.y += o.vy;
				o.x = clamp(o.x, X0 + w, X1 - w); o.y = clamp(o.y, Y0 + h, Y1 - h);
				if (o.tic % 2 == 0) { let g = Add(CYBit.BIT_Ghost, o.x, o.y, 0, 0, 9); if (g) { [g.pic, g.flip] = Picture(o); g.tint = o.tic % 4 ? 0xffff40ff : 0xff40ffff; } }
				break;
			case CYBot.BOT_Sphere:
			{
				// round and round along the wall
				double a = o.tic * 2.3 + o.seed, tx = MX + cos(a) * 325, ty = MY + sin(a) * 245;
				o.vx += clamp((tx - o.x) * 0.02, -0.6, 0.6); o.vy += clamp((ty - o.y) * 0.02, -0.6, 0.6);
				o.vx = clamp(o.vx, -7, 7); o.vy = clamp(o.vy, -7, 7);
				o.x += o.vx; o.y += o.vy;
				Bounce(o, w, h);
				if (--o.wait <= 0 && o.left > 0 && l > 130) { o.left--; o.wait = max(38, 100 - tier * 12) + random[CY](0, 30); let q = Come(CYBot.BOT_Hunter); q.x = q.ox = o.x; q.y = q.oy = o.y; q.wait = random[CY](40, 80); Ring("glean/cyborn", 0.7); let g = Add(CYBit.BIT_Ring, o.x, o.y, 0, 0, 9); if (g) g.tint = 0xff40a0ff; }
				break;
			}
			case CYBot.BOT_Hunter:
				if (o.tic % 16 == o.seed % 16) { o.ax = dx / l * 0.34 + frandom[CY](-0.3, 0.3); o.ay = dy / l * 0.34 + frandom[CY](-0.3, 0.3); if (l < 110) { o.ax = -o.ax; o.ay = -o.ay; } }
				o.vx = clamp(o.vx + o.ax, -4.4, 4.4); o.vy = clamp(o.vy + o.ay, -4.4, 4.4);
				o.x += o.vx; o.y += o.vy;
				Bounce(o, w, h);
				if (--o.wait <= 0)
				{
					o.wait = max(26, 64 - tier * 6) + random[CY](0, 34);
					let q = Come(CYBot.BOT_Spark);
					double a = floor(atan2(dy, dx) / 45 + 0.5) * 45 + random[CY](-1, 1) * 22;
					q.x = q.ox = o.x; q.y = q.oy = o.y;
					q.vx = cos(a) * 5.4; q.vy = sin(a) * 5.4;
					q.ax = frandom[CY](-0.10, 0.10); q.ay = frandom[CY](-0.10, 0.10);
					Ring("glean/cyspark", 0.5, frandom[CY](0.94, 1.06));
				}
				break;
			case CYBot.BOT_Spark:
				o.vx += o.ax; o.vy += o.ay;
				o.x += o.vx; o.y += o.vy;
				// at the wall it doesn't stop: it runs along it
				o.x = clamp(o.x, X0 + 8, X1 - 8); o.y = clamp(o.y, Y0 + 8, Y1 - 8);
				if (o.tic - o.look * 0 > 130) o.dead = true;
				break;
			case CYBot.BOT_Quark:
				o.x += o.vx; o.y += o.vy;
				if (o.tic % 50 == o.seed % 50) { double a = random[CY](0, 7) * 45; o.vx = cos(a) * 4.6; o.vy = sin(a) * 4.6; }
				Bounce(o, w, h);
				if (--o.wait <= 0 && o.left > 0 && l > 140) { o.left--; o.wait = max(50, 120 - tier * 12) + random[CY](0, 40); let q = Come(CYBot.BOT_Tank); q.x = q.ox = o.x; q.y = q.oy = o.y; q.wait = random[CY](40, 80); Ring("glean/cyborn", 0.7, 0.7); let g = Add(CYBit.BIT_Ring, o.x, o.y, 0, 0, 9); if (g) g.tint = 0xffa060ff; }
				break;
			case CYBot.BOT_Tank:
			{
				if (--o.left <= 0) { o.left = random[CY](20, 60); o.dir = random[CY](0, 2) ? (abs(dx) > abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 0 : 2)) : random[CY](0, 3); }
				double s = 1.7;
				o.x = clamp(o.x + (o.dir == 1 ? s : o.dir == 3 ? -s : 0), X0 + w, X1 - w);
				o.y = clamp(o.y + (o.dir == 0 ? s : o.dir == 2 ? -s : 0), Y0 + h, Y1 - h);
				if (--o.wait <= 0)
				{
					o.wait = max(46, 92 - tier * 8) + random[CY](0, 30);
					int n = 0;
					for (int k = 0; k < bots.Size(); k++) if (bots[k].kind == CYBot.BOT_Shell && !bots[k].dead) n++;
					if (n < 9)
					{
						let q = Come(CYBot.BOT_Shell);
						double a = atan2(dy, dx) + frandom[CY](-9, 9);
						q.x = q.ox = o.x + cos(a) * 20; q.y = q.oy = o.y + sin(a) * 20;
						q.vx = cos(a) * 5.6; q.vy = sin(a) * 5.6;
						o.dir = abs(dx) > abs(dy) ? (dx > 0 ? 1 : 3) : (dy > 0 ? 0 : 2);
						Ring("glean/cyshell", 0.7);
					}
				}
				break;
			}
			case CYBot.BOT_Shell:
			{
				int was = o.step;
				o.x += o.vx; o.y += o.vy;
				Bounce(o, 9, 9);
				if (o.step != was) { Ring("glean/cybounce", 0.5, frandom[CY](0.95, 1.05)); Fleck(o.x, o.y, 0, 0, 5, 8, 0xffffb040); }
				if (o.step > 4) { o.dead = true; Shatter(o, 0, 0); }
				break;
			}
			}
			if (o.dead) continue;
			// who walks into a mine
			if (o.kind <= CYBot.BOT_Pinky) for (int k = 0; k < bots.Size(); k++)
			{
				let q = bots[k];
				if (q.kind != CYBot.BOT_Mine || q.dead || abs(q.x - o.x) > 18 || abs(q.y - o.y) > 22) continue;
				Kill(q, 0, 0);
				Kill(o, 0, 0);
				break;
			}
			if (o.dead) continue;
			// who stands on somebody
			if (o.kind == CYBot.BOT_Hulk) for (int k = 0; k < people.Size(); k++)
			{
				let m = people[k];
				if (m.dead || abs(m.x - o.x) > 26 || abs(m.y - o.y) > 30) continue;
				m.dead = true;
				let g = Add(CYBit.BIT_Skull, m.x, m.y, 0, 0, 55);
				Ring("glean/cycrush");
				for (int q = 0; q < 8; q++) Fleck(m.x, m.y, frandom[CY](-5, 5), frandom[CY](-5, 5), 13, 3, 0xffe0a0c0);
			}
			if (safe || demo && mode == CY_Title && safe) continue;
			if (abs(o.x - x) < w + 6 && abs(o.y - y) < h + 11) { Die(); return; }
		}
	}
	void Die()
	{
		if (mode != CY_Play) { if (demo) { safe = 60; Burst(); Clear_(); } return; }
		mode = CY_Dead;
		modeTic = 0;
		rescue = 0;
		shake = 8;
		Ring("glean/cydie");
	}
	private void Burst()
	{
		for (int i = 0; i < 4; i++) { let b = Add(CYBit.BIT_Streak, x, y, 0, 0, 15); if (b) { b.pic = "CYRS0"; b.look = i; b.size = 1.5; } }
	}
	// back in the middle, and everybody takes a step away from there
	private void Clear_()
	{
		for (int i = bots.Size() - 1; i >= 0; i--)
		{
			let o = bots[i];
			if (o.kind == CYBot.BOT_Spark || o.kind == CYBot.BOT_Shell) { bots.Delete(i); continue; }
			double dx = o.x - MX, dy = o.y - MY, l = sqrt(dx * dx + dy * dy), ring = o.kind == CYBot.BOT_Mine ? 90 : 185;
			if (l >= ring) continue;
			if (l < 1) { dx = 1; dy = 0; l = 1; }
			o.x = clamp(MX + dx / l * (ring + l * 0.25), X0 + 30, X1 - 30);
			o.y = clamp(MY + dy / l * (ring + l * 0.25), Y0 + 34, Y1 - 36);
			if (o.kind == CYBot.BOT_Pinky) { o.left = 0; o.wait = 50; }
			o.vx *= 0.3; o.vy *= 0.3;
		}
		for (int i = 0; i < people.Size(); i++) people[i].held = 0;
	}
	private void Again()
	{
		if (lives == 0)
		{
			mode = CY_Over;
			modeTic = 0;
			if (score > hi) { hi = score; CVar.FindCVar("glean_cyber_hi").SetInt(hi); }
			Ring("glean/cyover");
			return;
		}
		lives--;
		bolts.Clear();
		Clear_();
		x = ox = MX; y = oy = MY;
		safe = 66;
		beatTic = READY;
		waveTic = 0;
		mode = CY_Play;
		modeTic = 0;
		bits.Clear();
		Ring("glean/cywave");
	}

	// ---- the family
	private void DoPeople()
	{
		for (int i = people.Size() - 1; i >= 0; i--)
		{
			let m = people[i];
			if (m.dead) { people.Delete(i); continue; }
			m.ox = m.x; m.oy = m.y;
			m.tic++;
			if (m.held > 0)
			{
				m.x += random[CY](-1, 1);
				bool any = false;
				for (int k = 0; k < bots.Size(); k++) if (bots[k].prey == m && !bots[k].dead) any = true;
				if (!any) m.held = 0;
			}
			else
			{
				if (--m.wait <= 0) { m.wait = random[CY](18, 70); m.dir = random[CY](0, 7); }
				double a = m.dir * 45;
				m.x += cos(a) * 0.85; m.y += sin(a) * 0.85;
				if (m.x < X0 + 18 || m.x > X1 - 18 || m.y < Y0 + 24 || m.y > Y1 - 26) { m.dir = (m.dir + 4) % 8; m.x = clamp(m.x, X0 + 18, X1 - 18); m.y = clamp(m.y, Y0 + 24, Y1 - 26); }
				// not into the mines
				for (int k = 0; k < bots.Size(); k++) if (bots[k].kind == CYBot.BOT_Mine && abs(bots[k].x - m.x) < 26 && abs(bots[k].y - m.y) < 30) { m.dir = int(floor(atan2(m.y - bots[k].y, m.x - bots[k].x) / 45 + 8.5)) % 8; break; }
			}
			if (abs(m.x - x) > 24 || abs(m.y - y) > 30) continue;
			rescue = min(5, rescue + 1);
			Points(rescue * 1000);
			let b = Add(CYBit.BIT_Score, m.x, m.y - 6, 0, -0.7, 44);
			if (b) b.look = rescue * 1000;
			static const Sound rings[] = { "glean/cysave1", "glean/cysave2", "glean/cysave3", "glean/cysave4", "glean/cysave5" };
			Ring(rings[rescue - 1], 0.9);
			people.Delete(i);
		}
	}

	// which picture somebody is, and whether it is turned round
	clearscope static String, bool Picture(CYBot o)
	{
		static const String way[] = { "S", "E", "N", "E" };
		String d = way[o.dir & 3];
		bool flip = o.dir == 3;
		switch (o.kind)
		{
		case CYBot.BOT_Grunt: return String.Format("CYG%s%d", d, o.step % 4), flip;
		case CYBot.BOT_Hulk: return String.Format("CYH%s%d", d, o.tic / 5 % 4), flip;
		case CYBot.BOT_Brain: return String.Format("CYB%s%d", d, o.tic / 4 % 4), flip;
		case CYBot.BOT_Prog: { static const String who[] = { "M", "D", "K" }; return String.Format("CY%s%s%d", who[o.look], d, o.tic / 2 % 4), flip; }
		case CYBot.BOT_Sphere: return String.Format("CYS%d", o.tic / 2 % 6), false;
		case CYBot.BOT_Hunter: return String.Format("CYES%d", o.tic / 4 % 4), o.vx < 0;
		case CYBot.BOT_Quark: return String.Format("CYQ%d", o.tic / 2 % 4), false;
		case CYBot.BOT_Tank: return String.Format("CYT%s%d", d, o.tic / 5 % 2), flip;
		case CYBot.BOT_Spark: return String.Format("CYX%d", o.tic / 2 % 4), false;
		case CYBot.BOT_Shell: return String.Format("CYO%d", o.tic / 3 % 3), false;
		case CYBot.BOT_Mine: return String.Format("CYP%d%d", o.look, o.tic / 7 % 2), false;
		}
		return "", false;
	}

	// ---- it plays with itself: away from who is near, and shoot at him
	void Bot()
	{
		wx = wy = 0;
		fires = false;
		mouse = false;
		double px = (MX - x) * 0.004, py = (MY - y) * 0.006, near = 1e9;
		CYBot best;
		for (int i = 0; i < bots.Size(); i++)
		{
			let o = bots[i];
			if (o.dead) continue;
			double dx = o.x - x, dy = o.y - y, d = max(1, sqrt(dx * dx + dy * dy)), reach = o.kind == CYBot.BOT_Hulk ? 130 : o.kind == CYBot.BOT_Mine ? 52 : 110;
			if (d < reach) { double f = (reach - d) / reach * 3; px -= dx / d * f; py -= dy / d * f; }
			double a = d + (o.kind == CYBot.BOT_Hulk ? 260 : o.kind == CYBot.BOT_Mine ? 150 : 0);
			if (a < near) { near = a; best = o; }
		}
		let m = Nearest(x, y);
		if (m && m.held <= 0) { double dx = m.x - x, dy = m.y - y, d = max(1, sqrt(dx * dx + dy * dy)); px += dx / d * 0.7; py += dy / d * 0.7; }
		if (abs(px) > 0.25) wx = px > 0 ? 1 : -1;
		if (abs(py) > 0.25) wy = py > 0 ? 1 : -1;
		if (!best) return;
		double a = floor(atan2(best.y - y, best.x - x) / 45 + 0.5) * 45;
		sx = cos(a); sy = sin(a);
		fires = true;
	}
}

class GleanCybertron : EventHandler
{
	CYGame game;
	int bot;
	static clearscope bool On() { return Level.MapName ~== "GLCYBER"; }
	override void WorldLoaded(WorldEvent e)
	{
		if (!On() || game) return;
		game = CYGame.Make();
		S_ChangeMusic("", 0, false, true);
	}
	override void WorldUnloaded(WorldEvent e) { DoomPlayer.TwinOver(); }
	override void WorldTick()
	{
		if (!game) return;
		let p = players[consoleplayer];
		p.cheats |= CF_TOTALLYFROZEN;
		let c = p.original_cmd;
		int b = c.buttons, arrows;
		double rx, ry, mx, my;
		[rx, ry, mx, my, arrows] = DoomPlayer.TwinHands();
		double ax = c.sidemove / 10240., ay = -c.forwardmove / 10240.;
		if (b & BT_MOVERIGHT) ax = 1;
		if (b & BT_MOVELEFT) ax = b & BT_MOVERIGHT ? 0 : -1;
		if (b & BT_FORWARD) ay = -1;
		if (b & BT_BACK) ay = b & BT_FORWARD ? 0 : 1;
		// a stick: eight ways, each as wide as the others
		double l = sqrt(ax * ax + ay * ay);
		if (l > 0.28) { double a = floor(atan2(ay, ax) / 45 + 0.5) * 45; ax = cos(a); ay = sin(a); } else ax = ay = 0;
		bool fire = !!(b & BT_ATTACK), go = fire || (b & (BT_JUMP | BT_USE));
		double s = CVar.FindCVar("glean_cyber_mouse").GetFloat() * 0.6;
		if (bot & 7)
		{
			game.Bot();
			ax = game.wx; ay = game.wy; rx = game.sx; ry = game.sy;
			if (!game.fires) rx = ry = 0;
			if (bot & 1) game.safe = max(game.safe, 2);
			go = Level.maptime % 30 == 0;
			if (bot & 4 && Level.maptime % 70 == 0) Console.Printf("cy mode %d wave %d tic %d left %d people %d lives %d score %d bits %d", game.mode, game.wave, game.waveTic, game.beatLeft, game.people.Size(), game.lives, game.score, game.bits.Size());
		}
		if (bot & 8 && Level.maptime % 12 == 0) Console.Printf("cyk mode %d at %d %d aim %d %d way %.2f %.2f fires %d mouse %d lives %d score %d", game.mode, game.x, game.y, game.aimX, game.aimY, game.sx, game.sy, game.fires, game.mouse, game.lives, game.score);
		game.Tick(ax, ay, rx, ry, fire, mx * s, my * s, arrows, go);
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!game || !(e.Name ~== "cybertron")) return;
		// for trying it out: which wave, who plays
		if (e.Args[0]) { game.demo = false; game.Begin(e.Args[0]); }
		bot = e.Args[1];
	}
	override void RenderOverlay(RenderEvent e)
	{
		if (game) CYPaint.All(game, e.FracTic);
	}
}

class CYPaint ui
{
	const WIDE = 292;
	const HIGH = 240;
	const FINE = 0.375;			// so many dots for one of the room's
	static TextureID Tex(String n) { return TexMan.CheckForTexture(n, TexMan.Type_Any); }
	static double Mid(double a, double b, double f) { return a + (b - a) * f; }
	static Color Wall(int wave, int shade = 0)
	{
		static const Color walls[] = { 0xff2090ff, 0xffff2048, 0xff20f070, 0xffff30e0, 0xffffa818 };
		static const Color dark[] = { 0xff0828a0, 0xff800818, 0xff087830, 0xff78107c, 0xff8c4804 };
		return shade ? dark[(wave + 4) % 5] : walls[(wave + 4) % 5];
	}
	static Color Hue(int i)
	{
		static const Color hues[] = { 0xffff3060, 0xffffa020, 0xfffff040, 0xff40ff60, 0xff30e0ff, 0xff7070ff, 0xffff50ff };
		return hues[i % 7];
	}
	// what the machine can do best: a colour that is never the same. Eight steps, and one of them is white
	static Color Turn(int i)
	{
		static const Color steps[] = { 0xffffffff, 0xffffff30, 0xff40ff40, 0xff30ffe0, 0xffffffff, 0xff8060ff, 0xffff40c0, 0xffff8020 };
		return steps[i & 7];
	}
	static Color Veil(Color c, int a) { return Color(a, c.r, c.g, c.b); }
	static Color Glass(int i) { return i % 3 == 0 ? 0xffff2828 : i % 3 == 1 ? 0xffffe830 : 0xff40b0ff; }		// his visor
	static Color Third(int i) { return i % 3 == 0 ? 0xffff2020 : i % 3 == 1 ? 0xff30f030 : 0xff3040ff; }
	// round the whole wheel in 360
	static Color Wheel(double a)
	{
		int c[3];
		for (int i = 0; i < 3; i++) { double q = (a + 720 - i * 120) % 360; if (q > 180) q = 360 - q; c[i] = int(255 * clamp((120 - q) / 60, 0, 1)); }
		return Color(255, c[0], c[1], c[2]);
	}
	static Color By(Color a, double k) { return Color(255, int(clamp(a.r * k, 0, 255)), int(clamp(a.g * k, 0, 255)), int(clamp(a.b * k, 0, 255))); }

	static void All(CYGame g, double f)
	{
		let c = TexMan.GetCanvas("GNCYBER");
		if (!c) return;
		double sx = 0, sy = 0;
		if (g.shake > 0.5) { sx = int(sin(g.clock * 137) * g.shake * 0.5); sy = int(cos(g.clock * 211) * g.shake * 0.5); }
		c.Clear(0, 0, WIDE, HIGH, 0xff000000);
		if (g.mode == CYGame.CY_Clear && g.modeTic >= CYGame.RINGS) Going(c, g, f);
		else Arena(c, g, f, sx, sy);
		if (g.whiteTic > 0) c.Dim(By(Wall(g.wave), 1.2), min(0.3, g.whiteTic / 12.), 0, 0, WIDE, HIGH);
		if (g.mode == CYGame.CY_Title) Title(c, g, f); else if (g.mode != CYGame.CY_Clear || g.modeTic < CYGame.RINGS) Hud(c, g, f);
		if (g.mode == CYGame.CY_Dead && g.modeTic > 40) { int w = int(WIDE * clamp((g.modeTic - 40 + f) / 6., 0, 1)); c.Clear(WIDE - w, 0, WIDE, HIGH, 0xff000000); }
		if (g.mode == CYGame.CY_Over)
		{
			c.Dim(0xff000000, min(0.7, g.modeTic / 30.), 0, 0, WIDE, HIGH);
			RGPaint.Say(c, "GAME OVER", WIDE / 2, 84, 2, Hue(g.clock / 4));
			RGPaint.Say(c, String.Format("SCORE  %d", g.score), WIDE / 2, 116, 1, 0xffffffff);
			if (g.score >= g.hi && g.clock / 8 % 2) RGPaint.Say(c, "BEST SO FAR", WIDE / 2, 132, 1, 0xff40e8ff);
			if (g.modeTic > 20 && g.clock / 12 % 2) RGPaint.Say(c, "PRESS FIRE", WIDE / 2, 158, 1, 0xffffe040);
		}
		DoomPlayer.CanvasGame(1);
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double h = min(sh, sw * 0.75), w = h * 4 / 3;
		Screen.Clear(0, 0, sw, sh, 0xff000000);
		Screen.DrawTexture(Tex("GNCYBER"), false, (sw - w) / 2, (sh - h) / 2, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h);
	}
	static void Box(Canvas c, double x, double y, double w, double h, Color tint)
	{
		int a = int(floor(x)), b = int(floor(y));
		if (a >= WIDE || b >= HIGH || a + w <= 0 || b + h <= 0) return;
		c.Clear(max(a, 0), max(b, 0), min(WIDE, a + int(w)), min(HIGH, b + int(h)), tint);
	}
	static void Glow(Canvas c, double x, double y, double size, Color tint, double alpha)
	{
		size *= FINE;
		c.DrawTexture(Tex("CYGLOW"), false, x - size / 2, y - size / 2, DTA_TopLeft, true, DTA_DestWidthF, size, DTA_DestHeightF, size, DTA_Color, tint, DTA_Alpha, alpha, DTA_LegacyRenderStyle, STYLE_Add);
	}
	private static void Frame(Canvas c, double x, double y, double w, double h, double t, Color tint)
	{
		Box(c, x, y, w, t, tint); Box(c, x, y + h - t, w, t, tint); Box(c, x, y, t, h, tint); Box(c, x + w - t, y, t, h, tint);
	}
	private static void Border(Canvas c, CYGame g, double f, double sx, double sy)
	{
		Color a = Wall(g.wave), b = Wall(g.wave, 1);
		double k = 0.5 + 0.5 * sin((g.clock + f) * (g.mode == CYGame.CY_Clear ? 50 : 9));
		int l = int(CYGame.X0 * FINE - 2 + sx), t = int(CYGame.Y0 * FINE - 2 + sy), r = int(CYGame.X1 * FINE + 2 + sx), d = int(CYGame.Y1 * FINE + 2 + sy), w = r - l, h = d - t;
		// light on both sides of it
		for (int i = 1; i <= 5; i++)
		{
			double q = 0.30 * (1 - i / 6.) * (0.35 + 0.65 * k);
			int n = 1 + i, m = w - n * 2, o = h - n * 2;
			c.Dim(a, q, l + n, t + n, m, 1, STYLE_Add); c.Dim(a, q, l + n, d - n - 1, m, 1, STYLE_Add); c.Dim(a, q, l + n, t + n + 1, 1, o - 2, STYLE_Add); c.Dim(a, q, r - n - 1, t + n + 1, 1, o - 2, STYLE_Add);
			if (i < 3) { c.Dim(a, q, l - i, t - i, w + i * 2, 1, STYLE_Add); c.Dim(a, q, l - i, d + i - 1, w + i * 2, 1, STYLE_Add); c.Dim(a, q, l - i, t - i + 1, 1, h + i * 2 - 2, STYLE_Add); c.Dim(a, q, r + i - 1, t - i + 1, 1, h + i * 2 - 2, STYLE_Add); }
		}
		Frame(c, l, t, w, h, 2, a);
		Frame(c, l, t, w, h, 1, Color(255, int(Mid(a.r, 255, 0.45 * k)), int(Mid(a.g, 255, 0.45 * k)), int(Mid(a.b, 255, 0.45 * k))));
	}
	private static void Going(Canvas c, CYGame g, double f)
	{
		double t = g.modeTic + f - CYGame.RINGS - 3;
		if (t < 0) { int w = int(WIDE * (1 + t / 3)); c.Clear(0, 0, WIDE - w, HIGH, 0xff000000); return; }
		int n = 29, far = int(t * n / (CYGame.HOLE - CYGame.RINGS - 3.)), near = int((g.modeTic + f - CYGame.HOLE) * n / (CYGame.GONE - CYGame.HOLE));
		static const int over[] = { 0, 42, 84, 42 };
		for (int i = max(0, near); i < min(n, far); i++)
		{
			double a = 34 + i * 4., b = 2 + i * 3.88;
			int l = int(146 - a), u = int(120 - b);
			Frame(c, l, u, 292 - l * 2, 240 - u * 2, 3, Wheel(210 + t * 9 - over[i & 3]));
		}
	}
	// which of Doom's eight pictures: what way he looks on the screen (degrees, down is more)
	static TextureID, bool Turned(String who, String frame, double way)
	{
		int r = int(floor((way - 90) / 45 + 16.5)) % 8 + 1;
		int m = 10 - r;
		String d = String.Format("%d", r), e = String.Format("%d", m);
		TextureID t = Tex(who .. frame .. d);
		if (t.IsValid()) return t, false;
		if (r == 1 || r == 5) return Tex(who .. frame .. "0"), false;
		t = Tex(who .. frame .. d .. frame .. e);
		if (t.IsValid()) return t, false;
		return Tex(who .. frame .. e .. frame .. d), true;
	}
	static double Size(int kind) { return kind == CYBot.BOT_Imp ? 0.28 : kind == CYBot.BOT_Pinky ? 0.28 : 0.30; }
	static void Body(Canvas c, TextureID t, double x, double y, bool flip, Color tint, Color over, double come, double size = 1, int way = 0)
	{
		if (!t.IsValid() || come < 0) return;
		if (come < 1) { Streak(c, t, x, y, flip, size, way, 9 * (1 - come) ** 1.3, tint, over); return; }
		Vector2 z = TexMan.GetScaledSize(t);
		z.x = floor(z.x * size + 0.5); z.y = floor(z.y * size + 0.5);
		c.DrawTexture(t, false, floor(x - z.x / 2 + 0.5), floor(y - z.y / 2 + 0.5), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_FlipX, flip, DTA_Color, tint, DTA_ColorOverlay, over);
	}
	// a picture in its own lines, so many dots between one and the next. way: 0 up and down, 1 to the sides, 2 and 3 along the diagonals
	static void Streak(Canvas c, TextureID t, double x, double y, bool flip, double size, int way, double far, Color tint, Color over)
	{
		if (!t.IsValid()) return;
		int tw, th;
		[tw, th] = TexMan.GetSize(t);
		int w = int(tw * size + 0.5), h = int(th * size + 0.5), n = way == 1 ? w : h, l = int(CYGame.X0 * FINE), r = int(CYGame.X1 * FINE), u = int(CYGame.Y0 * FINE), d = int(CYGame.Y1 * FINE);
		double left = floor(x - w / 2. + 0.5), top = floor(y - h / 2. + 0.5);
		for (int i = 0; i < n; i++)
		{
			double e = floor((i - (n - 1) / 2.) * far);
			if (way == 1)
			{
				double a = left + i + e;
				if (a < l || a >= r) continue;
				c.DrawTexture(t, false, a, top, DTA_SrcX, int((flip ? n - 1 - i + 0.5 : i + 0.5) * tw / n), DTA_SrcY, 0, DTA_SrcWidth, 1, DTA_SrcHeight, th, DTA_TopLeft, true, DTA_DestWidthF, 1., DTA_DestHeightF, double(h), DTA_Color, tint, DTA_ColorOverlay, over);
				continue;
			}
			double a = left + (way == 2 ? e : way == 3 ? -e : 0), b = top + i + e;
			if (b < u || b >= d || a < l || a + w > r) continue;
			c.DrawTexture(t, false, a, b, DTA_SrcX, 0, DTA_SrcY, int((i + 0.5) * th / n), DTA_SrcWidth, tw, DTA_SrcHeight, 1, DTA_TopLeft, true, DTA_DestWidthF, double(w), DTA_DestHeightF, 1., DTA_FlipX, flip, DTA_Color, tint, DTA_ColorOverlay, over);
		}
	}
	// how far somebody has come: below nothing he isn't there yet
	static double Comes(CYGame g, CYBot o, double f)
	{
		if (o.born) { double q = 1 - (o.born - f) / 15.; return q < 0 ? -1 : q; }
		if (g.waveTic >= CYGame.READY) return 1;
		double q = (g.waveTic + f - 7 - (o.seed * 7 + o.kind * 2) % 22) / 15.;
		return q < 0 ? -1 : min(1, q);
	}
	private static void Arena(Canvas c, CYGame g, double f, double sx, double sy)
	{
		Border(c, g, f, sx, sy);
		Color wall = Wall(g.wave);
		// what lies there, who walks about, who marches
		for (int i = 0; i < g.bits.Size(); i++) if (g.bits[i].kind == CYBit.BIT_Skull || g.bits[i].kind == CYBit.BIT_Corpse || g.bits[i].kind == CYBit.BIT_Ghost) Bit(c, g.bits[i], f, sx, sy);
		for (int i = 0; i < g.bots.Size(); i++) if (g.bots[i].kind == CYBot.BOT_Mine && (g.waveTic > 4 || g.mode != CYGame.CY_Play && g.mode != CYGame.CY_Title))
		{
			let o = g.bots[i];
			String n = CYGame.Picture(o);
			Body(c, Tex(n), o.x * FINE + sx, o.y * FINE + sy, false, g.clock / 7 % 2 ? By(wall, 1.1) : g.clock % 3 ? 0xffffe060 : 0xffffffff, 0, 1);
		}
		static const String who[] = { "M", "D", "K" };
		static const String way[] = { "E", "S", "S", "S", "E", "N", "N", "N" };
		for (int i = 0; i < g.people.Size(); i++)
		{
			let m = g.people[i];
			double x = Mid(m.ox, m.x, f) * FINE + sx, y = Mid(m.oy, m.y, f) * FINE + sy;
			Color over = m.held > 0 ? (g.clock / 2 % 2 ? Color(200, 255, 60, 255) : Color(160, 60, 255, 255)) : 0;
			Body(c, Tex(String.Format("CY%s%s%d", who[m.who], way[m.dir], m.tic / 6 % 4)), x, y, m.dir == 4, 0xffffffff, over, 1);
		}
		for (int i = 0; i < g.bots.Size(); i++) if (g.bots[i].kind != CYBot.BOT_Mine) One(c, g, g.bots[i], f, sx, sy, Comes(g, g.bots[i], f));
		// him
		if (g.mode != CYGame.CY_Over && (g.mode != CYGame.CY_Dead || g.modeTic < 24)) Hero(c, g, f, sx, sy);
		for (int i = 0; i < g.bolts.Size(); i++)
		{
			let b = g.bolts[i];
			double x = Mid(b.ox, b.x, f) * FINE + sx, y = Mid(b.oy, b.y, f) * FINE + sy;
			Color h = Turn(b.hue + g.clock);
			double ax = cos(b.turn), ay = sin(b.turn), most = max(abs(ax), abs(ay));
			for (int k = -3; k <= 3; k++) Box(c, x + ax / most * k + 0.5, y + ay / most * k + 0.5, 1, 1, h);
		}
		for (int i = 0; i < g.bits.Size(); i++) if (g.bits[i].kind != CYBit.BIT_Skull && g.bits[i].kind != CYBit.BIT_Corpse && g.bits[i].kind != CYBit.BIT_Ghost) Bit(c, g.bits[i], f, sx, sy);
		// the cross
		if (g.mouse && g.mode != CYGame.CY_Title && g.mode != CYGame.CY_Over)
		{
			double px, py;
			[px, py] = DoomPlayer.TwinPeek();
			double s = CVar.FindCVar("glean_cyber_mouse").GetFloat() * 0.6;
			double ax = clamp(g.aimX + px * s, CYGame.X0, CYGame.X1), ay = clamp(g.aimY + py * s, CYGame.Y0, CYGame.Y1);
			RGPaint.At(c, "CYAIM", floor(ax * FINE) + 0.5, floor(ay * FINE) + 0.5, 0, 1, false, g.fires ? Hue(g.clock / 2) : 0xffffffff);
		}
	}
	private static void Hero(Canvas c, CYGame g, double f, double sx, double sy)
	{
		double x = Mid(g.ox, g.x, f) * FINE + sx, y = Mid(g.oy, g.y, f) * FINE + sy, come = g.waveTic >= CYGame.READY ? 1 : (g.waveTic + f - CYGame.HIS) / (CYGame.READY - CYGame.HIS);
		if (come < 0) return;
		if (g.waveTic > CYGame.READY && g.safe > 0 && g.safe < 180 && g.clock / 2 % 2 && g.mode == CYGame.CY_Play) return;
		// what way he looks, and which foot is in front
		double ax = cos(g.face), ay = sin(g.face);
		String way = abs(ax) > 0.55 ? "E" : ay > 0 ? "S" : "N";
		bool flip = way == "E" && ax < 0;
		static const int feet[] = { 1, 0, 2, 0 };
		String n = String.Format("%s%d", way, g.walks && g.mode == CYGame.CY_Play ? feet[g.stepTic / 3 % 4] : 0);
		TextureID t = Tex("CYR" .. n), v = Tex("CYV" .. n);
		if (come < 1) { for (int i = 0; i < 4; i++) { Streak(c, t, x, y, flip, 1, i, 11 * (1 - come), 0xffffffff, 0); Streak(c, v, x, y, flip, 1, i, 11 * (1 - come), Glass(g.clock / 3), 0); } return; }
		if (g.mode == CYGame.CY_Dead) { Color over = Turn(g.modeTic); Body(c, t, x, y, flip, 0xffffffff, over, 1); Body(c, v, x, y, flip, 0xffffffff, over, 1); return; }
		// a line of light around him: in all that crowd one has to see him
		double k = 0.5 + 0.5 * sin((g.clock + f) * 14);
		Color rim = Color(255, int(10 + 14 * k), int(34 + 40 * k), int(90 + 80 * k));
		for (int i = 0; i < 4; i++) Body(c, t, x + (i == 0 ? -1 : i == 1 ? 1 : 0), y + (i == 2 ? -1 : i == 3 ? 1 : 0), flip, 0xffffffff, rim, 1);
		// the gun: behind him when he turns his back
		double gx = floor(x) + 0.5 + ax * 3, gy = floor(y) + 2.5 + ay * 2, most = max(abs(ax), abs(ay));
		bool back = way == "N";
		for (int p = 0; p < 2; p++)
		{
			if (p == (back ? 1 : 0)) { Body(c, t, x, y, flip, 0xffffffff, 0, 1); Body(c, v, x, y, flip, Glass(g.clock / 3), 0, 1); }
			else for (int q = 0; q < 5; q++) Box(c, gx + ax / most * q, gy + ay / most * q, 1, 1, q == 4 && g.fires && g.hot > 2 ? 0xffffff80 : q < 2 ? 0xff707484 : 0xffe0e4f0);
		}
	}
	private static void One(Canvas c, CYGame g, CYBot o, double f, double sx, double sy, double come)
	{
		if (o.dead) return;
		double x = Mid(o.ox, o.x, f) * FINE + sx, y = Mid(o.oy, o.y, f) * FINE + sy;
		Color over = o.flash > 1 ? Color(200, 255, 255, 255) : Color(0, 0, 0, 0);
		TextureID t;
		bool flip;
		if (come < 0) return;
		int way = o.seed % 5 == 0 ? 1 : 0;
		switch (o.kind)
		{
		case CYBot.BOT_Imp: [t, flip] = Turned("TROO", String.Format("%c", 65 + o.step % 4), atan2(g.y - o.y, g.x - o.x)); Body(c, t, x, y, flip, 0xffffffff, o.flash > 1 ? over : Color(58, 255, 150, 70), come, Size(o.kind), way); return;
		case CYBot.BOT_Pinky: [t, flip] = Turned("SARG", o.left > 0 ? String.Format("%c", 65 + o.step / 2 % 4) : o.wait < 16 ? "E" : "A", o.left > 0 ? atan2(o.vy, o.vx) : atan2(g.y - o.y, g.x - o.x)); Body(c, t, x + (o.left == 0 && o.wait < 16 ? random[PaneUi](-1, 1) : 0), y, flip, 0xffffffff, o.left == 0 && o.wait < 16 && g.clock / 2 % 2 ? Color(130, 255, 255, 255) : over, come, Size(o.kind), way); return;
		case CYBot.BOT_Soul: [t, flip] = Turned("SKUL", o.tic / 4 % 2 ? "A" : "B", atan2(o.vy, o.vx)); Body(c, t, x, y, flip, 0xffffffff, over, come, Size(o.kind), way); return;
		case CYBot.BOT_Prog: over = o.tic / 2 % 2 ? Color(170, 255, 40, 255) : Color(170, 40, 255, 255); break;
		}
		String n;
		[n, flip] = CYGame.Picture(o);
		// the grunts flash as they march
		if (o.kind == CYBot.BOT_Grunt && g.waveTic > CYGame.READY && g.beatTic > g.beat - 1) over = Color(70, 255, 255, 160);
		Body(c, Tex(n), x, y, flip, 0xffffffff, over, come, 1, way);
		if (o.kind == CYBot.BOT_Brain && o.prey && o.prey.held > 0)
		{
			// what it does to them
			for (int k = 0; k < 4; k++)
			{
				double ax = x, ay = y - 5, bx = o.prey.x * FINE + sx, by = o.prey.y * FINE + sy - 2;
				Color tint = k == 3 ? 0xffffffff : k % 2 ? 0xffff40ff : 0xff40ffff;
				for (int i = 1; i <= 5; i++) { double q = i / 5., nx = Mid(x, bx, q) + (i < 5 ? random[PaneUi](-3, 3) : 0), ny = Mid(y - 5, by, q) + (i < 5 ? random[PaneUi](-3, 3) : 0); c.DrawThickLine(ax, ay, nx, ny, 1, tint); ax = nx; ay = ny; }
			}
		}
	}
	private static void Bit(Canvas c, CYBit b, double f, double sx, double sy)
	{
		double x = Mid(b.ox, b.x, f) * FINE + sx, y = Mid(b.oy, b.y, f) * FINE + sy, left = 1 - (b.tic + f) / (b.life + 1.);
		switch (b.kind)
		{
		case CYBit.BIT_Dot: { double s = b.size * left > 2.6 ? 2 : 1; Box(c, x - s / 2, y - s / 2, s, s, left < 0.35 && b.tic % 2 ? By(b.tint, 0.5) : b.tint); break; }
		case CYBit.BIT_Streak:
		{
			Streak(c, Tex(b.pic), x, y, b.flip, 1, b.look, (b.tic + f) * 0.62 * b.size, 0xffffffff, 0);
			break;
		}
		case CYBit.BIT_Ring: { double s = (14 + b.tic * 9 + f * 9) * b.size * 0.55 * FINE; for (int i = 0; i < 24; i++) { double a = i * 15 + b.tic * 7; Box(c, x + cos(a) * s, y + sin(a) * s, 1, 1, left < 0.4 ? By(b.tint, 0.6) : b.tint); } break; }
		case CYBit.BIT_Score: RGPaint.At(c, String.Format("CYN%d", b.look / 1000), x, y, 0, 1, false, Turn(b.tic / 2)); break;
		case CYBit.BIT_Skull: if (left > 0.3 || b.tic % 4 < 2) RGPaint.At(c, "CYDEAD", x, y, 0, 1, false, b.tic / 5 % 2 ? 0xffffffff : 0xffff70a0); break;
		case CYBit.BIT_Ghost: { let t = Tex(b.pic); if (t.IsValid()) { Vector2 z = TexMan.GetScaledSize(t); c.DrawTexture(t, false, floor(x - z.x / 2), floor(y - z.y / 2), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_FlipX, b.flip, DTA_ColorOverlay, Color(255, b.tint.r, b.tint.g, b.tint.b), DTA_Alpha, left * 0.55); } break; }
		case CYBit.BIT_Corpse:
		{
			static const String imp[] = { "TROOI0", "TROOJ0", "TROOK0", "TROOL0", "TROOM0" };
			static const String dog[] = { "SARGI0", "SARGJ0", "SARGK0", "SARGL0", "SARGM0", "SARGN0" };
			double s = Size(b.look ? CYBot.BOT_Pinky : CYBot.BOT_Imp);
			let t = Tex(b.look ? dog[min(5, b.tic / 3)] : imp[min(4, b.tic / 3)]);
			if (!t.IsValid() || left < 0.35 && b.tic % 3 == 0) break;
			Vector2 z = TexMan.GetScaledSize(t);
			z.x = floor(z.x * s + 0.5); z.y = floor(z.y * s + 0.5);
			c.DrawTexture(t, false, floor(x - z.x / 2), floor(y - z.y), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Alpha, min(1, left * 2.5), DTA_ColorOverlay, b.tic < 3 ? Color(220, 255, 255, 255) : Color(0, 0, 0, 0));
			break;
		}
		}
	}
	private static void Hud(Canvas c, CYGame g, double f)
	{
		String s = String.Format("%d", g.score);
		Font n = Font.GetFont("arcadefont");
		RGPaint.Say(c, s, 44, 2, 1, Turn(g.clock / 4), -1);
		int x = 44 + (n ? n.StringWidth(s) : 60) + 8;
		for (int i = 0; i < min(8, g.lives); i++) { Body(c, Tex("CYRH"), x + i * 11, 5, false, 0xffffffff, 0, 1); Body(c, Tex("CYVH"), x + i * 11, 5, false, Glass(g.clock / 6 + i), 0, 1); }
		RGPaint.Say(c, String.Format("%d", g.wave), 132, 231, 1, Turn(g.clock / 4), 1);
		RGPaint.Say(c, "WAVE", 142, 231, 1, Third(g.clock / 4), -1);
	}
	// the whole cast goes round the edge, one behind the other
	private static void Parade(Canvas c, CYGame g, double f)
	{
		static const String who[] = { "CYG", "CYM", "CYT", "CYR", "CYD", "CYH", "CYK", "TROO", "CYB", "CYE", "SARG" };
		double w = 270, h = 216, all = 2 * (w + h), t = g.modeTic + f;
		int n = 33;
		for (int i = 0; i < n; i++)
		{
			double p = (i * all / n + t * 0.9) % all, x, y;
			int way;
			if (p < w) { x = p; y = 0; way = 0; } else if (p < w + h) { x = w; y = p - w; way = 1; } else if (p < 2 * w + h) { x = 2 * w + h - p; y = h; way = 2; } else { x = 0; y = all - p; way = 3; }
			String s = who[i % 11];
			TextureID pic;
			bool flip = way == 2;
			double size = 1;
			if (s == "CYR") { static const int feet[] = { 1, 0, 2, 0 }; String n = String.Format("%s%d", way == 1 ? "S" : way == 3 ? "N" : "E", feet[int(t) / 5 % 4]); pic = Tex("CYR" .. n); Body(c, Tex("CYV" .. n), x + 11, y + 12, flip, Glass(g.clock / 6), 0, 1); }
			else if (s.Left(2) == "CY") pic = Tex(String.Format("%s%s%d", s, way == 1 ? "S" : way == 3 ? "N" : "E", int(t) / 5 % 4));
			else { size = 0.28; [pic, flip] = Turned(s, String.Format("%c", 65 + int(t) / 5 % 4), way * 90); }
			Body(c, pic, x + 11, y + 12, flip, 0xffffffff, 0, 1, size);
		}
	}
	// the name for a while, and then a look at how it goes
	const CARD = 340;
	const ROUND = 800;
	private static void Title(Canvas c, CYGame g, double f)
	{
		int t = g.modeTic % ROUND;
		if (t >= CARD)
		{
			RGPaint.Say(c, "CYBERTRON 2099", WIDE / 2, 2, 1, Turn(g.clock / 4));
			if (g.clock / 14 % 3) RGPaint.Say(c, "PRESS FIRE", WIDE / 2, 231, 1, 0xffffffff);
			return;
		}
		c.Clear(0, 0, WIDE, HIGH, 0xff000000);
		Parade(c, g, f);
		// fill and edge, each at its own pace; now and then only the edge is left
		int k = g.clock / 5;
		if (k % 7 < 5) RGPaint.At(c, "CYNAMEF", WIDE / 2, 56, 0, 1, false, Turn(k * 3 + 1));
		RGPaint.At(c, "CYNAMEE", WIDE / 2, 56, 0, 1, false, Turn(k * 5 + 4));
		RGPaint.At(c, "CYYEAR", WIDE / 2, 92);
		RGPaint.Say(c, "SAVE THE LAST FAMILY", WIDE / 2, 120, 1, g.clock / 22 % 4 ? 0xffff9020 : 0xffffffff);
		if (g.clock / 14 % 3) RGPaint.Say(c, "PRESS FIRE", WIDE / 2, 145, 1, 0xffffffff);
		RGPaint.Say(c, String.Format("HI %d", g.hi), WIDE / 2, 168, 1, Turn(g.clock / 6));
		RGPaint.Say(c, String.Format("START AT WAVE %d", g.from + 1), WIDE / 2, 190, 1, g.from ? 0xff40e8ff : 0xff6070ff);
		for (int i = 0; i < 4; i++) { Box(c, WIDE / 2 - 76 + i, 193 - i, 1, i * 2 + 1, 0xffffe040); Box(c, WIDE / 2 + 76 - i, 193 - i, 1, i * 2 + 1, 0xffffe040); }
	}
}
