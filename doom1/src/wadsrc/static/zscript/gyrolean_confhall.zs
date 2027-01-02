// CONFRONT, the second stage: the base. Here one doesn't see him from the side but from behind, and looks past him into the corridor.
// Room after room: what holds the wall has to go, the wall goes with it, and he walks through.
// X: to the side, 0 is the middle. h: how high over the floor. z: how far away, 0 is where he stands and 1 the wall.

class RGHallThing play
{
	enum EKind { HT_Gun, HT_Core, HT_Man, HT_Ball, HT_Roll, HT_Shot, HT_Tag, HT_Head }		// Head: who sits behind the window of the last wall
	int kind, who, tic, wait, flash, letter;
	double x, h, z, ox, oh, oz, vx, vh, vz, hp, full;
	bool dead, shut;
}

class RGHall play
{
	const NEAR = 332;			// his floor on the screen
	const SKYLINE = 120;
	const SIDE = 176;			// so far he gets
	const HALF = 208;			// so far away is the wall at the side
	const ROOF = 300;
	const ROOMS = 6;
	RGGame g;
	const THERE = 62;			// so long it takes until one can see it all
	int room, tic, goes, held, blown, light, phase, lift;		// goes: he is on his way into the next one
	double x, h, ox, oh, vh, deep, odeep;	// deep: how far he has come, in rooms
	bool air, low, won;
	int step, dir;
	Array<RGHallThing> things, ruins;		// ruins: where something was in the last wall
	static RGHall Make(RGGame game)
	{
		let a = new("RGHall");
		a.g = game;
		game.camX = game.camY = game.ocamX = game.ocamY = 0;
		a.Fill();
		return a;
	}
	clearscope static double Scale(double z) { return 1 / (1 + max(z, -0.7)); }
	clearscope bool Last() const { return room == ROOMS - 1; }
	clearscope double S(double z) const { return Last() ? 1 / (1 + max(z, -0.7) * 0.35) : Scale(z); }
	clearscope double AtX(double x, double z) const { return 256 + x * S(z); }
	clearscope double AtY(double h, double z) const { return SKYLINE + (NEAR - SKYLINE - h) * S(z); }
	clearscope double Far() const { return 7270 + (room + deep) * 480; }
	// he is there again
	void Stand()
	{
		x = ox = 0; h = oh = 0; vh = 0;
		air = low = false;
		Tell();
		g.ox = g.x; g.oy = g.y;
		g.ground = true;
		for (int i = things.Size() - 1; i >= 0; i--) if (things[i].kind == RGHallThing.HT_Ball || things[i].kind == RGHallThing.HT_Roll) things.Delete(i);
	}
	private void Tell() { g.x = 256 + x; g.y = NEAR - h; }
	private RGHallThing Add(int kind, double px, double ph, double pz, double hp = 1)
	{
		let t = new("RGHallThing");
		t.kind = kind;
		t.x = t.ox = px; t.h = t.oh = ph; t.z = t.oz = pz;
		t.hp = t.full = hp;
		t.tic = random[RG](0, 40);
		things.Push(t);
		return t;
	}
	private void Gun(double px, double ph, int who = 0) { let t = Add(RGHallThing.HT_Gun, px, ph, 1, Last() ? 11 : 8); t.who = who; }
	private void Core(double px, double ph, double hp = 14) { Add(RGHallThing.HT_Core, px, ph, 1, hp); }
	private void Fill()
	{
		things.Clear();
		tic = held = blown = phase = lift = 0;
		ruins.Clear();
		switch (room)
		{
		case 0: Core(0, 70); break;
		case 1: Core(120, 90); Gun(-120, 90); break;
		case 2: Core(-120, 70); Core(120, 70); Gun(0, 200); break;
		case 3: Core(0, 190); Gun(-130, 120); Gun(130, 120); break;
		case 4: Core(-130, 190); Core(130, 190); Core(0, 60); Gun(-60, 130); Gun(60, 130); break;
		case 5: Core(-112, 84, 12); Core(0, 84, 12); Core(112, 84, 12); Core(0, 178, 12); Gun(-112, 178); Gun(112, 178); break;
		}
	}
	void To(int n) { room = min(n, ROOMS - 1); Fill(); }		// (for trying it out)
	private int Count(int kind) const
	{
		int n = 0;
		for (int i = 0; i < things.Size(); i++) if (things[i].kind == kind && !things[i].dead) n++;
		return n;
	}
	void Tick()
	{
		if (light < THERE) { light++; Stand(); if (light == THERE) g.safe = 30; return; }
		tic++;
		ox = x; oh = h; odeep = deep;
		if (g.warnTic > 0) g.warnTic = 0;
		if (goes) Walks();
		else if (won) Ends();
		else
		{
			if (g.dead) { g.Dying(); if (!g.dead) ox = x; }
			else Him();
			if (!blown && !Last()) Comes();
			Do_();
			if (Last())
			{
				if (!phase && !Count(RGHallThing.HT_Core) && !Count(RGHallThing.HT_Gun)) { phase = 1; tic = 0; }
				if (phase == 1 && tic == 40) { phase = 2; let b = Add(RGHallThing.HT_Head, 0, 304, 0.97, 40); b.tic = 0; g.Ring("glean/rgroar", 0.9, 0.8); }
				else if (phase == 2 && tic > 41 && !Count(RGHallThing.HT_Head)) Blow();
			}
			else if (!blown && !Count(RGHallThing.HT_Core)) Blow();
			if (blown && ++blown > 46 && !g.dead && !air) { goes = 1; g.safe = 9999; }
		}
		g.Bits();
		g.shake = g.shake > 0.3 ? g.shake * 0.86 : 0;
	}
	private void Him()
	{
		if (g.safe > 0 && g.safe < 9000) g.safe--;
		if (g.barrier > 0 && --g.barrier == 0) g.Ring("glean/rgoff", 0.7);
		if (g.wait > 0) g.wait--;
		if (g.kick > 0) g.kick--;
		if (g.jumpNew) g.jumpAsked = 5; else if (g.jumpAsked > 0) g.jumpAsked--;
		low = !air && g.iy > 0;
		double v = low ? 0 : g.ix * 4.9;
		double side = Last() ? 196 : SIDE;
		x = clamp(x + v, -side, side);
		if (g.ix) dir = g.ix;
		step = v && !air ? step + 1 : 0;
		if (g.jumpAsked && !air)
		{
			vh = 10.6;
			air = true; low = false;
			g.jumpAsked = 0;
			g.Ring("glean/rgjump", 0.5, frandom[RG](0.96, 1.04));
		}
		if (air)
		{
			h += vh;
			vh -= 0.78;
			if (h <= 0) { h = 0; air = false; g.Ring("glean/rgland", 0.3); }
			g.roll += 34 * (dir ? dir : 1);
		}
		Tell();
		// forward, as long as they stand there: it burns
		if (g.iy < 0 && !blown && !Last() && !air && clock_() % 6 == 0 && held++ > 3) { g.Spark(256 + x, NEAR - 20); g.Ring("glean/rgzap", 0.35); }
		if (g.iy >= 0) held = 0;
		if (!g.fire || g.wait > (g.fireNew ? 2 : 0)) return;
		static const int waits[] = { 6, 11, 4, 13, 12 };
		static const Sound rings[] = { "glean/rgrifle", "glean/rgspread", "glean/rgmachine", "glean/rglaser", "glean/rgflame" };
		g.wait = max(2, int(waits[g.gun] * (g.rapid ? 0.66 : 1)));
		g.kick = 3;
		g.Ring(rings[g.gun], g.gun == RGGame.GUN_Machine ? 0.55 : 0.65, frandom[RG](0.97, 1.03));
		int n = g.gun == RGGame.GUN_Spread ? 2 : 0;
		for (int i = -n; i <= n; i++)
		{
			let s = Add(RGHallThing.HT_Shot, x + 6, h + (low ? 22 : 58), 0.06);
			s.who = g.gun;
			s.tic = 0;
			s.vz = g.gun == RGGame.GUN_Flame ? 0.055 : g.gun == RGGame.GUN_Laser ? 0.13 : 0.085;
			// while he runs, it goes off to that side; and always up to where the holes are
			s.vx = (g.ix * (low ? 0 : 1) * 96 + i * 54) * s.vz;
			s.vh = low ? 0 : air ? 60 * s.vz : g.iy < 0 ? 132 * s.vz : 26 * s.vz;
			s.hp = g.gun == RGGame.GUN_Flame ? 2.5 : g.gun == RGGame.GUN_Machine ? 1.25 : 1;
		}
	}
	private int clock_() const { return g.clock; }
	// who comes in at the back
	private void Comes()
	{
		int most = min(3, 1 + room / 2);
		if (tic > 30 && tic % (70 - room * 4) == 20 && Count(RGHallThing.HT_Man) < most)
		{
			int side = random[RG](0, 1) ? 1 : -1;
			let m = Add(RGHallThing.HT_Man, side * 190, 0, 0.94);
			m.vx = -side * frandom[RG](2.6, 3.6);
			// now and then a red one, and he carries something; and deeper in there are some of Doom's
			m.who = tic % 560 > 480 ? 1 : room > 1 && random[RG](0, 2) == 0 ? 2 : 0;
			static const int what[] = { RGGame.TAG_S, RGGame.TAG_R, RGGame.TAG_M, RGGame.TAG_L, RGGame.TAG_F, RGGame.TAG_S };
			m.letter = what[room];
			m.wait = random[RG](20, 50);
			m.tic = 0;
		}
		if (room > 0 && tic % (200 - room * 14) == 110)
		{
			let r = Add(RGHallThing.HT_Roll, random[RG](0, 2) * 120 - 120, 0, 0.95, 5);
			r.vz = -0.0135 - room * 0.0008;
			r.tic = 0;
			g.Ring("glean/rgroll", 0.6);
		}
	}
	private void Throw(RGHallThing t, double fast, int look, double off = 0)
	{
		double tics = t.z / fast;
		let b = Add(RGHallThing.HT_Ball, t.x, t.h + (t.kind == RGHallThing.HT_Man ? 40 : 0), t.z - 0.03);
		b.who = look;
		b.tic = 0;
		b.vz = -fast;
		b.vx = (clamp(x + off, -SIDE, SIDE) - t.x) / tics;
		b.vh = (34 - b.h) / tics;			// at his chest: who lies down is under it
	}
	private bool Hits(RGHallThing t, double wide) const
	{
		if (g.safe || g.dead || t.z > 0.05 || t.z < -0.10 || abs(t.x - x) > wide + 11) return false;
		double bottom = h, top = h + (air ? 34 : low ? 20 : 62);
		if (t.kind == RGHallThing.HT_Roll) return h < 26;
		return t.h > bottom - 4 && t.h < top;
	}
	private void Do_()
	{
		for (int i = things.Size() - 1; i >= 0; i--)
		{
			let t = things[i];
			if (t.dead) { things.Delete(i); continue; }
			t.ox = t.x; t.oh = t.h; t.oz = t.z;
			t.tic++;
			if (t.flash > 0) t.flash--;
			switch (t.kind)
			{
			case RGHallThing.HT_Gun:
			{
				int every = 92 - room * 6, n = (t.tic + i * 31) % every;
				if (tic > 40 && !blown && (n == 30 || room > 2 && n == 40)) { Throw(t, 0.021, 1); g.Ring("glean/rgcannon", 0.45, 1.1); }
				break;
			}
			case RGHallThing.HT_Core:
				if (t.who)			// the last one: a lid over it, and while it is open it spits in all directions
				{
					int shutFor = Count(RGHallThing.HT_Gun) ? 90 : 50;
					if (++t.wait > (t.shut ? shutFor : 84)) { t.shut = !t.shut; t.wait = 0; g.Ring("glean/rghatch", 0.7, t.shut ? 0.6 : 0.75); }
					if (!t.shut && t.wait % 30 == 18 && !blown) { for (int k = -2; k <= 2; k++) Throw(t, 0.018, 0, k * 84); g.Ring("glean/rgspit", 0.8, 0.7); }
				}
				break;
			case RGHallThing.HT_Head:
			{
				// along the window and back, the faster the less is left of him
				double quick = t.hp < t.full * 0.5 ? 2.6 : 1.9;
				t.vx += quick;
				t.x = sin(t.vx) * 118;
				int every = t.hp < t.full * 0.5 ? 30 : 42;
				if (t.tic % every == every - 1)
				{
					let b = Add(RGHallThing.HT_Ball, t.x, t.h - 20, 0.92);
					b.who = 9; b.tic = 0;
					double n = 62;
					b.vz = -0.92 / n; b.vx = (clamp(x + random[RG](-50, 50), -196, 196) - t.x) / n; b.vh = (34 - b.h) / n;
					g.Ring("glean/rgspit", 0.8, 0.8);
				}
				if (t.tic % 110 == 80) { for (int k = -1; k <= 1; k++) Throw(t, 0.02, 1, k * 70); g.Ring("glean/rgcannon", 0.5, 0.8); }
				break;
			}
			case RGHallThing.HT_Man:
				if (t.wait > -16)			// he runs, he stops, he shoots, he runs on
				{
					if (t.wait-- > 0) t.x += t.vx;
					else if (t.wait == -8) { Throw(t, t.who == 2 ? 0.019 : 0.024, t.who == 2 ? 2 : 0); g.Ring(t.who == 2 ? "glean/rgspit" : "glean/rgenemy", 0.5); }
				}
				else { t.x += t.vx; if (t.tic > 120) t.wait = -99; else if (abs(t.x) < 120 && random[RG](0, 40) == 0) t.wait = 0; }
				if (abs(t.x) > 200) { things.Delete(i); continue; }
				break;
			case RGHallThing.HT_Ball:
				t.x += t.vx; t.h += t.vh; t.z += t.vz;
				if (Hits(t, t.who == 9 ? 16 : 7)) { t.dead = true; if (!g.barrier) Die(); }
				if (t.z < -0.3) { things.Delete(i); continue; }
				break;
			case RGHallThing.HT_Roll:
				t.z += t.vz;
				if (Hits(t, 44)) { if (g.barrier) t.dead = true; else Die(); }
				if (t.z < -0.35) { things.Delete(i); continue; }
				break;
			case RGHallThing.HT_Tag:
				if (t.z > 0) t.z = max(0, t.z - 0.03);
				t.vh -= 0.55;
				t.h = max(0, t.h + t.vh);
				if (t.z < 0.02 && abs(t.x - x) < 26 && !g.dead) { g.Take(t.letter); t.dead = true; }
				if (t.tic > 420) t.dead = true;
				break;
			case RGHallThing.HT_Shot:
				if (Shot_(t, i)) { things.Delete(i); continue; }
				break;
			}
		}
	}
	private bool Shot_(RGHallThing t, int me)
	{
		t.x += t.vx; t.h += t.vh; t.z += t.vz;
		for (int k = 0; k < things.Size(); k++)
		{
			let o = things[k];
			if (o == t || o.dead || o.kind > RGHallThing.HT_Roll && o.kind != RGHallThing.HT_Head || o.kind == RGHallThing.HT_Ball && o.who != 9) continue;
			if (o.z < min(t.oz, t.z) - 0.05 || o.z > max(t.oz, t.z) + 0.05) continue;
			// (one aims by where it is on the glass, so they are a little bigger than they look)
			double w = o.kind == RGHallThing.HT_Man ? 24 : o.kind == RGHallThing.HT_Roll ? 46 : o.who && o.kind == RGHallThing.HT_Core ? 62 : 44;
			double mid = o.kind == RGHallThing.HT_Man ? 34 : o.kind == RGHallThing.HT_Roll ? 16 : o.h, tall = o.kind == RGHallThing.HT_Man ? 66 : o.kind == RGHallThing.HT_Roll ? 40 : 74;
			if (o.kind == RGHallThing.HT_Ball) { w = 26; tall = 60; }
			if (Last() && o.kind != RGHallThing.HT_Ball) { w = o.kind == RGHallThing.HT_Head ? 46 : 36; tall = 30; }
			if (abs(t.x - o.x) > w || abs(t.h - mid) > tall) continue;
			double px = AtX(t.x, o.z), py = AtY(t.h, o.z);
			if (o.shut) { g.Spark(px, py); if (g.clock % 2 == 0) g.Ring("glean/rgclink", 0.4); return true; }
			o.hp -= t.hp;
			o.flash = 3;
			if (o.hp > 0) { g.Spark(px, py); if (g.clock % 2 == 0) g.Ring("glean/rgthud", 0.4, frandom[RG](0.94, 1.06)); return t.who != RGGame.GUN_Laser; }
			Kill(o);
			return t.who != RGGame.GUN_Laser;
		}
		if (Last() && t.z > 0.92)			// up along the wall
		{
			t.z = 0.95;
			if (t.vz > 0) t.vx *= 0.45;			// (they stay together)
			t.vz = 0; t.vh = 12;
			if (t.h < 420 && abs(t.x) < 290) return false;
			return true;
		}
		if (t.z < 1) return false;
		if (!blown) { let p = g.Put(RGFx.FX_Pop, AtX(t.x, 1), AtY(t.h, 1), 0, 0, 7, 0.35, 0xffffffff); }
		return true;
	}
	private void Kill(RGHallThing o)
	{
		o.dead = true;
		double px = AtX(o.x, o.z), py = AtY(o.h, o.z);
		switch (o.kind)
		{
		case RGHallThing.HT_Man:
			g.Points(o.who ? 200 : 100, px, py - 50);
			g.Ring(o.who == 2 ? "glean/rgcrunch" : "glean/rgpop", 0.6, frandom[RG](0.92, 1.08));
			g.Boom(px, py - 16, 0.35);
			for (int i = 0; i < 7; i++) g.Put(RGFx.FX_Bit, px, py - 16, frandom[RG](-3, 3), frandom[RG](-4, 0), 16, 2, o.who == 2 ? 0xffb01008 : o.who ? 0xffff4030 : 0xff6068f0);
			if (o.who == 1) { let t = Add(RGHallThing.HT_Tag, clamp(o.x, -150, 150), 20, o.z); t.vh = 7; t.letter = o.letter; t.tic = 0; }
			break;
		case RGHallThing.HT_Ball:
			g.Points(50, px, py);
			g.Boom(px, py, 0.5);
			g.Ring("glean/rgpop", 0.5, 0.8);
			break;
		case RGHallThing.HT_Head:
			g.Points(10000, px, py - 20);
			g.Chain(px, py, 40, 16, 3, 1.2);
			g.Ring("glean/rgcrunch", 1, 0.7);
			for (int i = 0; i < 40; i++) g.Put(RGFx.FX_Bit, px, py, frandom[RG](-6, 6), frandom[RG](-7, 1), 50, random[RG](2, 5), i % 3 ? 0xff2040e0 : 0xffb01008);
			break;
		case RGHallThing.HT_Roll:
			g.Points(150, px, py - 20);
			g.Chain(px, py - 10, 20, 3, 3, 0.6);
			g.Ring("glean/rgboom", 0.6, 1.2);
			break;
		default:
			if (Last()) ruins.Push(o);
			g.Points(o.who ? 10000 : o.kind == RGHallThing.HT_Core ? 1000 : 500, px, py - 20);
			g.Chain(px, py, 14, 6, 3, 0.7);
			g.Ring("glean/rgboom", 0.9, o.kind == RGHallThing.HT_Core ? 0.9 : 1.15);
			g.Scrap(px, py, 10);
			g.shake = max(g.shake, 4);
			break;
		}
	}
	private void Die()
	{
		if (g.dead) return;
		Tell();
		g.dir = dir < 0 ? -1 : 1;
		g.Die();
		g.ground = true;
		h = 0;
	}
	// nothing holds the wall any more
	private void Blow()
	{
		blown = 1;
		for (int i = things.Size() - 1; i >= 0; i--)
		{
			let t = things[i];
			if (t.kind == RGHallThing.HT_Man || t.kind == RGHallThing.HT_Gun) Kill(t);
			else if (t.kind != RGHallThing.HT_Tag) t.dead = true;
		}
		if (!Last()) for (int i = 0; i < 4; i++) g.Chain(256 + (i % 2 ? 54 : -54), SKYLINE + (i / 2 ? 66 : -16), 26, 7, 3, 1.0);
		g.Ring("glean/rgbig", 1, 0.9);
		g.shake = 7;
		if (room < ROOMS - 1) return;
		won = true;
		g.safe = 99999;
		tic = 0;
		if (g.mode == RGGame.ST_Play) S_ChangeMusic("", 0, false, true);
		g.tune = "";
	}
	private void Walks()
	{
		goes++;
		g.ground = true;
		air = low = false;
		h = 0;
		x *= 0.9;
		step++;
		deep = clamp((goes - 10) / 46., 0, 1);
		if (goes % 9 == 0) g.Ring("glean/rgland", 0.25, 0.9);
		Tell();
		if (room == ROOMS - 2 && goes > 36) g.fadeTic = min(12, goes - 36);		// (the next one is another place)
		if (goes < 58) return;
		room++;
		if (Last()) { light = 30; g.fadeTic = 0; step = 0; x = ox = 0; }
		deep = odeep = 0;
		goes = 0;
		step = 0;
		g.safe = 30;
		Fill();
	}
	// it's done: it all goes dark, a fanfare, and he takes the lift
	private void Ends()
	{
		Do_();
		g.kick = 0;
		if (air) { h = max(0, h + vh); vh -= 0.78; if (h <= 0) air = false; Tell(); }
		if (tic < 66 && tic % 6 == 0) { g.Boom(256 + frandom[RG](-130, 130), frandom[RG](-20, 200), frandom[RG](0.6, 1.3)); g.shake = max(g.shake, 3); if (tic % 18 == 0) g.Ring("glean/rgbig", 0.8, frandom[RG](0.85, 1.15)); }
		if (tic == 76) { if (g.mode == RGGame.ST_Play) g.Song_("rgfan"); g.cleared = true; if (g.unhurt) { g.bonus = 5000; g.Points(5000, 256 + x, NEAR - 70); } }
		if (tic < 112) return;
		low = false;
		if (!lift)
		{
			dir = -1;
			x = max(-222, x - 4.6);
			step++;
			if (x <= -222) { lift = 1; step = 0; dir = 1; g.Ring("glean/rghatch", 0.6, 1.2); }
		}
		else if (++lift > 12)
		{
			h += 3.6;
			if (lift % 10 == 0) g.Ring("glean/rgroll", 0.25, 1.4);
		}
		Tell();
		if (h < 650) return;			// (he is gone at 480. The rest is for nothing to happen)
		if (g.mode == RGGame.ST_Demo) { g.Title(); return; }
		g.Card(2);
	}
	// it plays with itself
	void Bot(bool sure)
	{
		g.ix = g.iy = 0;
		g.fire = true;
		g.fireNew = g.jumpNew = false;
		RGHallThing best;
		double near = 1e9;
		for (int i = 0; i < things.Size(); i++)
		{
			let t = things[i];
			if (t.dead) continue;
			if (t.kind == RGHallThing.HT_Roll && t.z < 0.16 && t.z > 0 && abs(t.x - x) < 66 && !air) g.jumpNew = true;
			if (t.kind == RGHallThing.HT_Ball && t.z < 0.14 && t.z > 0 && abs(t.x - x) < 26 && !air) g.iy = 1;
			if (t.kind > RGHallThing.HT_Man && t.kind != RGHallThing.HT_Tag && t.kind != RGHallThing.HT_Head) continue;
			double d = abs(t.x - x) + (t.kind == RGHallThing.HT_Man ? 60 : t.kind == RGHallThing.HT_Tag ? -80 : t.shut ? 200 : 0);
			if (d < near) { near = d; best = t; }
		}
		if (!best || g.iy) return;
		if (abs(best.x - x) > 9) g.ix = best.x > x ? 1 : -1;
		else if (best.h > 120) g.iy = -1;
	}
}

