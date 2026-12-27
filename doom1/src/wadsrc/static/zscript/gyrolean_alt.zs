// Gyro Lean: every gun has a second way to fire that costs more. Both buttons together spend the arrows.
extend class DoomPlayer
{
	int hopAltWait;					// tics to see whether the other button comes too
	int hopAltAsk;
	bool hopAltOld, hopAltUsed;
	int hopAltStep;

	// ammo for one alt fire, -1 = this gun has none
	static int AltCost(Weapon w)
	{
		if (w is "Fist" || w is "Chainsaw") return 0;
		if (w is "Pistol") return 6;
		if (w is "SuperShotgun") return 4;
		if (w is "Shotgun") return 3;
		if (w is "Chaingun") return 15;
		if (w is "RocketLauncher") return 2;
		if (w is "PlasmaRifle") return 20;
		if (w is "BFG9000") return 2 * deh.BFGCells;
		return -1;
	}

	void AltButtons()
	{
		let w = player.ReadyWeapon;
		if (!w || AltCost(w) < 0) return;
		bool fire = !!(player.cmd.buttons & BT_ATTACK), alt = !!(player.cmd.buttons & BT_ALTATTACK);
		player.cmd.buttons &= ~BT_ALTATTACK;
		if (alt && !hopAltOld)
		{
			hopAltWait = 4;
			hopAltUsed = false;
		}
		hopAltOld = alt;
		if (fire && !hopAltUsed && (alt || hopAltWait > 0))
		{
			hopAltUsed = true;
			hopAltWait = hopAltAsk = 0;
			hopAsk = 12;
		}
		else if (hopAltWait > 0)
		{
			if (--hopAltWait == 0) hopAltAsk = 10;
		}
		else if (alt && !hopAltUsed) hopAltAsk = max(hopAltAsk, 1);		// held

		if (hopAltAsk <= 0) return;
		hopAltAsk--;
		if (!(player.WeaponState & WF_WEAPONREADY) || player.PendingWeapon != WP_NOCHANGE || hopBurst > 0) return;
		State begin = w.FindState("Alt");
		if (!begin) return;
		hopAltAsk = 0;
		if (!w.CheckAmmo(Weapon.PrimaryFire, false, true, AltCost(w)))
		{
			hopAltUsed = true;		// once is enough
			A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			return;
		}
		hopAltStep = 0;
		w.bAltFire = false;
		PlayAttacking();
		player.SetPsprite(PSP_WEAPON, begin);
	}

	bool AltPay(bool flash = true)
	{
		let w = player.ReadyWeapon;
		if (!w || !w.DepleteAmmo(false, true, AltCost(w), true)) return false;
		if (flash) AltFlash();
		return true;
	}

	void AltFlash()
	{
		State s = player.ReadyWeapon.FindState('Flash');
		if (s) player.SetPsprite(PSP_FLASH, s, true);
	}
}

