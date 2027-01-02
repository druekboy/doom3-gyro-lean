// CONFRONT. The run and gun that stands in one of Dracea's machines: Doom's Marine, seen from the side, in somebody else's game. Who
// lives in there are the troopers; what has come through the crack with him are imps, demons and heads. Nobody counts bullets.
// A screen of 640 by 360 dots, at which Doom's own pictures keep their size. The stage is in glean/confront.txt (rg/level.py).

class RGLedge play
{
	double x0, x1, y;
	int thick;				// 0: solid ground. Or a board, so thick, and you can drop through
	int look;				// 0 earth, 1 steel, 2 rock, 3 what is in there
	int seg;				// a piece of the bridge, counted from 1
	bool wet, gone;
}

class RGWater play { double x0, x1, y; }
class RGDeco play { double x, y; int what; }
class RGPlan play { int kind; double at, y; int a, b, c, late; bool done; }		// what is still to come

class RGStop play { double x; int kind; bool done; }			// here it goes on when somebody is dead
class RGClimb play { double x, y; bool done; }					// here it goes up
class RGZone play { double x; int look; }
class RGStart play { double x, y; String name; }
class RGWall play { double x, y; int kind; uint8 gone[60]; bool dead; }
class RGGate play { double x, y; int kind, left, tic; bool open, on; }		// 0: shut until its eyes are out. 1: a ray, now and then. 2: a low one

class RGShot play
{
	double x, y, ox, oy, vx, vy, mx, my, harm, turn;
	int kind, tic;
}
class RGOrb play { double x, y, ox, oy, vx, vy, falls; int look, tic; }

class RGFoe play
{
	enum EKind { FOE_Runner, FOE_Sniper, FOE_Turret, FOE_Head, FOE_Box, FOE_Flyer, FOE_Gun, FOE_Core, FOE_Node, FOE_Rock, FOE_Tank, FOE_Soul, FOE_Sac, FOE_Lord, FOE_Heart }
	int kind, who, tic, phase, step, flash, aim, letter, shots;
	double x, y, ox, oy, vx, vy, hp, full, baseY;
	int dir, ledge, skip;
	bool dead, shut;
}

class RGTag play { double x, y, ox, oy, vx, vy; int letter, tic; bool rests; }

class RGFx play
{
	enum EKind { FX_Pop, FX_Boom, FX_Bit, FX_Body, FX_Corpse, FX_Score, FX_Drop, FX_Plank, FX_Smoke }
	int kind, tic, life, look, dir;
	double x, y, ox, oy, vx, vy, size, turn, spin;
	Color tint;
	bool rests;
}

class RGGame play
{
	const WIDE = 640;
	const HIGH = 360;
	const RUN = 4.7;
	const LEAP = -12.3;
	const FALLS = 0.76;
	const FASTEST = 12.5;
	enum EState { ST_Title, ST_Demo, ST_Play, ST_Over, ST_Ask, ST_Clear, ST_Card }
	enum EGun { GUN_Rifle, GUN_Spread, GUN_Machine, GUN_Laser, GUN_Flame }
	enum ETag { TAG_S, TAG_M, TAG_L, TAG_F, TAG_R, TAG_B }

	int mode, stateTic, clock;
	Array<RGLedge> ledges;
	Array<RGWater> waters;
	Array<RGDeco> decos;
	Array<RGPlan> plans;
	Array<RGStop> stops;
	Array<RGClimb> climbs;
	Array<RGZone> zones;
	Array<RGStart> starts;
	Array<RGWall> walls;
	Array<RGGate> gates;
	Array<RGShot> shots;
	Array<RGOrb> orbs;
	Array<RGFoe> foes;
	Array<RGTag> tags;
	Array<RGFx> fx;

	// him
	double x, y, ox, oy, vx, vy;
	int dir, aim, ledge, skip, air, stepTic;		// aim: degrees from where he looks. Up is less
	bool ground, ball, prone, swims, ducks, dead;
	double roll;
	int deadTic, safe, barrier, wait, jumpAsked, kick, still;
	int gun, rapid, lives, score, nextLife, hi;
	// what he is told
	int ix, iy;
	bool fire, fireNew, fireWas, jumpNew, jumpWas, downWas;

	double camX, camY, ocamX, ocamY, shake;
	// the bridge
	int segs, segGone;
	double segFront;
	// the wall
	bool bossOn, bossDead, flees;
	int boss, bossTic, endTic, guns;
	int steerWas, demos, botTo;
	bool botBack, cleared, unhurt;
	int goTic, warnTic, fadeTic, toZone, bonus;
	int clears, whiteTic, zone, zoneTic, from;
	double whole, goal;
	String tune;

	static RGGame Make()
	{
		let g = new("RGGame");
		g.hi = max(20000, CVar.FindCVar("glean_confront_hi").GetInt());
		g.Title();
		return g;
	}
	void Title()
	{
		mode = ST_Title;
		stateTic = 0;
		Build();
		camX = ocamX = 260;
		Song_("rgtitle", false);
	}
	void Song_(String what, bool loops = true)
	{
		if (tune == what) return;
		tune = what;
		static const String songs[] = { "rgzone1", "rgzone2", "rgzone3", "rgzone4", "rgzone5", "rgboss", "rgflee", "rgtitle", "rgover", "rgwin", "rgfan" };
		static const int places[] = { 0, 10, 17, 23, 29, 37, 41, 43, 46, 48, 51 };		// (rg/music.py says where)
		for (int i = 0; i < 11; i++) if (songs[i] == what) S_ChangeMusic("music/confront.mod", places[i], true, true);
	}
	void Theme()
	{
		if (mode != ST_Play) return;
		if (bossOn && !bossDead) { Song_("rgboss"); return; }
		if (cleared) return;
		static const String song[] = { "rgzone1", "rgzone2", "rgzone3", "rgzone4", "rgzone5" };
		if (zone >= 0) Song_(song[zone]);
	}
	void Ring(Sound what, double loud = 1, double high = 1)
	{
		if (mode == ST_Demo) return;
		S_StartSound(what, CHAN_AUTO, CHANF_UI | CHANF_OVERLAP, loud, ATTN_NONE, high);
	}

	// ---- the stage
	void Build()
	{
		ledges.Clear(); waters.Clear(); decos.Clear(); plans.Clear(); shots.Clear(); orbs.Clear(); foes.Clear(); tags.Clear(); fx.Clear();
		stops.Clear(); climbs.Clear(); zones.Clear(); starts.Clear(); walls.Clear(); gates.Clear();
		segs = segGone = 0;
		segFront = 0;
		bossOn = bossDead = flees = false;
		boss = bossTic = endTic = guns = 0;
		zone = -1;
		camX = camY = ocamX = ocamY = shake = 0;
		int lump = Wads.CheckNumForFullName("glean/confront.txt");
		if (lump < 0) return;
		Array<String> lines;
		Wads.ReadLump(lump).Split(lines, "\n", TOK_SKIPEMPTY);
		for (int i = 0; i < lines.Size(); i++)
		{
			Array<String> w;
			lines[i].Split(w, " ", TOK_SKIPEMPTY);
			if (w.Size() < 2) continue;
			double v[6];
			for (int k = 0; k < 6; k++) v[k] = k + 1 < w.Size() ? w[k + 1].ToDouble() : 0;
			String t = w[0];
			if (t == "L") AddLedge(v[0], v[1], v[2], int(v[3]), int(v[4]));
			else if (t == "W")
			{
				let a = new("RGWater");
				a.x0 = v[0]; a.x1 = v[1]; a.y = v[2];
				waters.Push(a);
				AddLedge(v[0], v[1], v[2] + 30, 0, 0).wet = true;
			}
			else if (t == "B") for (double a = v[0]; a < v[1]; a += 64) AddLedge(a, min(a + 64, v[1]), v[2], 16, 1).seg = ++segs;
			else if (t == "K")
			{
				let k = new("RGStop");
				k.x = v[0]; k.kind = int(v[1]);
				stops.Push(k);
				if (k.kind > 2) continue;
				let a = new("RGWall");
				a.x = k.x + 400; a.y = v[2]; a.kind = k.kind;
				walls.Push(a);
			}
			else if (t == "V") { let k = new("RGClimb"); k.x = v[0]; k.y = v[1]; climbs.Push(k); }
			else if (t == "Z") { let k = new("RGZone"); k.x = v[0]; k.look = int(v[1]); zones.Push(k); }
			else if (t == "N")
			{
				let k = new("RGStart");
				k.x = v[0]; k.y = v[1];
				for (int q = 4; q < w.Size(); q++) k.name = k.name .. (q > 4 ? " " : "") .. w[q];
				starts.Push(k);
			}
			else if (t == "G") { let k = new("RGGate"); k.x = v[0]; k.y = v[1]; k.kind = int(v[2]); k.tic = int(v[3]); gates.Push(k); }
			else if (t == "X") { goal = v[0]; whole = v[1]; }
			else if (t == "D")
			{
				let d = new("RGDeco");
				d.x = v[0]; d.y = v[1]; d.what = int(v[2]);
				decos.Push(d);
			}
			else
			{
				let p = new("RGPlan");
				p.kind = t.ByteAt(0);
				p.at = v[0]; p.y = v[1]; p.a = int(v[2]); p.b = int(v[3]); p.c = int(v[4]);
				plans.Push(p);
				if (p.kind == 0x45) gates[p.a].left++;
			}
		}
	}
	private RGLedge AddLedge(double x0, double x1, double ly, int thick, int look)
	{
		let l = new("RGLedge");
		l.x0 = x0; l.x1 = x1; l.y = ly; l.thick = thick; l.look = look;
		ledges.Push(l);
		return l;
	}
	// what is under somebody's feet on the way from a to b
	int Under(double px, double a, double b, int but = -1, double edge = 5) const
	{
		int best = -1;
		double by = 1e9;
		for (int i = 0; i < ledges.Size(); i++)
		{
			let l = ledges[i];
			if (i == but || l.gone || px < l.x0 - edge || px > l.x1 + edge || l.y < a - 0.01 || l.y > b || l.y >= by) continue;
			by = l.y;
			best = i;
		}
		return best;
	}
	clearscope double Gone() const { return camX - camY; }		// how far you are
	clearscope bool Seen(double px, double py, double rim = 0) const { return px > camX - rim && px < camX + WIDE + rim && py > camY - rim && py < camY + HIGH + rim; }

	void Start(bool demo, int where = 0)
	{
		Build();
		mode = demo ? ST_Demo : ST_Play;
		stateTic = 0;
		score = 0;
		nextLife = 20000;
		lives = 2;
		whiteTic = bonus = 0;
		Fresh(true);
		From_(starts[where].x, starts[where].y);
		zone = where;
		unhurt = true;
		tune = "";
		if (!demo) Card(where);
	}
	// black, which one it is, and on you go. Whatever he has he keeps
	void Card(int where)
	{
		toZone = where;
		mode = ST_Card;
		stateTic = 0;
		if (tune != "") S_ChangeMusic("", 0, false, true);
		tune = "";
	}
	void Skip_() { Enter(); }
	private void Enter()
	{
		shots.Clear(); orbs.Clear(); foes.Clear(); tags.Clear(); fx.Clear();
		bossOn = bossDead = cleared = false;
		boss = 0;
		goTic = warnTic = 0;
		shake = whiteTic = 0;
		zone = toZone;
		From_(starts[zone].x, starts[zone].y);
		vx = vy = 0;
		dir = 1; aim = 0;
		ball = prone = swims = ducks = ground = dead = false;
		ledge = skip = -1;
		// he stands there already
		int l = Under(x, camY + 60, camY + HIGH);
		if (l >= 0) { y = oy = ledges[l].y; ledge = l; ground = true; }
		safe = 60;
		unhurt = true;
		bonus = 0;
		mode = ST_Play;
		stateTic = 0;
		fadeTic = 12;
		Theme();
	}
	// (for trying it out) from there on
	void From_(double at, double high)
	{
		camX = ocamX = at;
		camY = ocamY = high;
		x = ox = at + 90;
		y = oy = high + 40;
		for (int i = 0; i < plans.Size(); i++)
		{
			let p = plans[i];
			if (p.kind == 0x52 || p.kind == 0x43 ? p.at < Gone() - 20 : p.at < at - 60) p.done = true;
		}
		for (int i = 0; i < climbs.Size(); i++) if (climbs[i].x < at || climbs[i].x == at && climbs[i].y >= high) climbs[i].done = true;
		for (int i = 0; i < walls.Size(); i++) if (walls[i].x < at) { walls[i].dead = true; for (int k = 0; k < 60; k++) walls[i].gone[k] = 1; }
		for (int i = 0; i < stops.Size(); i++) if (stops[i].x < at) stops[i].done = true;
		for (int i = 0; i < gates.Size(); i++) if (gates[i].x < at) gates[i].open = true;
	}
	private void Fresh(bool first)
	{
		dead = ball = prone = swims = ducks = ground = false;
		vx = vy = 0;
		dir = 1;
		aim = 0;
		ledge = skip = -1;
		gun = GUN_Rifle;
		rapid = barrier = wait = jumpAsked = kick = still = 0;
		safe = first ? 60 : 125;
		air = 9;
	}

	// ---- one tic
	void Tick(int ax, int ay, bool af, bool aj)
	{
		clock++;
		stateTic++;
		if (whiteTic > 0) whiteTic--;
		if (fadeTic > 0) fadeTic--;
		if (warnTic > 0) warnTic--;
		ocamX = camX; ocamY = camY;
		ox = x; oy = y;
		ix = ax; iy = ay;
		fireNew = af && !fireWas; jumpNew = aj && !jumpWas;
		fireWas = fire = af; jumpWas = aj;
		bool go = fireNew || jumpNew;
		switch (mode)
		{
		case ST_Title:
			if (ix && ix != steerWas) { from = (from + ix + starts.Size()) % starts.Size(); Ring("glean/rgcount", 0.5); stateTic = max(stateTic, 51); }
			steerWas = ix;
			if (go && stateTic > 12) { Start(false, from); return; }
			if (stateTic > 35 * 14) { Start(true, demos++ % starts.Size()); return; }
			break;
		case ST_Demo:
			if (go) { Title(); return; }
			Bot();
			World();
			if (stateTic > 35 * 32 || (dead && deadTic > 50)) Title();
			break;
		case ST_Play:
			World();
			break;
		case ST_Over:
			if (stateTic > 105 || go && stateTic > 24) { mode = ST_Ask; stateTic = 0; }
			break;
		case ST_Ask:
			if (go && stateTic > 8)
			{
				mode = ST_Play;
				score = 0; lives = 2;
				nextLife = 20000;
				Ring("glean/rgstart");
				tune = "";
				Theme();
				Back();
				return;
			}
			if (stateTic % 35 == 0) Ring("glean/rgcount", 0.7);
			if (stateTic >= 350) Title();
			break;
		case ST_Card:
			if (stateTic == 14) Ring("glean/rgstart", 0.8);
			if (stateTic >= (go && stateTic > 30 ? 30 : 84)) Enter();
			break;
		case ST_Clear:
			Bits();
			if (stateTic > 70 && (go || stateTic > 35 * 12)) Title();
			break;
		}
	}

	private void World()
	{
		if (flees) { ix = 1; iy = 0; }
		DoPlans();
		if (dead) Dying(); else Him();
		DoShots();
		DoFoes();
		DoOrbs();
		DoTags();
		Bits();
		Bridge();
		DoGates();
		if (bossOn) Boss_();
		if (flees) Flee();
		Camera();
		if (cleared) Leaves_();
		zoneTic++;
	}

