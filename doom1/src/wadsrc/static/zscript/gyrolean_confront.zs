// CONFRONT. The run and gun that stands in one of Dracea's machines: Doom's Marine, seen from the side, in somebody else's game. Who
// lives in there are the troopers; what has come through the crack with him are imps, demons and heads. Nobody counts bullets.
// The picture has 256 by 240 dots, and is as wide as the screens were then. The stage is measured finer: two of its own for one dot, so that
// 512 by 480 of it can be seen. What is above and below the old 360 is only sky and rock. The stage is in glean/confront.txt (rg/level.py).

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
	enum EKind { FOE_Runner, FOE_Sniper, FOE_Turret, FOE_Head, FOE_Box, FOE_Flyer, FOE_Gun, FOE_Core, FOE_Node, FOE_Rock, FOE_Tank, FOE_Soul, FOE_Sac, FOE_Lord, FOE_Heart, FOE_Mum }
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
	const WIDE = 512;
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
	double gateX;				// the hole in the snow, and since when it takes him. deep: for how long he has been falling
	int gateTic, deep;
	int panTic, outTic;			// the camera goes ahead to who is waiting there. And: he has gone, so long already
	RGHall hall;				// the base: there one looks into it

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
		if (bossOn && boss == 5 && bossTic < 74) return;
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
		hall = null;
		panTic = outTic = gateTic = deep = 0;
		gateX = 0;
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
				if (k.kind == 5) gateX = k.x + 128 + 404;
				if (k.kind != 3) k.x += 128;			// (the picture ends where it always did)
				if (k.kind > 2) continue;
				let a = new("RGWall");
				a.x = k.x + 272; a.y = v[2]; a.kind = k.kind;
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
	clearscope double Gone() const { return hall ? hall.Far() : camX - camY; }		// how far you are
	clearscope bool Seen(double px, double py, double rim = 0) const { return px > camX - rim && px < camX + WIDE + rim && py > camY - 60 - rim && py < camY + HIGH + 60 + rim; }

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
		goTic = warnTic = panTic = outTic = gateTic = deep = 0;
		shake = whiteTic = 0;
		zone = toZone;
		From_(starts[zone].x, starts[zone].y);
		hall = zone == 1 ? RGHall.Make(self) : null;
		vx = vy = 0;
		dir = 1; aim = 0;
		ball = prone = swims = ducks = ground = dead = false;
		ledge = skip = -1;
		// he stands there already
		int l = hall ? -1 : Under(x, camY + 60, camY + HIGH);
		if (hall) hall.Stand();
		if (l >= 0 && (zone == 2 || zone == 4)) { y = oy = camY - 50; x = ox = camX + 110; ball = true; vy = 2; }		// (from above: from the lift, and down the stairs)
		else if (l >= 0) { y = oy = ledges[l].y; ledge = l; ground = true; air = 0; }
		safe = 60;
		unhurt = true;
		bonus = 0;
		mode = ST_Play;
		stateTic = 0;
		fadeTic = hall ? 0 : 12;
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
	void Fresh(bool first)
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
		if (gateTic) gateTic++;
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
			if (stateTic >= (go && stateTic > 30 ? 30 : 105)) Enter();
			break;
		case ST_Clear:
			Bits();
			if (stateTic > 70 && (go || stateTic > 35 * 12)) Title();
			break;
		}
	}

	private void World()
	{
		if (hall) { hall.Tick(); zoneTic++; return; }
		if (flees) { ix = 1; iy = 0; }
		if (cleared && (!gateTic || deep || outTic)) { ix = goTic > 46 && !outTic && !deep ? 1 : 0; iy = 0; fire = fireNew = jumpNew = false; }
		DoPlans();
		if (dead) Dying(); else if (deep) Swallowed(); else Him();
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
			if (gateTic && abs(x - gateX) < 40)
			{
				// the skin gives way, and it has him
				deep = 1;
				ground = prone = false; ball = true;
				vy = 1.5;
				Ring("glean/rgskin");
				for (int i = 0; i < 22; i++) Put(RGFx.FX_Bit, x + frandom[RG](-36, 36), y + 4, frandom[RG](-4, 4), frandom[RG](-7, -1), 34, random[RG](2, 5), i % 3 == 0 ? 0xfff06058 : i % 3 == 1 ? 0xff980c24 : 0xffd02838);
				jumpAsked = 0;
				return;
			}
			else if (ledges[ledge].thick && !swims) { skip = ledge; ground = false; vy = 2.5; air = 9; }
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
		x = clamp(x + vx, camX + 14, camX + WIDE + (cleared && !gateTic ? 40 : -14));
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
		if (y > camY + HIGH + 86) Die();
	}
	private void Splash(double at)
	{
		Ring("glean/rgsplash", 0.5, frandom[RG](0.94, 1.06));
		for (int i = 0; i < 9; i++) Put(RGFx.FX_Drop, at + frandom[RG](-12, 12), 320, frandom[RG](-2, 2), frandom[RG](-4.6, -1.5), 22, random[RG](2, 3), i % 3 ? 0xff4a9ab8 : 0xffc8f0f8);
	}
	// where the shot leaves the gun (rg/dots.py has measured it)
	clearscope static double, double Muzzle(double px, double py, int d, int a, bool lies, bool rolls, bool wet)
	{
		if (rolls) return px + cos(a) * 14 * d, py - 24 + sin(a) * 14;
		if (lies) return px + 31 * d, py - 7;
		static const int mx[] = { 1, 20, 29, 21, 10 };
		static const int my[] = { -61, -55, -36, -17, -12 };
		int i = clamp(a / 45 + 2, 0, 4);
		return px + mx[i] * d, py + my[i];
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
	void Dying()
	{
		deadTic++;
		if (!ground && !hall)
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
		if (hall) { Fresh(false); orbs.Clear(); hall.Stand(); return; }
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
		y = oy = camY - 60;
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
			if (panTic && (k == 0x52 || k == 0x43)) { p.done = true; continue; }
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
				let f = AddFoe(RGFoe.FOE_Rock, p.at, camY - 84, 4);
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
	RGFoe AddFoe(int kind, double px, double py, double hp)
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
		case RGFoe.FOE_Tank: return f.x, f.y - 29, 54, 28;
		case RGFoe.FOE_Soul: return f.x, f.y, 15, 14;
		case RGFoe.FOE_Sac: return f.x, f.y - 26, 20, 26;
		case RGFoe.FOE_Lord: return f.x, f.y - 62, 32, 58;
		case RGFoe.FOE_Heart: return f.x, f.y + 4, 50, 54;
		case RGFoe.FOE_Mum: return f.x, f.y + 6, 62, 62;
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
	void Spark(double px, double py)
	{
		for (int i = 0; i < 3; i++) Put(RGFx.FX_Bit, px, py, frandom[RG](-3, 1), frandom[RG](-3, 1), 7, 2, 0xffffe090);
	}
	void Hurt(RGFoe f, double harm, RGShot s)
	{
		if (panTic && (f.kind == RGFoe.FOE_Gun || f.kind == RGFoe.FOE_Heart)) return;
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
		case RGFoe.FOE_Mum:
			Points(15000, fx_, fy_ - 20);
			Beaten();
			Chain(fx_, fy_, 74, 30, 3, 1.4);
			for (int i = 0; i < 60; i++) Put(RGFx.FX_Bit, fx_, fy_, frandom[RG](-8, 8), frandom[RG](-8, 2), 70, random[RG](3, 7), i % 3 == 0 ? 0xfff0d8a0 : i % 3 == 1 ? 0xffc09858 : 0xffff8020);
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
	void Scrap(double px, double py, int n)
	{
		for (int i = 0; i < n; i++) Put(RGFx.FX_Bit, px, py, frandom[RG](-5, 5), frandom[RG](-7.5, 1), 38, random[RG](2, 5), i % 3 == 0 ? 0xffc0c6d0 : i % 3 == 1 ? 0xff5a606c : 0xffffa030);
	}

	private void DoFoes()
	{
		for (int i = foes.Size() - 1; i >= 0; i--)
		{
			let f = foes[i];
			if (f.dead || f.x < camX - 26 && f.vx <= 0 || f.x < camX - 70 || f.y > camY + HIGH + 150 || (f.x > camX + WIDE + 130 && f.kind != RGFoe.FOE_Gun && f.kind != RGFoe.FOE_Core && f.kind < RGFoe.FOE_Sac)) { foes.Delete(i); continue; }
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
		bool far = f.x > camX + 420 - f.who * 30;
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
			if (t > 120 && f.x > camX + 270) { f.x -= 0.9; f.skip++; }
		}
		if (f.shots > 0) f.shots--;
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
		if (px < camX + 4 || py < camY - 120 || py > camY + HIGH + 64) return null;		// (nobody shoots who can't be seen)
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
			if (t.x < camX - 8 || t.y > camY + HIGH + 80) { tags.Delete(i); continue; }
			double a, b, c, d;
			[a, b, c, d] = Body();
			if (dead || t.tic < 8 || t.x - 16 > c || t.x + 16 < a || t.y - 16 > d || t.y + 12 < b) continue;
			Take(t.letter);
			Points(1000, t.x, t.y - 20);
			tags.Delete(i);
		}
	}
	void Take(int what)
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
	void Boom(double px, double py, double size, int late = 0)
	{
		let f = Put(RGFx.FX_Boom, px, py, 0, 0, 15, size, 0);
		if (f) { f.tic = -late; f.turn = random[RG](0, 3) * 90; }
	}
	// one after the other, all over it
	void Chain(double px, double py, double wide, int n, int gap, double size)
	{
		for (int i = 0; i < n; i++) Boom(px + (i ? frandom[RG](-wide, wide) : 0), py + (i ? frandom[RG](-wide, wide) : 0), size * (i ? frandom[RG](0.55, 1) : 1.1), i * gap);
	}
	void Bits()
	{
		for (int i = fx.Size() - 1; i >= 0; i--)
		{
			let f = fx[i];
			f.ox = f.x; f.oy = f.y;
			f.tic++;
			if (f.kind == RGFx.FX_Boom && f.tic == 1 && mode != ST_Clear) Ring("glean/rgpuff", 0.35 * min(1, f.size), frandom[RG](0.8, 1.2));
			if (f.tic > f.life || f.x < camX - 80 || f.y > camY + HIGH + 110)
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
	clearscope RGWall Mine() const
	{
		for (int i = 0; i < walls.Size(); i++) if (walls[i].kind == boss) return walls[i];
		return null;
	}
	// who waits there. He is there already when the camera comes, and wakes when it stands
	private void Meet(int kind, double at)
	{
		if (boss != kind) Waits(kind, at);
		bossOn = true;
		bossTic = 0;
		if (kind == 5) return;			// (it stays quiet for a while)
		Theme();
		Ring("glean/rghatch", 1, 0.5);
	}
	private void Waits(int kind, double at)
	{
		boss = kind;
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
		else if (kind == 3)
		{
			let f = AddFoe(RGFoe.FOE_Lord, at + 390, camY - 120, 75);
			f.dir = -1;
			f.phase = 1;
		}
		else if (kind == 4)
		{
			let f = AddFoe(RGFoe.FOE_Heart, at + 300, camY + 142, 130);
			f.shut = true;
			for (int i = 0; i < 2; i++) AddFoe(RGFoe.FOE_Sac, at + 432 + i * 50, camY + 300, 10).tic = i * 50;
		}
	}
	private void Boss_()
	{
		bossTic++;
		if (bossDead) { Crumbles(); return; }
		if (boss == 5 && bossTic == 75)
		{
			let f = AddFoe(RGFoe.FOE_Mum, camX + 190, camY + 70, 85);
			f.shut = true;
			f.baseY = camY + 70;
			Ring("glean/rgroar", 1, 0.6);
			Theme();
		}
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
			else if (f.kind == RGFoe.FOE_Mum) Hovers(f);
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
	// she is there, she isn't, and then she is somewhere else. While she is there, they come out of her on both sides
	private void Hovers(RGFoe f)
	{
		bool weak = f.hp < f.full * 0.5;
		int stays = weak ? 150 : 178;
		f.step++;
		f.y = f.baseY + sin(bossTic * 4) * 9;
		if (f.phase == 0)				// she comes
		{
			if (f.step < 30) return;
			f.phase = 1; f.step = 0; f.shut = false;
			f.dir = f.x > camX + 200 ? -1 : 1;
			return;
		}
		if (f.phase == 2)				// she goes
		{
			if (f.step < 44) return;
			double was = f.x;
			for (int i = 0; i < 9 && abs(f.x - was) < 90; i++) f.x = camX + frandom[RG](90, 330);
			f.ox = f.x;
			f.phase = 0; f.step = 0;
			Ring("glean/rgroar", 0.5, 0.75);
			return;
		}
		f.x = clamp(f.x + f.dir * (weak ? 1.1 : 0.7), camX + 80, camX + 340);
		if (f.step == 16 || f.step == 74 || weak && f.step == 120)
		{
			int n = 0;
			for (int i = 0; i < foes.Size(); i++) if (foes[i].kind == RGFoe.FOE_Soul && !foes[i].dead) n++;
			if (n < 6) for (int k = -1; k <= 1; k += 2)
			{
				let q = AddFoe(RGFoe.FOE_Soul, f.x + k * 66, f.y + 16, 1);
				q.vx = k * 4; q.vy = -1.2; q.dir = k;
				Put(RGFx.FX_Pop, f.x + k * 66, f.y + 16, 0, 0, 8, 0.8, 0xffffffff);
			}
			Ring("glean/rgspit", 0.7, 1.3);
		}
		// her jaw: it hangs open before it comes, and after
		int t = f.step % 88;
		f.aim = t < 34 || t > 64 ? 0 : t < 40 || t > 58 ? 1 : 2;
		if (t == 46 || weak && t == 54)
		{
			int n = weak ? 3 : 2;
			double a = To(f.x, f.y + 52);
			for (int k = -n; k <= n; k++) Orb_(f.x, f.y + 52, a + k * 17, 3.9, 0);
			Ring("glean/rgcannon", 0.8, 0.6);
		}
		if (f.step < stays) return;
		f.phase = 2; f.step = 0; f.shut = true; f.aim = 0;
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
			if (any) f.aim = 0; else if (++f.aim > 420) { f.aim = 0; AddFoe(RGFoe.FOE_Sac, camX + 456, camY + 300, 8); }
		}
	}
	private void Crumbles()
	{
		endTic++;
		let w = Mine();
		double bx = w ? w.x : camX + 190;
		int till = boss == 4 ? 140 : boss == 3 ? 78 : 96;
		if (boss == 5)
		{
			// she falls to pieces. Nothing stands between him and the hole any more
			if (endTic < 70) return;
			gateTic = 1;
			safe = 99999;
			bossOn = bossDead = false;
			cleared = true;
			goTic = 0;
			if (mode == ST_Play) Song_("rgfan");
			if (unhurt) { bonus = 5000; Points(5000, x, y - 60); }
			return;
		}
		if (w && boss == 1)
		{
			// what held it goes, and then it burns its way through: a passage, as high as he is. The wall itself stands
			shake = max(shake, 3.);
			if (endTic < 22) { if (endTic % 5 == 0) Boom(w.x + 52 + frandom[RG](-34, 34), camY + 250 + frandom[RG](-34, 34), frandom[RG](0.8, 1.3)); }
			else if ((endTic - 22) % 6 == 0 && endTic < 58)
			{
				int k = (endTic - 22) / 6;
				for (int r = 7; r < 10; r++) w.gone[r * 6 + k] = 1;
				for (int q = 0; q < 3; q++) Boom(w.x + 21 + k * 42 + frandom[RG](-12, 12), camY + 216 + q * 32, frandom[RG](0.8, 1.2));
				Scrap(w.x + 21 + k * 42, camY + 250, 8);
				Ring("glean/rgbig", 0.7, 0.9 + k * 0.05);
			}
			if (endTic < 84) return;
			w.dead = true;
			bossOn = bossDead = false;
			cleared = true;
			goTic = 0;
			if (mode == ST_Play) Song_("rgfan");
			if (unhurt) { bonus = 5000; Points(5000, x, y - 60); }
			return;
		}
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
	// the way is free: he goes, by himself, into the dark or out of the picture. For a moment nobody is there, and then it is black
	private void Leaves_()
	{
		goTic++;
		if (outTic) { if (++outTic < (mode == ST_Demo ? 20 : 64)) return; if (mode == ST_Demo) Title(); else Card(zone + 1); return; }
		if (gateTic)
		{
			// (the way out is his to take: onto it, down and jump)
			if (deep > 34) outTic = 42;
			return;
		}
		let w = Mine();
		if (w ? x > w.x + 150 : x > camX + WIDE + 20) outTic = 1;
	}
	// down the throat. It is narrow, and it is not as still as it looked
	private void Swallowed()
	{
		deep++;
		vy = min(vy + FALLS * 0.6, 7);
		x += (gateX - x) * 0.12;
		y += vy;
		roll += 24;
		if (deep % 6 == 0) Put(RGFx.FX_Bit, x + frandom[RG](-20, 20), y, frandom[RG](-1, 1), frandom[RG](-4, -1), 20, 3, 0xffff9020);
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
		double last = flees ? goal - 440 : 1e9;
		RGStop next;
		for (int i = 0; i < stops.Size(); i++) if (!stops[i].done && stops[i].x < last) { last = stops[i].x; next = stops[i]; }
		for (int i = 0; i < climbs.Size(); i++)
		{
			let c = climbs[i];
			if (c.done) continue;
			if (camX >= c.x - 0.5)
			{
				camX = c.x;
				// he stands where they wait for him: it goes up by itself
				if (ground && y <= c.y + 301) panTic = max(panTic, 1);
				if (panTic) { panTic++; camY = max(c.y, camY - 3.4); }
				else camY = max(c.y, camY + clamp((y - 205 - camY) * 0.16, -11, 0));
				if (camY <= c.y + 0.5) { camY = c.y; c.done = true; panTic = 0; }
				return;
			}
			last = min(last, c.x);
		}
		if (next && next.kind != 3 && !bossOn && !cleared && camX >= next.x - 230)
		{
			// there is somebody: it goes ahead, whatever he does, and then it stands still till one of them is dead
			if (!panTic && mode == ST_Play) { S_ChangeMusic("", 0, false, true); tune = ""; Ring("glean/rgwarn", 0.6, 0.75); }
			if (!panTic && next.kind != 5) Waits(next.kind, next.x);
			panTic++;
			camX = min(next.x, camX + 4.4);
			if (camX >= next.x - 0.5 && panTic > 64) { panTic = 0; Meet(next.kind, next.x); }
			return;
		}
		camX = min(last, max(camX, camX + clamp((x - 205 - camX) * 0.25, 0, 9)));
		if (camX > last - 0.5) camX = max(camX, last);
		if (next && next.kind == 3 && !bossOn && !cleared && !Climbing() && camX >= next.x - 0.5 && ground) Meet(next.kind, next.x);
	}

	// ---- it plays with itself
	private void Bot()
	{
		if (hall) { hall.Bot(true); return; }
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
			if (f.kind == RGFoe.FOE_Gun || f.kind == RGFoe.FOE_Lord || f.kind == RGFoe.FOE_Heart || f.kind == RGFoe.FOE_Mum || f.kind == RGFoe.FOE_Core || f.kind == RGFoe.FOE_Tank || f.kind == RGFoe.FOE_Node && f.x > x - 200 && f.x < x + 330) goal_ = f;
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
		if (cleared && gateTic) { ix = x < gateX - 6 ? 1 : x > gateX + 6 ? -1 : 0; if (!ix && ground) { iy = 1; jumpNew = gateTic > 120; } return; }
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
			else if (e.Args[0] > 9 && game.hall) game.hall.To(e.Args[0] / 10);
			else if (e.Args[0] > 9) { game.From_(game.starts[z].x + e.Args[0] / 10 * 10, game.starts[z].y); game.ground = false; }
		}
		game.gun = e.Args[1] % 10;
		game.rapid = e.Args[1] / 10;
		bot = e.Args[2];
	}
	ui Shape2DTransform half;
	override void RenderOverlay(RenderEvent e)
	{
		if (!half) { half = new("Shape2DTransform"); half.Scale((0.5, 0.5)); }
		if (!game) return;
		RGPaint.All(game, e.FracTic, half);
	}
}

// how it looks. On a canvas of its own, so that every dot is as big as the next
class RGPaint ui
{
	const WIDE = RGGame.WIDE;
	const HIGH = 480;
	const ABOVE = 60;			// so much more one sees over the stage
	static TextureID Tex(String n) { return TexMan.CheckForTexture(n, TexMan.Type_Any); }
	static double Mid(double a, double b, double f) { return a + (b - a) * f; }

	// on the dots
	static double On(double v) { return floor(v / 2 + 0.5) * 2; }
	// ours are painted in dots, Doom's own in the stage's measure
	static double Up(String n) { return n.Left(2) == "RG" ? 2 : 1; }
	static void Clip(Canvas c, double x, double y, double w, double h)
	{
		int a = clamp(int(x / 2), 0, WIDE / 2), b = clamp(int(y / 2), 0, HIGH / 2);
		c.SetClipRect(a, b, max(1, clamp(int(ceil((x + w) / 2)), 0, WIDE / 2) - a), max(1, clamp(int(ceil((y + h) / 2)), 0, HIGH / 2) - b));
	}
	static void All(RGGame g, double f, Shape2DTransform half)
	{
		let c = TexMan.GetCanvas("GNCONFR");
		if (!c) return;
		c.SetTransform(half);
		if (g.mode == RGGame.ST_Title) Front(c, g, f);
		else
		{
			double cx = On(Mid(g.ocamX, g.camX, f)), cy = On(Mid(g.ocamY, g.camY, f)) - ABOVE;
			if (g.shake > 0.4)
			{
				cx += On(sin(g.clock * 137) * g.shake);
				cy += On(cos(g.clock * 211) * g.shake);
			}
			if (g.hall) RGHallPaint.All(c, g, g.hall, f, cx, cy); else World(c, g, f, cx, cy);
			if (g.whiteTic > 0) c.Dim(0xffffffff, min(0.35, g.whiteTic / 14.), 0, 0, WIDE, HIGH);
			Hud(c, g);
			if (g.fadeTic > 0) c.Dim(0xff000000, g.fadeTic / 12., 0, 0, WIDE, HIGH);
			if (g.mode == RGGame.ST_Card)
			{
				c.Dim(0xff000000, min(1, (g.stateTic + f) / 11.), 0, 0, WIDE, HIGH);
				if (g.stateTic > 12)
				{
					double k = min(1, (g.stateTic - 12 + f) / 7.);
					Say(c, String.Format("SCORE %06d", g.score), 44, 60, 2, 0xffffffff, -1);
					Say(c, String.Format("HI %06d", max(g.hi, g.score)), WIDE - 44, 60, 2, 0xffff6050, 1);
					Say(c, String.Format("MARINES LEFT  %d", g.lives), 44, 84, 2, 0xffb0b8c8, -1);
					int w = int(170 * k);
					Dot_(c, WIDE / 2 - w, 196, w * 2, 2, 0xffd82818);
					Dot_(c, WIDE / 2 - w, 276, w * 2, 2, 0xffd82818);
					Say(c, String.Format("STAGE %d", g.toZone + 1), WIDE / 2 - (1 - k) * 420, 212, 2, 0xffffd24a);
					Say(c, g.starts[g.toZone].name, WIDE / 2 + (1 - k) * 420, 244, 2, 0xffffffff);
					if (g.bonus && g.stateTic > 24) Say(c, String.Format("NOBODY LOST  +%d", g.bonus), WIDE / 2, 306, 2, 0xff50d8ff);
				}
			}
			if (g.mode == RGGame.ST_Demo) Front(c, g, f, true);
			if (g.mode == RGGame.ST_Over) { c.Dim(0xff000000, min(0.75, g.stateTic / 40.), 0, 0, WIDE, HIGH); Say(c, "GAME OVER", WIDE / 2, 210, 4, 0xffff4030); }
			if (g.mode == RGGame.ST_Ask)
			{
				c.Dim(0xff000000, 0.75, 0, 0, WIDE, HIGH);
				Say(c, "CONTINUE", WIDE / 2, 150, 4, 0xffffffff);
				Say(c, String.Format("%d", 9 - min(9, g.stateTic / 35)), WIDE / 2, 206, 8, 0xffffd24a);
				if (g.clock / 10 % 2) Say(c, "PRESS FIRE", WIDE / 2, 310, 2, 0xffb0b8c8);
			}
			if (g.mode == RGGame.ST_Clear)
			{
				c.Dim(0xff000000, min(0.8, g.stateTic / 30.), 0, 0, WIDE, HIGH);
				Say(c, "YOU GOT OUT", WIDE / 2, 130, 4, 0xffffd24a);
				if (g.stateTic > 25) Say(c, String.Format("MARINES LEFT  %d X 5000", g.lives), WIDE / 2, 214, 2, 0xffffffff);
				if (g.stateTic > 45) Say(c, String.Format("SCORE  %d", g.score), WIDE / 2, 244, 2, 0xffffffff);
				if (g.stateTic > 60 && g.score >= g.hi && g.clock / 8 % 2) Say(c, "BEST SO FAR", WIDE / 2, 274, 2, 0xff50d8ff);
			}
		}
		// onto the whole screen
		c.ClearTransform();
		DoomPlayer.CanvasGame();
		int sw = Screen.GetWidth(), sh = Screen.GetHeight();
		double h = min(sh, sw * 0.75), w = h * 4 / 3;
		Screen.Clear(0, 0, sw, sh, 0xff000000);
		Screen.DrawTexture(Tex("GNCONFR"), false, (sw - w) / 2, (sh - h) / 2, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, h);
	}

	// ---- words
	static void Say(Canvas c, String s, double x, double y, double z, Color tint, int way = 0)
	{
		Font f = Font.GetFont("arcadefont");
		if (!f) return;
		double w = f.StringWidth(s) * z;
		x = On(way == 0 ? x - w / 2 : way > 0 ? x - w : x); y = On(y);
		for (int i = 0; i < 2; i++) c.DrawText(f, Font.CR_UNTRANSLATED, x + (i ? 0 : max(1, z / 2)), y + (i ? 0 : max(1, z / 2)), s, DTA_ScaleX, z, DTA_ScaleY, z, DTA_Color, i ? tint : Color(255, 10, 8, 14));
	}

	// ---- pictures
	static void Pic(Canvas c, String n, double x, double y, Color tint = 0xffffffff, bool flip = false, double alpha = 1, Color white = 0)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * Up(n);
		c.DrawTexture(t, false, On(x), On(y), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint, DTA_FlipX, flip, DTA_Alpha, alpha, DTA_ColorOverlay, white);
	}
	// its middle there
	static void At(Canvas c, String n, double x, double y, double turn = 0, double size = 1, bool flip = false, Color tint = 0xffffffff, Color white = 0, double alpha = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * Up(n);
		if (turn == 0) { x = On(x - z.x * size / 2) + z.x * size / 2; y = On(y - z.y * size / 2) + z.y * size / 2; }
		c.DrawTexture(t, false, x, y, DTA_LeftOffsetF, z.x / 2 / Up(n), DTA_TopOffsetF, z.y / 2 / Up(n), DTA_DestWidthF, z.x * size, DTA_DestHeightF, z.y * size, DTA_Color, tint, DTA_FlipX, flip, DTA_Rotate, -turn, DTA_ColorOverlay, white, DTA_Alpha, alpha);
	}
	// one of Doom's own, standing: feet in the middle there
	static void Stand(Canvas c, String n, double x, double y, bool flip, Color tint = 0xffffffff, Color white = 0, double size = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * Up(n) * size;
		c.DrawTexture(t, false, On(x - z.x / 2), On(y - z.y + 1), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint, DTA_FlipX, flip, DTA_ColorOverlay, white);
	}
	// a wall of something. ox, oy: which spot of it is at the top left
	static void Tile(Canvas c, String n, double x, double y, double w, double h, double ox = 0, double oy = 0, Color tint = 0xffffffff, double size = 1)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * size * Up(n);
		x = On(x); y = On(y); ox = On(ox); oy = On(oy);
		double l = max(x, -8), u = max(y, -8), r = min(x + w, WIDE + 8), b = min(y + h, HIGH + 8);
		if (r <= l || b <= u || r <= 0 || b <= 0 || l >= WIDE || u >= HIGH) return;
		Clip(c, l, u, r - l, b - u);
		ox = ox - floor(ox / z.x) * z.x;
		oy = oy - floor(oy / z.y) * z.y;
		double x0 = x - ox, y0 = y - oy;
		x0 += floor((l - x0) / z.x) * z.x;
		y0 += floor((u - y0) / z.y) * z.y;
		for (double a = y0; a < b; a += z.y) for (double q = x0; q < r; q += z.x)
			c.DrawTexture(t, false, q, a, DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_Color, tint);
		c.ClearClipRect();
	}
	static void Dot_(Canvas c, double x, double y, double w, double h, Color tint)
	{
		int a = int(floor(x / 2)) * 2, b = int(floor(y / 2)) * 2, r = a + int(max(2, On(w))), d = b + int(max(2, On(h)));
		if (a >= WIDE || b >= HIGH || r <= 0 || d <= 0) return;
		c.Clear(max(a, 0), max(b, 0), min(WIDE, r), min(HIGH, d), tint);
	}
	static Color Lit(double r, double g, double b, double k = 1) { return Color(255, int(clamp(r * k, 0, 255)), int(clamp(g * k, 0, 255)), int(clamp(b * k, 0, 255))); }

	// ---- him
	static String Side(String who) { return who .. "3" .. who.Mid(4, 1) .. "7"; }
	static void Man(Canvas c, RGGame g, double x, double y, Color tint, Color white)
	{
		int d = g.dir;
		if (g.ball) { At(c, "RGMB0", x, y - 24, floor(g.roll / 45) * 45, 1, d < 0, tint, white); return; }
		if (g.swims && g.ducks) y += 17;
		int a = clamp(g.aim / 45 + 2, 0, 4);
		String n = g.prone ? "RGMP0" : !g.ground ? String.Format("RGMR%d1", a) : g.stepTic ? String.Format("RGMR%d%d", a, g.stepTic / 3 % 6) : String.Format("RGMS%d", a);
		Pic(c, n, x - 32 - (g.kick > 0 && g.aim == 0 ? 2 * d : 0), y - 61, tint, d < 0, 1, white);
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
	private static void Stars(Canvas c, int l, int w, double cx, double cy)
	{
		for (int i = 0; i < 70; i++)
		{
			double x = (i * 137.5 + sin(i * 71) * 90 - cx * 0.06) % WIDE, y = (i * 61.3 + cos(i * 53) * 70 - cy * 0.06) % 300;
			if (x < 0) x += WIDE;
			if (y < 0) y += 300;
			if (x >= l && x < l + w) Dot_(c, x, y, 2, 2, i % 5 ? 0xff585868 : i % 2 ? 0xffd0d0e0 : 0xff6880c0);
		}
	}
	// something that stands there again and again, far off
	private static void Row(Canvas c, String n, int l, int w, double at, double every, double y, Color tint = 0xffffffff)
	{
		Clip(c, l, 0, w, HIGH);
		for (int i = int(at / every) - 2; i < (at + WIDE) / every + 1; i++) Stand(c, n, i * every + 40 * sin(i * 91.3) - at, y, false, tint);
		c.ClearClipRect();
	}
	// black, and in it as little as possible: what one stands on has to jump out at you
	private static void Back_(Canvas c, RGGame g, int what, int l, int w, double cx, double cy)
	{
		int t = g.clock;
		switch (what)
		{
		case 0:
			Stars(c, l, w, cx, 0);
			Row(c, "RGPEAK", l, w, cx * 0.14, 640, 214);
			Tile(c, "RGSTEM", l, 290, w, 190, cx * 0.5 + l, 0, 0xffa0a0a0);
			Tile(c, "RGHEDF", l, 218, w, 92, cx * 0.5 + l, 0, 0xff8090a0);
			break;
		case 1:
			Stars(c, l, w, cx, 0);
			Row(c, "RGPEAK", l, w, cx * 0.14, 420, 268);
			Sea(c, g, l, l + w, 396, cx * 0.6);
			break;
		case 2:
			// it falls behind everything
			Tile(c, "RGCASC", l, 0, w, HIGH, cx + l, cy * 0.8 - t * 4, 0xffa0a0a8);
			break;
		case 5:
			Stars(c, l, w, cx, 0);
			Row(c, "RGPEAK", l, w, cx * 0.10 + 200, 760, 236, 0xff9cc8f0);
			Row(c, "RGPINE1", l, w, cx * 0.4, 74, 424, 0xff607890);
			Row(c, "RGPINE0", l, w, cx * 0.6 + 50, 92, 470, 0xffa0b8c8);
			break;
		case 6:
			Stars(c, l, w, cx, 0);
			Tile(c, "RGPLAT", l, 150, w, 330, cx * 0.5 + l, 0, 0xff485058);
			for (int i = int(cx * 0.5 / 256) - 1; i < (cx * 0.5 + WIDE) / 256 + 1; i++) { double x = i * 256 - cx * 0.5, a = max(x, l), b = min(x + 96, l + w); if (b > a) Dot_(c, a, 182, b - a, 130, 0xff000000); }
			break;
		case 7:
		case 3:
			Tile(c, "RGWEBH", l, 0, w, HIGH, cx * 0.4 + l, 0, what == 3 ? 0xff706068 : 0xff3c3438);
			if (what == 7) Tile(c, String.Format("RGLAVA%d", t / 5 % 4), l, 440, w, 40, cx + l);
			break;
		}
	}
	private static void Sea(Canvas c, RGGame g, double l, double r, double y, double at)
	{
		Tile(c, String.Format("RGSEA%d", g.clock / 7 % 4), l, y, r - l, 32, l + at);
		Dot_(c, l, y + 30, r - l, HIGH, 0xff1848e8);
		for (int k = 0; k < 14; k++) { double q = (k * 97.7 - at + 4000000) % WIDE; if (q > l && q + 10 < r) Dot_(c, q, y + 40 + k * 23 % 60, 8, 2, 0xff5888ff); }
	}
	private static String Rock(int look) { return look == 0 ? "RGROKA" : look == 2 ? "RGROKC" : look == 4 ? "RGROKD" : look == 1 || look == 5 ? "RGPLAT" : "RGROKH"; }
	// under every board there is rock, down to the ground it stands on. It is only behind you
	static void Under_(Canvas c, RGGame g, RGLedge l, double cx, double cy)
	{
		if (l.gone || !l.thick || l.look == 1 || l.look == 2) return;
		double y = l.y - cy;
		if (l.x1 < cx || l.x0 > cx + WIDE) return;
		for (int i = 0; i < g.ledges.Size(); i++)
		{
			let o = g.ledges[i];
			if (o.thick || o.wet || o.gone || o.y <= l.y || o.y > l.y + 260) continue;
			double a = max(l.x0 + 2, o.x0) - cx, b = min(l.x1 - 2, o.x1) - cx;
			if (b <= a) continue;
			if (l.look == 5)
			{
				for (double x = a + 20; x < b - 10; x += 92) Tile(c, "RGPLAT", x, y + 10, 24, o.y - l.y - 8, 0, 0, 0xff707880);
				continue;
			}
			Tile(c, Rock(l.look), a, y + 8, b - a, o.y - l.y - 6, a + cx, l.y, 0xff9c9c9c);
			Dot_(c, a, y + 8, 2, o.y - l.y - 6, 0xff000000);
			Dot_(c, b - 2, y + 8, 2, o.y - l.y - 6, 0xff000000);
		}
	}
	static void Ground(Canvas c, RGGame g, RGLedge l, double cx, double cy)
	{
		double x = l.x0 - cx, y = l.y - cy, w = l.x1 - l.x0, h = l.thick ? l.thick + 10 : 300;
		if (l.gone || l.wet || x > WIDE || x + w < 0 || y > HIGH || y + h < 0) return;
		bool steel = l.look == 1 || l.look == 5;
		if (steel)
		{
			h = l.thick ? 24 : 300;
			Tile(c, "RGPLAT", x, y + 12, w, h - 12, l.x0, 0, l.thick ? 0xffc0c0c0 : 0xffe0e0e0);
			if (l.seg)			// the bridge: on legs in the sea
			{
				Tile(c, "RGPLAT", x + 24, y + 24, 16, 120, 0, 0, 0xff8c8c98);
				Dot_(c, x, y - 24, w, 4, 0xffd0d8e8);
				for (int i = 0; i < 2; i++) Dot_(c, x + 4 + i * 32, y - 22, 4, 22, 0xff7080a0);
			}
			Tile(c, "RGDEKB", x, y, w, 16, l.x0);
			return;
		}
		if (l.look == 0) Tile(c, "RGHEDG", x - 2, y - 46, w + 4, 60, l.x0, 0, 0xff90a098);
		Tile(c, Rock(l.look), x, y + 6, w, h - 6, l.x0, l.y);
		Dot_(c, x, y + 6, 2, h - 6, 0xff000000);
		Dot_(c, x + w - 2, y + 6, 2, h - 6, 0xff000000);
		Tile(c, l.look == 0 ? "RGLIPA" : l.look == 2 ? "RGLIPC" : l.look == 4 ? "RGLIPD" : "RGLIPH", x - 2, y - 2, w + 4, l.look == 2 ? 16 : 22, l.x0);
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
			case 3: Tile(c, "RGPLAT", x - 78, 0, 136, HIGH, 0, 0, 0xffc0c0c0); Dot_(c, x - 50, y - 82, 84, 82, 0xff000000); Tile(c, "RGDEKB", x - 58, y - 94, 100, 14); break;		// a gate
			case 4: Tile(c, "RGROKC", x - 70, 0, 150, y + 8, 0, 0, 0xffa0a0a0); break;
			case 5: break;
			case 6: Stand(c, "GOR1A0", x, y + 8, false, 0xffb09098); break;
			case 7: Stand(c, "COL5A0", x, y + 2, false, 0xffc0a0a0); break;
			case 8: Stand(c, String.Format("CEYE%c0", 65 + t / 8 % 3), x, y + 2, false, 0xffd8c8c8); break;
			case 9: Stand(c, "POL5A0", x, y + 4, false); break;
			case 11: Stand(c, "RGPINE0", x, y + 4, false); break;
			case 12: Stand(c, "RGPINE1", x, y + 4, true); break;
			case 13: Tile(c, "RGROKD", x - 80, 0, 170, y + 8, 0, 0, 0xffa0a0a0); break;
			case 14: Tile(c, "RGPLAT", x - 60, 0, 130, y + 8); Dot_(c, x - 44, y - 110, 98, 112, 0xff000000); Tile(c, "RGPLAT", x - 36, y - 102, 82, 104, 0, 0, 0xffe07060); Dot_(c, x + 4, y - 102, 2, 104, 0xff000000); break;
			case 15: Tile(c, "RGROKH", x - 90, 0, 190, y + 8); Tile(c, "MARBFACE", x - 60, y - 212, 128, 128, 0, 0, 0xffff9080); Dot_(c, x - 40, y - 78, 84, 80, 0xff000000); break;
			case 16: Stand(c, String.Format("TRED%c0", 65 + t / 4 % 4), x, y + 2, false); break;
			case 17: Stand(c, "POL1A0", x, y + 4, false); break;
			case 18: Stand(c, "POL2A0", x, y + 4, false); break;
			case 19: Stand(c, String.Format("FSKU%c0", 65 + t / 5 % 3), x, y + 6, false); break;
			case 20: Stand(c, "GOR5A0", x, y, false, 0xffc09090); break;
			case 10: Stand(c, "GOR3A0", x, y + 24, false, 0xffb09098); break;
			}
		}
		// what the water hides, the ground, and what is set into the walls
		// (the high ones first: the grass of a lower one lies over their rock)
		int ids[48], n = 0;
		for (int i = 0; i < g.ledges.Size() && n < 48; i++)
		{
			let l = g.ledges[i];
			if (l.gone || l.x1 < cx - 8 || l.x0 > cx + WIDE + 8 || l.y < cy - 300 || l.y > cy + HIGH + 60) continue;
			int k = n++;
			while (k > 0 && g.ledges[ids[k - 1]].y > l.y) { ids[k] = ids[k - 1]; k--; }
			ids[k] = i;
		}
		for (int i = 0; i < n; i++) Under_(c, g, g.ledges[ids[i]], cx, cy);
		for (int i = 0; i < n; i++) Ground(c, g, g.ledges[ids[i]], cx, cy);
		for (int i = 0; i < g.waters.Size(); i++) { let w = g.waters[i]; double a = max(0, w.x0 - cx), b = min(double(WIDE), w.x1 - cx); if (b > a) Sea(c, g, a, b, w.y - cy - 4, cx); }
		for (int i = 0; i < g.walls.Size(); i++) BossWall(c, g, g.walls[i], cx, cy);
		if (g.gateX) Hole(c, g, cx, cy);
		for (int i = 0; i < g.gates.Size(); i++) Gate(c, g, g.gates[i], cx, cy);
		for (int i = 0; i < g.foes.Size(); i++) if (g.foes[i].kind == RGFoe.FOE_Turret || g.foes[i].kind >= RGFoe.FOE_Head && g.foes[i].kind < RGFoe.FOE_Rock || g.foes[i].kind >= RGFoe.FOE_Sac) Foe(c, g, g.foes[i], f, cx, cy);
		Bits(c, g, f, cx, cy, false);
		for (int i = 0; i < g.foes.Size(); i++) if (g.foes[i].kind < RGFoe.FOE_Turret || g.foes[i].kind >= RGFoe.FOE_Rock && g.foes[i].kind < RGFoe.FOE_Sac) Foe(c, g, g.foes[i], f, cx, cy);
		// what has fallen out of something
		for (int i = 0; i < g.tags.Size(); i++) Tag(c, g.tags[i].letter, Mid(g.tags[i].ox, g.tags[i].x, f) - cx, Mid(g.tags[i].oy, g.tags[i].y, f) - cy + (g.tags[i].rests ? sin(t * 8) * 1.5 : 0), t);
		// him
		double x = Mid(g.ox, g.x, f) - cx, y = Mid(g.oy, g.y, f) - cy;
		if (g.dead) Down(c, g, x, y);
		else if (g.outTic) { }
		else if (g.deep)
		{
			double k = min(1, g.deep / 34.);
			Man(c, g, x, y, Lit(255, 255 - 110 * k, 255 - 190 * k, 1), 0);
		}
		else if (!(g.safe > 0 && g.safe < 1000 && t / 2 % 2) || g.barrier > 0)
		{
			Color tint = 0xffffffff, white = 0;
			// into the passage: it gets dark round him
			if (g.cleared) { let w = g.Mine(); if (w && g.x > w.x) { double k = clamp(1 - (g.x - w.x) / 150, 0, 1); tint = Lit(255, 255, 255, k); } }
			if (g.barrier > 0 && (g.barrier > 60 || g.barrier / 4 % 2))
			{
				static const Color glow[] = { 0x90ff3030, 0x90ffd030, 0x9040ff60, 0x9030c0ff, 0x90c050ff, 0x90ffffff };
				white = glow[t / 2 % 6];
			}
			if (g.swims) Clip(c, 0, 0, WIDE, clamp(321 - cy, 2, HIGH));
			Man(c, g, x, y, tint, white);
			if (g.swims) c.ClearClipRect();
			if (g.kick == 3 || g.kick == 2)
			{
				double mx, my;
				[mx, my] = RGGame.Muzzle(x, y, g.dir, g.aim, g.prone, g.ball, g.swims);
				if (!g.ball) At(c, "RGPOP0", mx, my, t * 40, 0.42);
			}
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
		// right before your eyes: snow
		for (int i = 0; i < g.zones.Size(); i++)
		{
			double l = max(0, (i ? g.zones[i].x : -9999) - cx), q = min(double(WIDE), (i + 1 < g.zones.Size() ? g.zones[i + 1].x : 999999) - cx);
			if (q <= l) continue;
			if (g.zones[i].look == 5) for (int k = 0; k < 60; k++)
			{
				double v = 1 + k % 3 * 0.8, a = k * 71.3 - t * v * 1.6 - cx * (0.5 + k % 3 * 0.35), b = (k * 37.7 + t * v * 1.9) % HIGH;
				a -= floor(a / WIDE) * WIDE;
				if (a > l && a < q) Dot_(c, a, b, 2, 2, k % 3 ? 0xffffffff : 0xff88a8d0);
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
	static void Down(Canvas c, RGGame g, double x, double y)
	{
		if (g.deadTic > 48 && g.clock / 2 % 2) return;
		Color white = g.deadTic < 4 ? Color(200, 255, 255, 255) : Color(0, 0, 0, 0);
		if (!g.ground) At(c, "RGMD0", x, y - 29, -g.deadTic * 13 * g.dir, 1, g.dir < 0, 0xffffffff, white);
		else Pic(c, "RGMD1", x - 32, y - 61, 0xffffffff, g.dir < 0, 1, white);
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
			At(c, String.Format("RGTANK%d", o.skip / 2 % 3), x + (o.shots ? 3 : 0), y - 40, 0, 1, false, 0xffffffff, white);
			if (o.shots > 2) At(c, "RGPOP0", x - 72, y - 31, g.clock * 50, 0.8);
			break;
		case RGFoe.FOE_Lord:
		{
			String n = o.phase == 0 ? String.Format("BOSS%c3%c7", 65 + o.step / 6 % 4, 65 + o.step / 6 % 4) : o.shots > 4 ? "BOSSF3" : o.shots ? "BOSSG3" : "BOSSE3";
			Big(c, n, x, y, 2, o.dir > 0, white);
			break;
		}
		case RGFoe.FOE_Mum:
		{
			// when she comes or goes she is only there now and then, and only in lines
			double k = o.phase == 0 ? o.step / 30. : o.phase == 2 ? 1 - o.step / 22. : 1;
			if (k <= 0 || k < 1 && (g.clock * 7 % 10) / 10. > k) return;
			Color tint = k < 1 ? Lit(255, 90, 60, 0.4 + 0.6 * k) : 0xffffffff;
			At(c, String.Format("RGMUF%d", g.clock / 3 % 4), x, y - 26, 0, 1.3, g.clock / 12 % 2, tint, 0);
			At(c, String.Format("RGMUM%d", o.aim), x, y, 0, 1, false, tint, white);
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
				Color tint = lit ? 0xffffffff : 0xffb04840;
				Tile(c, "RGPLTW", x - 38, y - 42, 78, h, 0, 42 - h, tint);
				Tile(c, "RGPLTW", x - 38, y + 42 - h, 78, h, 0, 0, tint);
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
		Vector2 z = TexMan.GetScaledSize(t) * 2;
		c.DrawTexture(t, false, x, y, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_LeftOffsetF, (-reach + 6.) / 2, DTA_TopOffsetF, z.y / 4, DTA_Rotate, -turn, DTA_ColorOverlay, white);
	}
	// one of Doom's own, twice as big
	private static void Big(Canvas c, String n, double x, double y, double size, bool flip, Color white, Color tint = 0xffffffff)
	{
		let t = Tex(n);
		if (!t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t) * size * Up(n);
		c.DrawTexture(t, false, On(x - z.x / 2), On(y - z.y + 2), DTA_TopLeft, true, DTA_DestWidthF, z.x, DTA_DestHeightF, z.y, DTA_FlipX, flip, DTA_ColorOverlay, white, DTA_Color, tint);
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
	// a face in the snow, as big as a house. First it bites its teeth together
	// the hole in the snow. A skin has grown over it. When nothing guards it any more, it gets warm in there
	private static void Hole(Canvas c, RGGame g, double cx, double cy)
	{
		double x = g.gateX - cx, y = -1200 - cy;
		if (x > WIDE + 100 || x < -100) return;
		int f = g.clock / (g.gateTic ? 5 : 9) % 4;
		At(c, String.Format("RGPIT%s%d", g.deep || g.outTic ? "B" : "A", f), x, y + 52);
		if (!g.gateTic || g.deep || g.outTic) return;
		for (int i = 0; i < 6; i++) { double t = (g.clock * 1.5 + i * 31) % 100; Dot_(c, x + sin(i * 77 + t * 3) * (24 + t * 0.2), y - 8 - t * 1.1, 2, 2, t < 40 ? 0xffffe080 : t < 75 ? 0xffff8020 : 0xff902010); }
		// this way
		if (g.gateTic < 20 || g.clock / 9 % 3 == 2) return;
		double top = y - 128 + g.clock / 9 % 3 * 6;
		for (int i = 0; i < 2; i++) { Color k = i ? 0xffffe070 : 0xff000000; int o = i ? 0 : 2; Dot_(c, x - 4 - o, top - o, 8 + o * 2, 16 + o * 2, k); for (int q = 0; q < 6; q++) Dot_(c, x - 12 + q * 2 - o, top + 16 + q * 2 - o, 24 - q * 4 + o * 2, 2 + o * 2, k); }
		if (abs(g.x - g.gateX) < 70) Say(c, "DOWN + JUMP", x, y - 158, 2, 0xffffe070);
	}
	private static void BossWall(Canvas c, RGGame g, RGWall o, double cx, double cy)
	{
		double x0 = o.x - cx, y0 = o.y - cy;
		if (x0 > WIDE || x0 < -270) return;
		double beat = 0.5 + 0.5 * sin(g.clock * 6);
		// behind it: the way on
		Dot_(c, x0 + 6, y0, 246, 300, 0xff000000);
		bool whole = false;
		for (int i = 0; i < 60; i++) if (!o.gone[i])
		{
			whole = true;
			double x = x0 + i % 6 * 42, y = y0 + i / 6 * 30;
			int k = i % 6, l = i / 6;
			Tile(c, "RGPLTW", x, y, 42, 30, k * 42, l * 30, o.kind != 1 ? 0xffb05048 : k == 0 || k == 5 ? 0xff88a0c8 : l == 4 ? 0xffd8a030 : 0xff607090);
			if (k == 0) Dot_(c, x, y, 3, 30, o.kind == 1 ? 0xffe0ecf4 : 0xfff0c8b8);
		}
		if (whole && !g.bossDead && !o.dead) for (int i = 0; i < 4; i++) Dot_(c, x0 + 8 + i * 2, y0 + 20 + i * 76, 4, 10, g.clock / 8 % 4 == i ? 0xffff4030 : 0xff501414);
		if (o.gone[42] && whole) for (int i = 0; i < 24; i++) if (o.gone[42 + i / 4])
		{
			double a = x0 + i * 10.5, k = 4 + i * 37 % 5 * 3, b = 4 + i * 23 % 4 * 3;
			Dot_(c, a, y0 + 210, 10, k, 0xff405070); Dot_(c, a, y0 + 300 - b, 10, b, 0xff405070); Dot_(c, a, y0 + 210 + k, 10, 2, 0xff90a8d0);
		}
		// what is left standing of it
		if (!whole) for (int i = 0; i < 6; i++) { double h = 8 + 10 * abs(sin(i * 77)); Tile(c, "RGPLTW", x0 + i * 42, y0 + 300 - h, 30, h, i * 9, 0, 0xff485878); }
	}
	static void Bits(Canvas c, RGGame g, double f, double cx, double cy, bool over)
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
			case RGFx.FX_Score: Say(c, String.Format("%d", o.look), x, y - 10, 2, o.tic / 3 % 2 ? 0xffffffff : 0xffffd24a); break;
			case RGFx.FX_Smoke: { double z = o.size * (0.6 + o.tic / 22.); int q = 74 - o.tic; c.Dim(Color(255, q, q, q + 4), 0.6 * (1 - o.tic / double(o.life)), int(x - z / 2), int(y - z / 2), int(z), int(z)); c.Dim(Color(255, q, q, q + 4), 0.5 * (1 - o.tic / double(o.life)), int(x - z / 2 + 2), int(y - z / 2 - 2), int(z), int(z)); break; }
			case RGFx.FX_Plank: At(c, "RGDEKB", x, y, o.turn, 0.6); break;
			}
		}
	}

	static void Helmet(Canvas c, double x, double y) { let t = Tex("RGMS2"); c.DrawTexture(t, false, On(x), On(y), DTA_SrcX, 10, DTA_SrcY, 4, DTA_SrcWidth, 12, DTA_SrcHeight, 8, DTA_TopLeft, true, DTA_DestWidthF, 24., DTA_DestHeightF, 16.); }
	static void Hud(Canvas c, RGGame g)
	{
		if (g.mode == RGGame.ST_Demo) return;
		static const String tag[] = { "", "RGTAGS0", "RGTAGM0", "RGTAGL0", "RGTAGF0" };
		Say(c, String.Format("%06d", g.score), 24, 12, 2, 0xffffffff, -1);
		Say(c, String.Format("HI %06d", max(g.hi, g.score)), WIDE / 2 + 20, 12, 2, 0xffff6050);
		// how many of him are left, and what he holds
		for (int i = 0; i < min(6, g.lives); i++) Helmet(c, 22 + i * 28, 32);
		double x = WIDE - 42;
		if (g.gun) { At(c, tag[g.gun], x, 24); x -= 34; }
		if (g.rapid) { At(c, "RGTAGR0", x, 24); x -= 34; }
		if (g.barrier > 0 && (g.barrier > 60 || g.clock / 4 % 2)) At(c, "RGTAGB0", x, 24);
		if (g.warnTic > 0 && g.warnTic / 5 % 2) { for (int i = 0; i < 8; i++) Dot_(c, 26 - i * 2, 300 - i * 2, 2, i * 4 + 2, 0xffff4030); Say(c, "!", 40, 290, 4, 0xffff4030); }
	}

	static void Front(Canvas c, RGGame g, double f, bool demo = false)
	{
		int t = g.stateTic;
		if (demo)
		{
			if (g.clock / 18 % 2) Say(c, "PRESS FIRE", WIDE / 2, 440, 2, 0xffffffff);
			return;
		}
		c.Clear(0, 0, WIDE, HIGH, 0xff000000);
		// it drops in from above, and something gives way
		double k = min(1, (t + f) / 11.), y = 108 - 300 * (1 - k * k);
		if (t > 11 && t < 22) y += On(sin((t + f) * 90) * (22 - t) * 0.5);
		At(c, "RGNAME", WIDE / 2 + 2, y);
		if (t >= 11 && t < 13) c.Dim(0xffffffff, 0.35, 0, 0, WIDE, HIGH);
		if (t > 50 && t / 14 % 3) Say(c, "PRESS FIRE", 44, 296, 2, 0xffffffff, -1);
		if (t > 30) Say(c, String.Format("HI %06d", g.hi), 44, 262, 2, 0xffff6050, -1);
		if (t > 50 && g.from < g.starts.Size())
		{
			Say(c, String.Format("STAGE %d", g.from + 1), 44, 340, 2, 0xffffd24a, -1);
			Say(c, g.starts[g.from].name, 44, 366, 2, 0xffb0b8c8, -1);
			for (int i = 0; i < 5; i++) { Dot_(c, 26 + i * 2, 346 - i * 2, 2, i * 4 + 2, 0xffffd24a); Dot_(c, 172 - i * 2, 346 - i * 2, 2, i * 4 + 2, 0xffffd24a); }
		}
	}
}
