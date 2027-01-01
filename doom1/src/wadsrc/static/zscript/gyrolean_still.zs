// Doom Zoom: time stands still. Three coins are in, he has nearly got you, and then nothing moves any more: the shots hang in the air, his words
// stop in the middle, and out of the glass comes somebody who has waited for this. She swims between all of them, has a look at the biggest one,
// and comes to you. From then on you are two. She has six arrows for you, and they are still asleep; and while it is so quiet she wants to
// see who you are: you bend, you rise, you kick. Then they wake up. What you have done in here hangs in the air until time goes on, and
// then all of it happens at once.
// After that it is a fight, the first one that you can win. And when he sees that he throws you out, with everything he has.

class GleanGoldPart : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		Scale 1.2;
		RenderStyle "Translucent";
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+DONTSPLASH
		+BRIGHT
	}
	States
	{
	Spawn:
		GLDB AB -1;
		Stop;
	Head:
		GLDH AB -1;
		Stop;
	Tail:
		GLDT A -1;
		Stop;
	}
	override void Tick() {}
}

// she herself, in the world: pieces on a line, as the old machines built their dragons
class GleanGoldOne : Thinker
{
	const PARTS = 24;
	const APART = 24.;
	const STEP = 5.;
	Array<GleanGoldPart> part;
	Array<double> wx, wy, wz, slow;			// the way, point by point, and how fast she is there
	double at;								// how far her head is
	double far_;							// how long it is
	int age;

	private void Through(Array<double> x, Array<double> y, Array<double> z, Array<double> s)
	{
		int n = x.Size();
		for (int i = 0; i < n - 1; i++)
		{
			int a = max(i - 1, 0), b = i, c = i + 1, d = min(i + 2, n - 1);
			int many = max(1, int(((x[c], y[c], z[c]) - (x[b], y[b], z[b])).Length() / STEP));
			for (int k = 0; k < many; k++)
			{
				double t = k / double(many), t2 = t * t, t3 = t2 * t, w0 = -t3 + 2 * t2 - t, w1 = 3 * t3 - 5 * t2 + 2, w2 = -3 * t3 + 4 * t2 + t, w3 = t3 - t2;
				wx.Push(0.5 * (x[a] * w0 + x[b] * w1 + x[c] * w2 + x[d] * w3));
				wy.Push(0.5 * (y[a] * w0 + y[b] * w1 + y[c] * w2 + y[d] * w3));
				wz.Push(0.5 * (z[a] * w0 + z[b] * w1 + z[c] * w2 + z[d] * w3));
				slow.Push(s[b] + (s[c] - s[b]) * t);
			}
		}
		far_ = (wx.Size() - 2) * STEP;
	}
	private Vector3 Where(double s)
	{
		double k = clamp(s / STEP, 0, wx.Size() - 1.001);
		int i = int(k);
		k -= i;
		return (wx[i] + (wx[i + 1] - wx[i]) * k, wy[i] + (wy[i + 1] - wy[i]) * k, wz[i] + (wz[i + 1] - wz[i]) * k);
	}

	static GleanGoldOne Begin(DoomPlayer mo, Actor big)
	{
		let g = new("GleanGoldOne");
		Array<double> x, y, z, s;
		Vector2 m = mo.hopHall.draco.pos.xy, c = big ? big.pos.xy : (1450., 446.), p = mo.pos.xy, to = (p - c).Unit();
		static const double px[] = { 12, 44, 96, 190 };
		static const double py[] = { -4, 34, 84, 74 };
		static const double pz[] = { 36, 66, 84, 74 };
		for (int i = 0; i < 4; i++) { x.Push(m.x + px[i]); y.Push(m.y + py[i]); z.Push(pz[i]); s.Push(i ? 1 : 0.55); }
		// in and out between those in the long way
		static const double qx[] = { 1500, 1610, 1706, 1790, 1856, 1812, 1716, 1610 };
		static const double qy[] = { 506, 486, 424, 440, 462, 490, 478, 440 };
		static const double qz[] = { 66, 60, 74, 66, 84, 96, 98, 100 };
		for (int i = 0; i < 8; i++) { x.Push(qx[i]); y.Push(qy[i]); z.Push(qz[i]); s.Push(i > 1 && i < 6 ? 1.15 : 1); }
		// once round the biggest of them, and then she looks him in the face
		Vector2 side = (-to.y, to.x);
		x.Push(c.x - to.x * 62 - side.x * 30); y.Push(c.y - to.y * 62 - side.y * 30); z.Push(104); s.Push(0.95);
		x.Push(c.x - side.x * 74); y.Push(c.y - side.y * 74); z.Push(108); s.Push(0.8);
		x.Push(c.x + to.x * 64 - side.x * 52); y.Push(c.y + to.y * 64 - side.y * 52); z.Push(106); s.Push(0.5);
		x.Push(c.x + to.x * 72 - side.x * 6); y.Push(c.y + to.y * 72 - side.y * 6); z.Push(100); s.Push(0.22);
		x.Push(c.x + to.x * 78 + side.x * 34); y.Push(c.y + to.y * 78 + side.y * 34); z.Push(88); s.Push(0.5);
		// and to you: in a wide bow, round your left side
		Vector2 look = Actor.AngleToVector(mo.angle), left = (-look.y, look.x);
		if (p.y + left.y * 110 > 540 || p.y + left.y * 110 < 350) left = -left;
		x.Push(p.x + look.x * 150 + left.x * 62); y.Push(p.y + look.y * 150 + left.y * 62); z.Push(74); s.Push(0.8);
		x.Push(p.x + look.x * 84 + left.x * 104); y.Push(p.y + look.y * 84 + left.y * 104); z.Push(62); s.Push(0.9);
		x.Push(p.x + left.x * 112); y.Push(p.y + left.y * 112); z.Push(54); s.Push(1.2);
		x.Push(p.x - look.x * 90 + left.x * 70); y.Push(p.y - look.y * 90 + left.y * 70); z.Push(50); s.Push(1.3);
		g.Through(x, y, z, s);
		for (int i = 0; i < PARTS; i++)
		{
			let a = GleanGoldPart(Actor.Spawn("GleanGoldPart", (m, 30), NO_REPLACE));
			if (i == 0) a.SetState(a.FindState("Head"));
			else if (i == PARTS - 1) a.SetState(a.FindState("Tail"));
			else a.frame = i == 5 || i == 16;
			double size = i == 0 ? 1.2 : 1.2 * (i < 3 ? 0.94 : i > 16 ? 1.0 - 0.06 * (i - 16) : 1.0);
			a.scale = (size, size / 1.2);
			a.alpha = 0;
			g.part.Push(a);
		}
		return g;
	}
	bool Here() const { return at >= far_ - 130; }
	bool Gone() const { return at >= far_ + PARTS * APART; }