	// ---- him
	private void Him()
	{
		if (safe > 0) safe--;
		if (barrier > 0 && --barrier == 0) Ring("glean/rgoff", 0.7);
		if (wait > 0) wait--;
		if (kick > 0) kick--;
		if (jumpNew) jumpAsked = 5; else if (jumpAsked > 0) jumpAsked--;
		if (ix) dir = ix;
		bool down = iy > 0, up = iy < 0;
		prone = ground && !swims && down && !ix;
		ducks = ground && swims && down && !ix;
		aim = up ? (ix ? -45 : -90) : (down && (ix || !ground)) ? (ix ? 45 : 90) : 0;
		vx = prone || ducks ? 0 : ix * (swims ? RUN * 0.6 : RUN);
		// down and jump: through the floor
		if (jumpAsked && ground && down && !ix)
		{
			if (ledges[ledge].thick && !swims) { skip = ledge; ground = false; vy = 2.5; air = 9; }
			jumpAsked = 0;
		}
		else if (jumpAsked && air < 4 && !ball)
		{
			vy = LEAP;
			ball = true;
			ground = prone = ducks = false;
			air = 9;
			jumpAsked = 0;
			skip = -1;
			Ring("glean/rgjump", 0.5, frandom[RG](0.96, 1.04));
			if (swims) Splash(x);
			swims = false;
		}
		x = clamp(x + vx, camX + 14, camX + WIDE - (cleared ? 4 : 14));
		for (int i = 0; i < walls.Size(); i++) if (!walls[i].dead && ox <= walls[i].x - 23) x = min(x, walls[i].x - 24);
		for (int i = 0; i < gates.Size(); i++)
		{
			let g = gates[i];
			if (g.kind || g.open || ox > g.x || x < g.x - 20) continue;
			x = g.x - 20;
			if (clock % 5 == 0) { Spark(g.x - 8, y - 26); Ring("glean/rgzap", 0.35); }
		}
		if (ground)
		{
			let l = ledges[ledge];
			if (l.gone || x < l.x0 - 5 || x > l.x1 + 5)
			{
				int other = Under(x, l.y - 2, l.y + 2);
				if (other >= 0) ledge = other;
				else { ground = false; air = 0; vy = 0; }
			}
			if (ground) y = ledges[ledge].y;
		}
		if (!ground)
		{
			air++;
			vy = min(vy + FALLS, FASTEST);
			double to = y + vy;
			int l = vy > 0 ? Under(x, y, to, skip) : -1;
			if (l >= 0)
			{
				y = ledges[l].y;
				bool hard = vy > 7;
				vy = 0;
				air = 0;
				ground = true;
				ball = false;
				ledge = l;
				skip = -1;
				swims = ledges[l].wet;
				if (swims) Splash(x);
				else if (hard) Ring("glean/rgland", 0.35, frandom[RG](0.95, 1.05));
			}
			else y = to;
		}
		if (ground) swims = ledges[ledge].wet;
		if (ball) roll += 34 * dir; else roll = 0;
		if (ground && ix) stepTic++; else if (!ix) stepTic = 0;
		still = ix || !ground ? 0 : still + 1;
		if (swims && ix && clock % 9 == 0) Put(RGFx.FX_Drop, x - 8 * dir, y - 30, -dir * 0.6, -1.5, 10, 2, 0xffa8e4f0);
		if (ducks && clock % 7 == 0) { let b = Put(RGFx.FX_Drop, x + frandom[RG](-5, 5), 322, 0, -0.7, 9, 2, 0xffc8f0f8); }
		if (fire && wait == 0 && !ducks) Shoot();
		else if (fireNew && wait <= 2 && !ducks) Shoot();
		if (y > camY + HIGH + 46) Die();
	}
	private void Splash(double at)
	{
		Ring("glean/rgsplash", 0.5, frandom[RG](0.94, 1.06));
		for (int i = 0; i < 9; i++) Put(RGFx.FX_Drop, at + frandom[RG](-12, 12), 320, frandom[RG](-2, 2), frandom[RG](-4.6, -1.5), 22, random[RG](2, 3), i % 3 ? 0xff4a9ab8 : 0xffc8f0f8);
	}
	// where the shot leaves the gun. The same numbers that draw him (RGPaint.Man)
	clearscope static double, double Muzzle(double px, double py, int d, int a, bool lies, bool rolls, bool wet)
	{
		if (rolls) return px + cos(a) * 14 * d, py - 24 + sin(a) * 14;
		if (lies) return px + 39 * d, py - 7;
		double t, mx, my;
		[t, mx, my] = Pose(a);
		double cx = cos(t) * 9 + sin(t) * 12, cy = sin(t) * 9 - cos(t) * 12;
		return px + d * (cx + mx + cos(a) * 29 - sin(a) * 2), py - 23 + cy + my + sin(a) * 29 + cos(a) * 2;
	}
	// how far he leans, and where his arms go with it
	clearscope static double, double, double Pose(int a)
	{
		if (a == -90) return -7, 2, -3;
		if (a == -45) return -9, 3, -2;
		if (a == 45) return 8, 1, 2;
		if (a == 90) return 13, 3, 2;
		return 0, 0, 0;
	}
	private void Shoot()
	{
		static const int waits[] = { 6, 11, 4, 13, 12 };
		static const Sound rings[] = { "glean/rgrifle", "glean/rgspread", "glean/rgmachine", "glean/rglaser", "glean/rgflame" };
		double quick = rapid ? 0.66 : 1;
		wait = max(2, int(waits[gun] * quick));
		kick = 3;
		double mx, my;
		[mx, my] = Muzzle(x, y, dir, aim, prone, ball, swims);
		double a = dir > 0 ? aim : 180 - aim;
		Ring(rings[gun], gun == GUN_Machine ? 0.55 : 0.65, frandom[RG](0.97, 1.03));
		switch (gun)
		{
		case GUN_Rifle: One(mx, my, a, 13, 0, 1); break;
		case GUN_Spread: for (int i = -2; i <= 2; i++) One(mx, my, a + i * 11, 11.5, 1, 1); break;
		case GUN_Machine: One(mx, my, a + frandom[RG](-1.5, 1.5), 15, 2, 1.25); break;
		case GUN_Laser: One(mx, my, a, 19, 3, 1.1); break;
		case GUN_Flame: One(mx, my, a, 6.4, 4, 2.5); break;
		}
	}
	private void One(double px, double py, double a, double fast, int kind, double harm)
	{
		let s = new("RGShot");
		s.x = s.ox = s.mx = px; s.y = s.oy = s.my = py;
		if (rapid) fast *= 1.12;
		s.vx = cos(a) * fast; s.vy = sin(a) * fast;
		s.kind = kind; s.harm = harm; s.turn = a;
		shots.Push(s);
	}
	// his own box: left, top, right, bottom
	double, double, double, double Body() const
	{
		if (ball) return x - 8, y - 33, x + 8, y - 16;
		if (prone) return x - 18, y - 12, x + 20, y - 1;
		if (swims) return x - 7, y - 42, x + 7, y - 28;
		return x - 7, y - 45, x + 7, y - 3;
	}
	private bool Hit(double l, double t, double r, double b) const
	{
		if (dead || safe || ducks || bossDead) return false;
		double a, c, d, e;
		[a, c, d, e] = Body();
		return l < d && r > a && t < e && b > c;
	}
	void Die()
	{
		if (dead) return;
		dead = true;
		deadTic = 0;
		vx = -2.6 * dir;
		vy = -8;
		ground = false;
		gun = GUN_Rifle;
		rapid = barrier = 0;
		unhurt = false;
		shake = 5;
		Ring("glean/rgdie");
		Pop(x, y - 26);
		for (int i = 0; i < 14; i++) Put(RGFx.FX_Bit, x, y - 26, frandom[RG](-4, 4), frandom[RG](-7, -1), 40, random[RG](2, 3), i % 3 ? 0xffb00c08 : 0xff6c0404);
	}
	private void Dying()
	{
		deadTic++;
		if (!ground)
		{
			vy = min(vy + FALLS, FASTEST);
			double to = y + vy;
			int l = vy > 0 ? Under(x, y, to) : -1;
			if (l >= 0) { y = ledges[l].y; ground = true; vx = 0; ledge = l; }
			else y = to;
			x = max(camX + 10, x + vx);
		}
		if (mode != ST_Play) return;
		if (deadTic < 62) return;
		if (lives == 0)
		{
			mode = ST_Over;
			stateTic = 0;
			if (score > hi) Best();
			Song_("rgover", false);
			return;
		}
		lives--;
		Back();
	}
	// he falls in from above, where there is something to stand on
	private void Back()
	{
		double at = clamp(x, camX + 60, camX + WIDE - 160), best = 1e9, found = camX + 120;
		for (double a = camX + 50; a < camX + WIDE - 130; a += 14)
		{
			int l = Under(a, camY + 70, camY + HIGH - 10, -1, -14);
			if (l < 0 || ledges[l].seg) continue;
			bool bad = false;
			for (int i = 0; i < gates.Size(); i++) if (!gates[i].open && abs(gates[i].x - a) < 50) bad = true;
			for (int i = 0; i < foes.Size(); i++) if (abs(foes[i].x - a) < 70 && abs(foes[i].y - ledges[l].y) < 70) bad = true;
			if (bad) continue;
			double far = abs(a - at) + (ledges[l].y > camY + 300 ? 60 : 0);
			if (far < best) { best = far; found = a; }
		}
		Fresh(false);
		orbs.Clear();
		x = ox = found;
		y = oy = camY - 10;
		// (only the floor there is for sure: he drops past the boards above it)
	}
	void Best()
	{
		hi = score;
		CVar.FindCVar("glean_confront_hi").SetInt(hi);
	}
	void Points(int n, double px, double py)
	{
		score += n;
		if (n >= 300)
		{
			let f = Put(RGFx.FX_Score, px, py, 0, -0.8, 32, 1, 0xffffffff);
			if (f) f.look = n;
		}
		if (score >= nextLife)
		{
			nextLife += 30000;
			lives++;
			Ring("glean/rglife");
		}
	}

	// ---- what comes
	private void DoPlans()
	{
		double at = Gone();
		for (int i = 0; i < plans.Size(); i++)
		{
			let p = plans[i];
			if (p.done) continue;
			int k = p.kind;
			if (k == 0x52)						// R: a wave. at, from which floor, who, how many, and from where
			{
				if (at < p.at) continue;
				int side = p.c < 0 ? -1 : 1;
				if (side < 0)
				{
					if (!p.late) { p.late = clock + 36; warnTic = 36; Ring("glean/rgwarn", 0.7); }
					if (clock < p.late || x < camX + 120) continue;
				}
				if ((stateTic + i * 5) % 19) continue;
				Runner(side > 0 ? camX + WIDE + 24 : camX - 24, p.y, -side, p.a);
				if (--p.b <= 0) p.done = true;
				continue;
			}
			if (k == 0x43)						// C: the one that flies by
			{
				if (at < p.at) continue;
				p.done = true;
				let f = AddFoe(RGFoe.FOE_Flyer, camX - 30, camY + p.y, 1);
				f.baseY = camY + p.y;
				f.letter = p.a;
				Ring("glean/rgfly", 0.5);
				continue;
			}
			if (k == 0x4f)						// O: stones, as long as you are near it
			{
				if (p.y < camY - 60 || p.y > camY + 300 || (clock + p.b) % p.a) continue;
				let f = AddFoe(RGFoe.FOE_Rock, p.at, camY - 24, 4);
				f.step = random[RG](0, 1);
				continue;
			}
			// the rest stands somewhere
			if (!Seen(p.at, p.y, k == 0x4d ? 76 : 40)) { if (p.at < camX - 60 && p.y > camY - 60) p.done = true; continue; }
			p.done = true;
			RGFoe f;
			if (k == 0x53) { f = AddFoe(RGFoe.FOE_Sniper, p.at, p.y, 1); f.who = p.a; f.tic = random[RG](0, 24); }
			else if (k == 0x54) f = AddFoe(RGFoe.FOE_Turret, p.at, p.y, 9);
			else if (k == 0x48) { f = AddFoe(RGFoe.FOE_Head, p.at, p.y, 11); f.tic = random[RG](0, 30); }
			else if (k == 0x45) { f = AddFoe(RGFoe.FOE_Node, p.at, p.y, 11); f.letter = p.a; f.tic = i * 23; }
			else if (k == 0x4d) { f = AddFoe(RGFoe.FOE_Tank, p.at, p.y, 30); f.who = p.a; }
			else if (k == 0x41) { f = AddFoe(RGFoe.FOE_Sac, p.at, p.y, 7); f.tic = random[RG](0, 60); }
			else if (k == 0x50) { f = AddFoe(RGFoe.FOE_Box, p.at, p.y, 4); f.letter = p.a; }
			if (f) { f.baseY = p.y; f.dir = -1; }
		}
	}
	private RGFoe AddFoe(int kind, double px, double py, double hp)
	{
		let f = new("RGFoe");
		f.kind = kind;
		f.x = f.ox = px; f.y = f.oy = py;
		f.hp = f.full = hp;
		f.ledge = f.skip = -1;
		foes.Push(f);
		return f;
	}
	private void Runner(double px, double py, int way, int who)
	{
		if (who == 3)
		{
			let q = AddFoe(RGFoe.FOE_Soul, px, py - random[RG](20, 120), 1);
			q.vx = way * 3.5;
			q.dir = way;
			return;
		}
		let f = AddFoe(RGFoe.FOE_Runner, px, py, 1);
		f.who = who;
		f.dir = way;
		f.vx = way * (who == 2 ? 4.4 : who == 1 ? 3.1 : 3.5) * frandom[RG](0.95, 1.05);
		f.step = random[RG](0, 20);
		int l = Under(px, py - 70, py + 70, -1, 90);
		if (l >= 0) { f.y = f.oy = ledges[l].y; f.ledge = l; }
	}
	// the middle of somebody, and how big
	static clearscope double, double, double, double Box(RGFoe f)
	{
		switch (f.kind)
		{
		case RGFoe.FOE_Runner: if (f.who == 2) return f.x, f.y - 24, 22, 23; return f.x, f.y - 26, 11, 25;
		case RGFoe.FOE_Sniper: if (f.who == 2) return f.x, f.y - 7, 24, 7; return f.x, f.y - 26, 11, 25;
		case RGFoe.FOE_Node: return f.x, f.y, 24, 24;
		case RGFoe.FOE_Rock: return f.x, f.y, 15, 15;
		case RGFoe.FOE_Tank: if (f.who == 9) return f.x, f.y - 56, 104, 54; return f.x, f.y - 29, 54, 28;
		case RGFoe.FOE_Soul: return f.x, f.y, 15, 14;
		case RGFoe.FOE_Sac: return f.x, f.y - 26, 20, 26;
		case RGFoe.FOE_Lord: return f.x, f.y - 62, 32, 58;
		case RGFoe.FOE_Heart: return f.x, f.y + 4, 50, 54;
		case RGFoe.FOE_Turret: return f.x, f.y, 20, 20;
		case RGFoe.FOE_Head: return f.x, f.y, 25, 25;
		case RGFoe.FOE_Box: return f.x, f.y, 18, 17;
		case RGFoe.FOE_Flyer: return f.x, f.y, 20, 12;
		case RGFoe.FOE_Gun: return f.x, f.y, 32, 32;
		}
		return f.x, f.y, 30, 30;
	}