class RGHallPaint ui
{
	const FL = 48;				// the window one looks through
	const FR = 464;
	const FT = 84;
	const FB = 424;
	static double Mid(double a, double b, double f) { return a + (b - a) * f; }
	static double On(double v) { return floor(v / 2 + 0.5) * 2; }
	static void All(Canvas c, RGGame g, RGHall a, double f, double cx, double cy)
	{
		c.Clear(0, 0, 512, 480, 0xff000000);
		if (a.Last())
		{
			Wall(c, g, a, cx, cy);
			if (a.won && a.tic > 30) { c.Dim(0xff000000, 0.45, 0, 52, 512, 285); }
			Lift(c, a, f, cx, cy, false);
			Things(c, g, a, f, 0, cx, cy);
			Lift(c, a, f, cx, cy, true);
			if (a.light < RGHall.THERE) c.Dim(0xff000000, a.light < 36 ? 1. : a.light < 42 ? 0.84 : a.light < 49 ? 0.6 : a.light < 55 ? 0.36 : 0.16, 0, 46, 512, 434);
			return;
		}
		double d = Mid(a.odeep, a.deep, f);
		bool next = a.room < RGHall.ROOMS - 2;
		if (a.blown && next) Room(c, g, a, a.room + 1, 1 - d, false, cx, cy);
		Room(c, g, a, a.room, -d, a.blown > 6, cx, cy);
		Things(c, g, a, f, d, cx, cy);
		// at first there is only the frame, and then it gets light in there: in steps
		int k = a.light;
		if (k < 32) RGPaint.Dot_(c, FL, FT, FR - FL, FB - FT, 0xff000000);
		else if (k < RGHall.THERE) c.Dim(0xff000000, k < 40 ? 0.84 : k < 48 ? 0.62 : k < 55 ? 0.38 : 0.16, FL, FT, FR - FL, FB - FT);
		RGPaint.Dot_(c, 0, 0, 512, 52, 0xff000000);
		// the frame: rock, as thick as the base lies under it
		RGPaint.Tile(c, "RGROKA", 0, 52, 512, FT - 52, 0, 0); RGPaint.Tile(c, "RGROKA", 0, FB, 512, 480 - FB, 0, FB - 52);
		RGPaint.Tile(c, "RGROKA", 0, FT, FL, FB - FT, 0, FT - 52); RGPaint.Tile(c, "RGROKA", FR, FT, 512 - FR, FB - FT, FR, FT - 52);
		c.DrawLineFrame(0xff000000, FL - 2, FT - 2, FR - FL + 4, FB - FT + 4, 2);
		if (k < 26)
		{
			// down the left, along the bottom, up the right, and back along the top
			double q = clamp(k / 6., 0, 1); RGPaint.Dot_(c, 0, 52 + 428 * q, FL, 430, 0xff000000);
			q = clamp((k - 6) / 7., 0, 1); RGPaint.Dot_(c, max(FL, 512 * q), FB, 512, 60, 0xff000000);
			q = clamp((k - 13) / 6., 0, 1); if (q < 1) RGPaint.Dot_(c, FR, 52, 60, FB - 52 - (FB - 52) * q, 0xff000000);
			q = clamp((k - 19) / 7., 0, 1); if (q < 1) RGPaint.Dot_(c, FL, 52, (FR - FL) * (1 - q), FT - 52, 0xff000000);
		}
		if (a.won && a.tic > 150) c.Dim(0xff000000, min(1, (a.tic - 150) / 30.), 0, 0, 512, 480);
	}
	// the last wall. It fills everything: two rows of what has to go, and over them a window
	private static void Wall(Canvas c, RGGame g, RGHall a, double cx, double cy)
	{
		int t = g.clock;
		double foot = a.AtY(0, 1) - cy, mid = 256 - cx;
		bool dead = a.won && a.tic > 30;
		// the floor: boards, and a way of steel in the middle
		for (double y = foot; y < 480; y += 2) RGPaint.Dot_(c, 0, y, 512, 2, int((y - foot) * (y - foot) / 420 + (y - foot) / 9) % 2 ? 0xff7c1408 : 0xff540c04);
		for (double y = foot; y < 480; y += 2)
		{
			double k = (y - foot) / (480 - foot), w = Mid(74, 128, k);
			RGPaint.Dot_(c, mid - w, y, w * 2, 2, int(k * 9) % 2 ? 0xff707c94 : 0xff8490a8);
			for (int e = -1; e <= 1; e += 2) RGPaint.Dot_(c, mid + e * w - 6, y, 12, 2, int(y / 8) % 2 ? 0xfff8b800 : 0xff181820);
		}
		// pillars, and the body between them
		RGPaint.Tile(c, "RGPLTW", mid - 236, 46, 472, foot - 46, 0, 0, 0xff28343c);
		RGPaint.Tile(c, "RGPLTW", mid - 172, 46, 344, foot - 46, 0, 0, 0xff4c6858);
		for (int e = -1; e <= 1; e += 2)
		{
			RGPaint.Tile(c, "RGPLTW", mid + e * 176 - 16, 46, 32, foot - 46, 0, 0, 0xff98b0a0);
			RGPaint.Dot_(c, mid + e * 176 - 16, 46, 2, foot - 46, 0xffe8f8f0); RGPaint.Dot_(c, mid + e * 176 + 14, 46, 2, foot - 46, 0xff000000);
		}
		RGPaint.Tile(c, "RGPLTW", mid - 196, foot - 26, 392, 26, 0, 0, 0xff80988c); RGPaint.Dot_(c, mid - 196, foot - 28, 392, 2, 0xffe8f8f0); RGPaint.Dot_(c, mid - 196, foot - 2, 392, 2, 0xff000000);
		// lamps: somebody has too many of them
		for (int i = 0; i < 48; i++)
		{
			int k = (i * 7919 + (dead ? 0 : t / 14 * (i % 3 == 0 ? 3 : 1))) % 11;
			RGPaint.Dot_(c, mid - 142 + i % 24 * 12, 54 + i / 24 * 12, 10, 10, dead ? (k % 2 ? 0xff202428 : 0xff101214) : k < 3 ? 0xffd02818 : k < 5 ? 0xfff0f4ff : k < 7 ? 0xfff8b800 : 0xff303840);
		}
		// the window, and what is behind it: nothing. Yet
		double wy = a.AtY(352, 1) - cy, wh = 92;
		RGPaint.Dot_(c, mid - 146, wy - 4, 292, wh + 8, 0xffe0ecf8); RGPaint.Dot_(c, mid - 142, wy, 284, wh, 0xff000000);
		if (a.phase && !dead) for (int i = 0; i < 5; i++) RGPaint.Dot_(c, mid - 142, wy + (t * 3 + i * 23) % int(wh), 284, 2, 0xff300408);
		// where the rows are
		for (int r = 0; r < 2; r++)
		{
			double y = a.AtY(r ? 178 : 84, 1) - cy;
			RGPaint.Dot_(c, mid - 146, y - 34, 292, 68, 0xff000000);
			RGPaint.Tile(c, "RGDEKB", mid - 146, y + 32, 292, 8);
			for (int e = -1; e <= 1; e += 2) { RGPaint.Tile(c, "RGPLTW", mid + e * 42 - 14, y - 30, 28, 60, e * 9, 0, 0xff88a090); RGPaint.Dot_(c, mid + e * 42 - 14, y - 2, 28, 4, t / 9 % 4 == r * 2 + (e > 0) && !dead ? 0xffff3020 : 0xff401010); }
		}
		for (int i = 0; i < a.ruins.Size(); i++)
		{
			let o = a.ruins[i];
			double x = a.AtX(o.x, 1) - cx, y = a.AtY(o.h, 1) - cy;
			for (int k = 0; k < 26; k++) { double q = k * 137.5, l = 8 + k * 53 % 24; RGPaint.Dot_(c, x + cos(q) * l, y + sin(q) * l, 2 + k % 3 * 2, 2 + k % 2 * 2, k % 3 == 0 ? 0xffc8d4e0 : k % 3 == 1 ? 0xff586470 : 0xff282e38); }
			if (t / 3 % 7 == i % 7 && !dead) RGPaint.Dot_(c, x + sin(t * 91) * 14, y + cos(t * 57) * 14, 4, 4, 0xffffe080);
		}
	}
	// a pole at each side, and on the left one what he leaves with
	private static void Lift(Canvas c, RGHall a, double f, double cx, double cy, bool front)
	{
		if (!front)
		{
			for (int e = -1; e <= 1; e += 2) { RGPaint.Dot_(c, 256 + e * 222 - 4 - cx, 46, 8, 434, 0xff68783c); RGPaint.Dot_(c, 256 + e * 222 - 4 - cx, 46, 2, 434, 0xffc0d070); }
			return;
		}
		double y = RGHall.NEAR - (a.lift ? Mid(a.oh, a.h, f) : 0) - cy;
		RGPaint.Dot_(c, 256 - 222 - 26 - cx, y + 2, 52, 8, 0xff000000); RGPaint.Dot_(c, 256 - 222 - 24 - cx, y + 2, 48, 2, 0xfff8fcff); RGPaint.Dot_(c, 256 - 222 - 24 - cx, y + 4, 48, 4, 0xffd04830);
	}
	// one room of it, from so far away on. Lines and bands, and every band a step
	private static void Room(Canvas c, RGGame g, RGHall a, int n, double z0, bool open, double cx, double cy)
	{
		static const Color floors[] = { 0xff0c3c78, 0xff10488c, 0xff701c10, 0xff842414, 0xff0c5038, 0xff106044 };
		static const Color walls[] = { 0xff585c68, 0xff6c7080, 0xff464a56, 0xff5a5e6c };
		int k = n / 2 % 3 * 2;
		double horizon = RGHall.SKYLINE - cy, near = RGHall.NEAR - cy, mid = 256 - cx, s1 = RGHall.Scale(z0 + 1), s0 = z0 <= 0 ? 1.7 : RGHall.Scale(z0);		// (the one he is in goes on behind you)
		double bl = mid - RGHall.HALF * s1, br = mid + RGHall.HALF * s1, bt = RGPaint.On(horizon + (near - horizon - RGHall.ROOF) * s1), bb = RGPaint.On(horizon + (near - horizon) * s1);
		// floor and roof
		for (double y = bb; y < min(double(FB), horizon + (near - horizon) * s0); y += 2)
		{
			double s = (y + 1 - horizon) / (near - horizon), z = 1 / s - 1 - z0, w = RGHall.HALF * s;
			RGPaint.Dot_(c, mid - w, y, w * 2, 2, floors[k + int(floor(z * 4 + 40)) % 2]);
		}
		for (double y = bt - 2; y >= max(double(FT), horizon + (near - horizon - RGHall.ROOF) * s0); y -= 2)
		{
			double s = (horizon - y - 1) / (RGHall.ROOF - near + horizon), z = 1 / s - 1 - z0, w = RGHall.HALF * s;
			double q = z * 6 - floor(z * 6);
			RGPaint.Dot_(c, mid - w, y, w * 2, 2, 0xff000000);
			if (q < 0.3) for (int i = -2; i <= 2; i++) RGPaint.Dot_(c, mid + (i * 76 - (i ? 26 : 34)) * s, y, (i ? 52 : 68) * s, 2, i ? 0xff6c7488 : 0xffffffff);
		}
		// the sides
		for (int side = -1; side <= 1; side += 2) for (double w = bl; w > max(double(FL) - 2, mid - RGHall.HALF * s0); w -= 2)
		{
			double s = (mid - w + 1) / RGHall.HALF, z = 1 / s - 1 - z0;
			double t = horizon + (near - horizon - RGHall.ROOF) * s, b = horizon + (near - horizon) * s, px = side < 0 ? w - 2 : 2 * mid - w;
			int band = int(floor(z * 4 + 40)) % 4;
			double q = z * 4 - floor(z * 4);
			RGPaint.Dot_(c, px, t, 2, b - t, q < 0.07 ? 0xff181820 : walls[band & 1]);
			RGPaint.Dot_(c, px, Mid(t, b, 0.26), 2, 2, 0xffb0b8c8);
			RGPaint.Dot_(c, px, Mid(t, b, 0.72), 2, b - Mid(t, b, 0.72), q < 0.07 ? 0xff101018 : walls[2 + (band & 1)]);
			RGPaint.Dot_(c, px, Mid(t, b, 0.72), 2, 2, 0xff20242c);
		}
		c.DrawThickLine(bl, bb, mid - RGHall.HALF * s0, horizon + (near - horizon) * s0, 2, 0xffffffff); c.DrawThickLine(br, bb, mid + RGHall.HALF * s0, horizon + (near - horizon) * s0, 2, 0xffffffff);
		c.DrawThickLine(bl, bt, mid - RGHall.HALF * s0, horizon + (near - horizon - RGHall.ROOF) * s0, 2, 0xffc0c8d8); c.DrawThickLine(br, bt, mid + RGHall.HALF * s0, horizon + (near - horizon - RGHall.ROOF) * s0, 2, 0xffc0c8d8);
		Back(c, g, a, n, open, bl, bt, br, bb, s1);
		// what burns across the floor, as long as they hold the wall
		if (n == a.room && !a.blown) for (int i = 0; i < 2; i++)
		{
			double s = RGHall.Scale(0.22 + i * 0.16), y = horizon + (near - horizon - 8) * s, w = RGHall.HALF * s, px = mid - w, py = y;
			for (double q = mid - w + 10; q <= mid + w; q += 10) { double v = y + random[PaneUi](-4, 4); c.DrawThickLine(px, py, q, v, 2, random[PaneUi](0, 2) ? 0xffc0f8ff : 0xff40a0ff); px = q; py = v; }
			for (int e = -1; e <= 1; e += 2) { RGPaint.Dot_(c, mid + e * w - 8, y - 8, 16, 18, 0xffd0d4e0); RGPaint.Dot_(c, mid + e * w - 8, y + 4, 16, 6, 0xff606878); }
		}
	}
	private static void Back(Canvas c, RGGame g, RGHall a, int n, bool open, double l, double t, double r, double b, double s)
	{
		static const Color plates[] = { 0xffc84030, 0xffc84030, 0xffd8a030, 0xffd8a030, 0xff9060c0, 0xffb02838 };
		if (open)
		{
			// a hole, and what is left of the wall round it
			double w = r - l, h = b - t, e = 0.12;
			if (n == RGHall.ROOMS - 2) RGPaint.Dot_(c, l, t, w, h, 0xff000000);		// (behind it: dark)
			RGPaint.Tile(c, "RGPLTW", l, t, w, h * e, 0, 0, plates[n]); RGPaint.Tile(c, "RGPLTW", l, b - h * 0.05, w, h * 0.05, 0, 0, plates[n]);
			RGPaint.Tile(c, "RGPLTW", l, t, w * e, h, 0, 0, plates[n]); RGPaint.Tile(c, "RGPLTW", r - w * e, t, w * e, h, 0, 0, plates[n]);
			for (int i = 0; i < 26; i++)
			{
				double k = 4 + i * 37 % 5 * 3 * s, q = i / 26.;
				RGPaint.Dot_(c, l + w * (e + (1 - 2 * e) * q), t + h * e, w / 32, k, 0xff303848); RGPaint.Dot_(c, l + w * e, t + h * (e + 0.82 * q), k, h / 30, 0xff303848); RGPaint.Dot_(c, r - w * e - k, t + h * (e + 0.82 * q), k, h / 30, 0xff303848);
			}
			return;
		}
		RGPaint.Tile(c, "RGPLTW", l, t, r - l, b - t, 0, 0, plates[n]);
		c.DrawLineFrame(0xff000000, int(l), int(t), int(r - l), int(b - t), 2);
		// a door, that isn't for him
		double w = 92 * s, h = 140 * s, x = (l + r) / 2;
		RGPaint.Dot_(c, x - w / 2 - 4, b - h - 4, w + 8, h + 4, 0xff000000);
		RGPaint.Dot_(c, x - w / 2, b - h, w, h, 0xff701810);
		RGPaint.Dot_(c, x - w / 2, b - h, w, 2, 0xffffc060); RGPaint.Dot_(c, x - w / 2, b - h, 2, h, 0xffffc060); RGPaint.Dot_(c, x + w / 2 - 2, b - h, 2, h, 0xffffc060);
		RGPaint.Dot_(c, x - 1, b - h, 2, h, 0xff000000);
	}
	private static void Things(Canvas c, RGGame g, RGHall a, double f, double d, double cx, double cy)
	{
		// the far ones first
		int ids[64], n = 0;
		for (int i = 0; i < a.things.Size() && n < 64; i++)
		{
			if (a.things[i].dead) continue;
			int k = n++;
			while (k > 0 && a.things[ids[k - 1]].z < a.things[i].z) { ids[k] = ids[k - 1]; k--; }
			ids[k] = i;
		}
		bool him = false;
		for (int i = 0; i < n; i++)
		{
			let t = a.things[ids[i]];
			if (!him && t.z < 0) { Him(c, g, a, f, cx, cy); him = true; }
			double z = Mid(t.oz, t.z, f) - d, s = a.S(z), x = a.AtX(Mid(t.ox, t.x, f), z) - cx, h = Mid(t.oh, t.h, f), y = a.AtY(h, z) - cy, floor_ = a.AtY(0, z) - cy;
			Color white = t.flash > 1 ? Color(200, 255, 255, 255) : Color(0, 0, 0, 0);
			switch (t.kind)
			{
			case RGHallThing.HT_Gun:
			{
				RGPaint.Dot_(c, x - 20, y - 18, 40, 36, 0xff000000);
				RGPaint.At(c, "RGT2", x, y, 0, a.Last() ? 1.1 : 0.75, false, 0xffffffff, white);
				RGPaint.Dot_(c, x - 4, y - 2, 8, 8, 0xff000000);
				if (t.tic % 20 < 10) RGPaint.Dot_(c, x - 2, y, 4, 4, 0xffff4030);
				break;
			}
			case RGHallThing.HT_Core:
				if (t.who)
				{
					RGPaint.At(c, String.Format("RGEYE%d", t.shut ? max(0, 3 - t.wait / 3) : min(3, t.wait / 3)), x, y, 0, 1.15, false, 0xffffffff, white);
					break;
				}
				RGPaint.Dot_(c, x - 24, y - 24, 48, 48, 0xff000000);
				RGPaint.At(c, String.Format("RGNODE%d", t.tic / 8 % 3), x, y, 0, a.Last() ? 1 : 0.85, false, a.Last() && g.clock / 9 % 3 == 0 ? 0xff805860 : 0xffffffff, white);
				break;
			case RGHallThing.HT_Head:
			{
				bool spits = t.tic % (t.hp < t.full * 0.5 ? 30 : 42) > (t.hp < t.full * 0.5 ? 20 : 32);
				RGPaint.Stand(c, spits ? "HEADC1" : "HEADA1", x, y + 38 + sin(g.clock * 7) * 3, false, 0xffffffff, white, 1.1);
				break;
			}
			case RGHallThing.HT_Man:
				if (t.who == 2) RGPaint.Stand(c, t.wait <= 0 && t.wait > -16 ? "TROOG1" : String.Format("TROO%c3%c7", 65 + t.tic / 3 % 4, 65 + t.tic / 3 % 4), x, floor_, t.vx > 0, 0xffffffff, white, 0.62);
				else Man_(c, t.wait <= 0 && t.wait > -16 ? (t.who ? "RGTRBA3" : "RGTRAA3") : String.Format(t.who ? "RGTRBR%d" : "RGTRAR%d", t.tic / 3 % 6), x, floor_, t.vx < 0, 0.62, white);
				break;
			case RGHallThing.HT_Ball:
				if (t.who == 9)
				{
					double r = (10 + 9 * s) * (1 + 0.1 * sin(g.clock * 40));
					for (int q = 0; q < 20; q++) { double w = q * 18 + g.clock * 9; RGPaint.Dot_(c, x + cos(w) * r - 2, y + sin(w) * r - 2, 5, 5, q % 5 == 0 ? 0xffffffff : q % 2 ? 0xff4060ff : 0xff90c0ff); }
					break;
				}
				RGPaint.At(c, String.Format("RGORB%c%d", 65 + t.who, t.tic / 3 % 4), x, y, 0, 0.5 + 0.9 * s); break;
			case RGHallThing.HT_Roll:
			{
				double w = 92 * s, e = 30 * s;
				RGPaint.Dot_(c, x - w / 2, floor_ - e, w, e, 0xff000000);
				for (int q = 0; q < 5; q++) RGPaint.Dot_(c, x - w / 2 + 2, floor_ - e + 2 + q * (e - 4) / 5, w - 4, (e - 4) / 5, (q + t.tic / 2) % 5 < 2 ? 0xfff0b030 : q < 2 ? 0xffa0a8b8 : 0xff505868);
				for (int q = -1; q <= 1; q += 2) RGPaint.Dot_(c, x + q * (w / 2 + 2) - 3 * s, floor_ - e * 0.8, 6 * s, e * 0.6, 0xffd8dce8);
				break;
			}
			case RGHallThing.HT_Tag: RGPaint.Tag(c, t.letter, x, floor_ - 12 - h * s, g.clock); break;
			case RGHallThing.HT_Shot:
			{
				static const String pic[] = { "RGSHOTR", "RGSHOTS", "RGSHOTM", "RGSHOTL", "RGSHOTF0" };
				RGPaint.At(c, pic[t.who], x, y, t.who == 2 || t.who == 3 ? -90 : 0, 0.5 + 0.9 * s);
				break;
			}
			}
		}
		RGHallPaint.Bits_(c, g, f, cx, cy);
		if (!him) Him(c, g, a, f, cx, cy);
	}
	private static void Bits_(Canvas c, RGGame g, double f, double cx, double cy) { RGPaint.Bits(c, g, f, cx, cy, false); RGPaint.Bits(c, g, f, cx, cy, true); }
	private static void Man_(Canvas c, String n, double x, double floor_, bool flip, double size, Color white) { RGPaint.Stand(c, n, x, floor_ + 3 * size, flip, 0xffffffff, white, size); }
	private static void Him(Canvas c, RGGame g, RGHall a, double f, double cx, double cy)
	{
		double x = 256 + Mid(a.ox, a.x, f) - cx, y = RGHall.NEAR - Mid(a.oh, a.h, f) - cy;
		if (g.dead) { RGPaint.Down(c, g, x, y); return; }
		if (g.safe > 0 && g.safe < 1000 && g.clock / 2 % 2 && g.barrier <= 0) return;
		Color white = 0;
		if (g.barrier > 0 && (g.barrier > 60 || g.barrier / 4 % 2))
		{
			static const Color glow[] = { 0x90ff3030, 0x90ffd030, 0x9040ff60, 0x9030c0ff, 0x90c050ff, 0x90ffffff };
			white = glow[g.clock / 2 % 6];
		}
		if (a.air) { RGPaint.At(c, "RGMB0", x, y - 24, floor(g.roll / 45) * 45, 1, a.dir < 0, 0xffffffff, white); return; }
		if (a.Last() && (a.step || a.lift) && a.won)			// to the lift, and up: from the side
		{
			RGPaint.Pic(c, a.lift ? "RGMS2" : String.Format("RGMR2%d", a.step / 3 % 6), x - 32, y - 59, 0xffffffff, a.dir < 0);
			return;
		}
		bool goes = a.goes;
		double s = goes ? 1 - 0.25 * min(1, a.deep * 1.4) * (1 - a.deep * 0.6) : 1;
		String n = goes ? String.Format("RGMKW%d", a.step / 4 % 4) : a.low ? "RGMKD" : a.step ? String.Format("RGMKR%d", a.step / 3 % 6) : "RGMKS";
		RGPaint.Stand(c, n, x, y + 3, a.step && !goes && a.dir < 0, 0xffffffff, white, 1);
		if (g.kick == 3 || g.kick == 2) RGPaint.At(c, "RGPOP0", x + 6, y - (a.low ? 34 : 62), g.clock * 40, 0.4);
	}
}