	override void Tick()
	{
		if (Level.isFrozen()) return;
		age++;
		at += 7.6 * slow[clamp(int(at / STEP), 0, slow.Size() - 1)];
		for (int i = 0; i < PARTS; i++)
		{
			let a = part[i];
			if (!a) continue;
			double s = at - i * APART * (i == PARTS - 1 ? 1.01 : 1);
			if (s < 0 || s > far_) { a.alpha = 0; if (s < 0) continue; }
			Vector3 p = Where(s), q = Where(s + 14) - Where(s - 14);
			// a wave runs down her, as if the air were water
			Vector2 way = q.xy.Length() > 0.1 ? q.xy.Unit() : (1., 0.);
			double wave = 5.5 * sin(s * 1.7 - age * 7) * min(1, i * 0.25);
			p += ((-way.y, way.x) * wave, 3 * sin(s * 1.1 + age * 4) - 14);
			a.SetOrigin(p, a.alpha > 0);
			if (a.alpha <= 0) a.ClearInterpolation();
			a.angle = atan2(way.y, way.x);
			if (s <= far_) a.alpha = min(1, a.alpha + 0.34);
			if (i == 0) a.frame = age % 150 > 120;
			if (s <= far_ && (age + i) % 3 == 0) GleanRay.Photon(Level, p + (frandom[HallFx](-12, 12), frandom[HallFx](-12, 12), frandom[HallFx](0, 30)), frandom[HallFx](1.4, 3.4), random[HallFx](24, 60), 1.1, (way * 0.5, frandom[HallFx](-0.3, 0.1)), (0, 0, -0.006), true);
		}
		if (part[0] && at < far_) GleanArcade.Flare(part[0].pos + (0, 0, 14), 1, 90, 3);
		if (age % 46 == 1 && part[0] && at < far_) part[0].A_StartSound("glean/slither", CHAN_AUTO, CHANF_DEFAULT, 0.4, 0.8, frandom[HallFx](0.85, 1.05));
		if (Gone()) Destroy();
	}
	override void OnDestroy()
	{
		for (int i = 0; i < part.Size(); i++) if (part[i]) part[i].Destroy();
		Super.OnDestroy();
	}
}

// somebody who stands still, and what he was about to do
class GleanHeld : Thinker
{
	Actor who;
	Vector3 vel;
	int tics;
	bool noGrav, skull, floats;
	double wide;
	static GleanHeld On(Actor a)
	{
		let h = new("GleanHeld");
		h.who = a;
		h.vel = a.vel;
		h.tics = a.tics;
		h.noGrav = a.bNoGravity;
		h.skull = a.bSkullFly;
		h.floats = a.bFloat;
		a.vel = (0, 0, 0);
		a.bNoGravity = true;
		a.bSkullFly = a.bFloat = false;			// (but he is there: you have to go round him)
		a.tics = -1;
		// (in the long way you get past them)
		h.wide = a.radius;
		if (a.bIsMonster && a.pos.x < 2200 && a.radius < 60) a.A_SetSize(a.radius * 0.5, a.height);
		return h;
	}
	void Free()
	{
		if (who)
		{
			who.bNoGravity = noGrav;
			who.bSkullFly = skull;
			who.bFloat = floats;
			who.vel = vel;
			who.tics = max(1, tics);
			if (who.radius < wide) who.A_SetSize(wide, who.height);
		}
		Destroy();
	}
}

// one of your shots. It flies a bit, and then it hangs there
class GleanHung : Actor
{
	Vector3 from, aims;
	double way, slope, far;
	int dealt, arrows, age;
	class<Actor> puff;
	Default
	{
		Radius 1;
		Height 1;
		RenderStyle "Add";
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+DONTSPLASH
		+FORCEXYBILLBOARD
		+BRIGHT
	}
	States { Spawn: TNT1 A -1; Stop; }
	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		double k = 1 - exp(-age / 3.2);
		SetOrigin(from + aims * far * k, true);
		if (arrows == 0 || age > 30 && age % 3) return;
		GleanRay.Photon(Level, pos - aims * frandom[HallFx](0, 9), frandom[HallFx](1, 2.4), 9, 0.7);
	}
}

// the machine in your way, once your foot has met it
class GleanKicked : Thinker
{
	WhCab c;
	int t, goes;
	Vector3 a, b, d;
	override void Tick()
	{
		if (Level.isFrozen()) return;
		if (!c) { Destroy(); return; }
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (goes == 0)
		{
			// it leaves, and then it forgets to come down
			if (t >= 40) return;
			t++;
			double k = 1 - exp(-t / 6.);
			c.SetOrigin(a + (b - a) * k + (0, 0, 10 * sin(180 * k)), true);
			c.A_SetPitch(-34 * k, SPF_INTERPOLATE);
			c.A_SetRoll(23 * k, SPF_INTERPOLATE);
			c.A_SetAngle(180 + 30 * k, SPF_INTERPOLATE);
			return;
		}
		if (goes > 26) { Destroy(); return; }
		double k = goes++ / 26.;
		c.SetOrigin(b + (d - b) * k + (0, 0, 46 * sin(180 * k) * (1 - k)), true);
		c.A_SetPitch(-34 - 414 * k, SPF_INTERPOLATE);
		c.A_SetRoll(23 * (1 - k), SPF_INTERPOLATE);
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(c, 90);
		while (it.Next()) if (it.thing.bIsMonster && it.thing.health > 0 && it.thing.Distance2D(c) < it.thing.radius + 44 && mo && it.thing != mo.hopBig) hit.Push(it.thing);
		for (int i = 0; i < hit.Size(); i++) if (hit[i]) hit[i].DamageMobj(mo, mo, 1000, 'Melee');
		if (goes <= 26) return;
		c.SetOrigin(d, true);
		c.A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 1, 0.4, 0.8);
		c.A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.5);
		if (mo) mo.A_QuakeEx(4, 4, 4, 14, 0, 64, "", QF_SCALEDOWN);
		c.A_SetSize(17, 34);
		c.bSolid = true;
	}
}

// too low to go under it, too wide to go round it
class WhBar : Actor { Default { Radius 10; Height 25; +SOLID +NOGRAVITY +NOTONAUTOMAP +DONTTHRUST } States { Spawn: TNT1 A -1; Stop; } }