	private void DoShots()
	{
		for (int i = shots.Size() - 1; i >= 0; i--)
		{
			let s = shots[i];
			s.ox = s.x; s.oy = s.y;
			s.tic++;
			s.mx += s.vx; s.my += s.vy;
			s.x = s.mx; s.y = s.my;
			if (s.kind == 4)			// like a corkscrew
			{
				double a = s.tic * 38, w = min(14, s.tic * 4.);
				s.x += cos(a) * w;
				s.y += sin(a) * w;
			}
			bool gone = !Seen(s.x, s.y, 14);
			if (!gone) for (int k = foes.Size() - 1; k >= 0; k--)
			{
				let f = foes[k];
				if (f.dead) continue;
				double fx_, fy_, rw, rh;
				[fx_, fy_, rw, rh] = Box(f);
				double rim = s.kind == 4 ? 9 : s.kind == 1 ? 5 : 3;
				if (!Crosses(s.ox, s.oy, s.x, s.y, fx_, fy_, rw + rim, rh + rim)) continue;
				if (!Seen(fx_, fy_, 4)) continue;
				if (f.shut)
				{
					// it is closed: a clink, and a spark
					if (s.kind != 3 || s.tic % 3 == 0) for (int q = 0; q < 2; q++) Put(RGFx.FX_Bit, s.x, s.y, frandom[RG](-3.5, -1), frandom[RG](-3, 0), 8, 2, 0xff8a92a0);
					if (clock % 2 == 0) Ring("glean/rgclink", 0.4, frandom[RG](0.97, 1.03));
					gone = true;
					break;
				}
				Hurt(f, s.harm, s);
				if (s.kind != 3) { gone = true; break; }
			}
			if (gone) shots.Delete(i);
		}
	}
	// a way from a to b, and a box
	static clearscope bool Crosses(double ax, double ay, double bx, double by, double mx, double my, double w, double h)
	{
		double a = 0, b = 1, d = bx - ax;
		for (int k = 0; k < 2; k++)
		{
			double s = k ? ay - my : ax - mx, v = k ? by - ay : d, r = k ? h : w;
			if (abs(v) < 0.001) { if (abs(s) > r) return false; continue; }
			double t0 = (-r - s) / v, t1 = (r - s) / v;
			if (t0 > t1) { double q = t0; t0 = t1; t1 = q; }
			a = max(a, t0); b = min(b, t1);
			if (a > b) return false;
		}
		return true;
	}
	private void Spark(double px, double py)
	{
		for (int i = 0; i < 3; i++) Put(RGFx.FX_Bit, px, py, frandom[RG](-3, 1), frandom[RG](-3, 1), 7, 2, 0xffffe090);
	}
	void Hurt(RGFoe f, double harm, RGShot s)
	{
		f.hp -= harm;
		f.flash = 3;
		if (f.hp > 0)
		{
			Spark(s ? s.x : f.x, s ? s.y : f.y);
			if (clock % 2 == 0) Ring(f.kind == RGFoe.FOE_Core ? "glean/rgflesh" : "glean/rgthud", 0.4, frandom[RG](0.94, 1.06));
			return;
		}
		Kill(f, s);
	}
	void Kill(RGFoe f, RGShot s)
	{
		if (f.dead) return;
		f.dead = true;
		double fx_, fy_, rw, rh;
		[fx_, fy_, rw, rh] = Box(f);
		int away = s ? (s.vx >= 0 ? 1 : -1) : -f.dir;
		switch (f.kind)
		{
		case RGFoe.FOE_Runner:
		case RGFoe.FOE_Sniper:
		{
			Points(f.kind == RGFoe.FOE_Sniper ? 300 : f.who ? 200 : 100, fx_, fy_ - 20);
			Pop(fx_, fy_);
			bool ours = f.kind == RGFoe.FOE_Sniper ? f.who == 0 : f.who == 0;
			Ring(ours ? "glean/rgpop" : "glean/rgcrunch", 0.6, frandom[RG](0.92, 1.08));
			if (ours)
			{
				// one of theirs: he flies, turns, and is gone with a flash
				let b = Put(RGFx.FX_Body, f.x, f.y - 30, away * frandom[RG](2.2, 3.6), frandom[RG](-7.5, -5.5), 24, 1, 0);
				if (b) { b.look = f.kind == RGFoe.FOE_Sniper; b.dir = f.dir; b.spin = -away * frandom[RG](9, 16); }
				for (int i = 0; i < 6; i++) Put(RGFx.FX_Bit, fx_, fy_, away * frandom[RG](0, 4) + frandom[RG](-1, 1), frandom[RG](-5, 0), 16, random[RG](2, 3), i % 2 ? (f.kind == RGFoe.FOE_Sniper ? 0xffe82020 : 0xff5a60f0) : 0xffe8f0ff);
			}
			else
			{
				// one of Doom's: he dies the way they do at home
				let b = Put(RGFx.FX_Corpse, f.x, f.y, away * 1.2, f.ledge < 0 ? f.vy : -2, 35 * 60, 1, 0);
				bool torn = s && (s.kind == 1 || s.kind == 4) && f.who == 1;
				if (b) { b.look = f.who == 2 ? 2 : torn ? 3 : 1; b.dir = f.dir; }
				for (int i = 0; i < (torn ? 22 : 11); i++) Put(RGFx.FX_Bit, fx_, fy_, away * frandom[RG](0, 4.5) + frandom[RG](-1.5, 1.5), frandom[RG](-6, 0.5), 40, random[RG](2, 3), i % 3 ? 0xffa80c08 : 0xff600404);
			}
			break;
		}
		case RGFoe.FOE_Turret:
			Points(500, fx_, fy_ - 20);
			Chain(fx_, fy_, 20, 5, 4, 0.8);
			Ring("glean/rgboom", 0.8);
			Scrap(fx_, fy_, 12);
			shake = max(shake, 3);
			break;
		case RGFoe.FOE_Head:
		{
			Points(700, fx_, fy_ - 20);
			Pop(fx_, fy_);
			Ring("glean/rgcrunch", 0.9, 0.7);
			let b = Put(RGFx.FX_Corpse, f.x, f.y + 30, 0, 0, 35 * 60, 1, 0);
			if (b) { b.look = 4; b.dir = -1; }
			for (int i = 0; i < 26; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-5, 5), frandom[RG](-7, 1), 45, random[RG](2, 4), i % 3 ? 0xff2038c8 : 0xffa80c08);
			break;
		}
		case RGFoe.FOE_Box:
		case RGFoe.FOE_Flyer:
		{
			Points(300, fx_, fy_ - 20);
			Chain(fx_, fy_, 8, 2, 4, 0.6);
			Ring("glean/rgboom", 0.6, 1.25);
			Scrap(fx_, fy_, 8);
			let t = new("RGTag");
			t.x = t.ox = fx_; t.y = t.oy = fy_;
			t.vx = f.kind == RGFoe.FOE_Flyer ? 1.6 : -0.9;
			t.vy = -6.5;
			t.letter = f.letter;
			tags.Push(t);
			break;
		}
		case RGFoe.FOE_Node:
			Points(500, fx_, fy_ - 20);
			gates[f.letter].left--;
			Chain(fx_, fy_, 20, 6, 4, 0.8);
			Ring("glean/rgboom", 0.9, 1.1);
			Scrap(fx_, fy_, 14);
			break;
		case RGFoe.FOE_Rock:
			Points(50, fx_, fy_);
			Ring("glean/rgcrunch", 0.5, 0.8);
			for (int i = 0; i < 9; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-4, 4), frandom[RG](-5, 1), 24, random[RG](3, 6), i % 2 ? 0xffa8502c : 0xff5c2416);
			break;
		case RGFoe.FOE_Soul:
			Points(150, fx_, fy_);
			Pop(fx_, fy_);
			Boom(fx_, fy_, 0.5);
			Ring("glean/rgpop", 0.5, 1.3);
			break;
		case RGFoe.FOE_Sac:
			Points(400, fx_, fy_ - 20);
			Pop(fx_, fy_);
			Ring("glean/rgcrunch", 0.9, 0.75);
			for (int i = 0; i < 26; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-5, 5), frandom[RG](-7, 0), 40, random[RG](2, 5), i % 3 == 0 ? 0xffe05868 : i % 3 == 1 ? 0xff86184c : 0xffb00c10);
			break;
		case RGFoe.FOE_Tank:
			if (f.who == 9)
			{
				Points(10000, fx_, fy_ - 60);
				Chain(fx_, fy_, 90, 26, 3, 1.5);
				Scrap(fx_, fy_, 60);
				Beaten();
				break;
			}
			Points(3000, fx_, fy_ - 30);
			Chain(fx_, fy_, 46, 14, 4, 1.2);
			Ring("glean/rgbig", 0.9);
			Scrap(fx_, fy_, 34);
			shake = max(shake, 7);
			break;
		case RGFoe.FOE_Lord:
		{
			Points(10000, fx_, fy_ - 40);
			let b = Put(RGFx.FX_Corpse, f.x, f.y, 0, f.vy, 35 * 60, 2, 0);
			if (b) { b.look = 5; b.dir = f.dir; }
			for (int i = 0; i < 50; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-6, 6), frandom[RG](-9, 0), 60, random[RG](2, 5), i % 3 ? 0xff189018 : 0xff0c5010);
			Beaten();
			break;
		}
		case RGFoe.FOE_Gun:
			Points(2000, fx_, fy_ - 30);
			guns--;
			Chain(fx_, fy_, 34, 11, 4, 1.1);
			Ring("glean/rgbig", 0.8, 1.15);
			Scrap(fx_, fy_, 22);
			shake = max(shake, 6);
			if (boss == 2 && guns <= 0) Beaten();
			break;
		case RGFoe.FOE_Core:
			Points(10000, fx_, fy_ - 30);
			Beaten();
			Chain(fx_, fy_, 40, 14, 3, 1.3);
			break;
		case RGFoe.FOE_Heart:
			Points(30000, fx_, fy_ - 30);
			Beaten();
			Chain(fx_, fy_, 80, 30, 3, 1.5);
			for (int i = 0; i < 70; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-8, 8), frandom[RG](-10, 1), 70, random[RG](3, 7), i % 3 == 0 ? 0xffe05048 : i % 3 == 1 ? 0xff941838 : 0xffb00c10);
			break;
		}
	}
	// whoever stood in the way is dead
	private void Beaten()
	{
		if (bossDead) return;
		bossDead = true;
		endTic = 0;
		safe = 99999;
		whiteTic = 5;
		orbs.Clear();
		for (int i = 0; i < foes.Size(); i++) if (!foes[i].dead) Kill(foes[i], null);
		if (mode == ST_Play) S_ChangeMusic("", 0, false, true);
		tune = "";
		Ring("glean/rgbig");
	}
	private void Scrap(double px, double py, int n)
	{
		for (int i = 0; i < n; i++) Put(RGFx.FX_Bit, px, py, frandom[RG](-5, 5), frandom[RG](-7.5, 1), 38, random[RG](2, 5), i % 3 == 0 ? 0xffc0c6d0 : i % 3 == 1 ? 0xff5a606c : 0xffffa030);
	}

	private void DoFoes()
	{
		for (int i = foes.Size() - 1; i >= 0; i--)
		{
			let f = foes[i];
			if (f.dead || f.x < camX - 26 && f.vx <= 0 || f.x < camX - 70 || f.y > camY + HIGH + 90 || (f.x > camX + WIDE + 130 && f.kind != RGFoe.FOE_Gun && f.kind != RGFoe.FOE_Core)) { foes.Delete(i); continue; }
			f.ox = f.x; f.oy = f.y;
			f.tic++;
			if (f.flash > 0) f.flash--;
			if (f.full >= 9 && f.hp < f.full * 0.45 && !f.shut && clock % (f.hp < f.full * 0.2 ? 3 : 6) == 0)
			{
				double bx, by, rw, rh;
				[bx, by, rw, rh] = Box(f);
				Put(RGFx.FX_Smoke, bx + frandom[RG](-rw, rw) * 0.6, by - rh * frandom[RG](0.1, 0.8), frandom[RG](-0.5, 0.3), -1.3, 30, random[RG](4, 8), 0);
				if (random[RG](0, 2) == 0) Put(RGFx.FX_Bit, bx + frandom[RG](-rw, rw) * 0.6, by, frandom[RG](-3, 3), frandom[RG](-4, -1), 14, 2, 0xffffd060);
			}
			switch (f.kind)
			{
			case RGFoe.FOE_Runner: Runs(f); break;
			case RGFoe.FOE_Sniper: Snipes(f); break;
			case RGFoe.FOE_Turret: Turns(f); break;
			case RGFoe.FOE_Head: Spits(f); break;
			case RGFoe.FOE_Box:
				f.step = f.tic % 96;
				f.phase = f.step < 44 ? 0 : f.step < 48 ? 1 : f.step < 52 ? 2 : f.step < 88 ? 3 : f.step < 92 ? 2 : 1;
				f.shut = f.phase == 0;
				break;
			case RGFoe.FOE_Node:
				if (f.tic % 84 == 60 && Seen(f.x, f.y, -20) && abs(x - f.x) < 420) { Orb_(f.x - 20, f.y, 180 + clamp(ToLeft(f.x, f.y), -60, 60), 3.6, 0); Ring("glean/rgcannon", 0.4, 1.2); }
				break;
			case RGFoe.FOE_Rock:
			{
				f.vy = min(f.vy + 0.34, 6.4);
				f.x += f.vx;
				int l = f.vy > 0 ? Under(f.x, f.y + 14, f.y + 14 + f.vy, f.skip) : -1;
				if (l >= 0) { f.skip = l; f.vy = -4; f.vx = (f.step++ % 2 ? 1 : -1) * 1.7; Ring("glean/rgland", 0.4, 0.7); }
				else f.y += f.vy;
				break;
			}
			case RGFoe.FOE_Soul:
				f.vx = clamp(f.vx + (x > f.x ? 0.11 : -0.11) * (f.tic < 150 ? 1 : 0), -4.1, 4.1);
				f.vy = clamp(f.vy + (y - 28 > f.y ? 0.10 : -0.10), -2.4, 2.4);
				f.x += f.vx; f.y += f.vy + sin(f.tic * 11) * 0.9;
				if (abs(f.vx) > 0.6) f.dir = f.vx > 0 ? 1 : -1;
				if (f.tic > 420 || f.y < camY - 60) f.dead = true;
				break;
			case RGFoe.FOE_Sac:
				if (f.tic % 118 == 90 && Seen(f.x, f.y, 0))
				{
					int n = 0;
					for (int k = 0; k < foes.Size(); k++) if (foes[k].kind == RGFoe.FOE_Soul && !foes[k].dead) n++;
					if (n < 3)
					{
						let q = AddFoe(RGFoe.FOE_Soul, f.x, f.y - 50, 1);
						q.vy = -2.4; q.vx = x > f.x ? 1 : -1;
						Ring("glean/rgspit", 0.5, 1.2);
						for (int k = 0; k < 6; k++) Put(RGFx.FX_Bit, f.x, f.y - 46, frandom[RG](-2, 2), frandom[RG](-4, -1), 20, 3, 0xffe05868);
					}
				}
				break;
			case RGFoe.FOE_Tank: Rolls(f); break;
			case RGFoe.FOE_Flyer:
				f.x += 6.3;
				f.y = f.baseY + sin(f.tic * 7.5) * 30;
				break;
			}
			if (f.dead) continue;
			if (f.kind == RGFoe.FOE_Runner || f.kind == RGFoe.FOE_Sniper || f.kind == RGFoe.FOE_Head || f.kind >= RGFoe.FOE_Rock)
			{
				double bx, by, rw, rh;
				[bx, by, rw, rh] = Box(f);
				if (Hit(bx - rw + 4, by - rh + 6, bx + rw - 4, by + rh - 2))
				{
					if (barrier && f.kind != RGFoe.FOE_Tank && f.kind < RGFoe.FOE_Sac) Kill(f, null); else if (!barrier) Die();
				}
			}
		}
	}
	// it comes, it stops, it shoots: low, so that you lie down or jump; and high, so that you don't stay there
	private void Rolls(RGFoe f)
	{
		f.step++;
		if (f.who == 9) { Towers(f); return; }
		bool far = f.x > camX + 500 - f.who * 30;
		if (far && f.phase == 0) { f.x -= 1.5; f.skip++; if (clock % 12 == 0 && Seen(f.x, f.y, 60)) Ring("glean/rgroll", 0.35); }
		else if (f.phase == 0) { f.phase = 1; f.step = 0; }
		if (f.phase == 1)
		{
			int t = f.step % 150;
			if (t == 30 || t == 44 || t == 58) { Orb_(f.x - 66, f.y - 31, 180, 5.4, 1); Ring("glean/rgcannon", 0.7, 0.7); f.shots = 5; shake = max(shake, 1.5); }
			if (t == 104)
			{
				let o = Orb_(f.x + 20, f.y - 62, 0, 1, 0);
				if (o) { o.vx = (x - o.x) / 52.; o.vy = -7.6; o.falls = 0.29; }
				Ring("glean/rgcannon", 0.7, 0.55);
			}
			if (t > 120 && f.x > camX + 330) { f.x -= 0.9; f.skip++; }
		}
		if (f.shots > 0) f.shots--;
	}
	// twice as big. Low fire: lie down or jump. The cannon: nobody stays up there. And three that come down from above
	private void Towers(RGFoe f)
	{
		double way = camX + (f.phase == 1 ? 500 : 448);
		if (f.step < 70 || f.step % 190 > 150) { double d = clamp(way - f.x, -1.6, 1.6); f.x += d; if (abs(d) > 0.3) { f.skip++; if (clock % 12 == 0) Ring("glean/rgroll", 0.5, 0.7); } else f.phase = !f.phase; }
		if (f.shots > 0) f.shots--;
		if (f.step < 70) return;
		int t = f.step % 190;
		bool weak = f.hp < f.full * 0.5;
		if (t >= 20 && t < (weak ? 62 : 46) && t % 7 == 0) { Orb_(f.x - 104, f.y - 24, 180, 5.2, 1); Ring("glean/rgenemy", 0.6, 0.7); }
		if (t == 78 || weak && t == 92) { Orb_(f.x - 132, f.y - 62, 180, 6, 0); Ring("glean/rgbig", 0.5, 1.5); f.shots = 7; shake = max(shake, 4); }
		if (t >= 110 && t <= 134 && t % 12 == 2)
		{
			let o = Orb_(f.x + 34, f.y - 124, 0, 1, 0);
			if (o) { o.vx = (x + (t - 122) * 7 - o.x) / 58.; o.vy = -7.6; o.falls = 0.29; }
			Ring("glean/rgcannon", 0.8, 0.5);
		}
	}
	double ToLeft(double px, double py) const { double a = To(px, py); return a < 0 ? a + 180 : a - 180; }
	private void Runs(RGFoe f)
	{
		f.step++;
		if (f.ledge >= 0)
		{
			let l = ledges[f.ledge];
			f.x += f.vx;
			f.y = l.y;
			bool off = f.x < l.x0 - 4 || f.x > l.x1 + 4;
			if (l.gone || off)
			{
				int n = l.gone ? -1 : Under(f.x, l.y - 2, l.y + 2);
				if (n >= 0) { f.ledge = n; return; }
				f.ledge = -1;
				// over the gap, if there is something behind it. Or down, if there is something under it
				bool below = Under(f.x + f.vx * 6, l.y + 3, l.y + 130) >= 0;
				f.vy = l.gone ? 0 : below && random[RG](0, 2) ? -3.5 : -9.5;
				f.skip = -1;
			}
			// now and then one comes down to where you are
			else if (l.thick && f.tic % 23 == 0 && y > l.y + 30 && abs(x - f.x) < 190 && Under(f.x, l.y + 8, l.y + 140) >= 0) { f.skip = f.ledge; f.ledge = -1; f.vy = -4; }
			return;
		}
		f.vy = min(f.vy + FALLS, FASTEST);
		f.x += f.vx;
		double to = f.y + f.vy;
		int l = f.vy > 0 ? Under(f.x, f.y, to, f.skip) : -1;
		if (l >= 0)
		{
			if (ledges[l].wet) { Splash(f.x); f.dead = true; return; }
			f.ledge = l;
			f.y = ledges[l].y;
			f.vy = 0;
			f.skip = -1;
		}
		else f.y = to;
	}
	private void Snipes(RGFoe f)
	{
		f.dir = x > f.x ? 1 : -1;
		if (f.who == 2)			// he lies there, and shoots along the floor
		{
			int q = (f.tic + int(f.x)) % 74;
			f.phase = q > 40 && q < 62;
			if (Seen(f.x, f.y - 10, -10) && (q == 52 || q == 60)) { Orb_(f.x + f.dir * 34, f.y - 9, f.dir > 0 ? 0 : 180, 4.6, 1); Ring("glean/rgenemy", 0.4); f.shots = 4; }
			if (f.shots > 0) f.shots--;
			return;
		}
		double dx = abs(x - f.x), dy = (ball ? y - 24 : prone ? y - 8 : y - 28) - (f.y - 34), a = atan2(dy, max(dx, 1));
		f.aim = clamp(int((75 - a) / 30), 0, 4);		// which picture: 0 is down, 4 is up
		if (!Seen(f.x, f.y - 20, -12)) return;
		int t = (f.tic + int(f.x)) % 92;
		f.phase = t > 46 && t < 74;						// he has it up: now you know
		if (t == 62 || (t == 70 && f.who == 0))
		{
			double w = f.who ? a : 75 - f.aim * 30 - 15;
			double sx = f.x + f.dir * cos(w) * 22, sy = f.y - 36 + sin(w) * 22;
			Orb_(sx, sy, f.dir > 0 ? a : 180 - a, 4.1, f.who ? 0 : 1);
			Ring("glean/rgenemy", 0.4, f.who ? 0.8 : 1);
			f.shots = 4;
		}
		if (f.shots > 0) f.shots--;
	}
	RGOrb Orb_(double px, double py, double a, double fast, int look)
	{
		if (dead && deadTic > 20 || cleared) return null;
		if (px < camX + 4 || py < camY - 70 || py > camY + HIGH + 4) return null;		// (nobody shoots who can't be seen)
		let o = new("RGOrb");
		o.x = o.ox = px; o.y = o.oy = py;
		o.vx = cos(a) * fast; o.vy = sin(a) * fast;
		o.look = look == 0 && zone == 4 ? 1 : look;		// (in hell everything is red)
		orbs.Push(o);
		return o;
	}
	private double To(double px, double py) const { return atan2((ball ? y - 24 : prone ? y - 7 : y - 26) - py, x - px); }
	// a cannon in the wall: it opens, looks for you like the hand of a clock, shoots, shuts
	private void Turns(RGFoe f)
	{
		f.step++;
		if (f.phase < 2)
		{
			f.shut = f.phase == 0;
			if (f.phase == 0) { if (abs(x - f.x) < 400 && f.step > 24) { f.phase = 1; f.step = 0; Ring("glean/rghatch", 0.4); f.aim = 6; } }
			else if (f.step > 7) { f.phase = 2; f.step = 0; f.shots = 0; }
			return;
		}
		f.shut = false;
		int want = int(floor((To(f.x, f.y) + 375) / 30)) % 12;
		if (f.step % 6 == 0 && want != f.aim) f.aim = (f.aim + (((want - f.aim + 12) % 12) <= 6 ? 1 : 11)) % 12;
		if (f.step % 44 == 30)
		{
			double a = f.aim * 30;
			Orb_(f.x + cos(a) * 26, f.y + sin(a) * 26, a, 3.5, 0);
			Ring("glean/rgcannon", 0.5);
			if (++f.shots >= 3) f.step = 1000;
		}
		if (f.step > 1022) { f.phase = 0; f.step = 0; }
	}
	// somebody from Doom, stuck in the wall
	private void Spits(RGFoe f)
	{
		f.y = f.baseY + sin(f.tic * 3.1) * 5;
		int t = f.tic % 100;
		f.phase = t > 66 && t < 88 ? (t < 74 ? 1 : t < 80 ? 2 : 3) : 0;
		if (t == 81 && Seen(f.x, f.y, -10))
		{
			double a = To(f.x, f.y + 8);
			for (int i = -1; i <= 1; i++) Orb_(f.x + cos(a) * 18, f.y + 8 + sin(a) * 14, a + i * 17, 3.5, 0);
			Ring("glean/rgspit", 0.55);
		}
	}
	private void DoOrbs()
	{
		for (int i = orbs.Size() - 1; i >= 0; i--)
		{
			let o = orbs[i];
			o.ox = o.x; o.oy = o.y;
			o.vy += o.falls;
			o.x += o.vx; o.y += o.vy;
			o.tic++;
			if (o.falls && o.vy > 0 && Under(o.x, o.y - o.vy, o.y + 4) >= 0) { Boom(o.x, o.y - 6, 0.7); Ring("glean/rgboom", 0.5, 1.2); if (Hit(o.x - 22, o.y - 26, o.x + 22, o.y + 4) && !barrier) Die(); orbs.Delete(i); continue; }
			if (!(o.falls && o.y < camY) && !Seen(o.x, o.y, 12) || o.tic > 300) { orbs.Delete(i); continue; }
			if (Hit(o.x - 3.5, o.y - 3.5, o.x + 3.5, o.y + 3.5))
			{
				orbs.Delete(i);
				if (barrier) { Spark(o.x, o.y); continue; }
				Die();
			}
		}
	}
	private void DoTags()
	{
		for (int i = tags.Size() - 1; i >= 0; i--)
		{
			let t = tags[i];
			t.ox = t.x; t.oy = t.y;
			t.tic++;
			if (!t.rests)
			{
				t.vy = min(t.vy + 0.42, 7);
				double to = t.y + t.vy;
				int l = t.vy > 0 ? Under(t.x, t.y + 12, to + 12) : -1;
				if (l >= 0) { t.y = ledges[l].y - 12 - (ledges[l].wet ? 26 : 0); t.rests = true; }
				else t.y = to;
				t.x += t.vx;
				if (t.x > camX + WIDE - 20) t.vx = -abs(t.vx);
			}
			else if (Under(t.x, t.y + 10, t.y + 42) < 0) t.rests = false;
			if (t.x < camX - 8 || t.y > camY + HIGH + 30) { tags.Delete(i); continue; }
			double a, b, c, d;
			[a, b, c, d] = Body();
			if (dead || t.tic < 8 || t.x - 16 > c || t.x + 16 < a || t.y - 16 > d || t.y + 12 < b) continue;
			Take(t.letter);
			Points(1000, t.x, t.y - 20);
			tags.Delete(i);
		}
	}
	private void Take(int what)
	{
		static const int guns_[] = { GUN_Spread, GUN_Machine, GUN_Laser, GUN_Flame };
		if (what < 4) gun = guns_[what];
		else if (what == TAG_R) rapid = 1;
		else barrier = 35 * 12;
		Ring(what == TAG_B ? "glean/rgshield" : "glean/rgtake", 0.9);
	}

	// ---- what is left of it
	RGFx Put(int kind, double px, double py, double ax, double ay, int life, double size, Color tint)
	{
		if (fx.Size() > 260) return null;
		let f = new("RGFx");
		f.kind = kind;
		f.x = f.ox = px; f.y = f.oy = py;
		f.vx = ax; f.vy = ay;
		f.life = life;
		f.size = size;
		f.tint = tint;
		fx.Push(f);
		return f;
	}
	private void Pop(double px, double py) { Put(RGFx.FX_Pop, px, py, 0, 0, 9, 1, 0); }
	private void Boom(double px, double py, double size, int late = 0)
	{
		let f = Put(RGFx.FX_Boom, px, py, 0, 0, 15, size, 0);
		if (f) { f.tic = -late; f.turn = random[RG](0, 3) * 90; }
	}
	// one after the other, all over it
	private void Chain(double px, double py, double wide, int n, int gap, double size)
	{
		for (int i = 0; i < n; i++) Boom(px + (i ? frandom[RG](-wide, wide) : 0), py + (i ? frandom[RG](-wide, wide) : 0), size * (i ? frandom[RG](0.55, 1) : 1.1), i * gap);
	}
	private void Bits()
	{
		for (int i = fx.Size() - 1; i >= 0; i--)
		{
			let f = fx[i];
			f.ox = f.x; f.oy = f.y;
			f.tic++;
			if (f.kind == RGFx.FX_Boom && f.tic == 1 && mode != ST_Clear) Ring("glean/rgpuff", 0.35 * min(1, f.size), frandom[RG](0.8, 1.2));
			if (f.tic > f.life || f.x < camX - 80 || f.y > camY + HIGH + 60)
			{
				if (f.kind == RGFx.FX_Body) Pop(f.x, f.y);
				fx.Delete(i);
				continue;
			}
			if (f.tic <= 0 || f.rests) continue;
			if (f.kind != RGFx.FX_Pop && f.kind != RGFx.FX_Boom)
			{
				f.x += f.vx;
				if (f.kind != RGFx.FX_Score && f.kind != RGFx.FX_Smoke)
				{
					f.vy = min(f.vy + (f.kind == RGFx.FX_Corpse ? FALLS : 0.5), FASTEST);
					if (f.vy > 0 && (f.kind == RGFx.FX_Corpse || (f.kind == RGFx.FX_Bit && f.tint.r > f.tint.g * 4)))
					{
						int l = Under(f.x, f.y, f.y + f.vy);
						if (l >= 0)
						{
							f.y = ledges[l].y;
							f.vx = 0;
							if (f.kind == RGFx.FX_Bit) { f.rests = true; f.life = 140; }
							f.vy = 0;
							continue;
						}
					}
				}
				f.y += f.vy;
				f.turn += f.spin;
			}
		}
	}

	// ---- the bridge: it goes off behind you, piece by piece
	private void Bridge()
	{
		if (!segs || segGone >= segs) return;
		if (segFront == 0)
		{
			if (!ground || !ledges[ledge].seg || dead) return;
			int n = ledges[ledge].seg;
			if (n < 3) return;
			segFront = 1;
			Ring("glean/rgbig", 0.7);
			shake = 4;
		}
		segFront += 1 / 14.4;
		int till = int(segFront);
		for (int i = 0; i < ledges.Size(); i++)
		{
			let l = ledges[i];
			if (!l.seg || l.gone || l.seg > till) continue;
			l.gone = true;
			segGone++;
			double mx = (l.x0 + l.x1) / 2;
			Chain(mx, l.y + 6, 24, 4, 3, 1);
			Ring("glean/rgboom", 0.9, frandom[RG](0.9, 1.1));
			shake = max(shake, 4.5);
			for (int k = 0; k < 3; k++)
			{
				let p = Put(RGFx.FX_Plank, l.x0 + 10 + k * 21, l.y + 6, frandom[RG](-2, 2), frandom[RG](-5, -1), 60, 1, 0);
				if (p) { p.spin = frandom[RG](-12, 12); p.look = k; }
			}
			for (int k = 0; k < 6; k++) Put(RGFx.FX_Bit, mx + frandom[RG](-28, 28), l.y, frandom[RG](-3, 3), frandom[RG](-7, -2), 34, random[RG](2, 4), k % 2 ? 0xffffb040 : 0xff8a909c);
		}
	}

	// ---- what shuts the way
	private void DoGates()
	{
		for (int i = 0; i < gates.Size(); i++)
		{
			let g = gates[i];
			if (g.open || g.x < camX - 20 || g.x > camX + WIDE + 20) continue;
			g.tic++;
			if (g.kind == 0)
			{
				g.on = true;
				if (g.left > 0) continue;
				g.open = true;
				for (int k = 0; k < 7; k++) Boom(g.x + frandom[RG](-8, 8), g.y - 170 + k * 28, 0.7, k * 2);
				Ring("glean/rgboom", 0.9);
				Ring("glean/rghatch", 0.9, 0.7);
				shake = max(shake, 4);
				continue;
			}
			int t = g.tic % 100;
			if (t == 0) Ring("glean/rgzap", 0.4);
			g.on = t < 46;
			double top = g.kind == 1 ? g.y - 190 : g.y - 46;
			if (g.on && Hit(g.x - 4, top, g.x + 4, g.y) && !barrier) Die();
		}
	}

	// ---- who stands in the way at the end of a zone
	private RGWall Mine() const
	{
		for (int i = 0; i < walls.Size(); i++) if (walls[i].kind == boss) return walls[i];
		return null;
	}
	private void Meet(int kind)
	{
		bossOn = true;
		boss = kind;
		bossTic = 0;
		guns = 0;
		let w = Mine();
		if (kind == 1)
		{
			guns = 2;
			for (int i = 0; i < 2; i++)
			{
				let f = AddFoe(RGFoe.FOE_Gun, w.x + 46 + i * 64, camY + 92 + i * 62, 16);
				f.who = i;
				f.aim = 6;
			}
			let c = AddFoe(RGFoe.FOE_Core, w.x + 52, camY + 250, 44);
			c.shut = true;
		}
		else if (kind == 2)
		{
			guns = 3;
			for (int i = 0; i < 3; i++)
			{
				let f = AddFoe(RGFoe.FOE_Gun, w.x + 50, camY + 92 + i * 84, 15);
				f.who = i;
				f.aim = 6;
			}
		}
		else if (kind == 5)
		{
			let f = AddFoe(RGFoe.FOE_Tank, camX + WIDE + 126, camY + 300, 95);
			f.who = 9;
		}
		else if (kind == 3)
		{
			let f = AddFoe(RGFoe.FOE_Lord, camX + 480, camY - 120, 75);
			f.dir = -1;
			f.phase = 1;
		}
		else
		{
			let f = AddFoe(RGFoe.FOE_Heart, camX + 420, camY + 142, 130);
			f.shut = true;
			for (int i = 0; i < 2; i++) AddFoe(RGFoe.FOE_Sac, camX + 556 + i * 52, camY + 300, 10).tic = i * 50;
		}
		Theme();
		Ring("glean/rghatch", 1, 0.5);
	}
	private void Boss_()
	{
		bossTic++;
		if (bossDead) { Crumbles(); return; }
		for (int i = 0; i < foes.Size(); i++)
		{
			let f = foes[i];
			if (f.dead) continue;
			if (f.kind == RGFoe.FOE_Gun)
			{
				int want = int(floor((To(f.x, f.y) + 375) / 30)) % 12;
				if (bossTic % 5 == 0 && want != f.aim) f.aim = (f.aim + (((want - f.aim + 12) % 12) <= 6 ? 1 : 11)) % 12;
				int every = boss == 2 ? 60 + guns * 12 : 76, t = (bossTic + f.who * (boss == 2 ? 29 : 38)) % every;
				if (bossTic > 50 && (t == 40 || t == 49))
				{
					double a = f.aim * 30;
					Orb_(f.x + cos(a) * 42, f.y + sin(a) * 42, a, 4.2, 1);
					Ring("glean/rgcannon", 0.6, 0.8);
				}
			}
			else if (f.kind == RGFoe.FOE_Core)
			{
				int shutFor = guns > 0 ? 84 : 46, openFor = guns > 0 ? 78 : 104;
				f.step++;
				if (f.shut && f.step >= shutFor) { f.shut = false; f.step = 0; Ring("glean/rghatch", 0.7, 0.7); }
				else if (!f.shut && f.step >= openFor) { f.shut = true; f.step = 0; Ring("glean/rghatch", 0.7, 0.6); }
				f.phase = f.shut ? max(0, f.step - shutFor + 22) : 0;
				if (!f.shut && f.step % (guns > 0 ? 38 : 26) == 20)
				{
					double a = To(f.x - 20, f.y);
					int n = guns > 0 ? 1 : 2;
					for (int k = -n; k <= n; k++) Orb_(f.x - 26, f.y, a + k * 15, 3.7, 0);
					Ring("glean/rgspit", 0.6, 0.8);
				}
			}
			else if (f.kind == RGFoe.FOE_Lord) Leaps(f);
			else if (f.kind == RGFoe.FOE_Heart) Beats(f);
		}
		if (boss < 3 && bossTic % 210 == 130) Runner(camX - 24, y, 1, boss == 1 ? random[RG](0, 1) : 0);
	}
	// from somewhere else. He comes down where you are
	private void Leaps(RGFoe f)
	{
		f.step++;
		if (f.phase == 0)
		{
			f.dir = x > f.x ? 1 : -1;
			if (f.step < (f.hp < 38 ? 22 : 36)) return;
			f.phase = 1;
			f.step = 0;
			f.vy = -15.4;
			f.vx = clamp((clamp(x + random[RG](-40, 40), camX + 60, camX + WIDE - 60) - f.x) / 40., -9, 9);
			Ring("glean/rgroar", 0.7);
			return;
		}
		double was = f.vy;
		f.vy = min(f.vy + FALLS, 15);
		f.x = clamp(f.x + f.vx, camX + 40, camX + WIDE - 40);
		if (was < 0 && f.vy >= 0)
		{
			int n = f.hp < 38 ? 3 : 2;
			double a = To(f.x, f.y - 60);
			for (int k = -n; k <= n; k++) Orb_(f.x, f.y - 60, a + k * 17, 3.9, 2);
			Ring("glean/rgspit", 0.9, 0.7);
			f.shots = 8;
		}
		if (f.shots > 0) f.shots--;
		int l = f.vy > 0 ? Under(f.x, f.y, f.y + f.vy) : -1;
		if (l < 0) { f.y += f.vy; return; }
		f.y = ledges[l].y;
		f.ledge = l;
		f.phase = 0;
		f.step = 0;
		f.vy = 0;
		shake = max(shake, 7);
		Ring("glean/rgbig", 0.6, 1.3);
		for (int k = -1; k <= 1; k += 2)
		{
			Orb_(f.x + k * 36, f.y - 7, k > 0 ? 0 : 180, 4.6, 2);
			for (int q = 0; q < 6; q++) Put(RGFx.FX_Bit, f.x + k * 30, f.y - 2, k * frandom[RG](0, 5), frandom[RG](-5, -1), 22, random[RG](3, 5), 0xffc08858);
		}
	}
	private void Beats(RGFoe f)
	{
		bool weak = f.hp < 65;
		f.step++;
		if (f.shut && f.step > (weak ? 48 : 66)) { f.shut = false; f.step = 0; Ring("glean/rgroar", 0.6, 0.6); }
		else if (!f.shut && f.step > (weak ? 130 : 108)) { f.shut = true; f.step = 0; }
		f.phase = f.shut ? max(0, 3 - f.step / 3) : min(3, f.step / 3);
		if (bossTic % 30 == 0) Ring("glean/rgbeat", 0.7);
		if (f.shut) { if (f.step == 30) { double a = To(f.x - 40, f.y); for (int k = -1; k <= 1; k++) Orb_(f.x - 44, f.y, a + k * 20, 3.8, 1); Ring("glean/rgspit", 0.7); } }
		else if (f.step % (weak ? 34 : 46) == 24)
		{
			int n = weak ? 14 : 11;
			f.shots++;
			for (int k = 0; k < n; k++) { double a = k * 360. / n + f.shots * 13; Orb_(f.x + cos(a) * 52, f.y + sin(a) * 52, a, 2.9, 0); }
			Ring("glean/rgcannon", 0.8, 0.6);
		}
		if (bossTic % 230 == 200) Runner(camX + (bossTic % 460 < 230 ? -24 : WIDE + 24), y, bossTic % 460 < 230 ? 1 : -1, random[RG](1, 2));
		if (f.ledge != -7)			// the two sacs grow again
		{
			bool any = false;
			for (int i = 0; i < foes.Size(); i++) if (foes[i].kind == RGFoe.FOE_Sac && !foes[i].dead) any = true;
			if (any) f.aim = 0; else if (++f.aim > 420) { f.aim = 0; AddFoe(RGFoe.FOE_Sac, camX + 580, camY + 300, 8); }
		}
	}
	private void Crumbles()
	{
		endTic++;
		let w = Mine();
		double bx = w ? w.x : camX + 300;
		int till = boss == 4 ? 140 : boss == 3 ? 78 : 96;
		if (endTic < till)
		{
			shake = max(shake, boss == 3 ? 2. : 4.);
			if (endTic % (boss == 3 ? 9 : 4) == 0) Boom(bx + frandom[RG](0, 250), camY + frandom[RG](20, 300), frandom[RG](0.7, 1.5));
			if (endTic % 22 == 0) Ring("glean/rgbig", 0.8, frandom[RG](0.85, 1.15));
			if (w && endTic > 16 && endTic % 2 == 0)
			{
				// a piece of it comes out. The hole begins where its heart was
				int best = -1;
				double far = 1e9;
				for (int i = 0; i < 60; i++) if (!w.gone[i])
				{
					double d = abs(i % 6 - 1) * 1.1 + abs(i / 6 - 7) + frandom[RG](0, 3);
					if (d < far) { far = d; best = i; }
				}
				if (best >= 0)
				{
					w.gone[best] = 1;
					Scrap(w.x + 20 + best % 6 * 40, camY + 18 + best / 6 * 30, 3);
				}
			}
			return;
		}
		whiteTic = boss == 3 ? 6 : 12;
		shake = 9;
		if (w) { w.dead = true; for (int i = 0; i < 60; i++) w.gone[i] = 1; }
		Scrap(bx + 90, camY + 160, 50);
		Chain(bx + 110, camY + 170, 130, 16, 2, 1.7);
		Ring("glean/rgbig", 1, 0.7);
		bossOn = bossDead = false;
		safe = 45;
		if (boss == 4)
		{
			for (int i = 0; i < stops.Size(); i++) if (stops[i].kind == boss) stops[i].done = true;
			flees = true;
			endTic = 0;
			safe = 99999;
			if (mode == ST_Play) Song_("rgflee");
			return;
		}
		cleared = true;
		safe = 99999;
		goTic = 0;
		if (mode == ST_Play) Song_("rgfan");
		if (unhurt) { bonus = 5000; Points(5000, x, y - 60); }
	}
	// the way is free: he walks out of the picture
	private void Leaves_()
	{
		goTic++;
		if (x < camX + WIDE - 40) return;
		if (mode == ST_Demo) { Title(); return; }
		Card(zone + 1);
	}
	// out! It all comes down behind you
	private void Flee()
	{
		endTic++;
		shake = max(shake, 3.);
		if (endTic % 3 == 0) Boom(camX + frandom[RG](-20, max(40, x - camX - 60)), camY + frandom[RG](40, 320), frandom[RG](0.8, 1.7));
		if (endTic % 9 == 0) Scrap(camX + frandom[RG](0, WIDE), camY + 20, 3);
		if (endTic % 26 == 0) Ring("glean/rgbig", 0.7, frandom[RG](0.8, 1.2));
		if (x < goal) return;
		clears++;
		score += lives * 5000;
		if (score > hi) Best();
		if (mode == ST_Demo) { Title(); return; }
		mode = ST_Clear;
		stateTic = 0;
		whiteTic = 30;
		Song_("rgwin", false);
	}

	bool Climbing() const
	{
		for (int i = 0; i < climbs.Size(); i++) if (!climbs[i].done && camX >= climbs[i].x - 0.5) return true;
		return false;
	}
	private void Camera()
	{
		shake = shake > 0.3 ? shake * 0.86 : 0;
		if (dead) return;
		double last = flees ? goal - 560 : 1e9;
		RGStop next;
		for (int i = 0; i < stops.Size(); i++) if (!stops[i].done && stops[i].x < last) { last = stops[i].x; next = stops[i]; }
		for (int i = 0; i < climbs.Size(); i++)
		{
			let c = climbs[i];
			if (c.done) continue;
			if (camX >= c.x - 0.5)
			{
				camX = c.x;
				camY = max(c.y, camY + clamp((y - 205 - camY) * 0.16, -11, 0));
				if (camY <= c.y + 0.5) { camY = c.y; c.done = true; }
				return;
			}
			last = min(last, c.x);
		}
		camX = min(last, max(camX, camX + clamp((x - 275 - camX) * 0.25, 0, 9)));
		if (camX > last - 0.5) camX = max(camX, last);
		if (next && !bossOn && !cleared && !Climbing() && camX >= next.x - 0.5 && (ground || next.kind != 3)) Meet(next.kind);
	}

	// ---- it plays with itself
	private void Bot()
	{
		ix = 1; iy = 0;
		fire = true;
		fireNew = jumpNew = false;
		if (dead) return;
		if (Climbing())
		{
			// up: the highest board he can reach from here. He makes up his mind while he stands
			if (ground)
			{
				double best = 1e9;
				for (int i = 0; i < ledges.Size(); i++)
				{
					let l = ledges[i];
					if (l.gone || l.y > y - 10 || l.y < y - 90) continue;
					double c = clamp(x, l.x0 + 14, l.x1 - 14), d = abs(c - x) + (l.y - y) * 0.4;
					if (abs(c - x) < 230 && d < best) { best = d; botTo = i; }
				}
			}
			if (botTo < 0 || botTo >= ledges.Size()) return;
			let l = ledges[botTo];
			double c = clamp(x, l.x0 + 14, l.x1 - 14);
			ix = c > x + 4 ? 1 : c < x - 4 ? -1 : 0;
			iy = -1;
			if (ground) { let h = ledges[ledge]; if (abs(c - x) < 84 || (ix > 0 ? x > h.x1 - 6 : x < h.x0 + 6)) jumpNew = true; }
			return;
		}
// what stands in the way and has to be hit: from the side, or from below, going towards it
		RGFoe goal_;
		for (int i = 0; i < foes.Size(); i++)
		{
			let f = foes[i];
			if (f.dead || f.shut) continue;
			if (f.kind == RGFoe.FOE_Gun || f.kind == RGFoe.FOE_Lord || f.kind == RGFoe.FOE_Heart || f.kind == RGFoe.FOE_Core || f.kind == RGFoe.FOE_Tank || f.kind == RGFoe.FOE_Node && f.x > x - 200 && f.x < x + 330) goal_ = f;
		}
		if (ground && Under(x + 26, y - 3, y + 3) < 0 && Under(x + 20, y, y + 110) < 0) { jumpNew = true; ix = 1; return; }
		if (!ground && !bossOn) { ix = 1; return; }
		if (goal_ && ground && !swims)
		{
			double gx, gy, gw, gh;
			[gx, gy, gw, gh] = Box(goal_);
			double up = (y - 33) - gy;
			if (up < gh) { ix = x < gx - 210 ? 1 : x > gx - 110 && x > camX + 60 ? -1 : 0; iy = 0; if (!ix && dir < 0) ix = 1; }
			else
			{
				// he goes back, and comes again with his gun up
				double from_ = gx - up - 30, to_ = gx - up + 40;
				if (x >= to_ || x > camX + WIDE - 60) botBack = true;
				if (x <= max(from_, camX + 30)) botBack = false;
				ix = botBack ? -1 : 1;
				iy = botBack ? 0 : -1;
			}
			if (goal_.kind == RGFoe.FOE_Lord && abs(goal_.x - x) < 90 && goal_.phase == 1) { ix = goal_.x > x ? -1 : 1; iy = 0; }
			return;
		}
		if (cleared) { ix = 1; return; }
		if (bossOn) { ix = x < camX + 190 ? 1 : x > camX + 290 ? -1 : dir < 0 ? 1 : 0; return; }
		for (int i = 0; i < gates.Size(); i++) if (!gates[i].open && gates[i].kind && gates[i].x > x && gates[i].x - x < 46 && (gates[i].on || gates[i].tic % 100 > 74)) ix = 0;
		if (ground)
		{
			if (Under(x + 26, y - 3, y + 3) < 0 && Under(x + 20, y, y + 110) < 0) { jumpNew = true; ix = 1; }
			for (int i = 0; i < orbs.Size(); i++) if (abs(orbs[i].x - x) < 74 && orbs[i].y > y - 52 && (orbs[i].x - x) * orbs[i].vx < 0) { if (orbs[i].y > y - 16) jumpNew = true; else { ix = 0; iy = 1; } }
		}
		double near = 300;
		if (iy == 0 && !bossOn || bossOn) for (int i = 0; i < foes.Size(); i++)
		{
			let f = foes[i];
			double d = f.x - x;
			if (d < 10 || d > near || f.shut) continue;
			near = d;
			if (f.kind == RGFoe.FOE_Runner && f.y > y - 20) { if (d < 46 && ground) jumpNew = true; continue; }
			iy = f.y < y - 70 ? -1 : 0;
		}
	}
	void TestBot() { Bot(); }
}

