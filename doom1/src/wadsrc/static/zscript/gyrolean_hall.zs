// Gyro Lean: the warehouse. Where the arcade has been put, and where it talks to you. The machines are made by
// doom1/warehouse/gen.py; they are placed here, along the blocks that the map (GLWH) walls off.
// It talks while you walk, and it is silent while you fight.

class WhCab : Actor
{
	enum EGlass { GLASS_Hall, GLASS_Play, GLASS_Dark, GLASS_Game }
	int glass, pressed;				// what is on it; tics that somebody has been leaning on it from inside
	bool front, broken, plays;
	double tipTo, tipBy;

	Default
	{
		Radius 17;
		Height 68;
		Health 1000000;
		Mass 100000;
		+NOGRAVITY
		+NOBLOOD
		+DONTTHRUST
		+NOTAUTOAIMED
		+NOTONAUTOMAP
	}

	States
	{
	Spawn:
		WCAB A -1;
		WCBD A -1;
		WCBP A -1;
		WCBG A -1;
		Stop;
	}

	void Show(int what)
	{
		if (broken) what = GLASS_Dark;
		glass = what;
		sprite = GetSpriteIndex(what == GLASS_Hall ? 'WCAB' : what == GLASS_Play ? 'WCBP' : what == GLASS_Game ? 'WCBG' : 'WCBD');
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		let mo = DoomPlayer(source);
		if (!mo || broken || glass == GLASS_Dark) return 0;
		broken = true;
		Show(GLASS_Dark);
		A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 0.8);
		GleanArcade.Bits(pos + (AngleToVector(self.angle, 20), 42), 7, 3, 3, 8, 22, 3);
		mo.HallShot();
		return 0;
	}

	override void Tick()
	{
		if (isFrozen() || pressed <= 0 && tipBy == 0) return;
		if (pressed > 0)
		{
			// it rocks while somebody is on his way out
			pressed--;
			roll = pressed > 0 ? sin(pressed * 71) * min(2.2, pressed * 0.1) : 0;
		}
		if (tipBy != 0)
		{
			tipBy *= 1.13;
			pitch += tipBy;
			if (abs(pitch) >= abs(tipTo))
			{
				pitch = tipTo;
				tipBy = 0;
				A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 1, 0.5, frandom[Hall](0.85, 1.1));
				A_QuakeEx(3, 3, 3, 9, 0, 900, "", QF_SCALEDOWN);
				Show(GLASS_Dark);
			}
		}
	}
}

class WhProp : Actor { Default { Radius 1; Height 1; +NOGRAVITY +NOINTERACTION +NOBLOCKMAP +NOTONAUTOMAP } }
class WhBig : WhProp { States { Spawn: WBIG ABCDEFGHIJKLMN -1; WBI2 ABCDEFGHIJKLMN -1; Stop; } }
class WhDraco : WhProp { States { Spawn: WDRC A -1; Stop; } }
class WhBlock : Actor { Default { Radius 24; Height 68; +SOLID +NOGRAVITY +NOTONAUTOMAP } States { Spawn: TNT1 A -1; Stop; } }
class WhSheet : WhProp { States { Spawn: WSHT A -1; Stop; } }
class WhDesk : WhProp { States { Spawn: WDSK A -1; Stop; } }
class WhScratch : WhProp { Default { RenderStyle "Translucent"; +FLATSPRITE } States { Spawn: WSCR A -1; Stop; } }
class WhStar : WhProp { Default { RenderStyle "Add"; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WSPK A -1; Stop; } }
class WhCone : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WCON A -1; Stop; } }
class WhPaint : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WPNT A -1; Stop; } }
class WhThrough : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WTHR A -1; Stop; } }
class WhCord : WhProp { States { Spawn: WCRD ABCDEFG -1; Stop; } }
class WhSocket : WhProp { States { Spawn: WSOC A -1; Stop; } }
class WhDoor : WhProp { States { Spawn: WDOR A -1; Stop; } }
class WhGlint : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WGLI A -1; Stop; } }
class WhSpirit : WhProp { Default { RenderStyle "Translucent"; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WSPR ABCDEFGHI -1; Stop; } }
class WhSign : WhProp { Default { RenderStyle "Translucent"; +WALLSPRITE Scale 1.7; } States { Spawn: WSGN ABCD -1; Stop; } }
class WhSignGlow : WhProp { Default { RenderStyle "Add"; +WALLSPRITE +BRIGHT Scale 3.4; Alpha 0; } States { Spawn: WSGL A -1; Stop; } }
class WhDust : WhProp { Default { RenderStyle "Translucent"; +FLATSPRITE } States { Spawn: WDUS ABC -1; Stop; } }
class WhWeb : WhProp { Default { RenderStyle "Translucent"; +WALLSPRITE } States { Spawn: WWEB A -1; Stop; } }

// what a screen throws on the floor before it. A few of them follow you around
class WhGlow : GleanLight
{
	double want, now, flicker;
	Color tint;
	override void Tick()
	{
		if (isFrozen()) return;
		now += clamp(want - now, -22, 14);
		Shine(now * (1 - frandom[HallFx](0, 1) * flicker), tint);
	}
}

// a coin that has fallen out of the light: it bounces, runs on its edge in a circle, and lies down
class WhCoin : WhProp
{
	int how, since;			// 0 falls, 1 runs, 2 lies, 3 is in somebody's fingers
	double run, spin, bend;
	Vector2 home;			// it doesn't get lost
	DoomPlayer by;			// who threw it
	Vector2 okay;			// where he could still pick it up
	Default { XScale 0.8; YScale 0.8; +BRIGHT }
	States { Spawn: WCOI A -1; Stop; }