extend class StateProvider
{
	// Fist: a leap with a punch at the end of it
	action void A_AltLunge()
	{
		vel.xy = AngleToVector(angle, max(16., vel.xy.Length()));
		vel.z = max(vel.z, 4.);
	}

	action State A_AltLungeHit()
	{
		let mo = DoomPlayer(self);
		if (!mo) return ResolveState(null);
		FTranslatedLineTarget t;
		double range = MeleeRange + 24;
		double slope = AimLineAttack(angle, range, t, 0., ALF_CHECK3D);
		if (!t.linetarget) return ResolveState(null);
		int damage = random[Punch](8, 20) * 3;
		if (FindInventory("PowerStrength")) damage *= 10;
		LineAttack(angle, range, slope, damage, 'Melee', "BulletPuff", LAF_ISMELEEATTACK, t);
		A_StartSound("*fist", CHAN_WEAPON);
		mo.ChargeHit(t.linetarget);
		mo.ChargeShove(9, 3);
		vel.xy *= 0.25;
		return ResolveState("AltHit");
	}

	// Chainsaw: forward, whatever is there
	action void A_AltSaw()
	{
		let mo = DoomPlayer(self);
		if (!mo) return;
		vel.xy = AngleToVector(angle, clamp(vel.xy.Length(), 14., 20.));
		if (mo.hopAltStep++ % 2 == 0) A_Saw(flags: SF_NOTURN | SF_NOPULLIN);
	}

	// Pistol: as fast as the finger goes
	action void A_AltPistol()
	{
		let mo = DoomPlayer(self);
		if (!mo || (mo.hopAltStep++ == 0 && !mo.AltPay(false))) return;
		mo.AltFlash();
		A_StartSound("weapons/pistol", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1.15);
		LineAttack(angle + frandom[GunShot](-7, 7), PLAYERMISSILERANGE, BulletSlope(), 5 * random[GunShot](1, 3), 'Hitscan', "BulletPuff");
	}

	// Shotgun: one heavy slug
	action void A_AltSlug()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.AltPay()) return;
		A_StartSound("weapons/shotgf", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.75);
		FTranslatedLineTarget t;
		LineAttack(angle, PLAYERMISSILERANGE, BulletSlope(), 10 * random[GunShot](14, 20), 'Hitscan', "BulletPuff", 0, t);
		mo.ChargeHit(t.linetarget);
		mo.ChargeShove(7, 1);
		vel.xy -= AngleToVector(angle, 2);
	}

	// Super shotgun: pellets that bounce
	action void A_AltBounce()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.AltPay()) return;
		A_StartSound("weapons/sshotf", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.85);
		for (int i = 0; i < 30; i++)
		{
			let p = SpawnPlayerMissile("GleanPellet", angle + frandom[FireSG2](-11, 11));
			if (p) p.vel.z += frandom[FireSG2](-4, 4);
		}
	}

	// Chaingun: once across everything in front of you
	action void A_AltSweep()
	{
		let mo = DoomPlayer(self);
		if (!mo || (mo.hopAltStep == 0 && !mo.AltPay(false))) return;
		if (mo.hopAltStep % 3 == 0) mo.AltFlash();
		double ang = angle + 28 - 4 * mo.hopAltStep++ + frandom[GunShot](-1.5, 1.5);
		A_StartSound("weapons/chngun", CHAN_WEAPON);
		LineAttack(ang, PLAYERMISSILERANGE, AimLineAttack(ang, 1024), 5 * random[GunShot](1, 3) + 5, 'Hitscan', "BulletPuff");
	}

	// Rocket launcher: leaves a mine behind you
	action void A_AltMine()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.AltPay(false)) return;
		let m = Spawn("GleanMine", Vec3Angle(-20, angle, 20), ALLOW_REPLACE);
		if (!m) return;
		m.target = self;
		m.vel.xy = AngleToVector(angle, -2);
		m.angle = angle;
	}

	// Plasma rifle: slow, and nothing the monsters throw gets past it
	action void A_AltOrb()
	{
		let mo = DoomPlayer(self);
		if (mo && mo.AltPay()) SpawnPlayerMissile("GleanOrb");
	}

	// BFG: hangs in the air and does the work for you
	action void A_AltStar()
	{
		let mo = DoomPlayer(self);
		if (mo && mo.AltPay(false)) SpawnPlayerMissile("GleanStar");
	}
}

class GleanPellet : Actor
{
	Default
	{
		Radius 3;
		Height 3;
		Speed 55;
		DamageFunction 5 * random[FireSG2](1, 3);
		Projectile;
		BounceType "Doom";
		BounceFactor 1;
		WallBounceFactor 1;
		BounceCount 4;
		Scale 0.6;
		+BLOODSPLATTER
		Obituary "$OB_MPSSHOTGUN";
	}
	States
	{
	Spawn:
		PUFF A 1 Bright;
		Loop;
	Death:
		PUFF A 4 Bright;
		PUFF BCD 4;
		Stop;
	XDeath:
		TNT1 A 1;
		Stop;
	}
}

class GleanMine : Actor
{
	Default
	{
		Radius 8;
		Height 16;
		+DROPOFF
		+MOVEWITHSECTOR
		DeathSound "weapons/rocklx";
		Obituary "$OB_MPROCKET";
	}

	override void Tick()
	{
		Super.Tick();
		int age = GetAge();
		if (isFrozen() || bDestroyed || age < 20 || age % 3 || InStateSequence(CurState, FindState("Death"))) return;
		if (age == 21) A_StartSound("switches/normbutn", CHAN_BODY);		// live
		let it = BlockThingsIterator.Create(self, 96);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || Distance3D(m) > 80 + m.radius || !CheckSight(m)) continue;
			SetStateLabel("Death");
			return;
		}
		if (age > 35 * 90) SetStateLabel("Death");
	}

	States
	{
	Spawn:
		ROCK A 5;
		ROCK A 5 Bright;
		Loop;
	Death:
		MISL B 8 Bright
		{
			bNoGravity = true;
			vel = (0, 0, 0);
			AddZ(24);
			A_SetScale(1.6);
			A_Scream();
			A_Explode(192, 176);
		}
		MISL C 6 Bright;
		MISL D 4 Bright;
		Stop;
	}
}