class GleanConfront : EventHandler
{
	RGGame game;
	int bot;				// (for trying it out: 1 = it plays by itself and can't die)
	static clearscope bool On() { return Level.MapName ~== "GLCONF"; }
	override void WorldLoaded(WorldEvent e)
	{
		if (!On() || game) return;
		game = RGGame.Make();
	}
	override void WorldTick()
	{
		if (!game) return;
		let p = players[consoleplayer];
		p.cheats |= CF_TOTALLYFROZEN;
		let c = p.original_cmd;
		int b = c.buttons;
		double sx = c.sidemove, sy = c.forwardmove;
		if (b & (BT_MOVERIGHT | BT_RIGHT)) sx = 9000;
		if (b & (BT_MOVELEFT | BT_LEFT)) sx = (b & (BT_MOVERIGHT | BT_RIGHT)) ? 0 : -9000;
		// a stick: eight ways, each of them as wide as the others
		int ix = 0, iy = 0;
		if (sx * sx + sy * sy > 2600. * 2600.)
		{
			double a = atan2(-sy, sx);
			if (abs(cos(a)) > 0.3827) ix = sx > 0 ? 1 : -1;
			if (abs(sin(a)) > 0.3827) iy = sy > 0 ? -1 : 1;
		}
		if (b & BT_CROUCH) iy = 1;
		bool f = !!(b & BT_ATTACK), j = !!(b & BT_JUMP);
		if (bot & 3)
		{
			if (game.mode == RGGame.ST_Play) { game.safe = max(game.safe, bot & 1 ? 2 : 0); game.TestBot(); ix = game.ix; iy = game.iy; f = game.fire; j = game.jumpNew; game.jumpWas = false; }
			else { f = Level.maptime % 40 == 0; }
		}
		game.Tick(ix, iy, f, j);
		if (bot & 4) Console.Printf("CF %d x %.1f y %.1f vy %.1f dir %d aim %d g%d b%d p%d s%d d%d shots %d mode %d", Level.maptime, game.x, game.y, game.vy, game.dir, game.aim, game.ground, game.ball, game.prone, game.swims, game.dead, game.shots.Size(), game.mode);
	}
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!game || !(e.Name ~== "confront")) return;
		// for trying it out: which zone (and how far into it), which gun, who plays
		if (e.Args[0] >= 0)
		{
			int z = e.Args[0] % 10;
			game.Start(false, z);
			game.Skip_();
			if (e.Args[0] == 92) game.From_(game.climbs[0].x, game.climbs[0].y);
			else if (e.Args[0] > 9) { game.From_(game.starts[z].x + e.Args[0] / 10 * 10, game.starts[z].y); game.ground = false; }
		}
		game.gun = e.Args[1] % 10;
		game.rapid = e.Args[1] / 10;
		bot = e.Args[2];
	}
	override void RenderOverlay(RenderEvent e)
	{
		if (!game) return;
		RGPaint.All(game, e.FracTic);
	}
}