	override void Tick()
	{
		if (isFrozen() || how == 3) return;
		since++;
		Vector3 to = pos;
		if (how == 0)
		{
			vel.z -= 0.55;
			if (by) Fly();
			to = pos + vel;
			pitch += spin;
			roll += spin * 0.4;
			if (to.z < floorz + 4)
			{
				to.z = floorz + 4;
				A_StartSound("glean/coinhit", CHAN_AUTO, CHANF_DEFAULT, clamp(abs(vel.z) * 0.12, 0.2, 1), 0.4);
				vel.z = -vel.z * 0.46;
				vel.xy = vel.xy * 0.8 + (frandom[Hall](-0.5, 0.5), frandom[Hall](-0.5, 0.5));
				spin = frandom[Hall](14, 30);
				if (by && okay != to.xy) vel = ((okay - to.xy) * 0.09, max(vel.z, 2.4));		// not in there
				else if (vel.z < 1.6)
				{
					home = to.xy;
					how = 1;
					since = 0;
					run = 2.4;
					bend = 2.6;
					angle = vel.xy.Length() > 0.1 ? VectorAngle(vel.x, vel.y) : frandom[Hall](0, 360);
					vel = (0, 0, 0);
				}
			}
		}
		else if (how == 1)
		{
			// slower and slower, tighter and tighter
			run *= 0.982;
			bend = min(26, bend * 1.022);
			angle += bend;
			to += (AngleToVector(angle, run), 0);
			double lean = clamp((since - 60) / 60., 0, 1);
			to.z = floorz + 4 * cos(80 * lean) + 0.7;
			pitch += run * 11;
			roll = 90 - 78 * lean * lean + (lean > 0.5 ? sin(since * 47) * 5 * (1 - lean) : 0);
			if (since % 9 == 0 && since > 50) A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.18, 1, 1.6);
			if (since > 122)
			{
				how = 2;
				since = 0;
				pitch = 0;
				roll = 0;
				to.z = floorz + 0.8;
				A_StartSound("glean/coinhit", CHAN_AUTO, CHANF_DEFAULT, 0.35, 0.6, 0.8);
			}
		}
		Vector2 off = to.xy - home;
		if ((!by || how > 0) && off.Length() > 26) to.xy = home + off.Unit() * 26;
		if (how < 2) SetOrigin(to, true);
	}

	private void Bounce(Vector2 n, double flat)
	{
		if (vel.xy dot n > 0) n = -n;
		A_StartSound("glean/coinhit", CHAN_AUTO, CHANF_DEFAULT, clamp(flat * 0.09, 0.25, 1), 0.4, 1.1);
		vel.xy = (vel.xy - 2 * (vel.xy dot n) * n) * 0.5;
		spin = -spin;
	}
	private Line Fence(Vector2 a, Vector2 b)
	{
		let it = BlockLinesIterator.CreateFromPos((a, 0), 1, (b - a).Length() + 8);
		while (it.Next())
		{
			let l = it.CurLine;
			if (l.sidedef[1] && !(l.flags & (Line.ML_BLOCKING | Line.ML_BLOCKEVERYTHING | Line.ML_BLOCK_PLAYERS))) continue;
			Vector2 p = l.v1.p, d = l.delta;
			double u = (a.x - p.x) * d.y - (a.y - p.y) * d.x, v = (b.x - p.x) * d.y - (b.y - p.y) * d.x;
			double s = (p.x - a.x) * (b.y - a.y) - (p.y - a.y) * (b.x - a.x), t = (p.x + d.x - a.x) * (b.y - a.y) - (p.y + d.y - a.y) * (b.x - a.x);
			if (u * v < 0 && s * t < 0) return l;
		}
		return null;
	}

	// through the air: off the walls, off the machines, off the heads
	private void Fly()
	{
		for (int i = 0; i < 3; i++)
		{
			double flat = vel.xy.Length();
			if (flat < 0.1) break;
			// where he can't go, it doesn't go either
			let fence = Fence(pos.xy, pos.xy + vel.xy * 1.2);
			if (fence)
			{
				Vector2 l = fence.delta.Unit();
				Bounce((l.y, -l.x), flat);
				continue;
			}
			FLineTraceData d;
			if (!LineTrace(VectorAngle(vel.x, vel.y), vel.Length() + 4, -VectorAngle(flat, vel.z), 0, 0, 0, 0, d) || d.HitActor == by) break;
			Vector2 n;
			if (d.HitType == TRACE_HitWall)
			{
				Vector2 l = d.HitLine.delta.Unit();
				n = (l.y, -l.x);
			}
			else if (d.HitType == TRACE_HitActor)
			{
				n = (pos.xy - d.HitActor.pos.xy).Unit();
				if (d.HitActor.bIsMonster) d.HitActor.DamageMobj(self, by, 1, 'Coin');
				let c = WhCab(d.HitActor);
				if (c) c.pressed = 26;
			}
			else break;
			Bounce(n, flat);
		}
		Vector2 next = pos.xy + vel.xy;
		if (by && by.CheckPosition(next)) okay = next;
	}
}

// everything that stands in there, and what is going on with it
class GleanHall : Thinker
{
	const DESK_X = 2757.;
	const DRACO_X = 1790.;
	const DRACO_Y = 1330.;
	const GAP_X = 2146.;
	const GAP_Y = 1223.;
	const BIG_X = 3362.;
	Array<WhCab> front;				// those you can walk up to
	Array<WhCab> hall;				// ... around the desk, that somebody can climb out of
	Array<WhBig> big;
	Array<WhCab> piles;				// the piles behind them
	Array<WhCab> gate;				// what stands before the corner, left and right of the gap
	Array<WhGlow> glows;
	WhDesk desk;
	WhDraco draco;
	WhSheet cloth;
	WhCone cone;
	WhGlow star, spill, lamp, boss;
	WhCord cord;					// (nobody mentions it)
	WhGlint glint[2];
	WhPaint paint;
	WhThrough through;
	WhSpirit spirit;
	WhSign sign;					// what the place is called
	WhSignGlow signGlow;
	int signTic;
	bool signOn;
	WhGlow pane, tip;
	int age;

	private WhCab Cab(double x, double y, double z, double a, bool first, double size)
	{
		let c = WhCab(Actor.Spawn("WhCab", (x, y, z), NO_REPLACE));
		c.angle = a;
		c.frame = random[Hall](0, 7);
		c.scale = (size, size);
		c.front = first;
		if (first)
		{
			c.bShootable = true;
			front.Push(c);
		}
		else
		{
			c.bNoInteraction = true;
			piles.Push(c);
		}
		c.Show(random[Hall](0, 9) < (first ? 1 : 4) ? WhCab.GLASS_Dark : WhCab.GLASS_Play);
		return c;
	}

