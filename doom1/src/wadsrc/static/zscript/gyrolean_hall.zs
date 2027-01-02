// Gyro Lean: the warehouse. Where the arcade has been put, and where it talks to you. The machines are made by
// doom1/warehouse/gen.py; they are placed here, along the blocks that the map (GLWH) walls off.
// It talks while you walk, and it is silent while you fight.

class WhCab : Actor
{
	enum EGlass { GLASS_Hall, GLASS_Play, GLASS_Dark, GLASS_Game }
	int glass, pressed;				// what is on it; tics that somebody has been leaning on it from inside
	bool front, broken, plays;
	bool isPlug;					// the one that keeps you out, the first time
	bool isGate, wasDark;			// one of the two before the way behind the rows; its tube is out from the start
	Vector3 home;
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
		if (!mo || broken || pitch != 0) return 0;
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
class WhBig : WhProp { Default { RenderRadius 200; } States { Spawn: WBIG ABC -1; Stop; } }		// dark, on, and burst
class WhDraco : WhProp { States { Spawn: WDRC AB -1; Stop; } }			// (B: what is left of it)
class WhBlock : Actor { Default { Radius 24; Height 68; +SOLID +NOGRAVITY +NOTONAUTOMAP } States { Spawn: TNT1 A -1; Stop; } }
class WhSheet : WhProp { States { Spawn: WSHT A -1; Stop; } }
// the back of the chair at the desk. You don't get through that. From the side you do
class WhChair : Actor { Default { Radius 3; Height 44; +SOLID +NOGRAVITY +NOTONAUTOMAP +DONTTHRUST } States { Spawn: TNT1 A -1; Stop; } }
class WhDesk : WhProp { States { Spawn: WDSK A -1; Stop; } }
class WhScratch : WhProp { Default { RenderStyle "Translucent"; +FLATSPRITE } States { Spawn: WSCR A -1; Stop; } }
class WhStar : WhProp { Default { RenderStyle "Add"; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WSPK A -1; Stop; } }
class WhHalo : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WHAL A -1; Stop; } }
class WhPool : WhProp { Default { RenderStyle "Add"; +FLATSPRITE +BRIGHT Alpha 0; } States { Spawn: WHAL A -1; Stop; } }
class WhCone : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WCON A -1; Stop; } }
class WhPaint : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WPNT A -1; Stop; } }
class WhThrough : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT } States { Spawn: WTHR A -1; Stop; } }
class WhCord : WhProp { States { Spawn: WCRD ABCDEFG -1; Stop; } }
class WhTruss : WhProp { Default { RenderRadius 700; } States { Spawn: WTRS AB -1; Stop; } }
class WhChain : WhProp { States { Spawn: WCHN A -1; Stop; } }
class WhSocket : WhProp { States { Spawn: WSOC A -1; Stop; } }
class WhDoor : WhProp { States { Spawn: WDOR A -1; Stop; } }
class WhGlint : WhProp { Default { RenderStyle "Add"; Alpha 0; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WGLI A -1; Stop; } }
class WhSpirit : WhProp { Default { RenderStyle "Translucent"; +BRIGHT +FORCEXYBILLBOARD } States { Spawn: WSPR ABCDEFGHI -1; Stop; } }
class WhSign : WhProp { Default { RenderRadius 200; } States { Spawn: WSGN ABCDE -1; Stop; } }		// the box, and what the light does to it
// one letter of it: glass, bent, from A (dead) to H (all there is). The green line round them is one, too
class WhTube : WhProp
{
	Default { RenderRadius 200; }
	States { Spawn: TNT1 A -1; Stop; D: WSTD ABCDEFGH -1; Stop; R: WSTR ABCDEFGH -1; Stop; A: WSTA ABCDEFGH -1; Stop; C: WSTC ABCDEFGH -1; Stop; E: WSTE ABCDEFGH -1; Stop; Line: WSTG AB -1; Stop; }
	void Lit(int level) { frame = level; bBright = level > 0; }
}
class WhSignGlow : WhProp { Default { RenderStyle "Add"; +WALLSPRITE +BRIGHT Scale 2.6; Alpha 0; } States { Spawn: WSGL A -1; Stop; } }
class WhSignLetter : WhProp { Default { RenderStyle "Add"; +WALLSPRITE +BRIGHT Scale 1.3; Alpha 0; } States { Spawn: WSLT ABCDEF -1; Stop; } }
class WhSignFloor : WhProp { Default { RenderStyle "Add"; Alpha 0; } States { Spawn: WSGL A -1; Stop; } }		// (only in old saves)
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
	const DRACO_X = 1224.;
	const DRACO_Y = 438.;
	const DRACO_WAY = 340.;
	const GAP_X = 2146.;			// between two machines: the way behind the rows
	const GAP_Y = 440.;
	const MOUTH_X = 1580.;			// ... and its other end
	const SIGN_X = 2236.;
	const BIG_X = 3362.;
	Array<WhCab> front;				// those you can walk up to
	Array<WhCab> hall;				// ... around the desk, that somebody can climb out of
	WhBig big;						// the last machine, and the biggest. He fits into it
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
	WhSignGlow signGlow, signFlare;
	WhSignFloor signFloor;
	WhTube signTube[7];				// the six, and the line
	WhSignLetter signLetter[6];		// as long as nobody is close: each tube by itself, and none of them well
	int signDoes[6], signFor[6];
	int signTic, litAt;
	double goldWas;
	bool signOn, signShown;			// (shown: the first time, and you were there)
	WhGlow pane, tip;
	int age;

	private WhCab Cab(double x, double y, double z, double a, bool first, double size)
	{
		int kind = random[Hall](0, 7);
		return Machine(kind, (x, y, z), a, size, first, false, random[Hall](0, 9) < (first ? 1 : 4));
	}

	WhCab Machine(int kind, Vector3 at, double a, double size, bool first, bool isGate, bool dark)
	{
		let c = WhCab(Actor.Spawn("WhCab", at, NO_REPLACE));
		c.angle = a;
		c.frame = kind;
		c.scale = (size, size);
		c.front = first;
		c.wasDark = dark;
		c.isGate = isGate;
		c.home = at;
		if (isOpen) c.bSolid = at.z < 1;
		if (isGate) gate.Push(c);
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
		c.Show(dark ? WhCab.GLASS_Dark : WhCab.GLASS_Play);
		return c;
	}

	// how high each of the eight is, where the next one stands on it; and how wide. (Its top falls off to the back: what stands there is sunk
	// in a little, so that there is no light under it)
	static clearscope double Tall(WhCab c)
	{
		static const double at[] = { 51.5, 56.4, 49.6, 59.2, 53.2, 61.6, 48.3, 54.9 };
		return at[c.frame] * c.scale.y;
	}

	// a row along a wall, the way it looks, shoulder to shoulder; more behind it, and more on top of those, each square on the one below.
	// high: how many on top of each other, at most. up: ... and how high all of it may get
	private void Row(double x0, double y0, double x1, double y1, double way, int deep, bool turned = false, int high = 4, int front_ = 2, double up = 206)
	{
		Vector2 along = (x1 - x0, y1 - y0), out_ = Actor.AngleToVector(way);
		double long_ = along.Length();
		along /= long_;
		int last = -1;
		for (int d = 0; d < deep; d++)
		{
			int many = max(1, int(long_ / 36.5));
			for (int i = 0; i < many; i++)
			{
				Vector2 at = (x0, y0) + along * ((i + 0.5) * long_ / many + (d % 2) * 12 + frandom[Hall](-2, 2)) - out_ * (23 + d * 41 + frandom[Hall](0, 4));
				double a = way + frandom[Hall](-5, 5) + (turned ? 180 + frandom[Hall](-8, 8) : 0);
				let c = Cab(at.x, at.y, 0, a, d == 0 && !turned, frandom[Hall](0.97, 1.08));
				if (c.frame == last) c.frame = (c.frame + 3) % 8;
				last = c.frame;
				int most = d == 0 && !turned ? min(front_, random[Hall](0, 9) < 6 ? 2 : 1) : min(high, d + 1 + random[Hall](0, 1));
				Stack(c, most, up);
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

	private void Stack(WhCab c, int most, double up)
	{
		for (int h = 1; h < most; h++)
		{
			double z = c.pos.z + Tall(c);
			if (z + 60 > up) return;
			Vector2 to = Actor.AngleToVector(c.angle, frandom[Hall](-1.5, 1)) + Actor.AngleToVector(c.angle + 90, frandom[Hall](-1.5, 1.5));
			c = Cab(c.pos.x + to.x, c.pos.y + to.y, z, c.angle + frandom[Hall](-3, 3), false, c.scale.x * frandom[Hall](0.97, 1.0));
		}
	}

	Array<WhChair> chair;
	const CHAIR_X = 60.;			// how far from the desk its back is
	void ChairMake()
	{
		for (int i = -1; i <= 1; i++) chair.Push(WhChair(Actor.Spawn("WhChair", (DESK_X - CHAIR_X, 7 * i, 0), NO_REPLACE)));
	}
	private WhProp Prop(class<WhProp> what, Vector3 at, double way)
	{
		let p = WhProp(Actor.Spawn(what, at, NO_REPLACE));
		p.angle = way;
		return p;
	}

	// ---- for the room editor (gyrolean_build.zs)
	bool isOpen;			// no walls that you can't see: each machine stands in the way itself
	void OpenUp()
	{
		if (isOpen) return;
		isOpen = true;
		let it = Level.CreateLineIDIterator(90);
		int i;
		while ((i = it.Next()) >= 0) Level.Lines[i].flags &= ~(Line.ML_BLOCKING | Line.ML_BLOCKMONSTERS);
		let ti = ThinkerIterator.Create("WhCab");
		WhCab c;
		while (c = WhCab(ti.Next())) c.bSolid = c.pos.z < 1;
	}

	// it is a front one now, or it isn't any more
	void Sort(WhCab c)
	{
		int i = front.Find(c), k = piles.Find(c);
		if (i < front.Size()) front.Delete(i);
		if (k < piles.Size()) piles.Delete(k);
		c.bShootable = c.front;
		if (c.front) front.Push(c);
		else piles.Push(c);
	}

	void Gone(Actor a)
	{
		let c = WhCab(a);
		if (c)
		{
			int i = front.Find(c);
			if (i < front.Size()) front.Delete(i);
			i = piles.Find(c);
			if (i < piles.Size()) piles.Delete(i);
			i = hall.Find(c);
			if (i < hall.Size()) hall.Delete(i);
			i = gate.Find(c);
			if (i < gate.Size()) gate.Delete(i);
		}
		a.Destroy();
	}

	static GleanHall Build()
	{
		let h = new("GleanHall");
		SetRandomSeed[Hall](1980);
		// as somebody has arranged it, if somebody has
		String list = DoomPlayer.LayoutRead(true);
		if (list == "")
		{
			int lump = Wads.CheckNumForFullName("warehouse.txt");
			if (lump >= 0) list = Wads.ReadLump(lump);
		}
		list.Replace("\r", "");
		if (list.Left(9) == "Doom Zoom")
		{
			Array<String> lines;
			list.Split(lines, "\n", TOK_SKIPEMPTY);
			for (int i = 1; i < lines.Size(); i++) GleanLayout.Stand(h, lines[i]);
			h.OpenUp();
		}
		else h.Stock();
		h.Rest();
		return h;
	}

	private void Stock()
	{
		let h = self;
		// the long way in. Just before its end they are lower: there hangs the sign
		h.Row(-1370, -92, 2130, -92, 90, 4);
		h.Row(-1370, 92, 2130, 92, 270, 4);
		h.Row(2130, -92, 2240, -92, 90, 3, false, 1, 1);
		h.Row(2130, 92, 2240, 92, 270, 3, false, 1, 1);
		h.Row(-1380, -88, -1380, 88, 0, 2);
		// the hall
		h.Row(2250, -484, 2250, -236, 0, 2);
		h.Row(2250, 236, 2250, 392, 0, 2);
		h.Row(2250, -236, 2250, -100, 0, 1, false, 1, 1);
		h.Row(2250, 100, 2250, 236, 0, 1, false, 1, 1);
		h.Row(2262, -490, 3380, -490, 90, 2);
		h.Row(2336, 490, 3380, 490, 270, 2);
		h.Row(3386, -486, 3386, -88, 180, 2, false, 4, 1);
		h.Row(3386, 88, 3386, 486, 180, 2, false, 4, 1);
		// behind the rows there is a way through, pushed full from both sides; what you see there is mostly their backs
		h.Row(1584, 392, 2190, 392, 90, 1, true);
		h.Row(1584, 508, 2096, 508, 270, 1);
		for (int i = 0; i < 2; i++) h.Machine(random[Hall](0, 7), (2168, GAP_Y + (i ? 61 : -61), 0), i ? 70 : 290, 1.05, false, true, false);
		h.Stack(h.Cab(2170, 548, 0, 184, false, 1.05), 3, 200);
		// and there, a room between them
		h.Row(1004, 340, 1004, 560, 0, 2);
		h.Row(1010, 330, 1570, 330, 90, 1);
		h.Stack(h.Cab(1604, 352, 0, 20, false, 1.05), 3, 200);
		for (int i = 0; i < 110; i++)
		{
			double x = frandom[Hall](-1300, 3300), y = x < 2250 ? frandom[Hall](-84, 84) : frandom[Hall](-480, 480);
			if (i % 9 == 4) { x = frandom[Hall](1020, 2140); y = frandom[Hall](400, 500); }
			let d = Actor.Spawn("WhDust", (x, y, 0.1 + i * 0.003), NO_REPLACE);
			d.frame = i % 3;
			d.angle = frandom[Hall](0, 360);
			d.alpha = frandom[Hall](0.25, 0.7);
		}
	}

	// The first time there is no way behind the rows: three of them stand there, shoulder to shoulder. The second time she makes one. She has
	// no hands in here, only light, and she pushes with that: three times, like a heart
	WhCab plug;
	int heaveDone;
	int heave;						// tics since she began, 0 = not yet
	static const int Heaves[] = { 40, 92, 138 };
	const HEAVED = 176;
	const PLUG_SHUT_X = 2168.;
	private void GateLine(bool shut)
	{
		for (int i = 0; i < Level.lines.Size(); i++)
		{
			let l = Level.lines[i];
			if (l.v1.p.x != GAP_X || l.v2.p.x != GAP_X || abs(l.v1.p.y - GAP_Y) > 40) continue;
			if (shut) l.flags |= Line.ML_BLOCKING;
			else l.flags &= ~Line.ML_BLOCKING;
		}
	}
	// how: 0 shut, 1 open. Between them: how far she has got
	private void GateAt(double how, bool smooth)
	{
		if (!plug)
		{
			plug = Machine(4, (PLUG_SHUT_X, GAP_Y, 0), 2, 1.08, false, false, true);
			plug.isPlug = true;
		}
		// out of the row, and round to the side
		double k = clamp(how, 0, 1), out_ = min(1, k * 1.6), side = clamp(k * 1.7 - 0.7, 0, 1);
		plug.SetOrigin((PLUG_SHUT_X + 58 * out_ - 12 * side, GAP_Y + 74 * side * side * (3 - 2 * side), 0), smooth);
		plug.angle = 2 + 234 * side * side * (3 - 2 * side);
		plug.home = plug.pos;
		for (int i = 0; i < gate.Size(); i++) gate[i].SetOrigin(gate[i].home + (0, (1 - k) * (gate[i].home.y > GAP_Y ? -26 : 26), 0), smooth);
	}
	void ShutGate(bool shut)
	{
		heave = shut ? 0 : HEAVED;
		isSaving = false;
		heaveDone = age - 200;
		GateAt(shut ? 0 : 1, false);
		plug.roll = 0;
		GateLine(shut);
		HeapAt(shut);
		for (int i = 0; i < scratches.Size(); i++)
		{
			scratches[i].bInvisible = shut;
			scratches[i].alpha = 1;
		}
	}
	void HeaveStart()
	{
		if (heave > 0 || !plug) return;
		heave = 1;
		plug.A_StartSound("glean/starlight", CHAN_AUTO, CHANF_DEFAULT, 1, 0.12, 0.6);
	}
	private void HeaveThink()
	{
		if (heave <= 0 || heave >= HEAVED) return;
		heave++;
		double how = 0;
		for (int i = 0; i < 3; i++)
		{
			int t = heave - Heaves[i];
			if (t < 0) break;
			if (i == 2) how = 1 - (1 - clamp(t / 26., 0, 1)) ** 3;		// (what stands before it goes first)
			if (t == 0)
			{
				plug.A_StartSound("glean/drag", CHAN_AUTO, CHANF_DEFAULT, 1, 0.12, 1.06 - 0.08 * i);
				plug.A_StartSound("glean/boxfoot", CHAN_AUTO, CHANF_DEFAULT, 1, 0.15, 0.7);
				A_Shove(i);
				HeapThrow(i);
			}
		}
		GateAt(how, true);
		double t = heave - Heaves[heave >= Heaves[2] ? 2 : heave >= Heaves[1] ? 1 : 0];
		plug.roll = t < 0 ? 1.6 * sin(heave * 41) * clamp(heave / 30., 0, 1) : 7 * exp(-t * 0.09) * cos(t * 22);
		for (int i = 0; i < gate.Size(); i++) gate[i].roll = plug.roll * (i ? -0.5 : 0.5);
		HeapShakes(t < 0 ? 1.4 * clamp(heave / 30., 0, 1) : 5 * exp(-t * 0.09));
		for (int i = 0; i < scratches.Size(); i++)
		{
			scratches[i].bInvisible = how < 0.3 + 0.25 * i;
			scratches[i].alpha = clamp((how - 0.3 - 0.25 * i) * 4, 0, 1);
		}
		// it comes through every crack
		if (heave > 8 && random[HallFx](0, 2) == 0)
		{
			FSpawnParticleParams p;
			p.style = STYLE_Add;
			p.flags = SPF_FULLBRIGHT;
			p.color1 = random[HallFx](0, 2) ? 0xffb840 : 0xfff0c0;
			p.startalpha = 1;
			let mo = DoomPlayer(players[consoleplayer].mo);
			for (int i = 0; mo && i < 5; i++)
			{
				// and some of it comes all the way to you
				p.lifetime = random[HallFx](34, 48);
				p.fadestep = 0.8 / p.lifetime;
				p.size = frandom[HallFx](2, 4.6);
				p.pos = (2196, GAP_Y + frandom[HallFx](-22, 22), frandom[HallFx](8, 74));
				p.vel = (mo.pos + (frandom[HallFx](-60, 60), frandom[HallFx](-60, 60), frandom[HallFx](14, 60)) - p.pos) / p.lifetime;
				Level.SpawnParticle(p);
			}
			for (int i = 0; i < 4; i++)
			{
				p.pos = (2196 + frandom[HallFx](-4, 6), GAP_Y + (random[HallFx](0, 1) ? 19 : -19) + frandom[HallFx](-3, 3), frandom[HallFx](2, 74));
				p.vel = (frandom[HallFx](0.8, 3.4), frandom[HallFx](-0.7, 0.7), frandom[HallFx](-0.2, 0.9));
				p.lifetime = random[HallFx](18, 44);
				p.fadestep = 1. / p.lifetime;
				p.size = frandom[HallFx](1.2, 3.6);
				Level.SpawnParticle(p);
			}
		}
		if (heave == Heaves[2] + 16) GateLine(false);
		if (heave < HEAVED) return;
		heaveDone = age;
		plug.roll = 0;
		for (int i = 0; i < gate.Size(); i++) gate[i].roll = 0;
	}
	private void A_Shove(int n)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		double near = mo ? clamp(1 - mo.Distance2D(plug) / 1200, 0.1, 1) : 0;
		if (mo) mo.A_QuakeEx(3 * near, 3 * near, 3 * near, 14, 0, 64, "", QF_SCALEDOWN);
		GleanArcade.Bits((2200, GAP_Y, 40), 0, 3, 3, 20, 26, 3);
		if (mo) mo.HelpBlow(n);
		// a ring over the floor
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.lifetime = 34;
		p.fadestep = 1 / 34.;
		for (int i = 0; i < 70 + 45 * n; i++)
		{
			p.color1 = i % 3 ? 0xffb840 : 0xfff0c0;
			p.size = frandom[HallFx](3, 6 + 2 * n);
			p.pos = (2204, GAP_Y, 3 + frandom[HallFx](0, 10 + 14 * n));
			p.vel = (Actor.AngleToVector(frandom[HallFx](-100, 90), frandom[HallFx](0.92, 1.06) * (15 + 6 * n)), frandom[HallFx](0, 0.5));
			Level.SpawnParticle(p);
		}
		for (int i = 0; i < front.Size(); i++) if (front[i].Distance2D(plug) < 260) front[i].pressed = 16 + random[HallFx](0, 12);
	}
	Array<WhProp> scratches;
	WhHalo halo, burst;				// (the big one: when she comes in the middle of a fight)
	WhPool pool;
	bool isSaving;
	WhGlow blaze;
	WhSpirit herself;				// for a moment you see who it was

	// what stays where it is
	private void Rest()
	{
		let h = self;
		for (int i = 0; i < 3; i++) h.scratches.Push(h.Prop("WhScratch", (2180 + i * 13, GAP_Y + 10 + i * 24, 0.4 + i * 0.1), 62 + i * 9));
		// the roof
		for (double x = SIGN_X - 240 * 15; x < 3300; x += 240) h.Prop("WhTruss", (x, 0, 0), 0).frame = x > 2600;
		h.Prop("WhChain", (SIGN_X, 0, 0), 0);
		h.big = WhBig(h.Prop("WhBig", (BIG_X, 0, 0), 180));
		h.sign = WhSign(h.Prop("WhSign", (SIGN_X, 0, 152), 180));
		h.signGlow = WhSignGlow(h.Prop("WhSignGlow", (SIGN_X - 2, 0, 152), 180));
		h.desk = WhDesk(h.Prop("WhDesk", (DESK_X, 0, 0), 180));
		h.draco = WhDraco(h.Prop("WhDraco", (DRACO_X, DRACO_Y, 0), DRACO_WAY));
		Actor.Spawn("WhBlock", (DRACO_X, DRACO_Y, 0), NO_REPLACE);
		h.cloth = WhSheet(h.Prop("WhSheet", (DRACO_X, DRACO_Y, 0), DRACO_WAY));
		h.cone = WhCone(h.Prop("WhCone", (DRACO_X + 18, DRACO_Y - 5, 0.5), 0));
		h.paint = WhPaint(h.Prop("WhPaint", (DRACO_X, DRACO_Y, 0), DRACO_WAY));
		h.through = WhThrough(h.Prop("WhThrough", (DRACO_X, DRACO_Y, 0), DRACO_WAY));
		h.cord = WhCord(h.Prop("WhCord", (DRACO_X, DRACO_Y, 0), 0));
		h.Prop("WhSocket", (DRACO_X - 70, 575.4, 0), 270);
		for (int i = 0; i < 2; i++) h.glint[i] = WhGlint(h.Prop("WhGlint", (DRACO_X + 11.5 + (i ? 1.6 : -1.6), DRACO_Y + 70 + (i ? -0.6 : 0.6), i ? 4.2 : 1.8), 0));
		h.pane = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 29, DRACO_Y - 10, 42), NO_REPLACE));
		h.tip = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 20, DRACO_Y + 58, 16), NO_REPLACE));
		h.tip.tint = Color(255, 255, 222, 164);
		h.pane.tint = Color(255, 176, 130, 255);
		let far = h.Prop("WhStar", (DRACO_X + 18, DRACO_Y - 5, 236), 0);
		far.scale = (1.6, 1.6);
		for (int i = 0; i < h.front.Size(); i++) if (h.front[i].pos.x > 2200) h.hall.Push(h.front[i]);
		for (int i = 0; i < 14; i++) h.glows.Push(WhGlow(Actor.Spawn("WhGlow", (0, 0, -900), NO_REPLACE)));
		h.ChairMake();
		h.lamp = WhGlow(Actor.Spawn("WhGlow", (DESK_X - 34, 0, 66), NO_REPLACE));
		h.boss = WhGlow(Actor.Spawn("WhGlow", (0, 0, -900), NO_REPLACE));
		h.boss.tint = Color(255, 255, 70, 30);
		h.star = WhGlow(Actor.Spawn("WhGlow", (DRACO_X + 52, DRACO_Y - 18, 84), NO_REPLACE));
		h.spill = WhGlow(Actor.Spawn("WhGlow", (GAP_X - 60, GAP_Y, 24), NO_REPLACE));
		h.star.tint = h.spill.tint = Color(255, 255, 196, 88);
		h.halo = WhHalo(h.Prop("WhHalo", (GAP_X + 26, GAP_Y, 38), 0));
		h.Later();
		h.blaze = WhGlow(Actor.Spawn("WhGlow", (GAP_X + 78, GAP_Y, 26), NO_REPLACE));
		h.blaze.tint = Color(255, 255, 178, 60);
		h.ShutGate(false);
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

	void Warm(Color how) { for (int i = 0; i < Level.sectors.Size(); i++) Level.sectors[i].SetColor(how, 0); }
	void Bright(int to)
	{
		litAt = to;
		for (int i = 0; i < Level.sectors.Size(); i++) {
			Level.sectors[i].SetLightLevel(to);
			Level.sectors[i].SetPlaneLight(Sector.ceiling, -18);
		}
	}

	// DRACEA. The first time it is dead until you are close to it, everything else has gone out and you have it on your screen. Then it comes on,
	// letter by letter, swells, and all the hall is in its light. After that it is lit as long as everybody is happy
	private void Later()
	{
		burst = WhHalo(Prop("WhHalo", (GAP_X + 96, GAP_Y, 52), 0));
		pool = WhPool(Prop("WhPool", (GAP_X + 250, GAP_Y - 90, 2), 0));
	}
	// From far away it is an old sign that somebody should have turned off. A letter comes, buzzes, gives up; another one tries. There are never
	// more than SIGN_MOST of them, so nobody has ever seen the whole word
	const SIGN_MOST = 3;
	enum EAils { AILS_Dead, AILS_Dim, AILS_On, AILS_Jumps }
	private void SignAiling(DoomPlayer mo, bool ails)
	{
		if (!signLetter[0])
		{
			if (!ails) return;
			for (int i = 0; i < 6; i++)
			{
				signLetter[i] = WhSignLetter(Prop("WhSignLetter", (SIGN_X - 7 - 0.2 * i, 0, 152), 180));
				signLetter[i].frame = i;
				signFor[i] = random[HallFx](0, 40);
			}
		}
		// the power goes: that is the end of it, for a moment. But it has always been a stubborn one
		int out_ = mo.hopDark ? Level.maptime - mo.hopDarkTic : -1;
		double d = mo.Distance2D(sign), hear = clamp((1100 - d) / 700, 0, 1) ** 1.5;		// (you see it from far away. You only hear it when you are nearly there)
		int lit = 0;
		for (int i = 0; i < 6; i++) if (signDoes[i] != AILS_Dead) lit++;
		for (int i = 0; i < 6; i++)
		{
			let l = signLetter[i];
			if (!ails || out_ >= 0 && out_ < 24)
			{
				signDoes[i] = AILS_Dead;
				signFor[i] = 4 + random[HallFx](0, 30);
				l.alpha = 0;
				continue;
			}
			if (--signFor[i] <= 0)
			{
				int was = signDoes[i], luck = random[HallFx](0, 99);
				// (the last A is nearly gone, and the E never gives up)
				if (i == 5) luck -= 30;
				if (i == 4) luck += 14;
				int does = was != AILS_Dead && luck < 55 || lit >= SIGN_MOST && was == AILS_Dead || luck < 24 ? AILS_Dead : luck < 48 ? AILS_Jumps : luck < 66 ? AILS_Dim : AILS_On;
				if (was == AILS_Dead && does != AILS_Dead) lit++;
				if (was != AILS_Dead && does == AILS_Dead) lit--;
				signDoes[i] = does;
				signFor[i] = does == AILS_Dead ? random[HallFx](10, 64) : does == AILS_Jumps ? random[HallFx](7, 20) : does == AILS_Dim ? random[HallFx](14, 50) : random[HallFx](8, 44);
				if (does == AILS_On || was == AILS_On)
				{
					if (hear > 0) sign.A_StartSound("glean/neon", CHAN_AUTO, CHANF_DEFAULT, (does == AILS_On ? 0.6 : 0.3) * hear, 0.2, frandom[HallFx](0.92, 1.12));
					if (does == AILS_On && d < 1500 && random[HallFx](0, 1)) SignSparks((SIGN_X - 3, (125 - 35 - 35.6 * i) * 1.3, 150), 3);
				}
			}
			double want = signDoes[i] == AILS_Dead ? 0 : signDoes[i] == AILS_Dim ? 0.22 + 0.10 * sin(age * 97 + i * 50) : signDoes[i] == AILS_On ? 0.92 + 0.08 * sin(age * 151 + i * 70) : random[HallFx](0, 2) ? 0.08 : 0.95;
			// gas takes a moment to go out, and none at all to jump
			l.alpha = want > l.alpha ? want : max(want, l.alpha - 0.30);
		}
	}

	private void TubesMake()
	{
		// (a save from when it was only painted)
		let it = ThinkerIterator.Create("WhSign");
		Actor a;
		while (a = Actor(it.Next())) if (a != sign) a.Destroy();
		sign.scale = (1, 1);
		sign.bWallSprite = false;
		sign.A_SetRenderStyle(1, STYLE_Normal);
		static const StateLabel which[] = { "D", "R", "A", "C", "E", "A", "Line" };
		for (int i = 0; i < 7; i++)
		{
			signTube[i] = WhTube(Prop("WhTube", (SIGN_X, i < 6 ? (125 - 35 - 35.6 * i) * 1.3 : 0, 152), 180));
			signTube[i].SetState(signTube[i].FindState(which[i]));
		}
	}
	private void TubesThink()
	{
		if (!signTube[0]) TubesMake();
		for (int i = 0; i < 6; i++)
		{
			int level = sign.frame == 1 || sign.frame == 2 && i < 5 ? 7 : sign.frame == 3 && (i == 1 || i == 4) ? 3 : 0;
			if (signLetter[i]) level = max(level, int(signLetter[i].alpha * 7 + 0.4));
			signTube[i].Lit(max(level, signTube[i].frame - 3));			// gas takes a moment to go out
		}
		signTube[6].Lit(sign.frame == 1 || sign.frame == 2);
	}

	private void SignThink(DoomPlayer mo)
	{
		if (!sign) return;
		if (!burst) Later();			// (a save from before there were these)
		if (signFlare || signFloor)
		{
			// (and one from when this was a much bigger thing)
			if (signFlare) signFlare.Destroy();
			if (signFloor) signFloor.Destroy();
			sign.A_StopSound(CHAN_BODY);
			signGlow.scale = (2.6, 2.6);
			signGlow.frame = 0;
			Warm(0xffffff);
			Bright(litAt);
		}
		bool hall = mo.hopScene == DoomPlayer.SCENE_Hall;
		if (hall && !signShown && mo.SignDue()) signShown = true;
		// (from where you come in there is no sign. It is there when the power goes)
		bool hides = hall && !signShown && !mo.hopDark;
		sign.bInvisible = hides;
		for (int i = 0; i < 7; i++) if (signTube[i]) signTube[i].bInvisible = hides;
		SignAiling(mo, hall && !signShown && mo.hopDark);
		bool on = mo.hopScene == DoomPlayer.SCENE_Rewind || mo.hopPlaying && !hall || hall && signShown;
		if (age < 4)
		{
			signOn = on;			// (it has been like that for years)
			signTic = 9999;
		}
		if (on != signOn)
		{
			signOn = on;
			signTic = 0;
			// one old neon sign that comes on. The first time it is more than that: all of it opens up
			sign.A_StartSound(on ? "glean/tubeon" : "glean/neon", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3, on ? 0.6 : 0.9);
			if (hall && on) sign.A_StartSound("glean/signon", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.2);
		}
		signTic++;
		int dies = random[HallFx](0, 9), was = sign.frame;
		if (on) sign.frame = signTic < 40 ? (dies < 4 ? 3 : 1) : signTic % 260 > 240 && dies < 5 ? 2 : 1;
		else sign.frame = hall ? 0 : signTic < 46 ? (dies < 6 - signTic / 10 ? (dies & 1 ? 2 : 3) : 0) : signTic % 497 > 490 && dies < 4 ? 3 : 0;		// something in it still tries
		if (!on && signTic >= 46 && was == 0 && sign.frame == 3) sign.A_StartSound("glean/neon", CHAN_AUTO, CHANF_DEFAULT, 0.5, 1.2);
		// (every time it jumps on its way there the glass rings)
		if (on && signTic < 40 && was != 1 && sign.frame == 1) sign.A_StartSound("glean/neon", CHAN_AUTO, CHANF_DEFAULT, 0.45, 0.3, frandom[HallFx](0.95, 1.1));
		sign.bBright = sign.frame != 0;
		signGlow.alpha = sign.frame == 1 ? 0.42 + 0.04 * sin(signTic * 31) : sign.frame == 2 ? 0.35 : sign.frame == 3 ? 0.12 : 0;
		TubesThink();
	}

	private void SignSparks(Vector3 at, int many)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.accel = (0, 0, -0.42);
		for (int i = 0; i < many; i++)
		{
			p.color1 = at.z == 150 ? (random[HallFx](0, 2) ? 0xd070ff : 0xffffff) : random[HallFx](0, 2) ? 0x90ff60 : 0xffffff;
			p.pos = at + (0, frandom[HallFx](-14, 14), frandom[HallFx](-16, 16));
			p.vel = (frandom[HallFx](-3.2, 0), frandom[HallFx](-1.8, 1.8), frandom[HallFx](-1, 3));
			p.lifetime = random[HallFx](18, 34);
			p.fadestep = 0.032;
			p.size = frandom[HallFx](1.6, 3.4);
			Level.SpawnParticle(p);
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
		if (age % 9 == 1) for (int i = 0; i < piles.Size(); i++) if (piles[i].pos.z < 1 && piles[i].pos.x > -1400 && piles[i].pos.x < 3440) piles[i].bInvisible = mo.Distance2D(piles[i]) > 800 && gate.Find(piles[i]) == gate.Size() && piles[i] != plug;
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
				g.tint = mo.hopPane == DoomPlayer.PANE_Ask ? Color(255, 255, 200, 90) : c.glass == WhCab.GLASS_Play ? Color(glow[c.frame % 8]) : mo.hopPane == DoomPlayer.PANE_Eye ? Color(255, 60, 230, 90) : Color(255, 255, 40, 26);
				g.want = on ? (c.glass == WhCab.GLASS_Play ? 74 : 82) : 0;
			}
		}
		SignThink(mo);
		// the one lamp over the desk, and its old monitor
		lamp.tint = mo.hopDesk ? Color(255, 214, 224, 206) : Color(255, 190, 150, 100);
		lamp.want = mo.hopFightEnd > 0 ? 0 : mo.hopDesk ? 190 : 150;
		// the star: it flickers until it is needed
		double shine = mo.StarLight();
		star.want = 250 * shine;
		HeaveThink();
		double beat = 0;
		if (heave > 0 && (heave < HEAVED || age - heaveDone < 40)) for (int i = 0; i < 3; i++) if (heave >= Heaves[i]) beat = max(beat, exp(-(heave - Heaves[i]) * 0.05));
		// the way is open, and she calls: a breath, and the light swells with it
		int since = age - heaveDone;
		if (heave >= HEAVED && mo.hopTries > 1 && mo.hopScene == DoomPlayer.SCENE_Again && since > 200)
		{
			int c = since % 330;
			if (c == 1) halo.A_StartSound("glean/thoughtgone", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.35, 0.75);
			beat = max(beat, 0.55 * sin(180 * clamp(c / 70., 0, 1)));
		}
		// (in a fight it stays: that is where you can go)
		if (isSaving && heave >= HEAVED && mo.hopScene == DoomPlayer.SCENE_Again) beat = max(beat, 0.24 + 0.05 * sin(age * 6));
		bool now = heave > 0 && since < 40;
		double swell = now ? clamp(heave / 40., 0, 1) * (heave < HEAVED ? 1 : clamp((40 - since) / 40., 0, 1)) : 0;
		halo.alpha = min(1, swell * 0.35 + 0.9 * beat);
		double big_ = 0.7 + 0.5 * swell + 1.1 * beat;
		halo.scale = (big_, big_);
		blaze.want = 120 * swell + 260 * beat;
		// in the middle of a fight you have to see it from wherever you are
		double blast = isSaving ? max(0.34 * swell, beat) : 0;
		double wide = 1.4 + 5.2 * blast + 0.25 * sin(age * 23) * blast;
		if (burst && pool)
		{
			burst.scale = (wide, wide);
			burst.alpha = min(1, 1.15 * blast);
			pool.scale = (3 + 9 * blast, 3 + 9 * blast);
			pool.alpha = min(1, 0.95 * blast);
		}
		// all of the hall is in it (whoever has the lights turned off sees that, too)
		double gold = min(1, (isSaving ? 0.42 : 0.3) * swell + (isSaving ? 1 : 0.9) * beat);
		if (gold > 0.004 || goldWas > 0)
		{
			goldWas = gold > 0.004 ? gold : 0;
			for (int i = 0; i < Level.sectors.Size(); i++)
			{
				let s = Level.sectors[i];
				double k = goldWas * clamp(1.3 - (s.centerspot - (GAP_X, GAP_Y)).Length() / 1900, 0.3, 1);
				s.SetColor(Color(255, 255, int(255 - 66 * k), int(255 - 190 * k)), 0);
				s.SetLightLevel(min(255, int(litAt * (1 - 0.6 * swell * (1 - k)) + (isSaving ? 215 : 120) * k)));
			}
		}
		if (blaze.want > blaze.now) blaze.now = blaze.want;
		if (heave == Heaves[2] && !herself)
		{
			herself = WhSpirit(Actor.Spawn("WhSpirit", (GAP_X - 12, GAP_Y, 44), NO_REPLACE));
			herself.A_StartSound("glean/spirit", CHAN_AUTO, CHANF_DEFAULT, 0.55, 0.3, 1.15);
		}
		if (herself)
		{
			int t = heave - Heaves[2] + (heave >= HEAVED ? age - heaveDone : 0);
			herself.frame = t / 5 % 6;
			herself.scale = (0.42, 0.42);
			herself.SetOrigin((GAP_X - 12 - max(0, t - 16) * 2.2, GAP_Y, 44 + 2 * sin(t * 9)), true);
			herself.alpha = clamp(t / 5., 0, 1) * clamp((62 - t) / 34., 0, 1);
			if (t > 62) herself.Destroy();
		}
		spill.want = heave > 0 ? min(1, max(shine, 0.7 * beat)) * (110 + 46 * mo.hopTries) * clamp(heave / 60., 0, 1) + 190 * beat : 0;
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
	enum EPane { PANE_Off, PANE_Over, PANE_Tremble, PANE_Ask, PANE_Shout, PANE_Eye }
	GleanHall hopHall;
	int hopPane, hopPaneTic, hopPaneN;	// what is on all the glass, since when
	bool hopPlaying;					// the cheerful ones are on
	int hopTries;
	int hopBeat, hopBeatWait;			// how far it has got with what it has to say, and tics of silence it leaves
	int hopDesk, hopDeskTic;			// the old computer (EDesk)
	int hopFight, hopFightNext;			// tics into the swarm, 0 = not yet
	int hopFightEnd;					// the last screen has gone out
	bool hopShotOne, hopBah, hopBrokeAll;
	int hopBroke, hopBrokeSaid, hopClap;	// how many machines you have on your conscience, how often it has said something, and its applause
	double hopSteps;
	Vector3 hopStepAt;

	clearscope bool InHall() const { return hopScene == SCENE_Swarm || hopScene == SCENE_Draco || hopScene == SCENE_Hall || hopScene == SCENE_Again || hopScene == SCENE_Back || hopScene == SCENE_Still; }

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
		hopBroke++;
		if (hopScene != SCENE_Hall && hopScene != SCENE_Again || hopFight > 0) return;
		// somebody keeps count
		static const int at[] = { 3, 8, 15, 25, 40, 60, 80, 100, 130, 170, 210 };
		int left = 0, line = -1;
		for (int i = 0; i < hopHall.front.Size(); i++) if (!hopHall.front[i].broken) left++;
		if (left == 0 && !hopBrokeAll)
		{
			// nobody was ever going to hear this
			hopBrokeAll = true;
			hopSayNext.Clear();
			Say(SAY_BrokeAll);
			Say(SAY_Hello);
			hopClap = 1;
			hopBeatWait = -160;
			return;
		}
		while (hopBrokeSaid < 11 && hopBroke >= at[hopBrokeSaid]) line = hopBrokeSaid++;
		if (line >= 0)
		{
			if (hopSayNext.Size() == 0) Say(SAY_Broke + line);
			hopBeatWait = -60;
			return;
		}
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
		hopHeavy = 0;
		hopSlowTic = -1;				// (see SlowThink)
		hopTries = 1;
		hopMet = false;
		hopFound = 0;
		HallBack();						// there was no save to load
		hopBeat = hopBeatWait = hopDesk = hopFight = 0;
		hopShotOne = hopBrokeAll = hopDark = false;
		hopBroke = hopBrokeSaid = hopClap = 0;
		hopNotice = hopGamed = 0;
		for (int i = 0; i < 8; i++) hopLongSaid[i] = false;
		hopPlaying = true;
		Pane(PANE_Off);
		hopHall = GleanHall.Build();
		hopHall.ShutGate(hopTries <= 2);
		hopHall.Bright(84);				// (as dark as it will be: from here you don't see what hangs at the other end)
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
	private bool Quiet(int pause, bool read = true)
	{
		if (hopSaying && !hopSaying.Over() || hopSayNext.Size() || Laughing() || hopLaugh) return false;
		if (hopBeatWait < pause)
		{
			hopBeatWait++;
			return false;
		}
		return !read || !hopSaying || hopSaying.HasRead();		// (and you have read it)
	}

	// somebody claps, slowly, alone, a long way off
	private void Applause()
	{
		if (hopClap && Saying(SAY_BrokeAll) && hopSaying.tic == hopSaying.said + 24)
		{
			hopClap = 0;
			A_StartSound("glean/slowclap", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		}
	}

	private void Beat(int line)
	{
		Say(line, true);
		hopBeat++;
		hopBeatWait = 0;
	}

	// you sit down on it: from the side, between its back and the desk
	double hopSit;			// (only in old saves: you don't sit down, you have the screen before your eyes as you stand)
	private void HallSteps()
	{
		if (hopSit > 0) hopSit = 0;
		double went = (pos.xy - hopStepAt.xy).Length();
		hopStepAt = pos;
		if (went > 40 || pos.z > floorz + 1 || hopFight > 0) return;
		hopSteps += went;
		// (as heavy as you are: deeper, and further apart)
		double apart = 44 + 26 * hopHeavy;
		if (hopSteps < apart) return;
		hopSteps -= apart;
		A_StartSound("glean/foot", CHAN_AUTO, CHANF_DEFAULT, 0.5 + 0.35 * hopHeavy, ATTN_NONE, frandom[Hall](0.94, 1.06) * (1 - 0.34 * hopHeavy));
		if (hopHeavy > 0.4) A_StartSound("glean/heavyfoot", CHAN_AUTO, CHANF_DEFAULT, 0.55 * hopHeavy, ATTN_NONE, frandom[Hall](0.94, 1.06));
	}

	// the first walk: its life, from the beginning
	// The power goes. In any case before you get to the sign: that has to come out of the dark
	bool hopDark;
	int hopDarkTic;
	private void HallOut()
	{
		hopDark = true;
		hopDarkTic = Level.maptime;
		hopPlaying = false;
		if (hopGame) hopGame.tic = 0;
		A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		A_StopSound(CHAN_7);
		hopHall.Power(false);
		hopHall.Bright(84);
	}

	// close to it, and all of it is on your screen. Whoever is faster sees it from further away, so that there is time for all of it
	const SIGN_NEAR = 290.;
	const SIGN_AHEAD = 55.;			// tics of your way
	bool SignDue()
	{
		if (!hopDark || Level.maptime < hopDarkTic + 30) return false;
		double d = GleanHall.SIGN_X - pos.x, half = player.FOV / 2;
		if (d < 130) return true;		// (you haven't looked: then it is above you)
		if (d > min(900, SIGN_NEAR + SIGN_AHEAD * vel.xy.Length())) return false;
		for (int i = -1; i <= 1; i += 2) if (abs(deltaangle(angle, VectorAngle(d, i * 150 - pos.y))) > half) return false;
		return atan((206 - pos.z - 41) * 1.2 / d) + pitch < atan(tan(half) * 0.75);
	}

	private void HallThink()
	{
		int t = hopSceneTic;
		HallSteps();
		Applause();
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
		if (!hopDark && hopBeat < 3 && pos.x > GleanHall.SIGN_X - 900) HallOut();
		switch (hopBeat)
		{
		case 0: if (t > 210 || pos.x > -300) Beat(SAY_Stood); break;
		case 1: if (Quiet(70)) Beat(SAY_Queued); break;
		case 2:
			if (pos.x < -60 || !Quiet(hopDark ? 56 : 140)) break;
			// it stops
			if (!hopDark) HallOut();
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

	const FIGHT_GROWS = 1080;		// how fast there are more of them
	const FIGHT_LONG = 760;			// how long they come. It is meant to look as if you could win (and most are to live long enough to see who comes after them)
	const FIGHT_WAITS = 210;		// ... and how long you have for the rest of them
	const AGAIN_AFTER = 120;			// when he is out: so long until the rest of them come, and now there is no end of them
	const AGAIN_MOST = 26;
	private void HallFight()
	{
		int f = ++hopFight;
		bool again = hopTries > 1;
		int left = hopHall.Lit();
		if (again && f >= STRIP_AT && hopFightEnd == 0) StripThink();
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
			if (f % 420 == 300) Laugh("glean/taunt", 52, 0.7, frandom[Hall](0.95, 1.05));
			int long_ = again ? 2300 : FIGHT_LONG;
			if (f >= hopFightNext)
			{
				double k = clamp(f / double(again ? long_ : FIGHT_GROWS), 0, 1);
				static const class<Actor> who[] = { "Zombieman", "Zombieman", "DoomImp", "ShotgunGuy", "DoomImp", "Demon", "LostSoul", "Demon", "DoomImp", "ShotgunGuy", "Demon", "DoomImp" };
				int from = int(k * 5);
				// (the first ones are easy, there is always room to breathe, and nobody comes any more when it is about to be over)
				if (f <= long_ && SwarmCount() < (again ? 6 + int(8 * k) : 3 + int(4.5 * k))) HallCrawl(who[min(11, random[Hall](from, from + 2 + int(k * 3)))], f < 200);
				hopFightNext = f + int(again ? 84 - 50 * k : 66 - 28 * k);
			}
			if (hopTries == 2)
			{
				if (f > SAVE_LATEST) HelpStart();
				// (even his song holds its breath)
				int h = hopHall.heave;
				if (h > 0) hopTapeGain = h < GleanHall.HEAVED ? max(0.22, hopTapeGain - 0.03) : min(0.8, hopTapeGain + 0.006);
				if (h == GleanHall.HEAVED && hopHall.isSaving && hopHall.age - hopHall.heaveDone == 40) Pane(PANE_Tremble);
				if (h == GleanHall.HEAVED && !hopSaved && hopHall.age - hopHall.heaveDone > 90)
				{
					hopSaved = true;
					SwarmFear(false);
				}
				if (h < GleanHall.HEAVED) return;
			}
			// you have beaten them. All of them! (or it has waited long enough for you to do it)
			if ((f > long_ + 60 || left == 0) && (SwarmCount() == 0 || f > long_ + FIGHT_WAITS)) hopFightEnd = f;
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
			Laugh("glean/darklaugh", 160);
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
		if (e > 190 && e < 280 && (e - 176) % 18 == 0)
		{
			// he is still small in there. Not for long
			double k = (e - 176) / 104.;
			A_StartSound("cyber/hoof", CHAN_AUTO, CHANF_DEFAULT, 0.25 + 0.75 * k, ATTN_NONE, 1 - 0.25 * k);
			A_QuakeEx(1 + 3 * k, 1 + 3 * k, 1 + 3 * k, 8, 0, 64, "", QF_SCALEDOWN);
		}
		if (e == 176)
		{
			// a wall of them, and one picture
			hopHall.boss.SetOrigin((GleanHall.BIG_X - 150, 0, 150), false);
			hopHall.big.frame = 1;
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
			// where he comes out there is light
			int t = f - hopBigTic;
			hopHall.Bright(t < 10 ? 190 : t < 100 ? 150 : 104);
			if (hopBig) hopHall.boss.SetOrigin(hopBig.pos + (AngleToVector(hopBig.angle, 50), 70), true);
		}
		if (hopBigTic > 0 && f - hopBigTic == 100) SwarmFear(false);
		// and with him come all the others
		if (hopBigTic > 0 && f - hopBigTic >= AGAIN_AFTER)
		{
			if (f - hopBigTic == AGAIN_AFTER)
			{
				hopHall.All(WhCab.GLASS_Hall);
				Pane(PANE_Shout);
				hopTapeRate = 1;
				hopTapeGain = 1;
				hopTapeSpeed = 1.5;
				A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
				for (int i = 0; i < hopHall.hall.Size(); i += 2) hopHall.hall[i].pressed = 20 + random[Hall](0, 40);
			}
			if (f % 6 == 0 && SwarmCount() < AGAIN_MOST)
			{
				static const class<Actor> crowd[] = { "DoomImp", "Demon", "ShotgunGuy", "LostSoul", "Demon", "DoomImp", "Zombieman", "Cacodemon", "DoomImp", "Demon" };
				HallCrawl(crowd[random[Hall](0, 9)], random[Hall](0, 1) == 0);
			}
		}
		if (hopBigTic > 0 && (f - hopBigTic > 60 && hopSaying && hopSaying.Over() || f - hopBigTic > 160)) hopDoomed = true;
	}

	// whoever is hit in there comes apart: they are only pictures
	void HallKill(Actor m)
	{
		let k = ArcadeSkin.Get(m, false);
		double size = clamp(m.default.height / 56, 0.8, 2.4);
		// (the sword has made two of him: you are to see that, and no light before it)
		if (swTwos.Find(m) != swTwos.Size()) swTwos.Delete(swTwos.Find(m));
		else GleanArcade.Blast(m.pos + (0, 0, m.default.height * 0.5), size * 0.8, int(16 * size), random[Hall](0, 5));
		m.A_StartSound(String.Format("glean/burst%d", random[Hall](1, 4)), CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.8);
		if (k) k.gone = true;
		if (hopScene == SCENE_Back || hopScene == SCENE_Still) BackKilled(m);
	}

	private void HallCyber()
	{
		hopBigTic = hopFight;
		// (the way all of them come: out of the glass, flat, and then he fills. It only takes him longer)
		SwarmClear(hopHall.big, 150);
		GleanCrawler.GiantComes((GleanHall.BIG_X - 62, 0, 84), (GleanHall.BIG_X - 136, 0, floorz));
		A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
		A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.6);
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
			Laugh("glean/glee", 120, 0.95);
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
		if (!InHall() || hopScene == SCENE_Back || hopScene == SCENE_Still) return;
		int t = hopDeadTic++;
		VisitThink(t);
		if (t == 0)
		{
			SayStop();
			Remember(hopTries, hopFound, hopMet);
			LaughClear();
			Laugh("glean/deathlaugh", DEAD_LAUGHS + 40);
		}
		// He laughs until he has no breath left. Then you still lie there, and he gets bored
		if (t == 78) Say(SAY_Laugh, true);
		if (t == DEAD_LAUGHS) SayStop();
		int idle = t - DEAD_LAUGHS - 90;
		if (idle == 350) Say(SAY_Wrong, true);
		if (idle == 480) Say(SAY_Feel, true);
		if (idle == 760) Say(SAY_Lost, true);
		if (idle == 890) Laugh("glean/snicker", 46, 0.9);
	}
	const DEAD_LAUGHS = 330;

	// a save has been loaded, or the level has begun anew
	void HallBack()
	{
		int deaths = Memory() / 1000;
		if (!InHall() || hopScene == SCENE_Back || hopScene == SCENE_Still || health <= 0 || deaths < hopTries) return;
		hopTries = deaths + 1;
		hopFound = max(hopFound, Memory() / 10 % 100);
		hopMet = hopMet || Memory() % 10;
		if (hopScene != SCENE_Draco) hopReturn = true;
	}

	private void HallAgain()
	{
		hopReturn = false;
		hopDeadTic = hopStrip = 0;
		hopVisits.Clear();
		hopVisited.Clear();
		hopTurnTic = 0;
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
		hopBroke = 0;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			c.broken = false;
			c.pitch = c.roll = 0;
			c.tipBy = 0;
		}
		hopHall.boss.want = 0;
		hopHall.All(WhCab.GLASS_Hall);
		hopHall.big.frame = 0;
		hopHall.ShutGate(hopTries <= 2);			// (she is about to do something about that)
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
		hopSaved = false;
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
		Applause();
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

	int hopFound;			// how much of the far corner it has had to talk about, in all your tries
	private void HallSearch()
	{
		bool quiet = !hopSayNext.Size() && (!hopSaying || hopSaying.HasRead()) && !Laughing() && !hopLaugh;
		// (he has heard it, too)
		if (hopTries == 2 && hopHall.heave >= GleanHall.HEAVED && !hopDenied && quiet && hopFightEnd == 0) { hopDenied = true; Say(SAY_Nothing, true); return; }
		bool lanes = pos.y > 330 && pos.x < 2420;
		if (hopFound == 0 && lanes && quiet) { Say(SAY_Quarter, true); hopFound = 1; hopFoundTic = 0; }
		else if (hopFound == 1 && quiet && ++hopFoundTic > 90) { Say(SAY_Never, true); hopFound = 2; hopFoundTic = 0; }
		else if (hopFound == 2 && quiet && ++hopFoundTic > 120) { Say(SAY_Coming, true); hopFound = 3; }
		if (hopFound >= 1 && hopFound < 10 && pos.x < 2330 && pos.y > 360 && quiet) { if (!hopDenied) Say(SAY_Nothing, true); hopFound = 10; hopFoundTic = 0; }
		else if (hopFound == 10 && quiet && ++hopFoundTic > 60 && (pos.xy - (2230, GleanHall.GAP_Y)).Length() < 170) { Say(SAY_ComeOut, true); hopFound = 11; }
		if (hopFound < 12 && pos.x < 2120 && pos.y > 390)
		{
			Say(SAY_Broken, true);
			hopFound = 12;
		}
		if (pos.x < GleanHall.MOUTH_X - 60 && pos.y > 330) DracoStart();
	}
	int hopFoundTic;
	bool hopDenied, hopSaved;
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
	bool giant;				// the last of them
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

	bool weak;				// one of the last ones: there is not much in him any more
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

	static void GiantComes(Vector3 a, Vector3 b)
	{
		let g = GleanCrawler(Spawn("GleanCrawler", a, NO_REPLACE));
		g.who = "Cyberdemon";
		g.giant = true;
		g.a = a;
		g.b = b;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		if (age < 14) return;
		int t = age - 14, comes = giant ? 52 : GleanCrawler.COMES, fill = giant ? 28 : GleanCrawler.FILL;
		if (t == 0)
		{
			picnum = TexMan.CheckForTexture(String.Format("GC%sA", ArcadeSkin.DoubleOf(who)), TexMan.Type_Any);
			A_StartSound("glean/crawl", CHAN_AUTO, CHANF_DEFAULT, 0.6, 1, frandom[Hall](0.85, 1.2));
			GleanArcade.Bits(pos, giant ? 30 : 8, giant ? 7 : 3, giant ? 7 : 3, giant ? 40 : 8, giant ? 30 : 20, giant ? 7 : 4);
			if (giant) A_StartSound("glean/crawl", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.55);
		}
		double k = clamp(t / double(comes), 0, 1), e = k * k * (3 - 2 * k), f = clamp((t - comes) / double(fill), 0, 1);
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
		if (t == comes)
		{
			if (from) from.Show(WhCab.GLASS_Dark);
			let him = DoomPlayer(players[consoleplayer].mo);
			if (giant && him && him.hopHall)
			{
				// he has landed, and his machine is empty
				him.hopHall.big.frame = 0;
				him.A_StartSound("cyber/hoof", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
				him.A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 0.7);
				him.A_QuakeEx(6, 6, 6, 26, 0, 64, "", QF_SCALEDOWN);
			}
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
			if (giant) mo.hopBig = m;
			if (weak)
			{
				m.DamageMultiply = 0.35;
				m.health = 5;			// (anything you do to him is enough)
			}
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