// how it looks. On a canvas of its own, so that every dot is as big as the next
class RGPaint ui
{
	const WIDE = RGGame.WIDE;
	const HIGH = RGGame.HIGH;
	static TextureID Tex(String n) { return TexMan.CheckForTexture(n, TexMan.Type_Any); }
	static double Mid(double a, double b, double f) { return a + (b - a) * f; }

	static void All(RGGame g, double f)
	{
		let c = TexMan.GetCanvas("GNCONFR");
		if (!c) return;
		if (g.mode == RGGame.ST_Title) Front(c, g, f);
		else
		{
			double cx = floor(Mid(g.ocamX, g.camX, f) + 0.5), cy = floor(Mid(g.ocamY, g.camY, f) + 0.5);
			if (g.shake > 0.4)
			{
				cx += int(sin(g.clock * 137) * g.shake);
				cy += int(cos(g.clock * 211) * g.shake);
			}
			World(c, g, f, cx, cy);
			if (g.whiteTic > 0) c.Dim(0xffffffff, min(1, g.whiteTic / 6.), 0, 0, WIDE, HIGH);
			Hud(c, g);
			if (g.fadeTic > 0) c.Dim(0xff000000, g.fadeTic / 12., 0, 0, WIDE, HIGH);
			if (g.mode == RGGame.ST_Card)
			{
				c.Dim(0xff000000, min(1, (g.stateTic + f) / 11.), 0, 0, WIDE, HIGH);
				if (g.stateTic > 12)
				{
					double k = min(1, (g.stateTic - 12 + f) / 7.);
					int w = int(190 * k);
					Dot_(c, WIDE / 2 - w, 138, w * 2, 2, 0xffd82818);
					Dot_(c, WIDE / 2 - w, 212, w * 2, 2, 0xffd82818);
					Say(c, String.Format("STAGE %d", g.toZone + 1), WIDE / 2 - (1 - k) * 420, 150, 3, 0xffffd24a);
					Say(c, g.starts[g.toZone].name, WIDE / 2 + (1 - k) * 420, 184, 2, 0xffffffff);
					if (g.bonus && g.stateTic > 24) Say(c, String.Format("NOBODY LOST  +%d", g.bonus), WIDE / 2, 236, 2, 0xff50d8ff);
				}
			}
			if (g.mode == RGGame.ST_Demo) Front(c, g, f, true);
			if (g.mode == RGGame.ST_Over) { c.Dim(0xff000000, min(0.75, g.stateTic / 40.), 0, 0, WIDE, HIGH); Say(c, "GAME OVER", WIDE / 2, 150, 4, 0xffff4030); }
			if (g.mode == RGGame.ST_Ask)
			{
				c.Dim(0xff000000, 0.75, 0, 0, WIDE, HIGH);
				Say(c, "CONTINUE", WIDE / 2, 110, 3, 0xffffffff);
				Say(c, String.Format("%d", 9 - min(9, g.stateTic / 35)), WIDE / 2, 150, 8, 0xffffd24a);
				if (g.clock / 10 % 2) Say(c, "PRESS FIRE", WIDE / 2, 230, 2, 0xffb0b8c8);
			}
			if (g.mode == RGGame.ST_Clear)
			{
				c.Dim(0xff000000, min(0.8, g.stateTic / 30.), 0, 0, WIDE, HIGH);
				Say(c, "YOU GOT OUT", WIDE / 2, 90, 4, 0xffffd24a);
				if (g.stateTic > 25) Say(c, String.Format("MARINES LEFT  %d X 5000", g.lives), WIDE / 2, 160, 2, 0xffffffff);
				if (g.stateTic > 45) Say(c, String.Format("SCORE  %d", g.score), WIDE / 2, 190, 3, 0xffffffff);
				if (g.stateTic > 60 && g.score >= g.hi && g.clock / 8 % 2) Say(c, "BEST SO FAR", WIDE / 2, 226, 2, 0xff50d8ff);
			}
		}
		// onto the whole screen
		DoomPlayer.CanvasGame();
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double s = min(sw / double(WIDE), sh / double(HIGH)), w = WIDE * s, h = HIGH * s;
		Screen.Clear(0, 0, sw, sh, 0xff000000);
		Screen.DrawTexture(Tex("GNCONFR"), false, (sw - w) / 2, (sh - h) / 2, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h);
	}

	// ---- words
	static void Say(Canvas c, String s, double x, double y, double z, Color tint, int way = 0)
	{
		Font f = Font.GetFont("arcadefont");
		if (!f) return;
		double w = f.StringWidth(s) * z;
		x = floor(way == 0 ? x - w / 2 : way > 0 ? x - w : x);
		for (int i = 0; i < 2; i++) c.DrawText(f, Font.CR_UNTRANSLATED, x + (i ? 0 : max(1, z / 2)), y + (i ? 0 : max(1, z / 2)), s, DTA_ScaleX, z, DTA_ScaleY, z, DTA_Color, i ? tint : Color(255, 10, 8, 14));
	}