extend class DoomPlayer
{
	enum EStill { STILL_Freeze, STILL_Meld, STILL_Trial, STILL_Ult, STILL_Fight, STILL_Joy, STILL_Out }
	int hopStillPart, hopStillTic;		// ... and since when
	int hopStillStep;					// what she wants to see: 0 bend, 1 rise, 2 kick, 3 all six
	int hopGift;						// tics since she has begun to fly across your picture, less than 0: not yet
	int hopStillUlt;					// tics since you have let them out
	bool hopAsleep;						// your arrows are there, and can't be used yet
	GleanGoldOne hopGold;
	GleanKicked hopKickIt;
	WhCab hopStillCab;
	GleanSign hopStillSign;
	Array<WhCab> hopFallen;				// what lies in the way
	Array<Actor> hopBars;
	Array<Actor> hopVolley;
	Array<Actor> hopLater;				// whom your foot has met, and how hard
	Array<double> hopLaterWay, hopLaterHard;
	double hopThemeLoud;
	Vector2 hopOutFrom;
	double hopOutFast;

	// nothing moves but you (and she)
	clearscope bool StillHolds() const { return hopScene == SCENE_Still && hopStillPart < STILL_Fight; }
	clearscope bool StillShakes() const { return hopScene == SCENE_Still && hopStillPart == STILL_Ult && hopStillUlt == 0; }
	clearscope int GiftClock() const
	{
		if (hopScene == SCENE_Second) return hopSceneTic - GIFT_AT;
		if (hopScene != SCENE_Still) return 9999;
		return hopGift < 0 ? -999 : hopGift >= GIFT_LIES + 30 ? 9999 : hopGift;
	}
	// how pale the world is
	clearscope double StillHush() const
	{
		if (!StillHolds()) return 0;
		return hopStillUlt > 0 ? max(0, 1 - hopStillUlt / 30.) : hopStillPart == STILL_Freeze ? clamp((hopStillTic - 10) / 40., 0, 1) : 1;
	}

	private void StillPart(int which)
	{
		hopStillPart = which;
		hopStillTic = 0;
		Console.PrintfEx(PRINT_LOG, "  still: part %d, tic %d", which, Level.maptime);
	}

	private void StillStart()
	{
		Actor big = hopBig;
		SceneSet(SCENE_Still);
		StillPart(STILL_Freeze);
		hopStillStep = hopStillUlt = 0;
		hopGift = -1;
		hopAsleep = false;
		hopHeavy = 0;
		hopFlash = 1;
		hopDoomed = false;
		hopTapeRate = 0;
		hopThemeLoud = 0;
		hopBackKills = hopBackSaid = hopBackFall = hopBackTic = hopBackNext = 0;
		hopFallen.Clear(); hopBars.Clear(); hopVolley.Clear(); hopLater.Clear(); hopLaterWay.Clear(); hopLaterHard.Clear();
		A_StopSound(CHAN_6);
		A_StopSound(CHAN_7);
		if (hopHall.spirit) hopHall.spirit.Destroy();
		hopHall.draco.roll = 0;
		hopRock = 0;
		vel = (0, 0, 0);
		player.health = health = max(health, 100);
		player.damagecount = player.bonuscount = 0;
		A_StartSound("glean/timestops", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		hopHall.ShutGate(false);
		// (what she has thrown out of the gap lies further off: you are to see who is there)
		for (int i = 0; i < hopHall.heap.Size(); i++)
		{
			let p = hopHall.heap[i];
			if (p && p.c && p.turn >= 0 && p.c.pos.x > 2280 && p.c.pos.x < 2480 && p.c.pos.y > 230 && p.c.pos.y < 458) p.c.SetOrigin(p.c.pos + (14, -236, 0), false);
		}
		StillBurst();
		StillCrowd();
		StillHold();
		hopHall.Bright(206);
	}

	// ---- she has burst it from the inside, and in the middle of that it stops: every piece where it is. And what the knight had in his hand
	WhFallen hopFallenSword;
	const SWORD_X = 1350.;
	const SWORD_Y = 446.;
	private void StillBurst()
	{
		let box = hopHall.draco;
		box.frame = 1;
		if (hopHall.paint) hopHall.paint.alpha = hopHall.through.alpha = 0;
		if (hopHall.cloth) hopHall.cloth.alpha = 0;
		A_StartSound("glean/blast", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE, 0.8);
		for (int i = 0; i < 74; i++)
		{
			double a = frandom[Burst](0, 360), up = frandom[Burst](-10, 78), far = 12 + 96 * frandom[Burst](0, 1) ** 1.3;
			Vector3 off = (AngleToVector(a, cos(up) * far), sin(up) * far), at = box.pos + (0, 0, 40) + off;
			if (at.z < 3) at.z = 3;
			if (at.z > ceilingz - 8) at.z = ceilingz - 8;
			let p = WhPiece(Spawn("WhPiece", at, NO_REPLACE));
			if (!p) continue;
			p.frame = i < 30 ? random[Burst](0, 4) : random[Burst](5, 7);
			p.go = off.Unit() * frandom[Burst](1.5, 5) + (0, 0, 2);
			p.turn = frandom[Burst](-26, 26);
			p.roll = frandom[Burst](0, 360);
			double size = (i < 30 ? 0.62 : 0.5) * frandom[Burst](0.7, 1.25);
			p.scale = (size, size);
			p.bXFlip = random[Burst](0, 1);
		}
		hopFallenSword = WhFallen(Spawn("WhFallen", (SWORD_X - 14, SWORD_Y + 12, 54), NO_REPLACE));
		if (hopFallenSword) hopFallenSword.roll = -128;
		// and the rest of him: poison leaves nothing but the metal, and not all of that
		static const double lie[] = { 58, 34, 66,  -34, 52, 40,  74, -46, 52,  12, -66, 30 };
		for (int i = 0; i < 4; i++)
		{
			let p = WhPiece(Spawn("WhPiece", (SWORD_X + lie[i * 3], SWORD_Y + lie[i * 3 + 1], lie[i * 3 + 2]), NO_REPLACE));
			if (!p) continue;
			p.frame = 8 + i;
			p.go = (frandom[Burst](-1, 1), frandom[Burst](-1, 1), 1);
			p.turn = frandom[Burst](-16, 16);
			p.roll = frandom[Burst](-70, 70);
			p.scale = (0.7, 0.7);
		}
	}
	// she is with you, and lets go of them
	private void StillFalls(int t)
	{
		if (t == 0)
		{
			let it = ThinkerIterator.Create("WhPiece");
			WhPiece p;
			while (p = WhPiece(it.Next())) p.falls = 1 + random[Burst](0, 12);
			A_StartSound("glean/piecesfall", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		}
		if (t == 10) for (int i = 0; i < 26; i++)
		{
			let d = Spawn("GleanDust", hopHall.draco.pos + (frandom[Burst](-60, 60), frandom[Burst](-60, 60), 2), ALLOW_REPLACE);
			if (d) d.vel = (frandom[Burst](-1, 1), frandom[Burst](-1, 1), frandom[Burst](0.2, 1));
		}
		if (t == 20 && hopFallenSword) hopFallenSword.falls = 1;
	}

	// ---- who is there when it stops. (It is white before your eyes while they take their places)
	private Actor StillPut(class<Actor> who, double x, double y, double way, double z = 0, bool strikes = false)
	{
		let m = Spawn(who, (x, y, z), NO_REPLACE);
		if (!m) return null;
		m.ClearCounters();
		m.GiveInventory("GleanSwarmed", 1);
		m.angle = way;
		m.target = self;
		m.bNoInfighting = true;
		if (z > 0) m.vel = (AngleToVector(way, 6), 1);
		State s = strikes ? m.FindState("Missile") : null;
		if (strikes && !s) s = m.FindState("Melee");
		if (!s) s = m.SeeState;
		if (s) m.SetState(s);
		return m;
	}
	private Actor StillShot(double x, double y, double z, Actor by, Vector3 to, double fast = 10)
	{
		let b = Spawn("DoomImpBall", (x, y, z), NO_REPLACE);
		if (!b) return null;
		b.target = by;
		b.vel = (to - b.pos).Unit() * fast;
		b.angle = VectorAngle(b.vel.x, b.vel.y);
		return b;
	}
	private WhCab StillCab(int kind, Vector3 at, double way, double lean)
	{
		let c = WhCab(Spawn("WhCab", at, NO_REPLACE));
		c.frame = kind;
		c.angle = way;
		c.roll = lean;
		c.scale = (1.05, 1.05);
		c.isPlug = c.wasDark = true;
		c.bNoInteraction = true;
		c.Show(WhCab.GLASS_Dark);
		return c;
	}
	const VOLLEY_X = 1700.;
	const FALLEN_X = 1880.;
	const TALL_X = 2122.;
	private void StillCrowd()
	{
		// (whoever is left of them, but not he)
		let big = hopBig;
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		Array<Actor> gone;
		while (m = Inventory(it.Next())) if (m.owner && m.owner != big) gone.Push(m.owner);
		let ti = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(ti.Next())) if (a is "GleanCrawler" || a.bMissile) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) if (gone[i]) { gone[i].ClearCounters(); gone[i].Destroy(); }
		if (!big)
		{
			big = Spawn("Cyberdemon", (DRACO_NEAR + 20, GleanHall.GAP_Y + 6, 0), NO_REPLACE);
			if (big) { big.ClearCounters(); big.angle = 180; big.target = self; big.bNoInfighting = big.bInvulnerable = big.bNoPain = true; if (big.SeeState) big.SetState(big.SeeState); }
			hopBig = big;
		}
		StillPut("LostSoul", 1512, 528, 200, 44, true);
		StillPut("Zombieman", 1556, 408, 170, 0, true);
		// three have thrown, side by side: at the height of your head
		let i1 = StillPut("DoomImp", 1786, 414, 178, 0, true), i2 = StillPut("DoomImp", 1802, 490, 184, 0, true);
		for (int i = 0; i < 5; i++)
		{
			let b = StillShot(VOLLEY_X + (i % 2) * 3, 405 + 23.5 * i, 33 + (i * 7 % 3), i < 3 ? i1 : i2, (1300, 405 + 23.5 * i, 35));
			if (b) { b.scale *= 1.25; hopVolley.Push(b); }
		}
		// two machines have gone over, right across
		hopFallen.Push(StillCab(2, (FALLEN_X, 398, 17), 2, 90));
		hopFallen.Push(StillCab(5, (FALLEN_X + 5, 508, 17), -5, -90));
		StillPut("Demon", 1976, 486, 186, 15, true);
		let gun = Spawn("Shotgun", (2030, 440, 27), NO_REPLACE);
		if (gun) { gun.ClearCounters(); gun.bNoGravity = true; }
		// and one stands in the door
		hopStillCab = StillCab(1, (TALL_X, GleanHall.GAP_Y, 0), 180, 0);
		hopStillCab.scale = (1.14, 1.14);
		hopStillCab.bSolid = true;
		hopStillCab.A_SetSize(21, 82);
		// out there is everybody else
		static const class<Actor> who[] = { "DoomImp", "Demon", "Zombieman", "ShotgunGuy", "DoomImp", "Demon", "LostSoul", "DoomImp", "Cacodemon", "Zombieman", "Demon", "DoomImp", "ShotgunGuy", "Cacodemon", "DoomImp", "Demon", "Zombieman", "LostSoul" };
		static const double x[] = { 2520, 2560, 2590, 2480, 2640, 2700, 2450, 2660, 2780, 2500, 2600, 2440, 2620, 2700, 2540, 2760, 2400, 2610 };
		static const double y[] = { 430, 340, 250, 300, 396, 300, 180, 160, 420, 90, 40, 60, 120, 60, -60, 220, -40, 330 };
		for (int i = 0; i < 18; i++)
		{
			double way = VectorAngle(2250 - x[i], 430 - y[i]), up = who[i] == "Cacodemon" ? 52 : who[i] == "LostSoul" ? 44 : i % 4 == 1 ? 18 : 0;
			let b = StillPut(who[i], x[i], y[i], way + frandom[Hall](-12, 12), up, i % 3 != 2);
			if (b && (who[i] == "DoomImp" || who[i] == "Cacodemon")) StillShot(x[i] + cos(way) * (60 + 23 * (i % 4)), y[i] + sin(way) * (60 + 23 * (i % 4)), 36 + 5 * (i % 3), b, (2250, 430, 34), 9);
		}
	}
	// whatever lives or flies. (Called again it only takes those who have come since)
	private void StillHold()
	{
		Array<Actor> held;
		let hi = ThinkerIterator.Create("GleanHeld");
		GleanHeld h;
		while (h = GleanHeld(hi.Next())) held.Push(h.who);
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster && a.health > 0 || a.bMissile) && held.Find(a) == held.Size()) GleanHeld.On(a);
	}
	// nobody comes now. (Somebody was still on his way out of a machine)
	private void StillSweep()
	{
		Array<Actor> gone;
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		while (m = Inventory(it.Next())) if (m.owner && m.owner != hopBig && m.owner.health > 0 && m.owner.tics != -1) gone.Push(m.owner);
		let ci = ThinkerIterator.Create("GleanCrawler");
		Actor c;
		while (c = Actor(ci.Next())) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++) if (gone[i]) { gone[i].ClearCounters(); gone[i].Destroy(); }
	}
	private void StillFree()
	{
		let hi = ThinkerIterator.Create("GleanHeld");
		GleanHeld h;
		Array<GleanHeld> all;
		while (h = GleanHeld(hi.Next())) all.Push(h);
		for (int i = 0; i < all.Size(); i++) all[i].Free();
	}

	// ---- what you do meanwhile is done later
	// a shot. true = it hangs there
	bool StillPellet(double way, double slope, int damage, int arrows, class<Actor> puff)
	{
		if (!StillHolds()) return false;
		let h = GleanHung(Spawn("GleanHung", (pos.xy, player.viewz - 8), NO_REPLACE));
		h.from = (pos.xy, player.viewz - 8);
		h.aims = (AngleToVector(way, cos(slope)), -sin(slope));
		h.way = way;
		h.slope = slope;
		h.dealt = damage;
		h.arrows = arrows;
		h.puff = puff;
		h.far = frandom[HallFx](54, 130) * (arrows ? 1 : 0.8);
		FLineTraceData d;
		if (LineTrace(way, h.far + 20, slope, TRF_THRUACTORS, h.from.z - pos.z, 0, 0, d)) h.far = min(h.far, max(4, d.Distance - 8));
		h.picnum = TexMan.CheckForTexture(arrows ? String.Format(random[HallFx](0, 2) ? "GNB%dA0" : "GNA%dA0", random[HallFx](0, 5)) : "GNES1", TexMan.Type_Any);
		if (arrows) h.A_SetRenderStyle(1, STYLE_Normal);
		double size = arrows ? frandom[HallFx](0.7, 1.25) : 0.34;
		h.scale = (size, size);
		if (arrows == 0 || random[HallFx](0, 9) == 0) h.A_StartSound("glean/hangs", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.6, frandom[HallFx](0.94, 1.06));
		return true;
	}
	bool StillStrike(Actor m, double way, double force)
	{
		if (!StillHolds()) return false;
		if (hopLater.Find(m) != hopLater.Size()) return true;
		hopLater.Push(m);
		hopLaterWay.Push(way);
		hopLaterHard.Push(force);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, 0.9);
		// (he has felt it. He only doesn't know yet)
		m.SetOrigin(m.pos + (AngleToVector(way, 5), 3), true);
		GleanArcade.Show("ArcadeStar", m.pos + (0, 0, m.height * 0.6) - (AngleToVector(way, m.radius), 0), 0.7);
		return true;
	}
	// your foot, and the machine in the door
	void StillKick(double reach)
	{
		if (!StillHolds() || !hopStillCab || hopKickIt || Distance2D(hopStillCab) > reach + 58 || abs(deltaangle(angle, AngleTo(hopStillCab))) > 44) return;
		let k = new("GleanKicked");
		k.c = hopStillCab;
		k.a = hopStillCab.pos;
		k.b = (2356, 430, 46);
		k.d = (2930, 316, 18);
		hopKickIt = k;
		hopStillCab.bSolid = false;
		A_StartSound("glean/bang", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.85);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.7);
		A_QuakeEx(3, 3, 3, 10, 0, 64, "", QF_SCALEDOWN);
		if (hopStillSign) hopStillSign.Bursts();
	}

	void StillButtons()
	{
		int b = BT_ATTACK | BT_USE | BT_ALTATTACK | BT_USER1 | BT_USER2 | BT_JUMP | BT_CROUCH;
		if (hopStillPart == STILL_Freeze || hopStillPart == STILL_Out || hopStillPart == STILL_Meld && hopGift < 24)
		{
			player.cmd.forwardmove = player.cmd.sidemove = 0;
			player.cmd.buttons &= ~b;
			if (hopStillPart == STILL_Out && hopStillTic > OUT_AT) player.cmd.yaw = player.cmd.pitch = 0;
			vel.xy = (0, 0);
			return;
		}
		if (hopStillPart == STILL_Meld) player.cmd.buttons &= ~(BT_ALTATTACK | BT_USER1 | BT_USER2 | BT_JUMP | BT_CROUCH);
	}

	void StillThink()
	{
		if (health <= 0) return;
		int t = ++hopStillTic;
		if (StillHolds() && Level.maptime % 3 == 0) StillSweep();
		if (hopStillPart != STILL_Out) hopFlash = max(0, hopFlash - 0.045);
		// her song: it comes from nowhere, and it is always a little further away than you think
		double loud = hopStillPart == STILL_Freeze ? clamp((t - 30) / 120., 0, 1) * 0.8 : hopStillPart <= STILL_Trial ? 0.8 : hopStillPart == STILL_Ult ? 0.5 : 0;
		if (hopStillPart == STILL_Freeze && t == 30) A_StartSound("glean/draco", CHAN_6, CHANF_UI | CHANF_LOOPING, 0.02, ATTN_NONE);
		hopThemeLoud += clamp(loud - hopThemeLoud, -0.03, 0.01);
		if (t > 30 || hopStillPart > 0) A_SoundVolume(CHAN_6, hopThemeLoud);
		if (hopAsleep)
		{
			hopHeld = HOP_MOST;
			hopChain = 0;
			hopKeep = 90;
		}
		switch (hopStillPart)
		{
		case STILL_Freeze:
			if (t == 34)
			{
				hopGold = GleanGoldOne.Begin(self, hopBig);
				A_StartSound("glean/ladywakes", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE, 0.9);
				GleanArcade.Flare(hopHall.draco.pos + (16, -6, 40), 1, 300, 24);
				for (int i = 0; i < 90; i++) GleanRay.Lets(Level, hopHall.draco.pos + (16, -5, 38) + (frandom[HallFx](-3, 3), frandom[HallFx](-10, 10), frandom[HallFx](-9, 9)), (3, 0.5, 0.6), 1.2);
			}
			if (hopGold && hopGold.Here() || t > 900)
			{
				StillPart(STILL_Meld);
				hopGift = 0;
				// what he was about to say nobody will ever hear
				SayStop();
			}
			break;
		case STILL_Meld:
			hopGift++;
			if (hopGift < GIFT_COILS) GiftThink(hopGift);
			if (hopGift == GIFT_LIES + 30)
			{
				hopAsleep = true;
				hopHeld = HOP_MOST;
				hopGrewTic = Level.maptime;
				A_StartSound("glean/arrowswake", CHAN_AUTO, CHANF_UI, 0.35, ATTN_NONE, 0.6);
			}
			if (hopGift >= GIFT_LIES - 30) StillFalls(hopGift - GIFT_LIES + 30);
			if (hopGift < GIFT_LIES + 44) break;
			StillPart(STILL_Trial);
			hopStillStep = -1;
			break;
		case STILL_Trial:
			StillTrial(t);
			break;
		case STILL_Ult:
			SwordTake();			// (this is for it, and for nothing else)
			if (t == 6) Level.MakeAutoSave();			// (if they get you, it is from here again)
			if (t == 14)
			{
				hopAsleep = false;
				hopChain = hopHeld = HOP_MOST;
				hopPopTic = Level.maptime;
				A_StartSound("glean/arrowswake", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
				Dream(DREAM_Ult);
			}
			if (hopStillUlt == 0)
			{
				hopKeep = 90;
				if (t > 30 && t % 9 == 0) A_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 0.16, ATTN_NONE, 1.5 + 0.05 * (t / 9 % 6));
				break;
			}
			hopStillUlt++;
			if (hopStillUlt == 4) DreamEnd(DREAM_Ult, true);
			if (hopStillUlt == 26) A_StartSound("glean/timegoes", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);		// (it breathes in for twenty-five)
			if (hopStillUlt >= 51) StillGoes();
			break;
		case STILL_Fight:
			StillFight(t);
			break;
		case STILL_Joy:
			StillJoy(t);
			break;
		case STILL_Out:
			StillOut(t);
			break;
		}
	}
	// (called by what you do with them, gyrolean_charge.zs)
	void StillSpent()
	{
		if (StillHolds() && hopStillPart == STILL_Ult && hopStillUlt == 0) hopStillUlt = 1;
	}

	// ---- what she wants to see
	// what has fallen is as high as your knee, and nobody gets stuck on it: you are before it, or over it, or behind it
	private void StillOver()
	{
		if (hopFallen.Size() == 0 || hopStillPart != STILL_Trial && hopStillPart != STILL_Ult) return;
		double wide = 13 + radius, to = pos.x + vel.x - FALLEN_X, at = pos.x - FALLEN_X;
		bool high = pos.z - floorz >= 13;
		if (abs(at) >= wide)
		{
			if (abs(to) < wide && !high) vel.x = (at < 0 ? -wide : wide) - at;
		}
		else if (!high || pos.z + vel.z - floorz < 13)
		{
			// (over it, but not quite: then you slide down on the far side)
			double way = at < -wide + 4 && vel.x <= 0 ? -1 : vel.x < -1 ? -1 : 1;
			vel.x = way * max(abs(vel.x), 6);
			if (high) vel.z = max(vel.z, 0);
		}
	}
	int hopGlove;
	private void StillTrial(int t)
	{
		// his glove still holds it. Once you have it before your eyes you shake it off: it is the sword you want
		let gun = player.FindPSprite(PSP_WEAPON);
		if (hopGlove > 0 && SwordUp() && gun && gun.CurState && gun.CurState.InStateSequence(player.ReadyWeapon.FindState("Ready")))
		{
			int g = ++hopGlove;
			if (g == 5 || g == 9) { A_StartSound("glean/clash", CHAN_AUTO, CHANF_UI, 0.35, ATTN_NONE, 1.5); SwView(g == 5 ? -18 : 16, 5, g == 5 ? -1 : 1, 0.7); }
			if (g == 13) { A_StartSound("glean/whoosh", CHAN_AUTO, CHANF_UI, 0.5, ATTN_NONE, 1.2); WhGlove.Off(self); SwView(-24, -6, -1.6, 0.7); }
			if (g == 18) { SwView(0, 0, 0, 0.25); hopGlove = 0; }
		}
		if (hopStillStep == -1)
		{
			// the first thing she shows you is what you will need
			Vector3 at = (SWORD_X, SWORD_Y, floorz + 9);
			if (hopFallenSword) at = hopFallenSword.pos + (0, 0, 7);
			if (hopFallenSword && t > 8)
			{
				EyeThread(at, clamp((t - 8) / 18., 0, 1));
				if (t % 3 == 0) GleanRay.Photon(Level, at + (frandom[Burst](-16, 16), frandom[Burst](-16, 16), frandom[Burst](-4, 4)), frandom[Burst](0.8, 2), 24, 0.9, (0, 0, 0.35));
			}
			if (hopFallenSword && Distance2D(hopFallenSword) > 44 && t < 1400) return;
			// your hand goes in, and it closes
			hopSword = hopOwnSword = true;
			hopSlimed = hopGlove = 1;
			A_StartSound("glean/swordup", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			for (int i = 0; i < 40; i++) GleanRay.Lets(Level, at + (frandom[Burst](-16, 16), frandom[Burst](-16, 16), 0), (0, 0, 1.5), 1);
			if (hopFallenSword) hopFallenSword.Destroy();
			player.BonusCount = 6;
			SwordTake();
			hopStillStep = 0;
			hopStillTic = -70;			// (look at it for a moment)
			return;
		}
		if (t == 0) Dream(DREAM_Duck);
		// no word of it: her light goes ahead, the way you are to go
		if (hopStillStep == 0 && t > 20) ThreadWay((1628, 450, floorz + 30), (1704, 450, floorz - 8), (1772, 450, floorz + 16), clamp((t - 20) / 34., 0, 1));
		if (hopStillStep == 1 && t > 30 && pos.x < FALLEN_X - 10) ThreadWay((1838, 450, floorz + 12), (FALLEN_X + 6, 450, floorz + 112), (1950, 450, floorz + 12), clamp((t - 30) / 34., 0, 1));
		if (hopStillStep == 0)
		{
			// it is a wall of them, and there is room under it
			if (hopVolley.Size() && abs(pos.x + vel.x - VOLLEY_X) < radius + 7 && (player.crouchfactor > 0.8 || pos.z > floorz + 6))
			{
				for (int i = 0; i < hopVolley.Size(); i++) if (hopVolley[i])
				{
					GleanArcade.Show("ArcadePuff", hopVolley[i].pos, 1.1);
					GleanArcade.Bits(hopVolley[i].pos, 6, 4, 3, 5, 20, 4);
					hopVolley[i].Destroy();
				}
				hopVolley.Clear();
				A_StartSound("imp/shotx", CHAN_AUTO, CHANF_DEFAULT, 1);
				A_StartSound("*pain50", CHAN_VOICE);
				player.health = health = max(20, health - 24);
				player.damagecount = 40;
				vel.xy = (-5, 0);
			}
			if (pos.x < VOLLEY_X + 34) return;
			DreamEnd(DREAM_Duck, hopVolley.Size() > 0);
			hopStillStep = 1;
			hopStillTic = 0;
		}
		else if (hopStillStep == 1)
		{
			if (t == 24 && pos.x < FALLEN_X) Dream(DREAM_Jump);
			if (pos.x < FALLEN_X + 32) return;
			DreamEnd(DREAM_Jump, true);
			hopStillStep = 2;
			hopStillTic = 0;
		}
		else if (hopStillStep == 2)
		{
			if (t == 24 && !hopKickIt) Dream(DREAM_Kick);
			if (t == 50 && hopStillCab && !hopKickIt)
			{
				hopStillSign = GleanSign(Spawn("GleanSign", (TALL_X - 27, GleanHall.GAP_Y, 37), NO_REPLACE));
				hopStillSign.angle = 180;
				hopStillSign.bWallSprite = true;
				hopStillSign.want = 1;
				hopStillSign.A_StartSound("glean/lightdraws", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.5);
			}
			if (t > 34 && hopStillCab && !hopKickIt) EyeThread((TALL_X - 28, GleanHall.GAP_Y, 37 + 72 * 0.115), clamp((t - 34) / 16., 0, 1));
			if (hopKickIt && hopStillTic < 100000) { DreamEnd(DREAM_Kick, true); hopStillTic = 100000; }
			if (pos.x < 2262) return;
			Arms();
			hopStillStep = 3;
			StillPart(STILL_Ult);
		}
	}

	// from her third eye to where she wants you to look: light, that leaves your bar, and is out there
	void EyeThread(Vector3 to, double much)
	{
		double far = 17, half = tan(player.FOV / 2) * far, pitch_ = clamp(pitch, -80, 80);
		Vector2 look = AngleToVector(angle), left = (-look.y, look.x);
		// (six arrows: her head is in the middle of the bar's left half)
		Vector3 eye = (pos.xy, player.viewz), up = (look * sin(pitch_), cos(pitch_)), ahead = (look * cos(pitch_), -sin(pitch_));
		Vector3 from = eye + ahead * far + (left * half * 0.50, 0) - up * half * 0.38, mid = (from + to) * 0.5 + (left * 14, 16);
		double t = Level.maptime, long_ = (to - from).Length();
		for (int i = 0; i < 2; i++)
		{
			double k = 0;
			while (k < much)
			{
				Vector3 at = from * (1 - k) * (1 - k) + mid * 2 * k * (1 - k) + to * k * k;
				double turn = k * 700 - t * 8 + 180 * i, wide = 1.4 * sin(180 * k);
				at += (left * cos(turn) * wide, sin(turn) * wide);
				double d = (at - eye).Length();
				GleanRay.Photon(Level, at, clamp(d * 0.0085, 0.16, 2.4), 2, i ? 0.4 : 0.75);
				k += clamp(d * 0.0026, 0.05, 1.0) / long_;
			}
		}
		for (int i = 0; i < 3; i++)
		{
			double k = (t / 30. + i / 3.) % 1.;
			if (k > much) continue;
			Vector3 at = from * (1 - k) * (1 - k) + mid * 2 * k * (1 - k) + to * k * k;
			GleanRay.Photon(Level, at, clamp((at - eye).Length() * 0.028, 0.5, 4.6), 2);
		}
	}

	// on from there: a way in the air, and a point to it. What runs along it runs the way you are to go
	private void ThreadWay(Vector3 a, Vector3 b, Vector3 c, double much)
	{
		EyeThread(a, clamp(much * 2, 0, 1));
		double on = clamp(much * 2 - 1, 0, 1), long_ = (b - a).Length() + (c - b).Length(), t = Level.maptime;
		if (on <= 0) return;
		Vector3 eye = (pos.xy, player.viewz);
		for (int i = 0; i < 3; i++)
		{
			double k = 0;
			while (k < on)
			{
				Vector3 at = a * (1 - k) * (1 - k) + b * 2 * k * (1 - k) + c * k * k;
				double turn = k * 540 - t * 8 + 120 * i, wide = 1.3 * sin(180 * min(1, k + 0.15));
				at += (0, cos(turn) * wide, sin(turn) * wide);
				double d = (at - eye).Length();
				GleanRay.Photon(Level, at, clamp(d * 0.0125, 0.3, 3.2), 2, i ? 0.6 : 1);
				k += clamp(d * 0.0030, 0.12, 1.2) / long_;
			}
		}
		for (int i = 0; i < 4; i++)
		{
			double k = (t / 26. + i / 4.) % 1.;
			if (k > on) continue;
			Vector3 at = a * (1 - k) * (1 - k) + b * 2 * k * (1 - k) + c * k * k;
			GleanRay.Photon(Level, at, clamp((at - eye).Length() * 0.045, 0.9, 7), 2);
		}
		if (on < 1) return;
		// the point
		Vector3 back = (b - c).Unit();
		for (int side = -1; side <= 1; side += 2) for (double k = 0; k < 15; k += 0.55)
		{
			Vector3 at = c + back * k * 0.8 + (0, side * k * 0.62, 0);
			GleanRay.Photon(Level, at, clamp((at - eye).Length() * 0.0145, 0.3, 3.4), 2, 1);
		}
	}

	// ---- and now all of it
	private void StillGoes()
	{
		StillPart(STILL_Fight);
		hopFlash = 0.75;
		hopBackTic = hopBackNext = hopBackKills = hopBackSaid = 0;
		StillFree();
		A_StopSound(CHAN_6);
		A_QuakeEx(8, 8, 8, 30, 0, 64, "", QF_SCALEDOWN);
		// your shots
		let it = ThinkerIterator.Create("GleanHung");
		GleanHung h;
		Array<GleanHung> all;
		while (h = GleanHung(it.Next())) all.Push(h);
		for (int i = 0; i < all.Size(); i++)
		{
			h = all[i];
			if (h.arrows) hopNeonTic = Level.maptime;
			for (int n = 0; n < 5; n++) GleanRay.Photon(Level, h.pos + h.aims * n * 14, 3.2, 5 + n, 0.8, h.aims * 30);
			// (if somebody has come between: the better)
			double slope = h.slope;
			FTranslatedLineTarget t;
			double at = AimLineAttack(h.way, PLAYERMISSILERANGE, t, 24);
			if (h.arrows && t.linetarget) slope = at;
			LineAttack(h.way, PLAYERMISSILERANGE, slope, h.dealt, 'Hitscan', h.puff, LAF_ABSPOSITION, t, h.from.z, h.from.x, h.from.y);
			h.Destroy();
		}
		// your feet
		if (hopKickIt) hopKickIt.goes = 1;
		hopStruck.Clear();
		for (int i = 0; i < hopLater.Size(); i++) if (hopLater[i] && hopLater[i].health > 0)
		{
			hopLater[i].DamageMobj(self, self, 60, 'Melee');
			if (hopLater[i] && hopLater[i].health > 0) Strike(hopLater[i], hopLaterWay[i], hopLaterHard[i] * 1.5);
		}
		hopLater.Clear();
		hopHall.All(WhCab.GLASS_Hall);
		hopHall.Bright(196);
		Pane(PANE_Shout);
		hopTaped = hopTapeChips = true;
		hopTapeRate = 1;
		hopTapeGain = 0.85;
		hopTapeSpeed = 1.35;
		hopTapeUp = 0;
		SongAgain();
		Arms();
	}

	// He is as big as he has always been, and nobody has done anything to him yet. Four thousand, like in any level of Doom
	private void StillBig(int t)
	{
		// (should he ever be gone before he gets here, that counts: nothing may hang on him)
		if (!hopBig || hopBig.health <= 0) hopStillStep = 4;
		if (hopStillStep >= 4) return;
		// he has missed you. He turns round, and comes after you, over everything
		double go = 8.4;
		// (through the door first, and then to where you can see him)
		Vector2 at = hopBig.pos.xy, to = (GleanHall.GAP_X + 90, GleanHall.GAP_Y - 8), off = to - at;
		if (at.x > GleanHall.GAP_X + 70) { to = (GleanHall.GAP_X + 400, GleanHall.GAP_Y - 110); off = to - at; }
		hopBig.vel = (0, 0, 0);
		if (off.Length() > go && Distance2D(hopBig) > 84)		// (and he doesn't walk into you)
		{
			hopBig.SetOrigin((at + off.Unit() * go, 0), true);
			hopBig.A_SetAngle(hopBig.angle + clamp(deltaangle(hopBig.angle, VectorAngle(off.x, off.y)), -14, 14), SPF_INTERPOLATE);
			if (t % 13 == 0)
			{
				hopBig.A_StartSound("cyber/hoof", CHAN_BODY, CHANF_DEFAULT, 1, 0.25);
				A_QuakeEx(3, 3, 3, 9, 0, 64, "", QF_SCALEDOWN);
			}
			if (hopFallen.Size() && hopBig.pos.x > FALLEN_X - 50)
			{
				for (int i = 0; i < hopFallen.Size(); i++) if (hopFallen[i])
				{
					GleanArcade.Bits(hopFallen[i].pos + (0, 0, 10), 24, 8, 7, 20, 34, 6);
					hopFallen[i].Destroy();
				}
				for (int i = 0; i < hopBars.Size(); i++) if (hopBars[i]) hopBars[i].Destroy();
				hopFallen.Clear();
				hopBig.A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3, 0.7);
				hopBig.A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3, 0.8);
			}
			return;
		}
		hopBig.bInvulnerable = hopBig.bNoPain = false;
		hopBig.health = min(hopBig.health, 2000);			// (you have a shotgun, and it is your first)
		if (!hopBig.FindInventory("GleanSwarmed")) hopBig.GiveInventory("GleanSwarmed", 1);
		hopBig.target = self;
		hopBig.A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, 0.1, 0.85);
		if (hopBig.SeeState) hopBig.SetState(hopBig.SeeState);
		hopStillStep = 4;
	}

	private void StillFight(int t)
	{
		hopBackFall = 0;
		hopBackTic++;
		StillBig(t);
		StillGlass();
		hopHall.Bright(int(196 + 34. * min(1, hopBackKills / 30.)));
		if (t == 40) Console.Printf("  still: %d at once", hopBackKills);
		// he can't believe it
		if (hopBackSaid == 0 && t > 46 && Quiet(0)) { hopBackSaid = 1; Say(SAY_Wait, true); }
		else if (hopBackSaid == 1 && hopBackKills >= 20 && Quiet(60)) { hopBackSaid = 2; Say(SAY_Cheating, true); }
		else if (hopBackSaid == 2 && hopBackKills >= 30 && Quiet(60)) { hopBackSaid = 3; Say(SAY_Helping, true); }
		if (t > 90) BackCrawl(hopStillStep < 4 ? 6 : 7, 34);
		if (hopStillStep < 4 || hopBig && hopBig.health > 0) return;
		hopBig = null;
		StillPart(STILL_Joy);
	}
	// the glass beside you: when you are fast it plays. Somebody in here likes that
	private void StillGlass()
	{
		if (Level.maptime % 3 || hopHeld < 2 || vel.xy.Length() < 9) return;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.broken || c.glass == WhCab.GLASS_Play || Distance2D(c) > 210) continue;
			c.Show(WhCab.GLASS_Play);
			if (random[HallFx](0, 2) == 0) c.A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 0.3, 1, frandom[HallFx](1.1, 1.4));
		}
	}

	// It is won. For a moment it is in here as it was, and nobody can help that
	const JOY_LONG = 150;
	private void StillJoy(int t)
	{
		if (t == 1)
		{
			BackGone();
			hopTapeRate = 0;
			A_StartSound("glean/draco", CHAN_6, CHANF_UI | CHANF_LOOPING, 0.02, ATTN_NONE);
		}
		if (t < 110) hopThemeLoud = min(0.7, hopThemeLoud + 0.03);
		if (t == 20)
		{
			// (the broken ones, too: nothing was ever broken)
			for (int i = 0; i < hopHall.front.Size(); i++) if (hopHall.front[i].pitch == 0) hopHall.front[i].broken = false;
			hopHall.All(WhCab.GLASS_Play);
			hopHall.Bright(225);
			hopHall.Warm(0xffdcae);
			Pane(PANE_Off);
			A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
		}
		if (t > 20 && t < 110 && t % 4 == 0)
		{
			static const Sound sounds[] = { "glean/coin1", "glean/coin2", "glean/coin3", "glean/blip", "glean/gstart", "glean/credit", "glean/coinin", "glean/gshot" };
			let c = hopHall.hall[random[Hall](0, hopHall.hall.Size() - 1)];
			if (c && !c.broken) c.A_StartSound(sounds[random[Hall](0, 7)], CHAN_AUTO, CHANF_DEFAULT, 0.35, 0.6, frandom[Hall](0.85, 1.2));
		}
		if (t == 104) Say(SAY_No, true);
		if (t >= JOY_LONG) StillPart(STILL_Out);
	}

	// ---- OUT. He can't win in here, so you can't stay in here. He takes the hall by its end and lifts it
	const OUT_AT = 62;					// from here on nothing holds you
	const OUT_X = -1210.;
	private void StillOut(int t)
	{
		if (t == 1)
		{
			hopHall.Bright(170);
			hopHall.Warm(0xffffff);
			A_StopSound(CHAN_6);
			A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			A_StartSound("glean/tilts", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			Say(SAY_Stop, true);
			hopOutFast = 0;
			ChainHold();
			hopKeep = 400;
			// what lies about in the hall comes, too
			for (int i = 0; i < hopHall.heap.Size(); i++) if (hopHall.heap[i]) hopHall.heap[i].Slide(20 + random[HallFx](0, 50));
			if (hopStillCab) { let s = WhHeap.Loose(hopStillCab); s.Slide(30); }
			for (int i = 0; i < hopHall.front.Size(); i++) if (hopHall.front[i].pos.x > 2300 && random[HallFx](0, 3) == 0) { let s = WhHeap.Loose(hopHall.front[i]); s.Slide(26 + random[HallFx](0, 60)); }
		}
		double k = clamp(t / 70., 0, 1);
		k = k * k * (3 - 2 * k);
		// (the floor goes up at the far end: you look up it)
		A_SetRoll(7 * k * sin(t * 3.1) + 5 * k, SPF_INTERPOLATE);
		if (t % 7 == 0) A_QuakeEx(1 + 3 * k, 1 + 3 * k, 1 + 3 * k, 9, 0, 64, "", 0);
		if (t < OUT_AT)
		{
			// you still stand, leaning against it
			A_SetPitch(pitch + clamp(-9 * k - pitch, -0.6, 0.6), SPF_INTERPOLATE);
			return;
		}
		vel = (0, 0, 0);
		player.vel = (0, 0);
		player.viewheight += (30 - player.viewheight) * 0.1;
		player.deltaviewheight = 0;
		A_SetAngle(angle + clamp(deltaangle(angle, 0) * 0.14, -12, 12), SPF_INTERPOLATE);
		A_SetPitch(pitch + clamp(-4 - pitch, -1, 1), SPF_INTERPOLATE);
		hopOutFast = min(46, hopOutFast * 1.035 + 0.55);
		if (t % 5 == 0) hopHall.Bright(int(clamp(60 + (pos.x + 1300) / 3600 * 120, 40, 170)));
		// first to the mouth of the long way, then down it
		Vector2 to = pos.x > 2230 ? (2150., 0.) : (pos.x - 200, 0), off = to - pos.xy;
		if (pos.x <= 2230) off.y = clamp(off.y, -60, 60);
		Vector2 step = off.Unit() * hopOutFast;
		SetOrigin((pos.xy + step, floorz), true);
		// and behind it goes dark, one after the other
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.glass == WhCab.GLASS_Dark || c.pos.x < pos.x + 90 + 5 * hopOutFast) continue;
			c.Show(WhCab.GLASS_Dark);
			if (i % 5 == 0) c.A_StartSound("glean/neon", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.6, 0.7);
		}
		if (pos.x > OUT_X + 420) return;
		hopFlash = min(1, hopFlash + 0.07);
		if (pos.x > OUT_X) return;
		hopOutFast = 0;
		if (hopFlash < 1) return;
		if (glean_tutorial != 6)
		{
			// (it takes a moment until that has arrived: without it you would come out somewhere else)
			let cv = CVar.FindCVar('glean_tutorial');
			if (cv) cv.SetInt(6);
			return;
		}
		A_SetRoll(0);
		Console.Printf("  out after %d", t);
		HallGo("E1M1");
		hopStillTic = -99999;
	}
}

