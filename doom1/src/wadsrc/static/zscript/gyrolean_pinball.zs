// Gyro Lean: the pistol's second way to fire. An arrow goes in, and out comes a steel ball: off the walls, from one of them
// to the next, a note higher and harder every time, like on the table that it is from.
extend class StateProvider
{
	action void A_PinLoad()
	{
		A_StartSound("glean/pinload", CHAN_AUTO, CHANF_DEFAULT, 0.8);
	}

	action void A_PinShoot()
	{
		let mo = DoomPlayer(self);
		if (!mo) return;
		mo.PinShoot(0, mo.hopAltOf);
		mo.hopDipping += 9;
		mo.Kick(1.5, 0.8);
	}
}

extend class DoomPlayer
{
	int hopPinTic, hopPinHits, hopPinBackTic;		// for the screen: when one hit, its how manieth, and when one came home
	int hopPinMulti;

	GleanPinball PinShoot(double aside, int hue)
	{
		double slope = BulletSlope(), ang = angle + aside;
		let b = GleanPinball(Spawn("GleanPinball", Level.Vec3Offset((pos.xy + LeanBody(self), player.viewz - 12), (AngleToVector(ang, 30), 0)), NO_REPLACE));
		if (!b) return null;
		b.target = self;
		b.way = (AngleToVector(ang, cos(slope)), -sin(slope));
		b.hue = hue;
		b.most = 5 + hopHeld;			// with arrows behind it, it lasts longer
		A_StartSound("glean/pinshoot", CHAN_AUTO, CHANF_DEFAULT, 0.9);
		GleanArcade.Bits(b.pos + b.way * 16, 8, 6, 4, 3, 14, 3, hue);
		return b;
	}

	// in an ult: three at once, for half an arrow of its time
	void PinMulti()
	{
		if (hopUlt <= ULT_ARROW / 2 || hopPinMulti > 0 && abs(Level.maptime - hopPinMulti) < 30) return;
		hopPinMulti = Level.maptime;
		hopUlt -= ULT_ARROW / 2;
		for (int i = -1; i < 2; i++) PinShoot(i * 11, i + 2);
		hopDipping += 12;
	}
}

class GleanPinball : Actor
{
	const FAST = 34.;
	const TICS = 35 * 7;
	Vector3 way;
	int hue, most, hits, walls, age;
	int rest;					// it sits on a bumper for a moment, or nobody could follow it
	Array<Actor> met;			// all the different ones
	Actor last, next;			// whom it hit, and who it is on its way to
	bool home;					// back to you
	GleanLight glow;

	Default
	{
		Radius 5;
		Height 10;
		+NOGRAVITY
		+NOBLOCKMAP
		+NOTELEPORT
		+DONTSPLASH
		+BRIGHT
		Scale 1.1;
		RenderStyle "Normal";
		Obituary "%o was a bumper.";
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		glow = GleanLight.On(self, 70, 4, hue);
	}

	override void OnDestroy()
	{
		if (glow) glow.Destroy();
		Super.OnDestroy();
	}

	private static double Tall(Actor m) { return m.pos.z + m.height * 0.55; }