	// a row along a wall, the way it looks, and more behind it, and more on top of those
	private void Row(double x0, double y0, double x1, double y1, double way, int deep, bool turned = false)
	{
		Vector2 along = (x1 - x0, y1 - y0), out_ = Actor.AngleToVector(way);
		double long_ = along.Length();
		along /= long_;
		int last = -1;
		for (int d = 0; d < deep; d++)
		{
			int many = max(1, int(long_ / 42));
			for (int i = 0; i < many; i++)
			{
				Vector2 at = (x0, y0) + along * ((i + 0.5) * long_ / many + (d % 2) * 14 + frandom[Hall](-5, 5)) - out_ * (23 + d * 58 + frandom[Hall](0, 7));
				double a = way + frandom[Hall](-11, 11) + (d > 1 ? frandom[Hall](-40, 40) : 0) + (turned ? 180 + frandom[Hall](-30, 30) : 0);
				let c = Cab(at.x, at.y, 0, a, d == 0 && !turned, frandom[Hall](0.95, 1.12));
				if (c.frame == last) c.frame = (c.frame + 3) % 8;
				last = c.frame;
				double up = 76 + random[Hall](0, 7);
				for (int h = 1; h <= d + 1 && d > 0 && random[Hall](0, 9) < 8; h++)
				{
					Cab(at.x + frandom[Hall](-12, 12), at.y + frandom[Hall](-12, 12), up, a + frandom[Hall](-50, 50), false, frandom[Hall](0.85, 1.02));
					up += 65;
				}
				if (d == 0 && !turned)
				{
					let s = Actor.Spawn("WhDust", (at + out_ * 34, 0.3 + frandom[Hall](0, 0.2)), NO_REPLACE);
					s.frame = random[Hall](0, 2);
					s.angle = frandom[Hall](0, 360);
					if (i % 5 == 1)
					{
						let w = Actor.Spawn("WhWeb", (at + out_ * 16 + along * 10, 84), NO_REPLACE);
						w.angle = way;
					}
				}
			}
		}
	}

	private WhProp Prop(class<WhProp> what, Vector3 at, double way)
	{
		let p = WhProp(Actor.Spawn(what, at, NO_REPLACE));
		p.angle = way;
		return p;
	}

	void Wall()
	{
		for (int r = 0; r < 4; r++) for (int c = 0; c < 7; c++)
		{
			let b = WhBig(Prop("WhBig", (BIG_X, 3 * 45. - c * 45, (3 - r) * 88), 180));
			if (r * 7 + c >= 14) b.sprite = Actor.GetSpriteIndex('WBI2');
			b.frame = (r * 7 + c) % 14;
			big.Push(b);
		}
	}