class GleanOrb : Actor
{
	int eaten;

	Default
	{
		Radius 16;
		Height 24;
		Speed 7;
		DamageFunction 60;
		Projectile;
		RenderStyle "Add";
		Alpha 0.85;
		Scale 2.4;
		SeeSound "weapons/plasmaf";
		DeathSound "weapons/bfgx";
		Obituary "$OB_MPPLASMARIFLE";
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || bDestroyed || !bMissile) return;
		if (GetAge() > 35 * 6)
		{
			ExplodeMissile();
			return;
		}
		let h = GleanChainHandler(StaticEventHandler.Find("GleanChainHandler"));
		if (!h) return;
		for (int i = 0; i < h.shots.Size(); i++)
		{
			let s = h.shots[i];
			if (!s || !s.bMissile || !s.target || !s.target.bIsMonster || Distance3D(s) > 80 + s.radius) continue;
			Spawn("GleanArc", s.pos, ALLOW_REPLACE);
			s.Destroy();
			if (++eaten <= 8) A_SetScale(2.4 + 0.2 * eaten);
		}
	}

	States
	{
	Spawn:
		PLSS AB 5 Bright;
		Loop;
	Death:
		PLSE A 4 Bright A_Explode(80 + 30 * min(eaten, 8), 144, 0);		// what it ate comes back out
		PLSE BCDE 4 Bright;
		Stop;
	}
}

class GleanStar : Actor
{
	Default
	{
		Radius 13;
		Height 8;
		Speed 14;
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DROPOFF
		RenderStyle "Add";
		Alpha 0.85;
		Scale 1.2;
		DeathSound "weapons/bfgx";
		Obituary "$OB_MPBFG_SPLASH";
	}

	void Zap()
	{
		Actor near[3];
		double far[3];
		for (int i = 0; i < 3; i++) far[i] = 512;
		let it = BlockThingsIterator.Create(self, 512);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0) continue;
			double d = Distance3D(m);
			if (d >= far[2] || !CheckSight(m)) continue;
			int at = d < far[0] ? 0 : d < far[1] ? 1 : 2;
			for (int i = 2; i > at; i--) { near[i] = near[i - 1]; far[i] = far[i - 1]; }
			near[at] = m;
			far[at] = d;
		}
		for (int i = 0; i < 3; i++)
		{
			let m = near[i];
			if (!m) continue;
			Vector3 way = Vec3To(m) + (0, 0, m.height * 0.5);
			int steps = int(way.Length() / 14);
			for (int j = 1; j < steps; j++) Spawn("GleanSpark", Vec3Offset(way.x * j / steps, way.y * j / steps, way.z * j / steps));
			Spawn("GleanStarHit", m.pos + (0, 0, m.height * 0.5), ALLOW_REPLACE);
			m.DamageMobj(self, target, 4 * random[BFGSpray](1, 8), 'BFGSplash');
		}
		if (near[0]) A_StartSound("weapons/plasmax", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.4);
	}

	override void Tick()
	{
		Super.Tick();
		int age = GetAge();
		if (isFrozen() || bDestroyed || age < 20 || InStateSequence(CurState, FindState("Death"))) return;
		vel = (0, 0, 0);
		if (age > 20 + 35 * 4) SetStateLabel("Death");
		else if (age % 5 == 0) Zap();
	}

	States
	{
	Spawn:
		BFS1 AB 4 Bright;
		Loop;
	Death:
		BFE1 A 8 Bright { A_Scream(); A_Explode(100, 160, 0); }
		BFE1 BCDEF 6 Bright;
		Stop;
	}
}

class GleanStarHit : BFGExtra
{
	States
	{
	Spawn:
		BFE2 ABCD 3 Bright;
		Stop;
	}
}

class GleanSpark : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Scale 0.3;
	}
	States
	{
	Spawn:
		BFS1 A 2 Bright;
		BFS1 B 2 Bright;
		Stop;
	}
}