	// the nearest that it can see. wide: only so far off its way
	private Actor Seek(double far, double wide)
	{
		Actor best = null;
		double least = far * 2;
		let it = BlockThingsIterator.Create(self, far);
		while (it.Next())
		{
			let m = it.thing;
			if (m == last || !Bumper(m)) continue;
			double d = Distance3D(m);
			if (d >= far) continue;
			if (met.Find(m) != met.Size()) d += far;		// first those it hasn't met
			if (d >= least || abs(deltaangle(VectorAngle(way.x, way.y), AngleTo(m))) > wide || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			best = m;
			least = d;
		}
		return best;
	}

	private bool Bumper(Actor m)
	{
		return m && m != target && m.bShootable && m.health > 0 && (m.bIsMonster && !m.bFriendly || m is "ExplosiveBarrel") && !m.bNonShootable;
	}

	private void Toward(Actor m)
	{
		Vector3 d = (Vec2To(m), Tall(m) - pos.z);
		if (d.Length() > 1) way = d.Unit();
	}

	private void Trail(Vector3 from, Vector3 to)
	{
		Vector3 d = Level.Vec3Diff(from, to);
		int n = clamp(int(d.Length() / 9), 1, 6);
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		for (int i = 0; i < n; i++)
		{
			p.texture = TexMan.CheckForTexture(String.Format("GNB%d%s0", (hue + age / 3) % 6, i % 2 ? "B" : "A"), TexMan.Type_Any);
			p.pos = Level.Vec3Offset(from, d * (i / double(n))) + (0, 0, 5);
			p.lifetime = 9 + i;
			p.size = 6.5;
			p.sizestep = -p.size / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	// what it was worth, over their heads
	private void Worth(int points)
	{
		if (!target) return;
		String text = String.Format("%d", points);
		Vector2 side = AngleToVector(target.AngleTo(self) - 90);
		double big = clamp(target.Distance2D(self) / 14., 11, 46);
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.vel = (0, 0, 1.3);
		p.lifetime = 24;
		p.size = big;
		p.color1 = 0xffffff;
		for (int i = 0; i < int(text.Length()); i++)
		{
			p.texture = TexMan.CheckForTexture(String.Format("fonts/arcadefont/%04X.png", text.ByteAt(i)), TexMan.Type_Any);
			p.pos = Level.Vec3Offset(pos, (side * (i - (text.Length() - 1) / 2.) * big * 0.46, 26));
			Level.SpawnParticle(p);
		}
	}

	private void Bump(Actor m)
	{
		static const double note[] = { 1., 1.122, 1.26, 1.498, 1.682, 2., 2.245, 2.52, 2.997, 3.364, 4. };
		let mo = DoomPlayer(target);
		last = m;
		walls = 0;
		hits++;
		rest = 3;
		if (met.Find(m) == met.Size()) met.Push(m);
		SetOrigin(pos, true);
		A_StartSound("glean/pinhit", CHAN_AUTO, CHANF_DEFAULT, 1, 0.5, note[min(hits - 1, 10)]);
		GleanArcade.Show("ArcadeRing", pos, 0.32 + 0.04 * hits);
		GleanArcade.Bits(pos, 7 + hits, 6, 6, 4, 18, 4, hue + hits);
		Worth(100 * hits);
		if (mo)
		{
			mo.hopPinTic = Level.maptime;
			mo.hopPinHits = hits;
			if (mo.hopArcade) mo.hopScore += 100 * hits;
			mo.hopLevelScore += 100 * hits;
		}
		m.DamageMobj(self, target, min(20 + 6 * (hits - 1), 70), 'None', DMG_THRUSTLESS);
		if (m && m.health > 0) m.Thrust(clamp(500. / max(m.mass, 60), 0.4, 5), VectorAngle(way.x, way.y));
		if (hits >= most)
		{
			Return_();
			return;
		}
		next = Seek(800, 180);
		if (next) Toward(next);
		else
		{
			// nobody else: off this one, like off a bumper
			double off = VectorAngle(-way.x, -way.y) + frandom[Pinball](-50, 50);
			way = (AngleToVector(off, 0.97), 0.24);
			last = null;
		}
	}

	private void Return_()
	{
		// all its hits, and four different ones among them: it comes back, and the arrow with it
		if (hits >= most && met.Size() >= 4 && target && target.health > 0)
		{
			home = true;
			next = null;
			age = 0;
		}
		else Drain();
	}

	private void Drain()
	{
		A_StartSound("glean/pinout", CHAN_AUTO, CHANF_DEFAULT, 0.6);
		GleanArcade.Bits(pos, 10, 4, 5, 3, 20, 4);
		GleanArcade.Show("ArcadePuff", pos, 0.6);
		Destroy();
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		age++;
		if (!target || (age > TICS && !home))
		{
			Drain();
			return;
		}
		frame = (age / 2) % 4;
		if (home)
		{
			Vector3 d = (Vec2To(target), target.player ? target.player.viewz - 14 - pos.z : 0);
			double far = d.Length();
			if (far < 48 || age > 105)
			{
				let mo = DoomPlayer(target);
				if (mo)
				{
					mo.hopPinBackTic = Level.maptime;
					mo.A_StartSound("glean/pinback", CHAN_AUTO, CHANF_DEFAULT, 0.9);
					if (mo.UltOn()) mo.UltAdd(12);
					else if (mo.HopOn()) mo.ChainAdd();
				}
				Destroy();
				return;
			}
			Vector3 from = pos;
			SetOrigin(Level.Vec3Offset(pos, d / far * min(FAST * 1.2, far - 30)), true);
			Trail(from, pos);
			return;
		}
		if (rest > 0)
		{
			rest--;
			return;
		}
		if (next && !Bumper(next)) next = null;
		if (next) Toward(next);
		double left = FAST;
		for (int i = 0; i < 4 && left > 1; i++)
		{
			FLineTraceData t;
			double ang = VectorAngle(way.x, way.y), slope = -asin(clamp(way.z, -1, 1));
			LineTrace(ang, left + 6, slope, TRF_THRUACTORS, 0, data: t);
			double free = t.HitType == TRACE_HitNone ? left : clamp(t.Distance - 6, 0, left);
			// anybody on this piece of its way
			Actor whom = null;
			double at = free + 1;
			let it = BlockThingsIterator.Create(self, FAST + 72);
			while (it.Next())
			{
				let m = it.thing;
				if (m == last || !Bumper(m)) continue;
				Vector3 d = (Vec2To(m), Tall(m) - pos.z);
				double along = clamp(d dot way, 0, free);
				Vector3 miss = d - way * along;
				if (miss.xy.Length() > m.radius + 9 || abs(miss.z) > m.height * 0.5 + 9) continue;
				double when = max(0, along - m.radius);
				if (when < at)
				{
					at = when;
					whom = m;
				}
			}
			Vector3 from = pos;
			double go = whom ? min(at, free) : free;
			SetOrigin(Level.Vec3Offset(pos, way * go), true);
			Trail(from, pos);
			left -= max(go, 1);
			if (whom)
			{
				Bump(whom);
				return;
			}
			if (t.HitType == TRACE_HitNone) break;
			// off the wall
			if (t.HitType == TRACE_HitFloor || t.HitType == TRACE_HitCeiling) way.z = -way.z * 0.7;
			else if (t.HitLine)
			{
				Vector2 n = (t.HitLine.delta.y, -t.HitLine.delta.x).Unit();
				way.xy -= n * 2 * (way.xy dot n);
			}
			else way = -way;
			if (way.Length() < 0.1) way = (AngleToVector(ang + 180), 0);
			way = way.Unit();
			walls++;
			last = null;
			A_StartSound("glean/pinwall", CHAN_AUTO, CHANF_DEFAULT, 0.75, ATTN_NORM, 0.9 + 0.06 * walls);
			GleanArcade.Bits(pos, 4, 3, 3, 2, 12, 3, hue);
			if (walls > 5)
			{
				Drain();
				return;
			}
			next = Seek(1000, 70);
			if (next) Toward(next);
		}
	}

	States
	{
	Spawn:
		GNPB A -1;
		Stop;
	}
}
