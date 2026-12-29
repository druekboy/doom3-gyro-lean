// Gyro Lean: what the two guns of Legacy of Rust do with alt fire and with the arrows.

extend class DoomPlayer
{
	// Flamethrower, timed: fire costs nothing, and wherever you go the ground behind you burns
	Vector2 hopTrailLast;
	bool hopTrailOn;
	const TRAIL_STEP = 36;

	void TrailThink()
	{
		if (!UltOn() || !(hopUltGun is "ID24Incinerator") || health <= 0)
		{
			hopTrailOn = false;
			return;
		}
		if (!hopTrailOn)
		{
			hopTrailOn = true;
			hopTrailLast = pos.xy;
			return;
		}
		Vector2 way = Level.Vec2Diff(hopTrailLast, pos.xy);
		double far = way.Length();
		if (far > 400) hopTrailLast = pos.xy;		// a teleporter
		else if (far >= TRAIL_STEP)
		{
			Vector2 one = way / far * TRAIL_STEP;
			for (; far >= TRAIL_STEP; far -= TRAIL_STEP)
			{
				hopTrailLast = Level.Vec2Offset(hopTrailLast, one);
				GleanFire.Light(self, (hopTrailLast, pos.z), 35 * 8, 1.35);
			}
		}
	}

	// the other button: all of it goes up at once, from you outwards
	void TrailErupt()
	{
		if (hopUlt <= ULT_ARROW / 2) return;
		int n = 0;
		let it = ThinkerIterator.Create("GleanFire");
		GleanFire f;
		while (f = GleanFire(it.Next()))
		{
			if (f.target != self || f.erupt > 0) continue;
			f.erupt = 2 + int(Distance2D(f) / 45);
			n++;
		}
		if (n == 0) return;
		hopUlt -= ULT_ARROW / 2;
		A_StartSound("weapons/incinerator/hot1", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.7);
		A_QuakeEx(3, 3, 3, 14, 0, 64, "", QF_SCALEDOWN);
	}

	GleanBlade hopBlade;		// one at a time
}

extend class StateProvider
{
	action void A_FuelUse()
	{
		let mo = DoomPlayer(self);
		if (player.ReadyWeapon && (!mo || !mo.UltOn())) player.ReadyWeapon.DepleteAmmo(false, true, 1);
	}

	action void A_AltNapalm()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.AltPay()) return;
		A_StartSound("weapons/incinerator/fire1", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.6);
		let ball = SpawnPlayerMissile("GleanNapalm");
		if (ball) ball.vel.z += 6;
	}

	action void A_AltBlade()
	{
		let mo = DoomPlayer(self);
		if (!mo || mo.hopBlade || !mo.AltPay()) return;
		A_StartSound("weapons/calamityblade/shoot", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1.25);
		let b = GleanBlade(Spawn("GleanBlade", pos + (AngleToVector(angle, 24), height * 0.5), ALLOW_REPLACE));
		if (!b) return;
		b.target = self;
		b.angle = angle;
		double slope = BulletSlope();
		b.vel = (AngleToVector(angle, GleanBlade.FAST * cos(slope)), -GleanBlade.FAST * sin(slope));
		mo.hopBlade = b;
	}

	action void A_UltWave()
	{
		let mo = DoomPlayer(self);
		int n = mo ? mo.TakeCharge() : 0;
		let w = player.ReadyWeapon;
		if (n < 1 || !w || !w.DepleteAmmo(false, true, 10)) return;
		// 60 degrees for every arrow: six go all the way around
		int blades = 12 * n + (n < 6 ? 1 : 0);
		for (int i = 0; i < blades; i++)
		{
			let b = SpawnPlayerMissile("GleanWave", angle + (i - (blades - 1) * 0.5) * 5, nofreeaim: true);
			if (b)
			{
				b.SetDamage(10 + 3 * n);
				b.A_SetTranslation(String.Format("GleanHue%d", i % 6));
				b.A_SetRenderStyle(0.9, STYLE_Translucent);
				b.special2 = i;
				if (i % 6 == 3) GleanLight.On(b, 80, 0, i);
			}
		}
		A_StartSound("weapons/calamityblade/shoot", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		A_StartSound("weapons/calamityblade/explode", CHAN_AUTO, CHANF_DEFAULT, 0.4 + 0.1 * n, ATTN_NORM, 0.6);
		A_QuakeEx(1 + n * 0.5, 1 + n * 0.5, 1 + n * 0.5, 6 + 2 * n, 0, 64, "", QF_SCALEDOWN);
	}
}

// Someone is on fire. It doesn't add up, it only starts over.
class GleanBurn : Inventory
{
	int left, age;
	Actor from, lamp;
	const TIME = 35 * 3;