	static GleanHall Build()
	{
		let h = new("GleanHall");
		SetRandomSeed[Hall](1980);
		h.Row(-1370, -92, 2250, -92, 90, 4);
		h.Row(-1370, 92, 2250, 92, 270, 4);
		h.Row(-1380, -88, -1380, 88, 0, 2);
		h.Row(2250, -550, 2250, -120, 0, 2);
		h.Row(2250, 120, 2250, 780, 0, 2);
		h.Row(2270, -560, 3380, -560, 90, 3);
		h.Row(3390, -540, 3390, -170, 180, 1);
		h.Row(3390, 170, 3390, 1630, 180, 1);
		for (int i = 0; i < 4; i++)
		{
			double x = 2330 + i * 260;
			h.Row(x, 700, x, 1510, 180, 1);
			h.Row(x + 120, 700, x + 120, 1510, 0, 1);
			h.Row(x + 4, 690, x + 116, 690, 270, 1);
		}
		// ... and up the far wall
		for (int side = -1; side <= 1; side += 2) for (int i = 0; i < (side < 0 ? 9 : 14); i++)
		{
			double up = 73;
			for (int k = 0; k < 4 && random[Hall](0, 9) < 9 - k; k++, up += 65) h.Cab(3414 + frandom[Hall](-6, 10), side * (190 + i * 42) + frandom[Hall](-10, 10), up, 180 + frandom[Hall](-24, 24), false, frandom[Hall](0.95, 1.05));
		}
		// pushed together, in front of something
		h.Row(2190, 810, 2190, 1196, 0, 1, true);
		h.Row(2190, 1250, 2190, 1640, 0, 1, true);
		for (int i = 0; i < 2; i++) h.gate.Push(h.Cab(2168, i ? 1284 : 1162, 0, i ? 70 : 290, false, 1.05));
		for (int i = 0; i < 3; i++) h.Prop("WhScratch", (2236 + i * 26, 1180 + i * 40, 0.4), 80 + i * 17);
		// the wall that is one picture
		h.Wall();
		h.sign = WhSign(h.Prop("WhSign", (2236, 0, 296), 180));
		h.signGlow = WhSignGlow(h.Prop("WhSignGlow", (2234, 0, 296), 180));
		h.signOn = true;
		h.desk = WhDesk(h.Prop("WhDesk", (DESK_X, 0, 0), 180));
		h.draco = WhDraco(h.Prop("WhDraco", (DRACO_X, DRACO_Y, 0), 318));
		Actor.Spawn("WhBlock", (DRACO_X, DRACO_Y, 0), NO_REPLACE);
		h.cloth = WhSheet(h.Prop("WhSheet", (DRACO_X, DRACO_Y, 0), 318));
		h.cone = WhCone(h.Prop("WhCone", (DRACO_X + 14, DRACO_Y - 12, 0.5), 0));
		h.paint = WhPaint(h.Prop("WhPaint", (DRACO_X, DRACO_Y, 0), 318));
		h.through = WhThrough(h.Prop("WhThrough", (DRACO_X, DRACO_Y, 0), 318));
		h.cord = WhCord(h.Prop("WhCord", (DRACO_X, DRACO_Y, 0), 0));
		h.Prop("WhSocket", (1560.5, DRACO_Y + 180, 0), 0);
		for (int i = 0; i < 2; i++) h.glint[i] = WhGlint(h.Prop("WhGlint", (DRACO_X + 11.5 + (i ? 1.6 : -1.6), DRACO_Y + 70 + (i ? -0.6 : 0.6), i ? 4.2 : 1.8), 0));
		h.pane = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 22, DRACO_Y - 20, 42), NO_REPLACE));
		h.tip = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 20, DRACO_Y + 58, 16), NO_REPLACE));
		h.tip.tint = Color(255, 255, 222, 164);
		h.pane.tint = Color(255, 176, 130, 255);
		let far = h.Prop("WhStar", (DRACO_X + 14, DRACO_Y - 12, 372), 0);
		far.scale = (1.6, 1.6);
		for (int i = 0; i < 110; i++)
		{
			double x = frandom[Hall](-1300, 3300), y = x < 2250 ? frandom[Hall](-84, 84) : frandom[Hall](-520, 660);
			let d = Actor.Spawn("WhDust", (x, y, 0.1 + i * 0.003), NO_REPLACE);
			d.frame = i % 3;
			d.angle = frandom[Hall](0, 360);
			d.alpha = frandom[Hall](0.25, 0.7);
		}
		for (int i = 0; i < h.front.Size(); i++) if (h.front[i].pos.x > 2200 && h.front[i].pos.y < 760) h.hall.Push(h.front[i]);
		for (int i = 0; i < 14; i++) h.glows.Push(WhGlow(Actor.Spawn("WhGlow", (0, 0, -900), NO_REPLACE)));
		h.lamp = WhGlow(Actor.Spawn("WhGlow", (DESK_X - 34, 0, 66), NO_REPLACE));
		h.boss = WhGlow(Actor.Spawn("WhGlow", (0, 0, -900), NO_REPLACE));
		h.boss.tint = Color(255, 255, 70, 30);
		h.star = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 40, DRACO_Y - 36, 84), NO_REPLACE));
		h.spill = WhGlow(Actor.Spawn("WhGlow", (GAP_X - 60, GAP_Y, 24), NO_REPLACE));
		h.star.tint = h.spill.tint = Color(255, 255, 222, 164);
		return h;
	}

	void All(int what, bool alsoDark = true)
	{
		let it = ThinkerIterator.Create("WhCab");
		WhCab c;
		while (c = WhCab(it.Next())) if (alsoDark || c.glass != WhCab.GLASS_Dark) c.Show(what);
	}

	// The whole place loses its power, signs and all; and then some of it comes back
	void Power(bool on)
	{
		let it = ThinkerIterator.Create("WhCab");
		WhCab c;
		while (c = WhCab(it.Next()))
		{
			if (!on) c.plays = c.glass == WhCab.GLASS_Play;
			if (c.plays) c.Show(on ? WhCab.GLASS_Play : WhCab.GLASS_Dark);
		}
	}

	int Lit()
	{
		int n = 0;
		for (int i = 0; i < hall.Size(); i++) if (hall[i].glass != WhCab.GLASS_Dark) n++;
		return n;
	}

	void Bright(int lit)
	{
		for (int i = 0; i < Level.sectors.Size(); i++) {
			Level.sectors[i].SetLightLevel(lit);
			Level.sectors[i].SetPlaneLight(Sector.ceiling, -60);
		}
	}

	// the screens near you light what is near them
	override void Tick()
	{
		if (Level.isFrozen()) return;
		age++;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		bool on = mo.HallGlow();
		for (int i = 0; i < glows.Size(); i++) glows[i].flicker = min(0.8, mo.hopCrack * 2.5);
		// all of them are there, however far. Only those on the floor in the second row and further back, which nobody can see from over there, are not drawn
		if (age % 9 == 1) for (int i = 0; i < piles.Size(); i++) if (piles[i].pos.z < 1 && piles[i].pos.x > -1400 && piles[i].pos.x < 3440) piles[i].bInvisible = mo.Distance2D(piles[i]) > 800 && gate.Find(piles[i]) == gate.Size();
		if (age % 5 == 1)
		{
			for (int i = 0; i < glows.Size(); i++) glows[i].want = 0;
			int n = 0;
			Vector2 look = mo.pos.xy + Actor.AngleToVector(mo.angle, 180);
			for (int far = 160; far <= 640 && n < glows.Size(); far += 160) for (int i = 0; i < front.Size() && n < glows.Size(); i++)
			{
				let c = front[i];
				if (i % 2 || c.glass == WhCab.GLASS_Dark) continue;
				double d = (c.pos.xy - look).Length();
				if (d > far || d <= far - 160) continue;
				let g = glows[n++];
				Vector3 at = (c.pos.xy + Actor.AngleToVector(c.angle, 30), 42);
				if ((g.pos - at).Length() > 1)
				{
					g.now = 0;
					g.SetOrigin(at, false);
				}
				static const int glow[] = { 0xffd060, 0x60c0ff, 0xff60e0, 0xb0e060, 0xff8050, 0x50d8ff, 0xffb050, 0xff7090 };
				g.tint = mo.hopPane == DoomPlayer.PANE_Ask ? Color(255, 255, 200, 90) : c.glass == WhCab.GLASS_Play ? Color(glow[c.frame % 8]) : Color(255, 255, 40, 26);
				g.want = on ? (c.glass == WhCab.GLASS_Play ? 74 : 82) : 0;
			}
		}
		// DRACEA. It is lit as long as everybody is happy
		if (sign)
		{
			bool on = mo.hopPlaying || mo.hopScene == DoomPlayer.SCENE_Rewind;
			if (on != signOn)
			{
				signOn = on;
				signTic = 0;
				sign.A_StartSound(on ? "glean/tubeon" : "glean/tubetick", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3, on ? 0.6 : 0.5);
			}
			signTic++;
			int dies = random[HallFx](0, 9), was = sign.frame;
			if (on) sign.frame = signTic < 40 ? (dies < 4 ? 3 : 1) : signTic % 260 > 240 && dies < 5 ? 2 : 1;
			else sign.frame = signTic < 46 ? (dies < 6 - signTic / 10 ? (dies & 1 ? 2 : 3) : 0) : signTic % 497 > 490 && dies < 4 ? 3 : 0;		// something in it still tries
			if (!on && signTic >= 46 && was == 0 && sign.frame == 3) sign.A_StartSound("glean/tubetick", CHAN_AUTO, CHANF_DEFAULT, 0.6, 0.6, 0.7);
			sign.bBright = sign.frame != 0;
			signGlow.alpha = sign.frame == 1 ? 0.85 + 0.06 * sin(signTic * 31) : sign.frame == 2 ? 0.7 : sign.frame == 3 ? 0.25 : 0;
		}
		// the one lamp over the desk, and its old monitor
		lamp.tint = mo.hopDesk ? Color(255, 214, 224, 206) : Color(255, 190, 150, 100);
		lamp.want = mo.hopFightEnd > 0 ? 0 : mo.hopDesk ? 190 : 150;
		// the star: it flickers until it is needed
		double shine = mo.StarLight();
		star.want = 250 * shine;
		spill.want = min(1, shine) * (110 + 46 * mo.hopTries) * (mo.hopTries > 1 ? 1 : 0);
		cone.alpha = clamp(shine, 0, 1.3) * 0.85;
		// two bits of metal at the rim of it
		for (int i = 0; i < 2; i++) if (glint[i])
		{
			double w = max(0, sin(age * 3.1 + i * 50)) ** 12, near_ = mo.Distance2D(glint[i]);
			glint[i].alpha = cord.frame ? 0 : clamp(shine, 0, 1) * (0.35 + 0.65 * w);
			double size = (0.22 + 0.4 * w) * (0.45 + min(near_, 400) / 260);
			glint[i].scale = (size, size);
		}
		if (tip) tip.want = 46 * min(1.2, shine + 0.3);
		if (pane) pane.want = mo.hopScene != DoomPlayer.SCENE_Draco ? 0 : mo.hopStage == DoomPlayer.STAGE_See ? 90 * mo.hopWake : 96;
		if (shine > 0.3 && mo.Distance2D(draco) < 600)
		{
			FSpawnParticleParams p;
			p.style = STYLE_Add;
			p.flags = SPF_FULLBRIGHT;
			p.lifetime = 110;
			p.color1 = 0xffeec8;
			p.texture = TexMan.CheckForTexture("WSPKA0", TexMan.Type_Any);
			double a = frandom[HallFx](0, 360), z = frandom[HallFx](4, 210), r = frandom[HallFx](0, 68 * (1 - z / 330));
			p.pos = (cone.pos.x + cos(a) * r, cone.pos.y + sin(a) * r, z);
			p.vel = (frandom[HallFx](-0.1, 0.1), frandom[HallFx](-0.1, 0.1), -0.12);
			p.size = frandom[HallFx](0.8, 2.2);
			p.startalpha = 0.8 * min(1, shine);
			p.fadestep = 0.0075;
			Level.SpawnParticle(p);
		}
	}
}