// ---- what the hole has cut in half, and what it has left on the wall
class WhHalf : Actor
{
	int age;
	Actor glass;
	Default { Radius 18; Height 30; +SOLID +NOGRAVITY +NOTONAUTOMAP +DONTTHRUST RenderRadius 90; }
	States { Spawn: WHLF A -1; Stop; }
	double way, lean;
	Vector3 from, to;

	static WhHalf Falls(Vector3 a, Vector3 b, double way)
	{
		let h = WhHalf(Spawn("WhHalf", a, NO_REPLACE));
		h.from = a;
		h.to = b;
		h.way = way;
		h.angle = way;
		h.bSolid = false;
		return h;
	}
	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		// it falls out of nothing, hits the floor, rocks, and stays
		double k = clamp(age / 13., 0, 1), since = age - 13;
		if (age <= 13) SetOrigin(from + (to - from) * k * k + (0, 0, 0), true);
		A_SetRoll(age <= 13 ? 30 * k : since < 50 ? 30 + 13 * exp(-since * 0.10) * sin(since * 27) : 30, SPF_INTERPOLATE);
		A_SetPitch(age <= 13 ? -14 * k : -14, SPF_INTERPOLATE);
		if (age == 13)
		{
			A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 1, 0.4, 0.9);
			A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.5);
			A_QuakeEx(4, 4, 4, 14, 0, 700, "", QF_SCALEDOWN);
			for (int i = 0; i < 3; i++) GleanArcade.Bits(pos + (0, 0, 10), 10, 5, 5, 16, 34, 5);
		}
		let mo = players[consoleplayer].mo;
		if (!bSolid && age > 20 && mo && mo.Distance2D(self) > 42) bSolid = true;
		// it has been cut off, and it doesn't know it yet: sparks, fewer and fewer
		if (age > 16 && random[HallFx](0, 6 + age / 30) == 0 && age < 1400)
		{
			A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_DEFAULT, 0.3, 1.5, frandom[HallFx](1.1, 1.6));
			FSpawnParticleParams p;
			p.style = STYLE_Add;
			p.flags = SPF_FULLBRIGHT;
			p.startalpha = 1;
			p.accel = (0, 0, -0.4);
			Vector3 at = pos + (AngleToVector(way - 90, 15), 6);
			for (int i = 0; i < 9; i++)
			{
				p.color1 = random[HallFx](0, 2) ? 0xb070ff : 0xffffff;
				p.pos = at + (frandom[HallFx](-5, 5), frandom[HallFx](-5, 5), frandom[HallFx](-3, 8));
				p.vel = (frandom[HallFx](-2.5, 2.5), frandom[HallFx](-2.5, 2.5), frandom[HallFx](0, 4));
				p.lifetime = random[HallFx](8, 20);
				p.fadestep = -1;
				p.size = frandom[HallFx](1, 2.2);
				Level.SpawnParticle(p);
			}
		}
		// Somebody looks through it, once more. He could say something. Then he goes away
		static const int on[] = { 0, 15, 30, 45, 60, 75, 90, 105 };
		int t = age - 120;
		if (t < 0 || t > 130) { if (glass && t > 130) glass.Destroy(); return; }
		if (!glass)
		{
			glass = Spawn("WhHalfGlass", pos, NO_REPLACE);
			A_StartSound("glean/monclick", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.8, 1.2);
		}
		glass.SetOrigin(pos, false);
		glass.angle = angle;
		glass.pitch = pitch;
		glass.roll = roll;
		bool lit = t < 108 && t % 30 < 17;
		if (lit && t % 30 == 0) A_StartSound("glean/blip", CHAN_AUTO, CHANF_DEFAULT, 0.16, 1, 0.6);
		glass.alpha = lit ? 1 : t < 108 ? 0.12 : max(0, 0.12 - (t - 108) * 0.01);
		if (t == 108) A_StartSound("glean/monclick", CHAN_AUTO, CHANF_DEFAULT, 0.5, 0.8, 0.9);
	}
}
class WhHalfGlass : Actor
{
	Default { Radius 1; Height 1; RenderStyle "Translucent"; +NOGRAVITY +NOINTERACTION +NOBLOCKMAP +NOTONAUTOMAP +BRIGHT }
	States { Spawn: WCUR A -1; Stop; }
}