	static void Give(Actor m, Actor who)
	{
		let b = GleanBurn(m.FindInventory("GleanBurn"));
		if (!b)
		{
			m.GiveInventory("GleanBurn", 1);
			b = GleanBurn(m.FindInventory("GleanBurn"));
			if (!b) return;
			m.A_StartSound("weapons/incinerator/hot2", CHAN_AUTO, CHANF_DEFAULT, 0.5);
		}
		b.left = TIME;
		b.from = who;
		if (!b.lamp) b.lamp = GleanLight.On(m, 58, m.height * 0.5, 0, true);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner || owner.health <= 0 || left-- <= 0)
		{
			if (lamp) lamp.Destroy();
			Destroy();
			return;
		}
		if (++age % 5) return;
		let m = owner;
		double way = random[Burn](0, 359);
		let f = Spawn("GleanBurnFlame", m.pos + (cos(way) * m.radius * 0.6, sin(way) * m.radius * 0.6, m.height * frandom[Burn](0.1, 0.7)), ALLOW_REPLACE);
		if (f) f.vel.z = 1.2;
		// they flinch now and then, not all the time
		m.DamageMobj(from, from, 9, 'Fire', age % 20 ? DMG_NO_PAIN | DMG_THRUSTLESS : DMG_THRUSTLESS);
	}

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
	}
}

class GleanBurnFlame : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 0.8;
		Scale 0.26;
	}
	States
	{
	Spawn:
		IFLM IJKLMNOP 2 Bright;
		Stop;
	}
}

// Burning ground. It is yours and doesn't touch you.
class GleanFire : Actor
{
	int left, erupt;
	double big;

	static GleanFire Light(Actor who, Vector3 where, int time, double size)
	{
		let f = GleanFire(Spawn("GleanFire", where, ALLOW_REPLACE));
		if (!f) return null;
		f.SetZ(f.floorz);
		f.target = who;
		f.left = time + random[Burn](0, 20);
		f.big = size;
		let mo = DoomPlayer(who);
		if (mo && mo.UltOn())
		{
			f.special2 = 1 + random[Arcade](0, 5);
			f.A_SetRenderStyle(f.alpha, STYLE_Translucent);
			f.A_SetTranslation(String.Format("GleanHue%d", f.special2 - 1));
		}
		// it lights the ground around it, no more than that
		if (random[Arcade](0, 2) == 0) GleanLight.On(f, 52 * size, 14, f.special2 - 1, f.special2 == 0);
		f.A_SetScale(size * frandom[Burn](0.33, 0.44), size * frandom[Burn](0.33, 0.52));
		f.bXFlip = random[Burn](0, 1);
		f.SetState(f.SpawnState + random[Burn](0, 3));
		if (random[Burn](0, 2) == 0) f.A_StartSound("weapons/incinerator/burn", CHAN_BODY, CHANF_DEFAULT, 0.3);
		return f;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (erupt > 0)
		{
			if (--erupt == 0) Blow();
			return;
		}
		if (--left <= 0)
		{
			Destroy();
			return;
		}
		// going out, and never a wall in front of your own eyes
		double see = min(1., left / 24.);
		if (target) see *= clamp((Distance2D(target) - 30) / 110., 0.12, 1.);
		alpha = 0.8 * see;
		if (left % 4) return;
		SetZ(floorz);
		let it = BlockThingsIterator.Create(self, 32 * big);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.bFriendly || m.health <= 0) continue;
			if (Distance2D(m) > 26 * big + m.radius || m.pos.z > pos.z + 48 * big || m.pos.z + m.height < pos.z) continue;
			GleanBurn.Give(m, target);
		}
	}

	void Blow()
	{
		if (random[Burn](0, 3) == 0) A_StartSound("weapons/incinerator/hot3", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 0.8);
		for (int i = 0; i < 3; i++)
		{
			let f = Spawn("GleanBurnFlame", pos + (frandom[Burn](-10, 10), frandom[Burn](-10, 10), 14 + 26 * i), ALLOW_REPLACE);
			if (!f) continue;
			f.A_SetScale(0.95 - 0.2 * i);
			if (target) f.alpha *= clamp((Distance2D(target) - 30) / 110., 0.15, 1.);
			f.vel.z = 5 + 3 * i;
			if (special2 > 0) f.A_SetRenderStyle(f.alpha, STYLE_Translucent);
			if (special2 > 0) f.A_SetTranslation(String.Format("GleanHue%d", (special2 + i) % 6));
		}
		if (special2 > 0)
		{
			GleanArcade.Bits(pos + (0, 0, 12), 4, 5, 13, 8, 28, 6, special2);
			if (random[Arcade](0, 3) == 0) GleanArcade.Show("ArcadeBlast", pos + (0, 0, 40), 0.7);
		}
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, 90);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.bFriendly || m.health <= 0) continue;
			if (Distance2D(m) > 60 + m.radius || m.pos.z > pos.z + 128 || m.pos.z + m.height < pos.z || !CheckSight(m)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			m.DamageMobj(self, target, 35, 'Fire', DMG_THRUSTLESS);
			if (m && m.health > 0 && !m.bBoss && !m.bDontThrust) m.vel.z = max(m.vel.z, 9 * clamp(200. / max(m.Mass, 1), 0.3, 1.2));
		}
		Destroy();
	}

	Default
	{
		Radius 8;
		Height 16;
		+NOBLOCKMAP
		+MOVEWITHSECTOR
		+DROPOFF
		+DONTSPLASH
		RenderStyle "Add";
		Alpha 0.85;
	}
	States
	{
	Spawn:
		IFLM IJKLMLKJ 3 Bright;
		Loop;
	}
}