extend class DoomPlayer
{
	const HALL_START_X = -1240.;		// where you come out of the hole
	const HALL_WAKE = 96;
	enum EPane { PANE_Off, PANE_Over, PANE_Tremble, PANE_Ask, PANE_Shout }
	GleanHall hopHall;
	int hopPane, hopPaneTic, hopPaneN;	// what is on all the glass, since when
	bool hopPlaying;					// the cheerful ones are on
	int hopTries;
	int hopBeat, hopBeatWait;			// how far it has got with what it has to say, and tics of silence it leaves
	int hopDesk, hopDeskTic;			// the old computer (EDesk)
	int hopFight, hopFightNext;			// tics into the swarm, 0 = not yet
	int hopFightEnd;					// the last screen has gone out
	bool hopShotOne, hopBah;
	double hopSteps;
	Vector3 hopStepAt;

	clearscope bool InHall() const { return hopScene == SCENE_Swarm || hopScene == SCENE_Draco || hopScene == SCENE_Hall || hopScene == SCENE_Again; }

	void Pane(int what, int n = 0)
	{
		hopPane = what;
		hopPaneN = n;
		hopPaneTic = Level.maptime;
	}

	// GAME OVER blinks, in all of them at the same moment
	clearscope bool HallBlink() const { return (Level.maptime - hopPaneTic) % 46 < 30; }
	clearscope bool HallGlow() const
	{
		if (hopPlaying) return true;
		return hopPane == PANE_Over ? HallBlink() : hopPane == PANE_Ask ? (Level.maptime / 3 * 7919 % 97) > 20 : hopPane == PANE_Shout ? random[HallUi](0, 2) > 0 : hopPane != PANE_Off;
	}

	void HallShot()
	{
		if (hopShotOne || hopScene != SCENE_Hall || hopTries > 1 || hopBeat > 2) return;
		hopShotOne = true;
		if (hopSaying && !hopSaying.Over()) return;
		Say(SAY_Collector);
		hopBah = true;
		hopBeatWait = -90;
	}

	void HallStart()
	{
		SceneClear();
		SceneSet(SCENE_Hall);
		hopHeavy = 1;
		hopTries = 1;
		hopMet = false;
		hopFound = 0;
		HallBack();						// there was no save to load
		hopBeat = hopBeatWait = hopDesk = hopFight = 0;
		hopShotOne = false;
		hopNotice = hopGamed = 0;
		hopPlaying = true;
		Pane(PANE_Off);
		hopHall = GleanHall.Build();
		hopHall.Bright(158);
		hopTaped = true;			// no song in here, until they come
		hopTapeRate = hopTapeGain = 0;
		vel = (0, 0, 0);
		health = player.health = max(health, 100);
		A_SetPitch(0);
		A_SetBlend(0x000000, 1, 60);
		A_StartSound("glean/hallhum", CHAN_7, CHANF_LOOPING, 0.55, ATTN_NONE);
		hopStepAt = pos;
	}

	// one line after the other. true = the last one is said, and it has been quiet for long enough
	private bool Quiet(int pause)
	{
		if (hopSaying && !hopSaying.Over() || hopSayQueue > 0) return false;
		if (hopBeatWait < pause)
		{
			hopBeatWait++;
			return false;
		}
		return true;
	}

	private void Beat(int line)
	{
		Say(line, true);
		hopBeat++;
		hopBeatWait = 0;
	}

	private void HallSteps()
	{
		double went = (pos.xy - hopStepAt.xy).Length();
		hopStepAt = pos;
		if (went > 40 || pos.z > floorz + 1 || hopFight > 0) return;
		hopSteps += went;
		if (hopSteps < 44) return;
		hopSteps -= 44;
		A_StartSound("glean/foot", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NONE, frandom[Hall](0.92, 1.08));
	}

	// the first walk: its life, from the beginning
	private void HallThink()
	{
		int t = hopSceneTic;
		HallSteps();
		if (GameHolds()) return;
		if (t < HALL_WAKE)
		{
			// up from the floor
			double k = clamp((t - 30) / double(HALL_WAKE - 30), 0, 1), e = k * k * (3 - 2 * k);
			player.viewheight = 9 + (player.mo.ViewHeight - 9) * e;
			player.deltaviewheight = 0;
			A_SetRoll(26 * (1 - e) + 3 * sin(t * 5) * (1 - e), SPF_INTERPOLATE);
			if (t == 4) A_StartSound("*land", CHAN_VOICE, CHANF_DEFAULT, 0.5);
			return;
		}
		if (t == HALL_WAKE) A_SetRoll(0);
		switch (hopBeat)
		{
		case 0: if (t > 210 || pos.x > -300) Beat(SAY_Stood); break;
		case 1: if (Quiet(70)) Beat(SAY_Queued); break;
		case 2:
			if (pos.x < -60 || !Quiet(140)) break;
			// it stops
			hopPlaying = false;
			if (hopGame) hopGame.tic = 0;
			A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			A_StopSound(CHAN_7);
			hopHall.Power(false);
			hopHall.Bright(84);
			hopBeat = 3;
			hopBeatWait = 0;
			break;
		case 3: if (Quiet(56)) Beat(SAY_Doom); break;
		case 4:
			if (!Quiet(175)) break;
			// one in three comes back
			hopHall.Power(true);
			for (int i = 0; i < hopHall.front.Size(); i++) if (i % 3) hopHall.front[i].Show(WhCab.GLASS_Dark);
			hopPlaying = true;
			A_StartSound("glean/hallhum", CHAN_7, CHANF_LOOPING, 0.4, ATTN_NONE);
			A_StartSound("glean/monclick", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE);
			hopHall.Bright(112);
			hopBeat = 5;
			hopBeatWait = 0;
			break;
		case 5: if (Quiet(40)) Beat(SAY_Halls); break;
		case 6:
			if (pos.x > 2150 && hopDesk == DESK_Off) DeskSet(DESK_Demo);
			if (Quiet(175) && pos.x > 2300) Beat(SAY_Game);
			break;
		case 7: if (Quiet(70)) Beat(SAY_StandUp); break;
		case 8:
			if (!Quiet(140) || Distance2D(hopHall.desk) > 190 && hopBeatWait < 420) break;
			DeskSet(DESK_Live);
			hopHall.desk.A_StartSound("glean/monclick", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.3, 1.3);
			hopBeat = 12;
			hopBeatWait = 0;
			break;
		case 12:
			// you have had time to see who that is
			if (Quiet(100))
			{
				Beat(SAY_NotHim);
				hopBeat = 9;
			}
			break;
		case 9:
			if (!Quiet(56)) break;
			DeskSet(DESK_Turns);
			A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NONE, 0.6);
			hopBeat = 10;
			hopBeatWait = 0;
			break;
		case 10: if (Quiet(DESK_FACE + DESK_NEAR - 14)) Beat(SAY_You); break;
		case 11:
			if (!Quiet(175)) break;
			SceneSet(SCENE_Swarm);
			hopBeat = hopBeatWait = 0;
			break;
		}
	}

	// ---- the swarm. They come out of the machines
	private WhCab HallDoor(bool near)
	{
		// somewhere you can see it, if there is still one
		Array<WhCab> ok;
		for (int pass = near ? 0 : 1; pass < 3 && ok.Size() == 0; pass++) for (int i = 0; i < hopHall.hall.Size(); i++)
		{
			let c = hopHall.hall[i];
			if (c.glass == WhCab.GLASS_Dark || c.pressed > 0) continue;
			double d = Distance2D(c), off = abs(deltaangle(angle, AngleTo(c)));
			if (d < 110 || pass < 2 && d > 640 || pass == 0 && off > 32 || pass == 1 && off > 75 && random[Hall](0, 2)) continue;
			ok.Push(c);
		}
		return ok.Size() ? ok[random[Hall](0, ok.Size() - 1)] : null;
	}

	private void HallCrawl(class<Actor> who, bool near = false)
	{
		let c = HallDoor(near);
		if (c) GleanCrawler.Begin(c, who);
	}

	private void HallFight()
	{
		int f = ++hopFight;
		bool again = hopTries > 1;
		int left = hopHall.Lit();
		// every one of them costs the hall a screen
		if (hopFightEnd == 0) hopHall.Bright(int(30 + 82. * left / max(1, hopHall.hall.Size())));
		if (f == 1)
		{
			hopTaped = hopTapeChips = true;
			hopTapeRate = 1;
			hopTapeGain = 0.8;
			hopTapeSpeed = 1.25;
			SongAgain();
		}
		if (hopFightEnd == 0)
		{
			if (f % 420 == 300) A_StartSound("glean/taunt", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, frandom[Hall](0.95, 1.05));
			int long_ = again ? 2300 : 980;
			if (f >= hopFightNext)
			{
				double k = clamp(f / double(long_), 0, 1);
				static const class<Actor> who[] = { "Zombieman", "Zombieman", "DoomImp", "ShotgunGuy", "DoomImp", "Demon", "LostSoul", "Demon", "DoomImp", "ShotgunGuy", "Demon", "DoomImp" };
				int from = int(k * 5);
				if (SwarmCount() < SWARM_MOST) HallCrawl(who[min(11, random[Hall](from, from + 3 + int(k * 3)))], f < 200);
				hopFightNext = f + int(again ? 80 - 66 * k : 34 - 24 * k);
			}
			if (f > long_ || left == 0) hopFightEnd = f;
			return;
		}
		// the last screen goes out
		int e = f - hopFightEnd;
		if (e == 1)
		{
			hopHall.All(WhCab.GLASS_Dark);
			hopHall.Bright(6);
			Pane(PANE_Off);
			hopTapeRate = 0;
			A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			SwarmFear(true);
		}
		if (e == 34)
		{
			A_StartSound("glean/darklaugh", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		}
		if (e == 96) Say(SAY_Laugh, true);
		if (e == 160) SayStop();
		if (e == 60 || e == 92 || e == 122 || e == 150)
		{
			double k = 0.5 + (e - 60) / 180.;
			A_StartSound("cyber/hoof", CHAN_AUTO, CHANF_DEFAULT, 0.7 + 0.3 * k, ATTN_NONE, 0.7);
			A_QuakeEx(2 + 2 * k, 2 + 2 * k, 2 + 2 * k, 10, 0, 64, "", QF_SCALEDOWN);
			SwarmFear(true);
		}
		if (e == 176)
		{
			// a wall of them, and one picture
			hopHall.boss.SetOrigin((GleanHall.BIG_X - 120, 0, 150), false);
			hopHall.boss.want = 420;
			hopPaneN = -1;
			A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 1.6);
			A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 0.6);
			hopHall.Bright(30);
		}
		if (e == 200) Say(SAY_Played, true);
		if (e >= 280 && hopBig == null && hopBigTic == 0 && (Quiet(26) || e > 420))
		{
			Say(SAY_Machines, true);
			HallCyber();
		}
		if (hopBigTic > 0)
		{
			// for as long as they fall there is light
			int t = f - hopBigTic;
			hopHall.Bright(t < 10 ? 190 : t < 100 ? 150 : 104);
			if (hopBig) hopHall.boss.SetOrigin(hopBig.pos + (AngleToVector(hopBig.angle, 50), 70), true);
		}
		if (hopBigTic > 0 && f - hopBigTic == 60) SwarmFear(false);
		if (hopBigTic > 0 && (f - hopBigTic > 60 && hopSaying && hopSaying.Over() || f - hopBigTic > 160)) hopDoomed = true;
	}

	// whoever is hit in there comes apart: they are only pictures
	void HallKill(Actor m)
	{
		let k = ArcadeSkin.Get(m, false);
		double size = clamp(m.default.height / 56, 0.8, 2.4);
		GleanArcade.Blast(m.pos + (0, 0, m.default.height * 0.5), size * 0.8, int(16 * size), random[Hall](0, 5));
		m.A_StartSound(String.Format("glean/burst%d", random[Hall](1, 4)), CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.8);
		if (k) k.gone = true;
	}

	private void HallCyber()
	{
		hopBigTic = hopFight;
		Vector3 at = (GleanHall.BIG_X - 70, 0, floorz);
		SwarmClear(hopHall.big[2], 60);
		let m = Spawn("Cyberdemon", at, NO_REPLACE);
		if (m)
		{
			m.ClearCounters();
			m.GiveInventory("GleanSwarmed", 1);
			m.angle = m.AngleTo(self);
			m.target = self;
			m.bNoInfighting = true;
			if (m.SeeState) m.SetState(m.SeeState);
			hopBig = m;
		}
		A_QuakeEx(6, 6, 6, 34, 0, 64, "", QF_SCALEDOWN);
		A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
		GleanArcade.Blast(at + (0, 0, 60), 2.4, 50, 3);
		GleanArcade.Bits(at + (0, 0, 80), 40, 9, 8, 60, 34, 8);
		for (int i = 0; i < hopHall.big.Size(); i++) hopHall.big[i].Destroy();
		hopHall.big.Clear();
		// and the rows go over, away from him, one after the other
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.pos.x < 3300 || c.pos.y > 760) continue;
			GleanTopple.After(c, 6 + int(abs(c.pos.y) / 15));
		}
	}

	private void HallSwarmThink()
	{
		if (hopFight > 0)
		{
			HallFight();
			return;
		}
		switch (hopBeat)
		{
		case 0:
			DeskSet(DESK_Breaks);
			Beat(SAY_First);
			break;
		case 1:
			if (!Quiet(70)) break;
			DeskSet(DESK_Off);
			hopHall.desk.A_StartSound("glean/monclick", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3);
			Beat(SAY_Others);
			break;
		case 2:
			if (!Quiet(105)) break;
			hopPlaying = false;
			hopHall.All(WhCab.GLASS_Hall);
			Pane(PANE_Tremble);
			A_StopSound(CHAN_7);
			A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.8);
			Beat(SAY_Show);
			break;
		case 3:
			if (hopBeatWait == 0 && hopSceneTic % 2 == 0) hopHall.hall[random[Hall](0, hopHall.hall.Size() - 1)].pressed = 40;
			if (!Quiet(50)) break;
			HallCrawl("Zombieman", true);
			Beat(SAY_Capable);
			break;
		case 4:
			if (!Quiet(60)) break;
			hopFight = hopFightEnd = 0;
			hopFightNext = 1;
			hopDoomed = false;
			hopBig = null;
			hopBigTic = 0;
			A_StartSound("glean/glee", CHAN_AUTO, CHANF_DEFAULT, 0.95, ATTN_NONE);
			HallFight();
			break;
		}
	}

	// ---- You are dead, and you do what everybody does: use, the menu, the quick load. It is Doom's own save that brings you
	// back, to where you lay when you came through the hole. But it has not forgotten (glean_hall: how often, how much of
	// the far corner you know, and whether you have seen the first coin)
	native static int Memory(int now = -1);
	static void Remember(int deaths, int found, bool met) { Memory(deaths * 1000 + found * 10 + met); }

	int hopDeadTic;
	bool hopReturn;				// just loaded
	private void HallDead()
	{
		if (!InHall()) return;
		int t = hopDeadTic++;
		if (t == 0)
		{
			SayStop();
			Remember(hopTries, hopFound, hopMet);
			A_StartSound("glean/deathlaugh", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		}
		// He laughs until he has no breath left. Then you still lie there, and he gets bored
		if (t == 78) Say(SAY_Laugh, true);
		if (t == DEAD_LAUGHS) SayStop();
		int idle = t - DEAD_LAUGHS - 90;
		if (idle == 350) Say(SAY_Wrong, true);
		if (idle == 480) Say(SAY_Feel, true);
		if (idle == 760) Say(SAY_Lost, true);
		if (idle == 890) A_StartSound("glean/snicker", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
	}
	const DEAD_LAUGHS = 330;

	// a save has been loaded, or the level has begun anew
	void HallBack()
	{
		int deaths = Memory() / 1000;
		if (!InHall() || health <= 0 || deaths < hopTries) return;
		hopTries = deaths + 1;
		hopFound = max(hopFound, Memory() / 10 % 100);
		hopMet = hopMet || Memory() % 10;
		if (hopScene != SCENE_Draco) hopReturn = true;
	}

	private void HallAgain()
	{
		hopReturn = false;
		hopDeadTic = 0;
		Array<Actor> gone;
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(it.Next())) if (a != self && (a.bIsMonster || a.bMissile || a is "GleanCrawler" || a is "WhCoin" || Inventory(a) && !Inventory(a).owner)) gone.Push(a);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
		// everything is as it was. Only one of you remembers
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			c.broken = false;
			c.pitch = c.roll = 0;
			c.tipBy = 0;
		}
		hopHall.boss.want = 0;
		HallShut(true);
		hopHall.All(WhCab.GLASS_Hall);
		if (hopHall.big.Size() == 0) hopHall.Wall();
		hopHall.Bright(136);
		SetOrigin((HALL_START_X, 0, floorz), false);
		ClearInterpolation();
		vel = (0, 0, 0);
		player.vel = (0, 0);
		player.viewheight = player.mo.ViewHeight;
		player.deltaviewheight = 0;
		angle = 0;
		pitch = roll = 0;
		player.damagecount = player.bonuscount = 0;
		WayClear();
		hopBig = null;
		hopBigTic = hopFight = hopFightEnd = hopFightNext = 0;
		hopDoomed = hopPlaying = false;
		DeskSet(DESK_Off);
		hopBeat = hopBeatWait = 0;
		DracoClear();
		SayClear();
		SceneSet(SCENE_Again);
		hopHeavy = 1;
		hopTaped = true;
		hopTapeRate = 0;
		Pane(PANE_Over);
		A_SetBlend(0x000000, 1, 18);
		A_StopSound(CHAN_7);
		A_StartSound("glean/hallhum", CHAN_7, CHANF_LOOPING, 0.35, ATTN_NONE);
		hopStepAt = pos;
	}

	// from here on you look for something else
	private void HallAgainThink()
	{
		HallSteps();
		HallSearch();
		if (hopScene != SCENE_Again) return;
		if (hopFight > 0)
		{
			HallFight();
			return;
		}
		int first = hopTries == 2 ? 0 : 5;
		if (hopBeat < first) hopBeat = first;
		switch (hopBeat)
		{
		case 0: if (hopSceneTic > 90) Beat(SAY_Welcome); break;
		case 1: if (Quiet(100)) Beat(SAY_Respawn); break;
		case 2: if (Quiet(66)) Beat(SAY_NoHelp); break;
		case 3: if (Quiet(130)) Beat(SAY_Time); break;
		case 4: if (Quiet(90)) Beat(SAY_AllIGot); break;
		case 5:
			if (hopTries == 2) hopBeat = 6;
			else if (hopSceneTic > 70)
			{
				if (hopTries == 3) Say(SAY_Ending, true);
				else if (hopTries == 4) Say(SAY_AllDay, true);
				else if (hopTries == 5) Say(SAY_OneMore, true);
				hopBeat = 6;
				hopBeatWait = 0;
			}
			break;
		case 6:
			if (pos.x < 2300 || !Quiet(hopTries == 2 ? 200 : 260)) break;		// they wait for you in the hall
			Pane(PANE_Tremble);
			A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.8);
			hopBeat = 7;
			hopBeatWait = 0;
			break;
		case 7:
			if (hopSceneTic % 6 == 0) hopHall.hall[random[Hall](0, hopHall.hall.Size() - 1)].pressed = 40;
			if (Quiet(120)) hopFightNext = 1;
			if (hopFightNext == 1) HallFight();
			break;
		}
	}

	// the mouths of the lanes: whoever comes out of the glass stays in the hall
	void HallShut(bool on)
	{
		let it = Level.CreateLineIDIterator(77);
		int i, all = Line.ML_BLOCKMONSTERS | Line.ML_BLOCKPROJECTILE | Line.ML_BLOCKSIGHT;
		while ((i = it.Next()) >= 0)
		{
			if (on) Level.Lines[i].flags |= all;
			else Level.Lines[i].flags &= ~all;
		}
	}

	int hopFound;			// how much of the far corner it has had to talk about, in all your tries
	private void HallSearch()
	{
		bool quiet = !hopSaying || hopSaying.Over();
		bool lanes = pos.y > 660 && pos.x > 2190;
		if (hopFound == 0 && lanes && quiet) { Say(SAY_Quarter, true); hopFound = 1; hopFoundTic = 0; }
		else if (hopFound == 1 && quiet && ++hopFoundTic > 90) { Say(SAY_Never, true); hopFound = 2; hopFoundTic = 0; }
		else if (hopFound == 2 && quiet && ++hopFoundTic > 120) { Say(SAY_Coming, true); hopFound = 3; }
		if (hopFound >= 1 && hopFound < 10 && pos.x < 2330 && pos.y > 860 && quiet) { Say(SAY_Nothing, true); hopFound = 10; hopFoundTic = 0; }
		else if (hopFound == 10 && quiet && ++hopFoundTic > 60 && (pos.xy - (2230, GleanHall.GAP_Y)).Length() < 170) { Say(SAY_ComeOut, true); hopFound = 11; }
		if (hopFound < 12 && pos.x < 2186 && pos.y > 1190 && pos.y < 1256)
		{
			Say(SAY_Broken, true);
			hopFound = 12;
		}
		if (pos.x < 2076 && pos.y > 800) DracoStart();
	}
	int hopFoundTic;
}