	// ---- pictures
	static void Pic(Canvas c, String n, double x, double y, Color tint = 0xffffffff, bool flip = false, double alpha = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t);
		c.DrawTexture(t, false, floor(x + 0.5), floor(y + 0.5), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint, DTA_FlipX, flip, DTA_Alpha, alpha);
	}
	// its middle there
	static void At(Canvas c, String n, double x, double y, double turn = 0, double size = 1, bool flip = false, Color tint = 0xffffffff, Color white = 0, double alpha = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t);
		if (turn == 0) { x = floor(x - z.x * size / 2 + 0.5) + z.x * size / 2; y = floor(y - z.y * size / 2 + 0.5) + z.y * size / 2; }
		c.DrawTexture(t, false, x, y, DTA_LeftOffsetF, z.x / 2, DTA_TopOffsetF, z.y / 2, DTA_DestWidthF, z.x * size, DTA_DestHeightF, z.y * size, DTA_Color, tint, DTA_FlipX, flip, DTA_Rotate, -turn, DTA_ColorOverlay, white, DTA_Alpha, alpha);
	}
	// one of Doom's own, standing: feet in the middle there
	static void Stand(Canvas c, String n, double x, double y, bool flip, Color tint = 0xffffffff, Color white = 0)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t);
		c.DrawTexture(t, false, floor(x - z.x / 2 + 0.5), floor(y - z.y + 1.5), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint, DTA_FlipX, flip, DTA_ColorOverlay, white);
	}
	// a wall of something. ox, oy: which spot of it is at the top left
	static void Tile(Canvas c, String n, double x, double y, double w, double h, double ox = 0, double oy = 0, Color tint = 0xffffffff, double size = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * size;
		x = floor(x + 0.5); y = floor(y + 0.5);
		double l = max(x, -8), u = max(y, -8), r = min(x + w, WIDE + 8), b = min(y + h, HIGH + 8);
		if (r <= l || b <= u) return;
		c.SetClipRect(int(max(l, 0)), int(max(u, 0)), int(min(r, WIDE) - max(l, 0)), int(min(b, HIGH) - max(u, 0)));
		ox = ox - floor(ox / z.x) * z.x;
		oy = oy - floor(oy / z.y) * z.y;
		double x0 = x - ox, y0 = y - oy;
		x0 += floor((l - x0) / z.x) * z.x;
		y0 += floor((u - y0) / z.y) * z.y;
		for (double a = floor(y0 + 0.5); a < b; a += z.y) for (double q = floor(x0 + 0.5); q < r; q += z.x)
			c.DrawTexture(t, false, q, a, DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint);
		c.ClearClipRect();
	}
	static void Dot_(Canvas c, double x, double y, double w, double h, Color tint)
	{
		int a = int(floor(x)), b = int(floor(y));
		if (a > WIDE || b > HIGH || a + w < 0 || b + h < 0) return;
		c.Clear(max(a, 0), max(b, 0), min(WIDE, a + int(w)), min(HIGH, b + int(h)), tint);
	}
	static Color Lit(double r, double g, double b, double k = 1) { return Color(255, int(clamp(r * k, 0, 255)), int(clamp(g * k, 0, 255)), int(clamp(b * k, 0, 255))); }

	// ---- him, put together from his own pictures. What is cut out is meant as if he looked to the right
	static void Cut(Canvas c, String n, int cx, int cy, int cw, int ch, double px, double py, double x, double y, double turn, int dir, Color tint, Color white)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		int tw, th;
		[tw, th] = TexMan.GetSize(t);
		if (cx + cw > tw) cw = tw - cx;
		if (cy + ch > th) ch = th - cy;
		double sx = dir > 0 ? tw - cx - cw : tw - cx - cw;
		double left = dir > 0 ? px - cx : cw - (px - cx);
		if (turn == 0) { x = floor(x - left + 0.5) + left; y = floor(y - (py - cy) + 0.5) + py - cy; }
		c.DrawTexture(t, false, x, y, DTA_SrcX, int(sx), DTA_SrcY, cy, DTA_SrcWidth, cw, DTA_SrcHeight, ch, DTA_DestWidthF, double(cw), DTA_DestHeightF, double(ch),
			DTA_LeftOffsetF, left * tw / cw, DTA_TopOffsetF, (py - cy) * th / ch, DTA_FlipX, dir > 0, DTA_Rotate, -turn * dir, DTA_Color, tint, DTA_ColorOverlay, white);
	}
	static String Side(String who) { return who .. "3" .. who.Mid(4, 1) .. "7"; }
	static void Man(Canvas c, RGGame g, double x, double y, Color tint, Color white)
	{
		static const String legs[] = { "PLAYA3A7", "PLAYB3B7", "PLAYC3C7", "PLAYD3D7" };
		static const int high[] = { 53, 55, 54, 54 };
		static const int hips[] = { 22, 16, 19, 13 };
		static const int keep[] = { 28, 24, 25, 24 };
		String gun = "PLAYE3E7";
		int d = g.dir;
		if (g.ball)
		{
			double t = Mid(g.roll - 34 * d, g.roll, 0.5) * d, cs = cos(t), sn = sin(t), my = y - 24;
			// (x, y) in the ball, turned with it
			Cut(c, gun, 0, 12, 24, 16, 12, 20, x + d * (-3 * cs + 2 * sn), my + (-3 * sn - 2 * cs), t + 35, d, tint, white);
			Cut(c, legs[1], 0, 30, 24, 12, 12, 36, x + d * (3 * cs - 6 * sn), my + (3 * sn + 6 * cs), t - 60, d, tint, white);
			Cut(c, legs[1], 8, 42, 16, 13, 16, 49, x + d * (-3 * cs - 9 * sn), my + (-3 * sn + 9 * cs), t + 70, d, tint, white);
			Cut(c, gun, 4, 0, 18, 11, 13, 6, x + d * (6 * cs + 6 * sn), my + (6 * sn - 6 * cs), t + 60, d, tint, white);
			return;
		}
		if (g.prone)
		{
			double k = g.kick > 0 ? -1 : 0;
			Cut(c, legs[1], 0, 30, 24, 25, 13, 32, x - 7 * d, y - 7, 90, d, tint, white);
			Cut(c, gun, 0, 10, 24, 20, 13, 29, x - 7 * d, y - 6, 82, d, tint, white);
			Cut(c, gun, 5, 0, 22, 11, 13, 11, x + 11 * d, y - 9, 24, d, tint, white);
			Cut(c, gun, 23, 15, 28, 14, 22, 17, x + (11 + k) * d, y - 9, 0, d, tint, white);
			return;
		}
		int s = g.ground ? (g.stepTic ? (g.stepTic / 4) % 4 : 1) : 0;
		if (g.swims && g.ducks) y += 17;
		// how he goes up and down with it
		double bob = g.ground && g.stepTic && (s == 1 || s == 3) ? -1 : 0;
		double lean, ax, ay;
		[lean, ax, ay] = RGGame.Pose(g.aim);
		if (g.stepTic && g.aim == 0) lean += 5;
		int top = high[s] - 25;
		if (!g.swims)
		{
			Cut(c, legs[s], 0, top, keep[s], 11, hips[s], high[s], x, y, 0, d, tint, white);
			Cut(c, legs[s], 0, top + 11, 48, 14, hips[s], high[s], x, y, 0, d, tint, white);
		}
		double hy = y - 23 + bob, cs = cos(lean), sn = sin(lean), k = g.kick > 0 ? 2 : 0;
		Cut(c, gun, 0, 10, 24, 20, 13, 29, x, hy, lean, d, tint, white);
		Cut(c, gun, 0, 0, 30, 11, 13, 11, x + d * 18 * sn, hy - 18 * cs, lean + (g.aim < 0 ? g.aim * 0.22 : g.aim * 0.15), d, tint, white);
		Cut(c, gun, 23, 15, 28, 14, 22, 17, x + d * (9 * cs + 12 * sn + ax - k * cos(g.aim)), hy + 9 * sn - 12 * cs + ay - k * sin(g.aim), g.aim, d, tint, white);
	}

	// ---- where it takes place. One kind of place after the other, and something stands on every border
	static void Place(Canvas c, RGGame g, double cx, double cy)
	{
		for (int i = 0; i < g.zones.Size(); i++)
		{
			double l = max(0, (i ? g.zones[i].x : -9999) - cx), r = min(double(WIDE), (i + 1 < g.zones.Size() ? g.zones[i + 1].x : 999999) - cx);
			if (r > l) Back_(c, g, g.zones[i].look, int(l), int(r) - int(l), cx, cy);
		}
	}
	private static void Band(Canvas c, String n, int l, int w, double y, double h, double at, Color tint, double size = 1) { Tile(c, n, l, y, w, h, at + l, 0, tint, size); }
	private static void Fade(Canvas c, int l, int w, int y0, int y1, Color a, Color b, int n = 18)
	{
		for (int i = 0; i < n; i++)
		{
			double t = (i + 0.5) / n;
			c.Clear(l, y0 + (y1 - y0) * i / n, l + w, y0 + (y1 - y0) * (i + 1) / n, Lit(Mid(a.r, b.r, t), Mid(a.g, b.g, t), Mid(a.b, b.b, t)));
		}
	}
	private static void Back_(Canvas c, RGGame g, int what, int l, int w, double cx, double cy)
	{
		int t = g.clock;
		switch (what)
		{
		case 0:
			Fade(c, l, w, 0, 64, 0xff0c1a26, 0xff284640);
			Band(c, "SKY1", l, w, 60, 192, cx * 0.06, 0xff4a7a70, 1.5);
			for (int i = 0; i < 16; i++) c.Dim(0xff284640, 1 - i / 16., l, 60 + i * 3, w, 3);
			Band(c, "RGBUSH1", l, w, 176, 96, cx * 0.22, 0xff6a9a94);
			Dot_(c, l, 270, w, 90, 0xff07100e);
			Trunks(c, l, w, cx, 0.4, 210, 0xff2c3c30, 20);
			Band(c, "RGBUSH1", l, w, 212, 96, cx * 0.46, 0xffb0d8c0);
			Dot_(c, l, 306, w, 54, 0xff0a1512);
			Trunks(c, l, w, cx, 0.66, 290, 0xff46543e, 34);
			Band(c, "RGLEAF1", l, w, 4, 110, cx * 0.5, 0xffd0f0e0);
			break;
		case 1:
			Fade(c, l, w, 0, 98, 0xff070c1a, 0xff1f3042);
			Band(c, "SKY1", l, w, 96, 192, cx * 0.06, 0xff3c5878, 1.5);
			for (int i = 0; i < 16; i++) c.Dim(0xff1f3042, 1 - i / 16., l, 96 + i * 3, w, 3);
			Fade(c, l, w, 280, HIGH, 0xff0a121e, 0xff04080e);
			// the other bridge, far off, that nobody has blown up yet
			for (int i = -1; i < 7; i++)
			{
				double x = i * 128 - (cx * 0.3 - floor(cx * 0.3 / 128) * 128);
				if (x > l + w || x + 128 < l) continue;
				Tile(c, "METAL", max(x, l), 196, min(x + 12, l + w) - max(x, l), 140, 0, 0, 0xff39485c);
				for (int k = 0; k < 64; k += 2) if (x + 12 + k * 1.8 < l + w && x + 12 + k * 1.8 > l) Dot_(c, x + 12 + k * 1.8, 198 + abs(k - 32) * 0.9, 3, 2, 0xff1c2838);
			}
			Band(c, "METAL", l, w, 226, 8, cx * 0.3, 0xff44566c);
			Band(c, "FWATER1", l, w, 318, 42, cx * 0.5 + t * 0.4, 0xff8098c0);
			c.Dim(0xff16303e, 0.62, l, 318, w, 42);
			Band(c, String.Format("RGWAVE%d", t / 6 % 4), l, w, 314, 10, cx * 0.5 + t * 0.4, 0xff708898);
			break;
		case 2:
			Tile(c, "SP_ROCK1", l, 0, w, HIGH, cx * 0.55 + l, cy * 0.72, 0xff5c3428);
			c.Dim(0xff1a0808, 0.45, l, 0, w, HIGH);
			// water, down both sides of the climb
			for (int i = -1; i < 4; i++)
			{
				double x = floor(i * 448 - 60 - (cx * 0.8 - floor(cx * 0.8 / 448) * 448)), a = max(x, l), b = min(x + 132, double(l + w));
				if (b <= a) continue;
				Tile(c, "RGFALL", a, 0, b - a, HIGH, a - x, cy * 0.8 - t * 5.5, 0xffa8b8c4);
				Dot_(c, a, 0, x > l ? 3 : 0, HIGH, 0xff200c0a);
				c.Dim(0xff1a0808, 0.35, int(a), 0, int(min(b - a, 14)), HIGH);
				if (b == x + 132) c.Dim(0xff1a0808, 0.45, int(b) - 18, 0, 18, HIGH);
			}
			break;
		case 4: Corridor(c, g, l, w, cx); break;
		case 5:
			Fade(c, l, w, 0, HIGH, 0xff02040e, 0xff16345c);
			for (int i = 0; i < 70; i++)
			{
				double x = (i * 97 + 31 * (i % 7)) % 700 - cx * 0.02, y = (i * 53) % 190;
				x -= floor(x / 700) * 700;
				if (x > l && x < l + w) Dot_(c, x, y, i % 9 == 0 ? 2 : 1, i % 9 == 0 ? 2 : 1, (i + t / 9) % 11 ? 0xff9cb8dc : 0xffffffff);
			}
			Mountains(c, l, w, cx * 0.07, 128, 0xff7890b4);
			Pines(c, l, w, cx, 0.28, 78, 236, "RGPINE1", 0xff3c5a80);
			Pines(c, l, w, cx, 0.5, 118, 268, "RGPINE0", 0xff7c98b8);
			Dot_(c, l, 262, w, 98, 0xff0e2038);
			break;
		case 6:
		{
			Tile(c, "SHAWN2", l, 0, w, HIGH, cx * 0.5 + l, 0, 0xff34445c);
			Tile(c, "COMPTALL", l, 128, w, 112, cx * 0.5 + l, 8, 0xff647a98);
			double at = cx * 0.5;
			for (int i = int(at / 384) - 1; i < at / 384 + 3; i++)			// windows: it is still snowing
			{
				double x = i * 384 + 60 - at, a = max(x, l), b = min(x + 190, double(l + w));
				if (b <= a) continue;
				Fade(c, int(a), int(b) - int(a), 50, 118, 0xff060c20, 0xff24507c, 6);
				for (int k = 0; k < 18; k++) { double q = x + (k * 41 + t * 0.7 * (1 + k % 3)) % 190, u = 52 + (k * 29 + t * (1 + k % 2)) % 62; if (q > a && q < b) Dot_(c, q, u, 2, 2, 0xffd4e8f8); }
				for (int k = 0; k < 4; k++) if (x + k * 62 > l && x + k * 62 < l + w - 5) Dot_(c, x + k * 62, 48, 5, 72, 0xff141c28);
				Dot_(c, a, 46, b - a, 5, 0xff8aa0bc); Dot_(c, a, 117, b - a, 5, 0xff222e40);
			}
			for (int i = int(cx * 0.75 / 230) - 1; i < cx * 0.75 / 230 + 4; i++)
			{
				double x = i * 230 - cx * 0.75, a = max(x, l), b = min(x + 26, double(l + w));
				if (b > a) { Tile(c, "SUPPORT2", a, 0, b - a, HIGH, a - x, 0, 0xff7890a8); Dot_(c, a, 0, 2, HIGH, 0xffb8d0e0); }
				x += 120;
				if (x > l && x < l + w - 40) { Dot_(c, x, 30, 40, 6, 0xffe8f8ff); for (int k = 0; k < 4; k++) c.Dim(0xffa0d0ff, 0.06, int(x) - k * 9, 36, 40 + k * 18, 60 + k * 50); }
			}
			Tile(c, "METAL1", l, 0, w, 28, cx * 0.9 + l, 0, 0xff8090a8);
			Dot_(c, l, 28, w, 2, 0xff0c1018);
			break;
		}
		case 7:
		{
			double beat = 0.5 + 0.5 * sin(t * 3.1);
			Tile(c, "SKY3", l, 0, w, 250, cx * 0.08 + l, 0, 0xffa06868, 1.95);
			// pillars of them, and a lake of fire
			for (int n = 0; n < 2; n++)
			{
				double slow = n ? 0.6 : 0.35, every = n ? 300 : 210, at = cx * slow;
				for (int i = int(at / every) - 1; i < (at + WIDE) / every + 1; i++)
				{
					double x = floor(i * every + 60 * sin(i * 77.7) - at), y = (n ? 30 : 96) + 30 * sin(i * 45.3), z = n ? 64 : 64, a = max(x, l), b = min(x + z, double(l + w));
					if (b <= a) continue;
					Tile(c, n ? "GSTGARG" : "MARBFAC2", a, y, b - a, HIGH - y, a - x + (n ? 0 : 32), 0, n ? 0xff9a5a50 : 0xff50241f);
					c.Dim(0xff100204, 0.5, int(max(a, x + z * 0.66)), int(y), int(max(0, b - max(a, x + z * 0.66))), HIGH);
				}
			}
			Tile(c, "LAVA1", l, 286, w, 74, cx * 0.8 + l + sin(t) * 6, t * 0.15, Lit(190 + 50 * beat, 150, 130));
			for (int i = 0; i < 6; i++) c.Dim(0xffff5010, 0.05, l, 286 - i * 12, w, i * 12);
			break;
		}
		case 3:
		{
			double beat = 0.5 + 0.5 * sin(t * 5.2), far = cx * 0.6 + l;
			Tile(c, "SKINMET2", l, -8, w, HIGH + 8, far, 0, Lit(96, 62, 78));
			Tile(c, "SKSNAKE1", l, 96, w, 22, cx * 0.7 + l, 0, Lit(120 + 30 * beat, 40, 66));
			Tile(c, "SKSNAKE1", l, 228, w, 22, cx * 0.7 + l, 40, Lit(120 + 30 * beat, 40, 66));
			// windows into something that breathes
			double at = cx * 0.6;
			for (int i = int(at / 320) - 1; i < at / 320 + 4; i++)
			{
				double x = i * 320 + 90 - at, a = max(x, l), b = min(x + 128, double(l + w));
				if (b <= a) continue;
				Tile(c, "SKINFACE", a, 124, b - a, 98, a - x + i * 64, 0, Lit(190, 30 + 50 * beat, 60 + 30 * beat, 0.55 + 0.45 * beat));
				Tile(c, "SUPPORT3", max(x - 10, l), 118, min(x, double(l + w)) - max(x - 10, l), 110, 0, 0, 0xff8a7a80);
				Tile(c, "SUPPORT3", max(x + 128, l), 118, min(x + 138, double(l + w)) - max(x + 128, l), 110, 20, 0, 0xff8a7a80);
			}
			for (int i = int(cx * 0.8 / 260) - 1; i < cx * 0.8 / 260 + 4; i++)
			{
				double x = i * 260 + 20 - cx * 0.8, a = max(x, l), b = min(x + 42, double(l + w));
				if (b > a) { Tile(c, "SKINTEK1", a, 0, b - a, HIGH, a - x + 8, 0, Lit(130, 92, 104)); Dot_(c, b - 2, 0, 2, HIGH, 0xff140810); Dot_(c, a, 0, 2, HIGH, 0xff8a5a68); }
			}
			Tile(c, "SKSPINE2", l, -52, w, 78, cx * 0.9 + l, 0, Lit(150, 74, 90));
			Tile(c, "RGFLESH", l, 24, w, 16, cx * 0.9 + l, 0, Lit(150, 110, 130));
			c.Dim(0xff12030c, 0.34, l, 0, w, HIGH);
			break;
		}
		}
	}
	private static void Mountains(Canvas c, int l, int w, double at, double y, Color tint)
	{
		// only the mountains of Doom's first sky: what is above them is cut away
		let t = Tex("SKY1");
		double x0 = floor(l - (at + l - floor((at + l) / 256) * 256));
		c.SetClipRect(l, 0, w, HIGH);
		for (double x = x0; x < l + w; x += 256) c.DrawTexture(t, false, x, y, DTA_TopLeft, true, DTA_DestWidthF, 256., DTA_DestHeightF, 128., DTA_Color, tint);
		for (int i = 0; i < 22; i++) c.Dim(0xff0a1a34, 1 - i / 22., l, int(y) + i * 2, w, 2);
		c.ClearClipRect();
	}
	private static void Pines(Canvas c, int l, int w, double cx, double slow, double every, double y, String n, Color tint)
	{
		double at = cx * slow;
		c.SetClipRect(l, 0, w, HIGH);
		for (int i = int(at / every) - 2; i < (at + WIDE) / every + 1; i++) Stand(c, n, i * every + 30 * sin(i * 91.3) - at, y + 9 * sin(i * 57.1), i % 2, tint);
		c.ClearClipRect();
	}
	// a hall that goes away from you: its floor and its roof are strips, and the farther away one is, the slower it goes by
	private static void Corridor(Canvas c, RGGame g, int l, int w, double cx)
	{
		int n_ = 8;
		int t = g.clock;
		// the far wall
		Tile(c, "TEKWALL4", l, 128, w, 74, cx * 0.30 + l, 20, 0xff3c5458);
		double at = cx * 0.30;
		for (int i = int(at / 220) - 1; i < at / 220 + 4; i++)
		{
			double x = floor(i * 220 + 70 - at), a = max(x, l), b = min(x + 64, double(l + w));
			if (b <= a) continue;
			Tile(c, "DOOR3", a, 132, b - a, 70, a - x, 0, 0xffa84038);
			Dot_(c, a, 129, b - a, 3, 0xff0c1416);
			if ((t / 14 + i) % 3 == 0 && x + 30 > l && x + 34 < l + w) Dot_(c, x + 29, 124, 6, 3, 0xffff5038);
		}
		for (int i = 0; i < n_; i++)
		{
			double k = double(i) / n_, k1 = double(i + 1) / n_, slow = 0.30 + 0.62 * k * k, d = k * k, d1 = k1 * k1;
			int y0 = int(202 + 98 * d), y1 = int(202 + 98 * d1), u0 = int(128 - 92 * d), u1 = int(128 - 92 * d1);
			double lit = 0.34 + 0.5 * k;
			Tile(c, "FLOOR4_8", l, y0, w, y1 - y0 + 1, cx * slow + l, i * 9, Lit(70, 128, 138, lit));
			Dot_(c, l, y0, w, 1, Lit(70, 130, 140, lit * 0.6));
			Tile(c, "CEIL3_5", l, u1, w, u0 - u1 + 1, cx * slow + l, i * 9, Lit(60, 78, 90, lit));
			// lamps along it
			double every = 150 * (0.45 + 0.55 * k), a0 = cx * slow;
			if (i > 1) for (int q = int(a0 / every) - 1; q < (a0 + WIDE) / every + 1; q++)
			{
				double x = q * every - a0, a = max(x, l), b = min(x + every * 0.5, double(l + w));
				if (b > a) Dot_(c, a, u1 + 1, b - a, 1 + i / 3, Lit(200, 236, 244, lit + 0.15));
			}
		}
		// ribs, one row behind the other
		for (int n = 0; n < 3; n++)
		{
			double slow = 0.42 + n * 0.18, d = (slow - 0.30) / 0.62, every = 190 + n * 90, a0 = cx * slow;
			int u = int(128 - 92 * d), b0 = int(202 + 98 * d), z = 10 + n * 7;
			for (int q = int(a0 / every) - 1; q < (a0 + WIDE) / every + 1; q++)
			{
				double x = floor(q * every - a0), a = max(x, l), b = min(x + z, double(l + w));
				if (b <= a) continue;
				Tile(c, "SUPPORT2", a, u, b - a, b0 - u, a - x, 0, Lit(96, 122, 130, 0.45 + n * 0.2));
				Dot_(c, a, u, 1, b0 - u, Lit(150, 190, 200, 0.5 + n * 0.2));
			}
		}
		Tile(c, "METAL", l, 0, w, 36, cx * 0.95 + l, 0, 0xff6c8088);
		Dot_(c, l, 35, w, 3, 0xff0a0e10);
		Dot_(c, l, 300, w, 60, 0xff060a0c);
	}
	private static void Trunks(Canvas c, int l, int w, double cx, double slow, double every, Color tint, int wide)
	{
		double at = cx * slow;
		for (int i = int(at / every) - 1; i < (at + WIDE) / every + 1; i++)
		{
			double x = floor(i * every + 90 * sin(i * 131.7) - at);
			int z = wide + int(wide * 0.35 * sin(i * 77.3)), a = int(max(x, l)), b = int(min(x + z, l + w));
			if (b <= a) continue;
			Tile(c, "ASHWALL", a, 0, b - a, HIGH, a - x + i * 23, i * 41, tint);
			c.Dim(0xff000000, 0.55, int(max(a, x + z * 0.7)), 0, max(0, int(b - max(a, x + z * 0.7))), HIGH);
			c.Dim(0xff80c0a0, 0.12, a, 0, max(0, min(int(z * 0.2), b - a)), HIGH);
		}
	}

	static void Ground(Canvas c, RGGame g, RGLedge l, double cx, double cy)
	{
		double x = l.x0 - cx, y = l.y - cy, w = l.x1 - l.x0, h = l.thick ? l.thick : 260;
		if (l.gone || x > WIDE || x + w < 0 || y > HIGH || y + h < 0) return;
		switch (l.look)
		{
		case 0:
			if (l.wet) { Tile(c, "FLAT10", x, y, w, h, l.x0, 0, 0xff405868); return; }
			Tile(c, "FLAT10", x, y + 4, w, h - 4, l.x0, 0, 0xffb4a488);
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff060a08, 0.22, int(max(0, x)), int(y + 26 + i * 15), int(min(x + w, WIDE) - max(0, x)), HIGH);
			else Tile(c, "RGTURF", x, y + h - 7, w, 20, l.x0 + 40, 0, 0xff3c5a40);
			Edges(c, x, y + 4, w, h - 4);
			Tile(c, "RGTURF", x - 3, y - 8, w + 6, 20, l.x0);
			break;
		case 1:
			if (!l.seg) Tile(c, "SUPPORT2", x + 4, y + 12, w - 8, l.thick ? 8 : h, l.x0, 0, 0xff7c8698);
			else
			{
				Tile(c, "METAL1", x, y + 14, w, 10, l.x0, 0, 0xffa0a8b8);
				Tile(c, "SUPPORT3", x + 26, y + 24, 12, 90, 0, 0, 0xff6c7484);
				for (int i = 0; i < 2; i++) Dot_(c, x + i * 32, y - 22, 3, 22, 0xff4a5260);
				Dot_(c, x, y - 23, w, 3, 0xff78828f);
				Dot_(c, x, y - 12, w, 2, 0xff3c434f);
			}
			Tile(c, "RGDECK", x, y, w, 16, l.x0);
			break;
		case 2:
			Tile(c, "ROCKRED1", x, y + 5, w, h - 5, l.x0, l.y, 0xffd88858);
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff140604, 0.2, int(max(0, x)), int(y + 26 + i * 15), int(min(x + w, WIDE) - max(0, x)), HIGH);
			else Dot_(c, x + 3, y + h - 3, w - 6, 3, 0xff200c08);
			Edges(c, x, y + 5, w, h - 5);
			Tile(c, "RGRIM", x - 2, y - 3, w + 4, 14, l.x0);
			break;
		case 4:
			Tile(c, "SP_ROCK1", x, y + 5, w, h - 5, l.x0, l.y, 0xffa8c8f0);
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff0a1830, 0.2, int(max(0, x)), int(y + 26 + i * 15), int(min(x + w, WIDE) - max(0, x)), HIGH);
			Edges(c, x, y + 5, w, h - 5);
			Tile(c, "RGSNOW", x - 2, y - 4, w + 4, 20, l.x0);
			break;
		case 5:
			Tile(c, l.thick ? "SUPPORT2" : "METAL1", x, y + 12, w, h - 12, l.x0, 0, 0xff8ca0b8);
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff060a12, 0.2, int(max(0, x)), int(y + 28 + i * 13), int(min(x + w, WIDE) - max(0, x)), HIGH);
			Tile(c, "RGDECK", x, y, w, 16, l.x0);
			break;
		case 6:
			Tile(c, "SP_HOT1", x, y + 6, w, h - 6, l.x0, 0, 0xffc8a098);
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff140202, 0.2, int(max(0, x)), int(y + 28 + i * 13), int(min(x + w, WIDE) - max(0, x)), HIGH);
			Edges(c, x, y + 6, w, h - 6);
			Tile(c, "SKSPINE2", x, y - 2, w, 12, l.x0, 42, 0xffe0c0b0);
			Dot_(c, x, y + 10, w, 2, 0xff280806);
			break;
		case 3:
			Tile(c, "SKINTEK2", x, y + 6, w, h - 6, l.x0, 0, Lit(150, 120, 130));
			if (!l.thick) for (int i = 0; i < 4; i++) c.Dim(0xff10040a, 0.2, int(max(0, x)), int(y + 30 + i * 12), int(min(x + w, WIDE) - max(0, x)), HIGH);
			Edges(c, x, y + 6, w, h - 6);
			Tile(c, "METAL", x, y + 3, w, 8, l.x0, 0, 0xffe0c8c8);
			Tile(c, "RGFLESH", x, y - 3, w, 16, l.x0);
			break;
		}
	}
	private static void Edges(Canvas c, double x, double y, double w, double h)
	{
		Dot_(c, x, y, 2, h, 0xff14100c);
		Dot_(c, x + w - 2, y, 2, h, 0xff0c0808);
	}

	static void World(Canvas c, RGGame g, double f, double cx, double cy)
	{
		c.Clear(0, 0, WIDE, HIGH, 0xff000000);
		Place(c, g, cx, cy);
		int t = g.clock;
		for (int i = 0; i < g.decos.Size(); i++)
		{
			let d = g.decos[i];
			double x = d.x - cx, y = d.y - cy;
			if (x < -200 || x > WIDE + 200) continue;
			switch (d.what)
			{
			case 0: Stand(c, "TRE2A0", x, y + 4, false, 0xff7c8c70); break;
			case 1: Stand(c, "TRE2A0", x, y + 4, true, 0xff6c7c64); break;
			case 2: Stand(c, "TRE1A0", x, y + 2, false, 0xffa08c80); break;
			case 3: Tile(c, "GSTONE1", x - 70, 0, 120, HIGH, 0, 0, 0xff8c9c8c); Tile(c, "SUPPORT2", x - 78, 0, 14, HIGH, 0, 0, 0xff808890); Tile(c, "SUPPORT2", x + 44, 0, 14, HIGH, 20, 0, 0xff707880); Tile(c, "SUPPORT2", x - 64, y - 96, 108, 14, 0, 40, 0xff808890); Dot_(c, x - 52, y - 82, 84, 82, 0xff0a0e0c); break;		// a gate
			case 4: Tile(c, "SP_ROCK1", x - 70, y - 330, 150, 340, 0, 0, 0xffa0644c); break;
			case 5: Tile(c, "SKINTEK1", x - 20, y - 420, 190, 430, 0, 0, 0xffb8a0a0); Tile(c, "SUPPORT3", x - 34, y - 420, 16, 430, 0, 0, 0xffa09090); Tile(c, "SUPPORT3", x + 168, y - 420, 16, 430, 0, 0, 0xffa09090); Tile(c, "SKINFACE", x + 20, y - 108, 110, 112, 30, 10, Lit(150 + 40 * sin(t * 5), 60, 70)); break;
			case 6: Stand(c, "GOR1A0", x, y + 68, false, 0xffb09098); break;
			case 7: Stand(c, "COL5A0", x, y + 2, false, 0xffc0a0a0); break;
			case 8: Stand(c, String.Format("CEYE%c0", 65 + t / 8 % 3), x, y + 2, false, 0xffd8c8c8); break;
			case 9: Stand(c, "POL5A0", x, y + 4, false); break;
			case 11: Stand(c, "RGPINE0", x, y + 4, false); break;
			case 12: Stand(c, "RGPINE1", x, y + 4, true); break;
			case 13: Tile(c, "SP_ROCK1", x - 80, 0, 170, HIGH, 0, 0, 0xff90b0d8); break;
			case 14: Tile(c, "SHAWN2", x - 60, 0, 130, HIGH, 0, 0, 0xff8ca0b4); Tile(c, "BIGDOOR2", x - 54, y - 120, 118, 122, 5, 4, 0xff9cb0c0); Dot_(c, x - 60, 0, 3, HIGH, 0xffc8dce8); Dot_(c, x + 67, 0, 3, HIGH, 0xff182028); break;
			case 15: Tile(c, "MARBLE2", x - 90, 0, 190, HIGH, 0, 0, 0xffb08078); Tile(c, "MARBFACE", x - 60, y - 212, 128, 128, 0, 0, 0xffd09088); Tile(c, "SP_HOT1", x - 90, y - 84, 190, 86, 0, 0, 0xff702020); Dot_(c, x - 40, y - 78, 84, 80, 0xff100204); break;
			case 16: Stand(c, String.Format("TRED%c0", 65 + t / 4 % 4), x, y + 2, false); break;
			case 17: Stand(c, "POL1A0", x, y + 4, false); break;
			case 18: Stand(c, "POL2A0", x, y + 4, false); break;
			case 19: Stand(c, String.Format("FSKU%c0", 65 + t / 5 % 3), x, y + 6, false); break;
			case 20: Stand(c, "GOR5A0", x, y + 60, false, 0xffc09090); break;
			case 10: Stand(c, "GOR3A0", x, y + 84, false, 0xffb09098); break;
			}
		}
		// what the water hides, the ground, and what is set into the walls
		for (int i = 0; i < g.ledges.Size(); i++) Ground(c, g, g.ledges[i], cx, cy);
		for (int i = 0; i < g.walls.Size(); i++) BossWall(c, g, g.walls[i], cx, cy);
		for (int i = 0; i < g.gates.Size(); i++) Gate(c, g, g.gates[i], cx, cy);
		for (int i = 0; i < g.foes.Size(); i++) if (g.foes[i].kind == RGFoe.FOE_Turret || g.foes[i].kind >= RGFoe.FOE_Head && g.foes[i].kind < RGFoe.FOE_Rock || g.foes[i].kind >= RGFoe.FOE_Sac) Foe(c, g, g.foes[i], f, cx, cy);
		Bits(c, g, f, cx, cy, false);
		for (int i = 0; i < g.foes.Size(); i++) if (g.foes[i].kind < RGFoe.FOE_Turret || g.foes[i].kind >= RGFoe.FOE_Rock && g.foes[i].kind < RGFoe.FOE_Sac) Foe(c, g, g.foes[i], f, cx, cy);
		// what has fallen out of something
		for (int i = 0; i < g.tags.Size(); i++) Tag(c, g.tags[i].letter, Mid(g.tags[i].ox, g.tags[i].x, f) - cx, Mid(g.tags[i].oy, g.tags[i].y, f) - cy + (g.tags[i].rests ? sin(t * 8) * 1.5 : 0), t);
		// him
		double x = Mid(g.ox, g.x, f) - cx, y = Mid(g.oy, g.y, f) - cy;
		if (g.dead) Down(c, g, x, y);
		else if (!(g.safe > 0 && g.safe < 1000 && t / 2 % 2) || g.barrier > 0)
		{
			Color tint = 0xffffffff, white = 0;
			if (g.barrier > 0 && (g.barrier > 60 || g.barrier / 4 % 2))
			{
				static const Color glow[] = { 0x90ff3030, 0x90ffd030, 0x9040ff60, 0x9030c0ff, 0x90c050ff, 0x90ffffff };
				white = glow[t / 2 % 6];
			}
			if (g.swims) c.SetClipRect(0, 0, WIDE, int(clamp(321 - cy, 1, HIGH)));
			Man(c, g, x, y, tint, white);
			if (g.swims) c.ClearClipRect();
			if (g.kick == 3 || g.kick == 2)
			{
				double mx, my;
				[mx, my] = RGGame.Muzzle(x, y, g.dir, g.aim, g.prone, g.ball, g.swims);
				if (!g.ball) At(c, "RGPOP0", mx, my, t * 40, 0.42);
			}
		}
		for (int i = 0; i < g.waters.Size(); i++)
		{
			let w = g.waters[i];
			double a = w.x0 - cx, b = w.x1 - w.x0, yy = w.y - cy;
			if (a > WIDE || a + b < 0) continue;
			double l = max(0, a), r = min(double(WIDE), a + b);
			c.Dim(0xff1c5a78, 0.62, int(l), int(yy + 6), int(r - l), HIGH);
			Tile(c, String.Format("RGWAVE%d", t / 6 % 4), l, yy - 2, r - l, 10, l + cx + t * 0.5);
			for (int k = 0; k < 9; k++) { double q = (w.x0 + k * 97 + sin(t * 1.1 + k * 50) * 20) - cx; if (q > l && q + 18 < r) Dot_(c, q, yy + 14 + k * 23 % 30, 18 - k % 3 * 4, 1, 0xff3c88a8); }
		}
		Bits(c, g, f, cx, cy, true);
		for (int i = 0; i < g.shots.Size(); i++)
		{
			let s = g.shots[i];
			double a = Mid(s.ox, s.x, f) - cx, b = Mid(s.oy, s.y, f) - cy;
			switch (s.kind)
			{
			case 0: At(c, "RGSHOTR", a, b); break;
			case 1: At(c, "RGSHOTS", a, b); break;
			case 2: At(c, "RGSHOTM", a, b, s.turn); break;
			case 3: At(c, "RGSHOTL", a, b, s.turn); break;
			case 4: At(c, String.Format("RGSHOTF%d", s.tic / 2 % 4), a, b); break;
			}
		}
		// their bullets lie over everything
		for (int i = 0; i < g.orbs.Size(); i++)
		{
			let o = g.orbs[i];
			At(c, String.Format("RGORB%c%d", 65 + o.look, o.tic / 3 % 4), Mid(o.ox, o.x, f) - cx, Mid(o.oy, o.y, f) - cy, 0, o.falls ? 1.5 : 1);
		}
		// right before your eyes: leaves, or snow
		for (int i = 0; i < g.zones.Size(); i++)
		{
			double l = max(0, (i ? g.zones[i].x : -9999) - cx), q = min(double(WIDE), (i + 1 < g.zones.Size() ? g.zones[i + 1].x : 999999) - cx);
			if (q <= l) continue;
			if (g.zones[i].look == 0) Tile(c, "RGLEAF2", l, -46, q - l, 92, cx * 1.3 + l);
			if (g.zones[i].look == 5) for (int k = 0; k < 90; k++)
			{
				double v = 1 + k % 3 * 0.8, a = k * 71.3 - t * v * 1.6 - cx * (0.5 + k % 3 * 0.35), b = (k * 37.7 + t * v * 1.9) % HIGH;
				a -= floor(a / WIDE) * WIDE;
				if (a > l && a < q) Dot_(c, a, b, 1 + k % 3 / 2., 1 + k % 3, k % 3 ? 0xffe8f4ff : 0xff88a8d0);
			}
		}
	}
	private static void Gate(Canvas c, RGGame g, RGGate o, double cx, double cy)
	{
		double x = o.x - cx, y = o.y - cy;
		if (x < -40 || x > WIDE + 40) return;
		double top = o.kind == 2 ? y - 62 : 38;
		if (o.kind == 0)
		{
			Tile(c, "SUPPORT2", x - 9, top, 18, o.open ? 26 : y - top, 20, 0, o.open ? 0xff605858 : 0xff8c9ca8);
			if (o.open) return;
			// what burns in it
			for (int k = 0; k < 3; k++)
			{
				double a = x - 22 - k % 2 * 3, b = top;
				Color tint = k == 2 ? 0xffffffff : k ? 0xff60e0ff : 0xff2088e0;
				for (int q = 0; b < y; q++) { double a1 = x - 16 + sin((q * 97 + g.clock * (53 + k * 31)) % 360) * 7, b1 = min(y, b + 13); c.DrawLine(a, b, a1, b1, tint); c.DrawLine(a + 1, b, a1 + 1, b1, tint); a = a1; b = b1; }
			}
			Dot_(c, x - 3, top + 12, 6, 10, g.clock / 6 % 2 ? 0xffff4030 : 0xff601010);
			return;
		}
		At(c, "RGPOST", x, top + 8);
		At(c, "RGPOST", x, y - 7, 180);
		int q = o.tic % 100;
		if (o.on)
		{
			double z = 3 + sin(g.clock * 70) * 1.2;
			Dot_(c, x - z - 2, top + 16, z * 2 + 4, y - top - 30, 0xffb01008);
			Dot_(c, x - z, top + 16, z * 2, y - top - 30, 0xffff5030);
			Dot_(c, x - 1, top + 16, 3, y - top - 30, 0xffffffff);
		}
		else if (q > 78 && q % 4 < 2) Dot_(c, x, top + 16, 1, y - top - 30, 0xffff5030);
	}
	static void Tag(Canvas c, int letter, double x, double y, int t)
	{
		static const String what[] = { "SHOTA0", "MGUNA0", "PLASA0", "LAUNA0", "PSTRA0", "PINVA0" };
		static const String name[] = { "S", "M", "L", "F", "R", "B" };
		String w = letter == 5 ? String.Format("PINV%c0", 65 + t / 6 % 4) : what[letter];
		At(c, w, x, y - 13);
		At(c, "RGTAG" .. name[letter] .. (t / 5 % 2), x, y + 2);
	}
	private static void Down(Canvas c, RGGame g, double x, double y)
	{
		static const String fall[] = { "PLAYH0", "PLAYI0", "PLAYJ0", "PLAYK0", "PLAYL0", "PLAYM0", "PLAYN0" };
		if (g.deadTic > 48 && g.clock / 2 % 2) return;
		if (!g.ground) { At(c, "PLAYH0", x, y - 25, -g.deadTic * 13 * g.dir, 1, g.dir > 0, 0xffffffff, g.deadTic < 4 ? Color(200, 255, 255, 255) : Color(0, 0, 0, 0)); return; }
		Stand(c, fall[clamp(2 + g.deadTic / 5, 3, 6)], x, y, g.dir > 0);
	}
	private static void Foe(Canvas c, RGGame g, RGFoe o, double f, double cx, double cy)
	{
		if (o.dead) return;
		double x = Mid(o.ox, o.x, f) - cx, y = Mid(o.oy, o.y, f) - cy;
		if (x < -120 || x > WIDE + 120 || y < -150 || y > HIGH + 150) return;
		Color white = o.flash > 1 ? Color(190, 255, 255, 255) : Color(0, 0, 0, 0);
		switch (o.kind)
		{
		case RGFoe.FOE_Runner:
			if (o.who == 0) Pic(c, o.ledge < 0 ? "RGTRAJ0" : String.Format("RGTRAR%d", o.step / 3 % 6), x - 32, y - 61, 0xffffffff, o.dir < 0);
			else
			{
				String n = o.who == 2 ? "SARG" : "TROO";
				Stand(c, Side(n .. String.Format("%c", o.ledge < 0 ? 65 : 65 + o.step / (o.who == 2 ? 2 : 3) % 4)), x, y, o.dir > 0);
			}
			break;
		case RGFoe.FOE_Sniper:
			if (o.who == 2) Pic(c, "RGTRBL0", x - 32 - (o.shots ? o.dir * 2 : 0), y - 61, 0xffffffff, o.dir < 0);
			else if (o.who == 0) Pic(c, String.Format("RGTRBA%d", o.phase || o.shots ? o.aim : min(o.aim, 1)), x - 32 - (o.shots ? o.dir * 2 : 0), y - 61, 0xffffffff, o.dir < 0);
			else Stand(c, Side(String.Format("TROO%c", o.shots ? 71 : o.phase ? 69 + o.tic / 5 % 2 : 65)), x, y, o.dir > 0);
			break;
		case RGFoe.FOE_Turret:
			At(c, String.Format("RGT%d", o.phase), x, y, 0, 1, false, 0xffffffff, white);
			if (o.phase == 2) { Barrel(c, "RGTGUN", x, y, o.aim * 30, o.step % 44 >= 30 && o.step % 44 < 34 ? 5 : 9, white); if (o.step % 44 > 20 && o.step % 44 < 30) At(c, "RGORBA1", x + cos(o.aim * 30) * 25, y + sin(o.aim * 30) * 25, 0, (o.step % 44 - 19) * 0.08); }
			break;
		case RGFoe.FOE_Head:
			At(c, "RGCORE1", x, o.baseY - cy, 0, 1.05, false, 0xff90486a);
			At(c, String.Format("HEAD%c1", 65 + o.phase), x, y, 0, 0.86, false, 0xffffffff, white);
			break;
		case RGFoe.FOE_Node: At(c, String.Format("RGNODE%d", o.tic % 84 > 44 && o.tic % 84 < 62 ? 2 : o.tic / 12 % 2), x, y, 0, 1, false, 0xffffffff, white); break;
		case RGFoe.FOE_Rock: At(c, String.Format("RGROCK%d", o.tic / 4 % 4), x, y, 0, 1, false, 0xffffffff, white); break;
		case RGFoe.FOE_Soul: Stand(c, String.Format("SKUL%c7%c3", 65 + o.tic / 4 % 2, 65 + o.tic / 4 % 2), x, y + 20, o.dir < 0, 0xffffffff, white); break;
		case RGFoe.FOE_Sac: { int k = o.tic % 118; At(c, String.Format("RGSAC%d", k > 78 ? k / 2 % 3 : int(1 + sin(o.tic * 9) * 1.4)), x, y - 26, 0, 1, false, 0xffffffff, white); break; }
		case RGFoe.FOE_Tank:
			if (o.who == 9)
			{
				Big(c, String.Format("RGTANK%d", o.skip / 2 % 3), x + (o.shots ? o.shots : 0), y + 1, 2, false, white);
				if (o.shots > 4) At(c, "RGPOP1", x - 146, y - 62, g.clock * 50, 1.1);
				break;
			}
			At(c, String.Format("RGTANK%d", o.skip / 2 % 3), x + (o.shots ? 3 : 0), y - 40, 0, 1, false, 0xffffffff, white);
			if (o.shots > 2) At(c, "RGPOP0", x - 72, y - 31, g.clock * 50, 0.8);
			break;
		case RGFoe.FOE_Lord:
		{
			String n = o.phase == 0 ? String.Format("BOSS%c3%c7", 65 + o.step / 6 % 4, 65 + o.step / 6 % 4) : o.shots > 4 ? "BOSSF3" : o.shots ? "BOSSG3" : "BOSSE3";
			Big(c, n, x, y, 2, o.dir > 0, white);
			break;
		}
		case RGFoe.FOE_Heart:
		{
			double k = sin(g.bossTic * 12.);
			// what it hangs on
			for (int i = 0; i < 5; i++)
			{
				static const int ax[] = { -34, 10, 62, -150, 220 };
				static const int ay[] = { -150, -150, -150, 20, -30 };
				static const int bx[] = { -36, 12, 64, -76, 78 };
				static const int by[] = { -74, -80, -72, 4, -14 };
				static const int th[] = { 22, 30, 20, 16, 16 };
				Artery(c, x + ax[i], y + ay[i], x + bx[i], y + by[i], th[i] + k * 1.5, g.clock);
			}
			At(c, String.Format("RGHEART%d", g.bossTic % 30 < 4 ? 1 : g.bossTic % 30 < 10 ? 2 : g.bossTic % 30 < 14 ? 3 : 0), x, y, 0, 1, false, o.shut ? 0xffb8a0b8 : 0xffffffff, white);
			At(c, String.Format("RGEYE%d", o.phase), x - 8, y + 6, 0, 1, false, 0xffffffff, white);
			break;
		}
		case RGFoe.FOE_Box: At(c, String.Format("RGBOX%d", o.phase), x, y, 0, 1, false, 0xffffffff, white); break;
		case RGFoe.FOE_Flyer: At(c, String.Format("RGCAPS%d", o.tic / 4 % 2), x, y, 0, 1, false, 0xffffffff, white); break;
		case RGFoe.FOE_Gun:
			At(c, "RGU2", x, y, 0, 1, false, 0xffffffff, white);
			Barrel(c, "RGUGUN", x, y, o.aim * 30, 14, white);
			break;
		case RGFoe.FOE_Core:
		{
			double wide = o.shut ? 0 : min(1, o.step / 7.);
			if (o.shut && o.step < 7) wide = 1 - o.step / 7.;
			Dot_(c, x - 38, y - 42, 78, 84, 0xff0a0206);
			if (wide > 0) At(c, String.Format("RGCORE%d", o.tic / 5 % 3), x, y, 0, 1, false, 0xffffffff, white);
			// its door: two halves, and it flashes before it opens
			bool lit = o.shut && o.phase > 0 && o.tic / 3 % 2;
			int h = int(42 * (1 - wide));
			if (h > 0)
			{
				Color tint = lit ? 0xffffffff : 0xffa88890;
				Tile(c, "BIGDOOR2", x - 38, y - 42, 78, h, 25, 44 + 42 - h, tint);
				Tile(c, "BIGDOOR2", x - 38, y + 42 - h, 78, h, 25, 2, tint);
				Dot_(c, x - 38, y - 42 + h - 2, 78, 2, lit ? 0xffff5030 : 0xff201418);
			}
			c.DrawLineFrame(0xff1a1014, int(x - 40), int(y - 44), 82, 88, 3);
			break;
		}
		}
	}
	private static void Barrel(Canvas c, String n, double x, double y, double turn, double reach, Color white)
	{
		let t = Tex(n);
		Vector2 z = TexMan.GetScaledSize(t);
		c.DrawTexture(t, false, x, y, DTA_LeftOffsetF, -reach + 6., DTA_TopOffsetF, z.y / 2, DTA_Rotate, -turn, DTA_ColorOverlay, white);
	}
	// one of Doom's own, twice as big
	private static void Big(Canvas c, String n, double x, double y, double size, bool flip, Color white, Color tint = 0xffffffff)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * size;
		c.DrawTexture(t, false, floor(x - z.x / 2 + 0.5), floor(y - z.y + 2.5), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_FlipX, flip, DTA_ColorOverlay, white, DTA_Color, tint);
	}
	private static void Artery(Canvas c, double ax, double ay, double bx, double by, double thick, int t)
	{
		int n = max(1, int((abs(bx - ax) + abs(by - ay)) / 5));
		for (int i = 0; i <= n; i++)
		{
			double k = i / double(n), x = ax + (bx - ax) * k, y = ay + (by - ay) * k, w = thick * 0.5 * (1 + 0.16 * sin(i * 62 - t * 14));
			if (abs(by - ay) > abs(bx - ax))
			{
				x += sin(k * 200 + ax) * 7;
				Dot_(c, x - w - 1, y, w * 2 + 2, 6, 0xff14020a);
				Dot_(c, x - w, y, w * 2, 6, 0xff7c1438);
				Dot_(c, x - w * 0.7, y, w * 0.8, 6, 0xffd84850);
				if (i % 3 == 0) Dot_(c, x - w, y, w * 2, 1, 0xff4c0a2c);
			}
			else
			{
				y += sin(k * 200 + ay) * 6;
				Dot_(c, x, y - w - 1, 6, w * 2 + 2, 0xff14020a);
				Dot_(c, x, y - w, 6, w * 2, 0xff7c1438);
				Dot_(c, x, y - w * 0.7, 6, w * 0.8, 0xffd84850);
				if (i % 3 == 0) Dot_(c, x, y - w, 1, w * 2, 0xff4c0a2c);
			}
		}
	}
	private static void BossWall(Canvas c, RGGame g, RGWall o, double cx, double cy)
	{
		double x0 = o.x - cx, y0 = o.y - cy;
		if (x0 > WIDE || x0 < -270) return;
		double beat = 0.5 + 0.5 * sin(g.clock * 6);
		// behind it: the way on
		Tile(c, o.kind == 1 ? "TEKWALL1" : "SP_ROCK1", x0 + 6, y0, 246, 300, 0, 0, o.kind == 1 ? 0xff30404c : 0xff50302a);
		bool whole = false;
		for (int i = 0; i < 60; i++) if (!o.gone[i])
		{
			whole = true;
			double x = x0 + i % 6 * 42, y = y0 + i / 6 * 30;
			int k = i % 6, l = i / 6;
			if (o.kind == 1) Tile(c, k == 0 || k == 5 ? "SUPPORT2" : l == 4 ? "COMPTALL" : "METAL1", x, y, 42, 30, k * 42, l * 30, l == 4 ? 0xffb0c0d0 : 0xffa0b0c4);
			else Tile(c, k == 0 || k == 5 ? "SUPPORT3" : "BIGDOOR2", x, y, 42, 30, k * 42 + 20, l * 30, l % 3 == 2 ? Lit(190 + 40 * beat, 90, 80) : 0xffc09890);
			if (l % 5 == 0) Dot_(c, x, y, 42, 1, o.kind == 1 ? 0xffc0d0dc : 0xffe0b8a8); else Dot_(c, x, y, 42, 1, 0xff4c5862);
			Dot_(c, x, y + 29, 42, 1, 0xff10141a);
			if (k == 0) Dot_(c, x, y, 3, 30, o.kind == 1 ? 0xffe0ecf4 : 0xfff0c8b8);
		}
		if (whole && !g.bossDead) for (int i = 0; i < 4; i++) Dot_(c, x0 + 8 + i * 2, y0 + 20 + i * 76, 4, 10, g.clock / 8 % 4 == i ? 0xffff4030 : 0xff501414);
		// what is left standing of it
		if (!whole) for (int i = 0; i < 6; i++) { double h = 8 + 10 * abs(sin(i * 77)); Tile(c, "SUPPORT2", x0 + i * 42, y0 + 300 - h, 30, h, i * 9, 0, 0xff404850); Tile(c, "METAL1", x0 + i * 42, y0, 42, 12 + 12 * abs(sin(i * 51)), i * 9, 0, 0xff404850); }
	}
	private static void Bits(Canvas c, RGGame g, double f, double cx, double cy, bool over)
	{
		static const String imp[] = { "TROOI0", "TROOJ0", "TROOK0", "TROOL0", "TROOM0" };
		static const String dog[] = { "SARGI0", "SARGJ0", "SARGK0", "SARGL0", "SARGM0", "SARGN0" };
		static const String torn[] = { "TROON0", "TROOO0", "TROOP0", "TROOQ0", "TROOR0", "TROOS0", "TROOT0", "TROOU0" };
		static const String head[] = { "HEADG0", "HEADH0", "HEADI0", "HEADJ0", "HEADK0", "HEADL0" };
		for (int i = 0; i < g.fx.Size(); i++)
		{
			let o = g.fx[i];
			if (o.tic < 0 || (o.kind == RGFx.FX_Corpse) == over) continue;
			double x = Mid(o.ox, o.x, f) - cx, y = Mid(o.oy, o.y, f) - cy;
			switch (o.kind)
			{
			case RGFx.FX_Pop: At(c, String.Format("RGPOP%d", clamp(o.tic / 2, 0, 3)), x, y, 0, o.size); break;
			case RGFx.FX_Boom:
				if (o.tic < 2) At(c, "RGPOP1", x, y, 0, o.size);
				else if (o.tic < 7) At(c, "MISLB0", x, y, o.turn, o.size);
				else if (o.tic < 11) At(c, "MISLB0", x, y, o.turn + 90, o.size * 1.12, false, 0xffd07840);
				else { At(c, "MISLC0", x, y - 3, o.turn, o.size * 0.95, false, 0xff806050, 0, 0.5); }
				break;
			case RGFx.FX_Bit:
			case RGFx.FX_Drop: if (o.rests) Dot_(c, x - 1, y, o.size + 2, 1, o.tint); else Dot_(c, x, y, o.size, o.size, o.tint); break;
			case RGFx.FX_Body: At(c, o.look ? "RGTRBH0" : "RGTRAH0", x, y, o.turn, 1, o.dir < 0, 0xffffffff, o.tic < 4 || o.tic > o.life - 6 && o.tic % 2 ? Color(220, 255, 255, 255) : Color(0, 0, 0, 0)); break;
			case RGFx.FX_Corpse:
			{
				Color white = o.tic < 4 ? Color(200, 255, 255, 255) : Color(0, 0, 0, 0);
				String n = o.look == 1 ? imp[min(4, o.tic / 4)] : o.look == 2 ? dog[min(5, o.tic / 4)] : o.look == 3 ? torn[min(7, o.tic / 4)] : head[min(5, o.tic / 5)];
				if (o.look == 5) { static const String lord[] = { "BOSSI0", "BOSSJ0", "BOSSK0", "BOSSL0", "BOSSM0", "BOSSN0", "BOSSO0" }; Big(c, lord[min(6, o.tic / 6)], x, y, 2, o.dir > 0, white); break; }
				Stand(c, n, x, y, o.dir > 0, 0xffffffff, white);
				break;
			}
			case RGFx.FX_Score: Say(c, String.Format("%d", o.look), x, y - 10, 1, o.tic / 3 % 2 ? 0xffffffff : 0xffffd24a); break;
			case RGFx.FX_Smoke: { double z = o.size * (0.6 + o.tic / 22.); int q = 74 - o.tic; c.Dim(Color(255, q, q, q + 4), 0.6 * (1 - o.tic / double(o.life)), int(x - z / 2), int(y - z / 2), int(z), int(z)); c.Dim(Color(255, q, q, q + 4), 0.5 * (1 - o.tic / double(o.life)), int(x - z / 2 + 2), int(y - z / 2 - 2), int(z), int(z)); break; }
			case RGFx.FX_Plank: At(c, "RGDECK", x, y, o.turn, 0.4); break;
			}
		}
	}

	static void Hud(Canvas c, RGGame g)
	{
		if (g.mode == RGGame.ST_Demo) return;
		static const String name[] = { "R", "S", "M", "L", "F" };
		static const String tag[] = { "", "RGTAGS0", "RGTAGM0", "RGTAGL0", "RGTAGF0" };
		Say(c, "1UP", 12, 6, 1, 0xffff5a48, -1);
		Say(c, String.Format("%06d", g.score), 12, 15, 2, 0xffffffff, -1);
		Say(c, "HI", WIDE / 2, 6, 1, 0xffff5a48);
		Say(c, String.Format("%06d", max(g.hi, g.score)), WIDE / 2, 15, 2, 0xffffffff);
		// how many of him are left: helmets
		for (int i = 0; i < min(6, g.lives); i++) Cut(c, "PLAYE3E7", 4, 0, 20, 11, 4, 0, 130 + i * 20, 14, 0, 1, 0xffffffff, 0);
		// what he holds
		double x = WIDE - 30;
		if (g.gun) At(c, tag[g.gun], x, 20); else { c.DrawLineFrame(0xff8a90a0, int(x - 14), 10, 28, 19, 1); Say(c, "-", x, 15, 2, 0xffb0b8c8); }
		if (g.rapid) At(c, "RGTAGR0", x - 34, 20);
		if (g.barrier > 0 && (g.barrier > 60 || g.clock / 4 % 2)) { At(c, "RGTAGB0", x - 34 * (1 + g.rapid), 20); }
		// how far
		double far = clamp(g.Gone() / max(1, g.whole), 0, 1);
		Dot_(c, 440, 18, 84, 5, 0xff0c0a10);
		Dot_(c, 441, 19, 82, 3, 0xff3a3e4c);
		Dot_(c, 441, 19, 82 * far, 3, 0xffffd24a);
		for (int i = 1; i < g.starts.Size(); i++) Dot_(c, 441 + 82 * (g.starts[i].x - g.starts[i].y) / max(1, g.whole), 17, 1, 7, 0xff8a90a0);
		if (g.cleared && g.goTic > 20 && g.goTic / 9 % 2) { Say(c, "GO", WIDE - 62, 150, 4, 0xffffd24a); for (int i = 0; i < 9; i++) Dot_(c, WIDE - 32 + i, 153 + i, 2, 20 - i * 2, 0xffffd24a); }
		if (g.warnTic > 0 && g.warnTic / 5 % 2) { for (int i = 0; i < 12; i++) Dot_(c, 22 - i, 250 - i, 2, i * 2 + 2, 0xffff4030); Say(c, "!", 34, 240, 3, 0xffff4030); }
		Cut(c, "PLAYE3E7", 4, 0, 20, 11, 14, 6, 441 + 82 * far, 20, 0, 1, 0xffffffff, 0);
	}

	static void Front(Canvas c, RGGame g, double f, bool demo = false)
	{
		int t = g.stateTic;
		if (demo)
		{
			if (g.clock / 18 % 2) Say(c, "PRESS FIRE", WIDE / 2, 318, 2, 0xffffffff);
			At(c, "RGLOGO", WIDE / 2, 34, 0, 0.5);
			return;
		}
		double cx = 260 + (t + f) * 1.1;
		c.Clear(0, 0, WIDE, HIGH, 0xff000000);
		Back_(c, g, 0, 0, WIDE, cx, 0);
		c.Dim(0xff000000, 0.45, 0, 0, WIDE, HIGH);
		// it drops in from above, and something gives way
		double k = min(1, (t + f) / 11.), y = 110 - 190 * (1 - k * k);
		if (t > 11 && t < 22) y += sin((t + f) * 90) * (22 - t) * 0.5;
		At(c, "RGLOGO", WIDE / 2, y);
		if (t >= 11 && t < 14) c.Dim(0xffffffff, 0.7 - (t - 11) * 0.2, 0, 0, WIDE, HIGH);
		if (t > 26)
		{
			double x = min(WIDE / 2. - 70, (t - 26 + f) * 7 - 40);
			Marine(c, x, 272, x < WIDE / 2. - 70, t);
			for (int i = 0; i < 3; i++)
			{
				double e = max(WIDE / 2. + 60 + i * 44, WIDE + 60 + i * 50 - (t - 26 + f) * 6);
				bool runs = e > WIDE / 2. + 60 + i * 44;
				if (i == 1) Stand(c, Side(String.Format("TROO%c", runs ? 65 + t / 4 % 4 : 69)), e, 272, false);
				else Pic(c, runs ? String.Format("RGTRAR%d", (t / 3 + i) % 6) : i ? "RGTRAR0" : "RGTRBA2", e - 32, 211, 0xffffffff, true);
			}
		}
		if (t > 50 && t / 14 % 3) Say(c, "PRESS FIRE", WIDE / 2, 306, 3, 0xffffffff);
		Say(c, String.Format("HI  %06d", g.hi), WIDE / 2, 178, 2, 0xffffd24a);
		if (g.from < g.starts.Size()) Say(c, String.Format("STAGE %d  %s", g.from + 1, g.starts[g.from].name), WIDE / 2, 334, 2, g.from ? 0xff50d8ff : 0xff8a90a0);
		for (int k = 0; k < 7; k++) { Dot_(c, WIDE / 2 - 190 + k, 340 - k, 1, k * 2 + 1, 0xffffd24a); Dot_(c, WIDE / 2 + 190 - k, 340 - k, 1, k * 2 + 1, 0xffffd24a); }
	}
	private static void Marine(Canvas c, double x, double y, bool runs, int t)
	{
		if (runs) Stand(c, Side(String.Format("PLAY%c", 65 + t / 4 % 4)), x, y, true);
		else Stand(c, t / 3 % 8 == 0 ? "PLAYF3F7" : "PLAYE3E7", x, y, true);
	}
}