class GleanNapalm : Actor
{
	void Burst()
	{
		bNoGravity = true;
		A_SetScale(0.9);
		A_Explode(50, 110, 0);
		A_StartSound("weapons/incinerator/hot1", CHAN_BODY, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		GleanFire.Light(target, pos, 35 * 5, 1.3);
		for (int i = 0; i < 11; i++)
		{
			double way = i < 4 ? i * 90 + 20 : (i - 4) * 360 / 7., far = i < 4 ? 34 : 70;
			Vector3 to = Vec3Offset(cos(way) * far, sin(way) * far, 0);
			// not through walls
			FLineTraceData wall;
			LineTrace(way, far, 0, TRF_THRUACTORS, 4, 0, 0, wall);
			if (wall.HitType == TRACE_HitNone) GleanFire.Light(target, to, 35 * 5, 1.1);
		}
	}

	Default
	{
		Radius 8;
		Height 8;
		Speed 26;
		Damage 5;
		Projectile;
		-NOGRAVITY
		Gravity 0.8;
		RenderStyle "Add";
		Scale 0.45;
		Decal "Scorch";
	}
	States
	{
	Spawn:
		IFLM CDEF 2 Bright
		{
			let f = Spawn("GleanBurnFlame", pos, ALLOW_REPLACE);
			if (f) f.A_SetScale(0.2);
		}
		Loop;
	Death:
		IFLM I 3 Bright Burst;
		IFLM JKLMNOP 3 Bright;
		Stop;
	}
}

// The blade that comes back. It cuts everyone on the way out and on the way in, and if you catch it half of its fuel
// is still there.
class GleanBlade : Actor
{
	const FAST = 30;
	bool back;
	int turn;

	override void Tick()
	{
		Vector3 old = pos;
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		int age = GetAge();
		if (!target || target.health <= 0 || age > 35 * 5)
		{
			Destroy();
			return;
		}
		if (!back)
		{
			// slower and slower, or a wall
			double speed = vel.Length();
			if (age > 14 || speed < FAST * 0.6 || BlockingLine) vel *= 0.86;
			if (vel.Length() < 4 || age > 40)
			{
				back = true;
				bNoClip = true;
				A_StartSound("weapons/calamityblade/shoot", CHAN_BODY, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.6);
			}
		}
		else
		{
			turn++;
			Vector3 home = Vec3To(target) + (0, 0, target.height * 0.4);
			double far = home.Length();
			if (far < 48)
			{
				let mo = DoomPlayer(target);
				if (mo) mo.GiveInventory("ID24Fuel", 10);
				target.A_StartSound("weapons/calamityblade/charge", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.6);
				Destroy();
				return;
			}
			vel = home / far * min(6. + turn * 3, 44);
		}
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, 64);
		while (it.Next())
		{
			let m = it.thing;
			if (m == target || !m.bShootable || m.health <= 0 || m.player) continue;
			if (Distance2D(m) > 30 + m.radius || m.pos.z > pos.z + 40 || m.pos.z + m.height < pos.z - 40) continue;
			if (back && !CheckSight(m)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++) if (who[i]) who[i].DamageMobj(self, target, 28, 'None', DMG_THRUSTLESS);
		if (age % 2 == 0 && Distance2D(target) > 90)
		{
			let t = Spawn("GleanBladeTrail", old, ALLOW_REPLACE);
			if (t) t.angle = angle;
		}
	}

	Default
	{
		Radius 12;
		Height 8;
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DROPOFF
		+THRUACTORS
		RenderStyle "Add";
		Scale 1.3;
	}
	States
	{
	Spawn:
		HETB ABC 2 Bright;
		Loop;
	}
}

class GleanBladeTrail : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Scale 0.55;
		Alpha 0.35;
	}
	States
	{
	Spawn:
		HETB DEFG 2 Bright;
		Stop;
	}
}

class GleanWave : ID24IncineratorProjectile
{
	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed && !isFrozen() && bMissile && (GetAge() + special2) % 3 == 0) GleanArcade.Bits(pos, 1, 1, 1, 6, 14, 5, special2);
	}

	Default
	{
		Speed 26;
	}
}