// a row that goes over
class GleanTopple : Thinker
{
	WhCab who;
	int wait;
	static void After(WhCab c, int tics)
	{
		let t = new("GleanTopple");
		t.who = c;
		t.wait = tics;
	}
	override void Tick()
	{
		if (Level.isFrozen()) return;
		if (--wait > 0) return;
		if (who)
		{
			who.tipTo = -82;
			who.tipBy = -0.9;
		}
		Destroy();
	}
}

// He comes out of the glass: a hand, a head, flat as paper; then he is on the floor, and fills up
class GleanCrawler : Actor
{
	const COMES = 26;
	const FILL = 16;
	class<Actor> who;
	WhCab from;
	int age;
	Vector3 a, b;

	Default
	{
		Radius 1;
		Height 1;
		+NOGRAVITY
		+NOINTERACTION
		+BRIGHT
		+NOTONAUTOMAP
	}
	States { Spawn: TNT1 A -1; Stop; }

	static GleanCrawler Begin(WhCab c, class<Actor> who)
	{
		let g = GleanCrawler(Spawn("GleanCrawler", c.pos + (AngleToVector(c.angle, 14), 30), NO_REPLACE));
		g.who = who;
		g.from = c;
		g.a = g.pos;
		g.b = (c.pos.xy + AngleToVector(c.angle, 40 + GetDefaultByType(who).radius), c.floorz);
		c.pressed = 34;
		c.A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 0.45, 1, frandom[Hall](0.9, 1.3));
		return g;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		if (age < 14) return;
		int t = age - 14;
		if (t == 0)
		{
			picnum = TexMan.CheckForTexture(String.Format("GC%sA", ArcadeSkin.DoubleOf(who)), TexMan.Type_Any);
			A_StartSound("glean/crawl", CHAN_AUTO, CHANF_DEFAULT, 0.6, 1, frandom[Hall](0.85, 1.2));
			GleanArcade.Bits(pos, 8, 3, 3, 8, 20, 4);
		}
		double k = clamp(t / double(COMES), 0, 1), e = k * k * (3 - 2 * k), f = clamp((t - COMES) / double(FILL), 0, 1);
		SetOrigin(a + (b - a) * e + (0, 0, sin(180 * k) * 10), true);
		// flat, and then round, with a bounce
		double size = 0.35 + 0.65 * e, fat = f < 1 ? 0.10 + 0.9 * (1 - (1 - f) ** 3) + 0.14 * sin(f * 540) * (1 - f) : 1;
		scale = (GetDefaultByType(who).scale.x * size * fat, GetDefaultByType(who).scale.y * size * (1 + 0.12 * (1 - fat)));
		// he doesn't belong here either
		if (random[Hall](0, 6) == 0)
		{
			scale.x *= frandom[Hall](0.4, 2.2);
			SetOrigin(pos + (frandom[Hall](-7, 7), frandom[Hall](-7, 7), 0), false);
		}
		if (t == COMES)
		{
			if (from) from.Show(WhCab.GLASS_Dark);
			A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, 1, 0.7);
		}
		if (f < 1) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		let m = Spawn(who, b, NO_REPLACE);
		if (m && mo)
		{
			m.ClearCounters();
			m.GiveInventory("GleanSwarmed", 1);
			m.angle = m.AngleTo(mo);
			m.target = mo;
			m.bNoInfighting = true;
			m.bDropOff = true;
			if (!m.TestMobjLocation()) m.bThruActors = true;
			if (m.SeeState) m.SetState(m.SeeState);
			if (random[Hall](0, 3)) m.ActiveSound = m.PainSound = "";
			else if (m.SeeSound) m.A_StartSound(m.SeeSound, CHAN_VOICE, CHANF_DEFAULT, 0.7);
			GleanArcade.Bits(b + (0, 0, 30), 6, 4, 5, 12, 18, 4);
		}
		Destroy();
	}
}
