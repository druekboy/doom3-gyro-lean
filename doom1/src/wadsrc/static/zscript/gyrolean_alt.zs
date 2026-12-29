// Gyro Lean: every gun has a second way to fire that costs more. Spending the arrows has its own button (+user1).
extend class DoomPlayer
{
	int hopAltAsk;					// the alt fire waits for the gun, for so many tics
	int hopFireAge;					// tics since fire went down
	bool hopFireOld, hopAltOld;
	int hopAltStep;

	// ammo for one alt fire, -1 = this gun has none
	static int AltCost(Weapon w)
	{
		if (w is "Fist" || w is "Chainsaw" || w is "Pistol" || w is "Chaingun") return 0;
		if (w is "SuperShotgun") return 4;
		if (w is "Shotgun") return 3;
		if (w is "RocketLauncher") return 2;
		if (w is "PlasmaRifle") return 20;
		if (w is "BFG9000") return 2 * deh.BFGCells;
		if (w is "ID24Incinerator" || w is "ID24CalamityBlade") return 20;
		return -1;
	}

	// With fire held alt fire goes in between.
	int hopQuickTic;				// Shotgun: when the big one went off
	int hopFlung;					// tics in which the stick doesn't brake you

	// A gun throws you back: all the way in the air, less on your feet, least low on the ground.
	// With arrows behind it, it also stops whatever way you had forward.
	void Kick(double back, double up, int arrows = 0)
	{
		Vector2 way = AngleToVector(angle);
		if (arrows > 0)
		{
			double ahead = vel.xy dot way;
			if (ahead > 0) vel.xy -= way * ahead * min(1., arrows / 3.);
			double shake = 1 + arrows * 0.5;
			A_QuakeEx(shake, shake, shake, 5 + arrows, 0, 64, "", QF_SCALEDOWN);
		}
		if (pos.z > floorz + 1 && !bOnMobj)
		{
			vel.xy -= way * back;
			vel.z = max(vel.z, up);
			hopFlung = 18;
		}
		else if (hopSliding || (player.cmd.buttons & BT_CROUCH) || player.crouchfactor < 0.9) vel.xy -= way * back * (arrows > 0 ? 0.3 : 0.08);
		else vel.xy -= way * back * (arrows > 0 ? 0.5 : 0.4);
	}

	// ... and everyone close in front of you the other way, into the wall behind them
	const BLAST_REACH = 340;
	const BLAST_WIDE = 32;
	void BlastBack()
	{
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, BLAST_REACH + 64);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bIsMonster || !m.bShootable || m.health <= 0) continue;
			double far = Distance2D(m) - m.radius;
			// someone wide counts from his edge
			if (far > BLAST_REACH || abs(deltaangle(angle, AngleTo(m))) > BLAST_WIDE + atan2(m.radius, max(far, 16)) || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			if (m.health > 0 && !m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
			Throw(m, AngleTo(m), 25 - 9 * clamp((Distance2D(m) - 120) / (BLAST_REACH - 120.), 0, 1), 0.5, false, 25);
		}
	}

	void AltButtons()
	{
		let w = player.ReadyWeapon;
		bool fire = !!(player.cmd.buttons & BT_ATTACK), alt = !!(player.cmd.buttons & BT_ALTATTACK);
		player.cmd.buttons &= ~BT_ALTATTACK;
		bool fireNow = fire && !hopFireOld, altNow = alt && !hopAltOld;
		hopFireAge = fireNow ? 0 : min(hopFireAge + 1, 99);
		hopFireOld = fire;
		hopAltOld = alt;
		if (!w || AltCost(w) < 0) return;
		if (hopBeam > 0)
		{
			if (altNow) PrismThrow();
			return;
		}
		bool ask = altNow;
		if (w is "Fist") return;		// see FistThink
		if (w is "Pistol")
		{
			if (ask)
			{
				if (UltOn()) TorchFlash();
				else TorchSwitch();
			}
			return;
		}
		if (w is "Chaingun")
		{
			if (ask && UltOn())
			{
				MountToggle();
				return;
			}
			if (hopMount != 0) return;
			// held it only spins, see A_Spin
			if (alt && !fire && AltReady()) player.SetPsprite(PSP_WEAPON, w.FindState("Fire"));
			return;
		}
		if (w is "ID24Incinerator" && UltOn())
		{
			if (ask) TrailErupt();
			return;
		}
		if (w is "ID24CalamityBlade" && hopBlade) return;		// it is still out there
		if (ask) hopAltAsk = fire ? 50 : 20;
		else if (alt && !fire) hopAltAsk = max(hopAltAsk, 1);		// held
		if (hopAltAsk <= 0) return;
		hopAltAsk--;
		if (AltReady()) AltBegin();
		else if (w is "Shotgun" && ask && hopQuickTic > 0 && Level.maptime - hopQuickTic < 40)
		{
			// right after the big one it doesn't wait for the pump: two kicks in a row
			hopQuickTic = 0;
			AltBegin();
		}
	}

	// --- what alt fire is during a timed ult

	// Pistol: everything the torch has, at once
	int hopFlashTic;				// when it went off; the engine lights the level for it
	void TorchFlash()
	{
		// not one after the other, and it costs some of the clock
		if (hopUlt <= ULT_ARROW / 2 || (hopFlashTic > 0 && abs(Level.maptime - hopFlashTic) < 35 * 4)) return;
		hopUlt -= ULT_ARROW / 2;
		hopFlashTic = Level.maptime;
		A_StartSound("glean/flash", CHAN_AUTO);
		Array<Actor> seen;
		let it = BlockThingsIterator.Create(self, 900);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || Distance2D(m) > 900 || abs(deltaangle(angle, AngleTo(m))) > 50 || !CheckSight(m)) continue;
			seen.Push(m);
		}
		for (int i = 0; i < seen.Size(); i++) GleanStun.Give(seen[i], seen[i].bBoss ? 25 : 70);
	}

	// Minigun: it goes on a mount. You can't walk, but it is as fast as it gets, hardly spreads, pushes whoever it hits
	// and its shield takes a third of what comes from the front. The other button or a jump ends it.
	int hopMount;					// tics into setting it up, MOUNT_UP = it stands, below 0 = packing up
	double hopMountDip;
	bool hopMountHop;
	const MOUNT_UP = 18;
	const MOUNT_DOWN = 8;

	bool Mounted() { return hopMount == MOUNT_UP; }

	void MountToggle()
	{
		if (hopMount < 0) return;
		if (hopMount == 0)
		{
			hopMount = 1;
			ChainHold();
			A_StartSound("glean/mount", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.2);
		}
		else MountEnd(false);
	}

	void MountEnd(bool hop)
	{
		if (hopMount <= 0) return;
		hopMount = -MOUNT_DOWN;
		hopMountHop = hop;
		hopKeep = max(hopKeep, 35);		// time to get going again
		A_StartSound("glean/mount", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.5);
	}

	// before the move
	void MountButtons()
	{
		if (hopMount == 0) return;
		UserCmd cmd = player.cmd;
		if ((cmd.buttons & BT_JUMP) && !(hopMountOld & BT_JUMP) && hopMount > 0) MountEnd(true);
		hopMountOld = cmd.buttons;
		if (!UltOn() || player.PendingWeapon != WP_NOCHANGE) MountEnd(false);
		player.cmd.buttons &= ~(BT_JUMP | BT_CROUCH);
		player.cmd.forwardmove = player.cmd.sidemove = 0;
		vel.xy *= 0.5;
		if (hopMount > 0 && !player.onground) vel.z = min(vel.z, -18);
		else if (hopMount != MOUNT_UP)
		{
			hopMount++;
			if (hopMount == MOUNT_UP)
			{
				A_StartSound("glean/lock", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
				A_QuakeEx(2, 2, 2, 8, 0, 64, "", 0);
			}
			if (hopMount == 0 && hopMountHop) player.cmd.buttons |= BT_JUMP;
		}
	}
	int hopMountOld;

	void MountThink()
	{
		double want = hopMount > 0 ? 9. * hopMount / MOUNT_UP : hopMount < 0 ? -9. * hopMount / MOUNT_DOWN : 0;
		if (health <= 0) want = hopMount = 0;
		player.viewheight -= want - hopMountDip;
		hopMountDip = want;
	}

	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		Actor from = inflictor ? inflictor : source;
		if (Mounted() && from && from != self && damage > 1 && abs(deltaangle(self.angle, AngleTo(from))) < 65) damage = damage * 2 / 3;
		return Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
	}

	// Plasma rifle: an orb that hangs still. The beam breaks in it.
	GleanPrism hopPrism;
	void PrismThrow()
	{
		if (!UltOn()) return;
		if (hopPrism) hopPrism.Destroy();
		hopPrism = GleanPrism(SpawnPlayerMissile("GleanPrism"));
	}

	bool AltReady()
	{
		return (player.WeaponState & WF_WEAPONREADY) && player.PendingWeapon == WP_NOCHANGE;
	}

	bool AltBegin()
	{
		let w = player.ReadyWeapon;
		State begin = w ? w.FindState("Alt") : null;
		hopAltAsk = 0;
		if (!begin || hopCharge > 0) return false;
		if (!UltOn() && !w.CheckAmmo(Weapon.PrimaryFire, false, true, AltCost(w)))
		{
			A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			return false;
		}
		hopAltStep = 0;
		w.bAltFire = false;
		PlayAttacking();
		player.SetPsprite(PSP_WEAPON, begin);
		return true;
	}

	// The pistol's torch. The engine moves its light along with the view, see GyroLean_AfterView
	Actor hopTorch;
	bool hopTorchOn;

	void TorchSwitch()
	{
		hopTorchOn = !hopTorchOn;
		A_StartSound("glean/torch", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, hopTorchOn ? 1.7 : 1.45);
	}

	void TorchThink()
	{
		bool on = hopTorchOn && health > 0 && player.ReadyWeapon is "Pistol";
		if (on && !hopTorch) hopTorch = Spawn("GleanTorch", pos);
		if (!on && hopTorch) hopTorch.Destroy();
		if (hopTorch) hopTorch.SetOrigin((pos.xy, player.viewz), true);
	}

	// The minigun's barrels
	double hopSpin;					// 0 - 1
	double hopSpinCool;				// tics until the next bullet
	int hopSpinTic, hopSpinFlip, hopSpinFrame;
	const HOP_MOTOR = 5608;

	bool Spinning() { return hopSpin > 0 && abs(Level.maptime - hopSpinTic) <= 1; }

	void SpinThink()
	{
		if (hopSpin <= 0) return;
		if (!Spinning()) hopSpin -= 1 / 17.;
		if (hopSpin <= 0 || health <= 0)
		{
			hopSpin = 0;
			A_StopSound(HOP_MOTOR);
			return;
		}
		A_StartSound("glean/spin", HOP_MOTOR, CHANF_LOOPING | CHANF_NOSTOP, 0.5);
		A_SoundPitch(HOP_MOTOR, 0.45 + 0.75 * hopSpin);
		A_SoundVolume(HOP_MOTOR, 0.15 + 0.35 * hopSpin);
	}

	// The plasma rifle's beam: half a second of charge, then it burns for as long as you hold it and the arrows last.
	// It nails you down.
	int hopBeam, hopBeamTic;		// tics since it began, 0 = none
	double hopBeamFar, hopBeamPitch;
	const BEAM_CHARGE = 18;
	const HOP_BEAM = 5609;

	void BeamStop()
	{
		if (hopBeam <= 0) return;
		hopBeam = 0;
		player.extralight = 0;
		A_StopSound(HOP_BEAM);
	}

	void BeamThink()
	{
		if (hopBeam <= 0) return;
		if (abs(Level.maptime - hopBeamTic) > 2)		// another level, another gun
		{
			BeamStop();
			return;
		}
		double most = hopBeam > BEAM_CHARGE ? 1.6 : max(2.5, 16 - 1.4 * hopBeam), speed = vel.xy.Length();
		if (speed > most) vel.xy *= most / speed;
	}

	void BeamHurt()
	{
		FLineTraceData wall;
		hopBeamPitch += (BulletSlope() - hopBeamPitch) * (hopBeam == BEAM_CHARGE + 1 ? 1. : 0.4);
		double eye = height * 0.5 + 8;
		LineTrace(angle, 2048, hopBeamPitch, TRF_THRUACTORS, eye, 0, 0, wall);
		hopBeamFar = max(32, wall.Distance);
		if (wall.HitType != TRACE_HitNone) Spawn("GleanBeamHit", wall.HitLocation - (AngleToVector(angle, 6), 0), ALLOW_REPLACE);
		if ((hopBeam - BEAM_CHARGE - 1) % 3) return;
		int damage = 11;
		Vector2 way = AngleToVector(angle);
		if (hopPrism)
		{
			Vector2 to = Vec2To(hopPrism);
			double along = to dot way;
			if (along > 0 && along < hopBeamFar + 20 && abs(to.x * way.y - to.y * way.x) < 40 && CheckSight(hopPrism)) hopPrism.Split(self, damage);
		}
		Array<Actor> hit;
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor m;
		while (m = Actor(it.Next()))
		{
			if (!m.bShootable || m == self || m.health <= 0) continue;
			Vector2 to = Vec2To(m);
			double along = to dot way;
			if (along < 0 || along > hopBeamFar + 40 || abs(to.x * way.y - to.y * way.x) > m.radius + 20) continue;
			if (abs(m.pos.z + m.height * 0.5 - pos.z - eye) > along * 0.65 + m.height * 0.5 + 24 || !CheckSight(m)) continue;
			hit.Push(m);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			m = hit[i];
			if (!m) continue;
			Spawn("GleanBeamHit", m.pos + (frandom[Beam](-8, 8), frandom[Beam](-8, 8), m.height * frandom[Beam](0.3, 0.8)), ALLOW_REPLACE);
			m.DamageMobj(self, self, damage, 'None');
		}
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
	// Chainsaw: forward, whatever is there
	action void A_AltSaw()
	{
		let mo = DoomPlayer(self);
		if (!mo) return;
		if (mo.UltOn())
		{
			mo.RunThrough();
			return;
		}
		vel.xy = AngleToVector(angle, clamp(vel.xy.Length(), 14., 20.));
		if (mo.hopAltStep++ % 2 == 0) A_Saw(flags: SF_NOTURN | SF_NOPULLIN);
	}

	// Pistol, timed: a hand cannon. One heavy bullet for every pull of the trigger, and what a kill leaves of its
	// damage goes on to whoever stands behind.
	action State A_BigCheck()
	{
		let mo = DoomPlayer(self);
		if (mo && mo.UltOn()) return ResolveState("Big");
		return ResolveState(null);
	}

	action void A_BigShot()
	{
		let mo = DoomPlayer(self);
		if (!mo) return;
		mo.AltFlash();
		player.mo.PlayAttacking2();
		A_StartSound("weapons/shotgf", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1.3);
		A_StartSound("weapons/pistol", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.6);
		int left = 160;
		for (int i = 0; i < 24 && left > 0; i++)
		{
			FTranslatedLineTarget t;
			LineAttack(angle, PLAYERMISSILERANGE, BulletSlope(), left, 'Hitscan', "BulletPuff", 0, t);
			let m = t.linetarget;
			if (!m || m.health > 0) break;
			left = min(left - 1, -m.health);
		}
		vel.xy -= AngleToVector(angle, 1.5);
		let gun = player.FindPSprite(PSP_WEAPON);
		if (gun)
		{
			gun.x = frandom[Spin](-3, 3);
			gun.y = WEAPONTOP + 16;
		}
	}

	action void A_BigSettle()
	{
		let gun = player.FindPSprite(PSP_WEAPON);
		if (!gun) return;
		gun.x *= 0.7;
		gun.y = WEAPONTOP + (gun.y - WEAPONTOP) * 0.7;
	}

	// holding on doesn't fire again; a pull that came a moment early counts
	action State A_BigWait()
	{
		let mo = DoomPlayer(self);
		if (!mo || !(player.cmd.buttons & BT_ATTACK) || player.PendingWeapon != WP_NOCHANGE) return ResolveState("Ready");
		if (!mo.UltOn())
		{
			A_ReFire();
			return ResolveState(null);
		}
		if (mo.hopFireAge <= 7) return ResolveState("Big");
		return ResolveState(null);
	}

	// Shotgun: a wide blast that throws back whoever is close, and you
	action void A_AltBlast()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.AltPay()) return;
		A_StartSound("weapons/shotgf", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		mo.BlastBack();
		double slope = BulletSlope();
		for (int i = 0; i < 16; i++)
			LineAttack(angle + mo.BLAST_WIDE * (i - 7.5) / 8. + frandom[GunShot](-2, 2), PLAYERMISSILERANGE, slope + frandom[GunShot](-3, 3), 5 * random[GunShot](1, 3), 'Hitscan', "BulletPuff");
		mo.Kick(11, 3.5);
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

	// Minigun: fire starts slowly and gets faster while the barrels spin up, in 0.87 seconds. Alt fire only spins them.
	action State A_Spin()
	{
		let mo = DoomPlayer(self);
		let w = player ? player.ReadyWeapon : null;
		if (!mo || !w) return ResolveState("Ready");
		bool ult = mo.UltOn(), up = mo.Mounted();
		bool fire = !!(player.cmd.buttons & BT_ATTACK) && health > 0 && (mo.hopMount == 0 || up), turn = fire || mo.hopAltOld;
		if (player.PendingWeapon != WP_NOCHANGE) return ResolveState("Ready");
		mo.hopSpin = clamp(mo.hopSpin + (turn ? 1 / 30. : -1 / 17.), 0, 1);
		mo.hopSpinTic = Level.maptime;
		if (ult && turn) mo.hopSpin = 1;
		double spin = mo.hopSpin;
		if (spin <= 0)
		{
			player.refire = 0;
			return ResolveState("Ready");
		}
		mo.hopSpinCool = max(mo.hopSpinCool - 1, fire ? -1. : 0.);
		if (!fire) player.refire = 0;
		else if (mo.hopSpinCool <= 0)
		{
			if (!ult && !w.DepleteAmmo(false, true)) return ResolveState("Ready");
			mo.hopSpinCool += 35 / (ult ? (up ? 35. : 25.) : 6 + 6.7 * spin);
			A_StartSound("weapons/chngun", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.95 + 0.1 * spin);
			State flash = w.FindState('Flash');
			if (flash) player.SetSafeFlash(w, flash, mo.hopSpinFrame);
			player.mo.PlayAttacking2();
			double ang = angle;
			if (player.refire++) ang += Random2[GunShot]() * (5.625 / 256) * (up ? 0.2 : 1.2 - 0.7 * spin);
			FTranslatedLineTarget t;
			LineAttack(ang, PLAYERMISSILERANGE, BulletSlope(), 5 * random[GunShot](1, 3), 'Hitscan', "BulletPuff", 0, t);
			if (up && t.linetarget && t.linetarget.bIsMonster) t.linetarget.vel.xy += AngleToVector(ang, 0.5 * sqrt(100. / max(t.linetarget.Mass, 100)));
		}
		let gun = player.FindPSprite(PSP_WEAPON);
		if (gun)
		{
			gun.x = frandom[Spin](-1, 1) * spin;
			gun.y = WEAPONTOP + frandom[Spin](0, fire ? (up ? 3 : ult ? 6 : 3) : 1) * spin;
		}
		if (++mo.hopSpinFlip >= int(5 - 4 * spin))
		{
			mo.hopSpinFlip = 0;
			mo.hopSpinFrame = 1 - mo.hopSpinFrame;
		}
		if (mo.hopSpinFrame) return ResolveState("SpinB");
		return ResolveState("SpinA");
	}

	action State A_UltCheck()
	{
		let mo = DoomPlayer(self);
		if (mo && mo.UltOn()) return ResolveState("Beam");
		return ResolveState(null);
	}

	action State A_UltBeam()
	{
		let mo = DoomPlayer(self);
		if (!mo) return ResolveState("Ready");
		if (!mo.UltOn() || !(player.cmd.buttons & BT_ATTACK) || health <= 0)
		{
			bool fired = mo.hopBeam > DoomPlayer.BEAM_CHARGE;
			mo.BeamStop();
			if (fired) A_StartSound("glean/beamend", CHAN_WEAPON);
			return ResolveState("BeamEnd");
		}
		mo.hopBeamTic = Level.maptime;
		int fired = ++mo.hopBeam - DoomPlayer.BEAM_CHARGE;
		if (mo.hopBeam == 1) A_StartSound("glean/charge", DoomPlayer.HOP_BEAM);
		let gun = player.FindPSprite(PSP_WEAPON);
		double shake = fired > 0 ? 3 : 1.5 * mo.hopBeam / DoomPlayer.BEAM_CHARGE;
		if (gun)
		{
			gun.x = frandom[Spin](-1, 1) * shake;
			gun.y = WEAPONTOP + frandom[Spin](0, 1) * shake + (fired > 0 ? 4 : 0);
		}
		if (fired <= 0) return ResolveState(null);
		if (fired == 1)
		{
			A_StartSound("glean/beam", DoomPlayer.HOP_BEAM, CHANF_LOOPING);
			A_StartSound("weapons/bfgx", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.3);
		}
		player.extralight = 1 + Level.maptime % 2;
		mo.BeamHurt();
		return ResolveState(null);
	}

	// Chainsaw, timed: twice as fast, and it drags you to the next one
	action void A_UltSaw()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.UltOn()) return;
		let gun = player.FindPSprite(PSP_WEAPON);
		if (gun) gun.tics = 2;
		Actor best;
		double least = 400;
		let it = BlockThingsIterator.Create(self, 400);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0) continue;
			double d = Distance2D(m) - m.radius;
			if (d < 40)
			{
				best = null;
				break;				// there is one to cut already
			}
			if (d >= least || abs(deltaangle(angle, AngleTo(m))) > 40 || !CheckSight(m)) continue;
			least = d;
			best = m;
		}
		if (best) vel.xy = Vec2To(best).Unit() * max(13., min(vel.xy.Length(), 18.));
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
		if (mo && mo.UltOn())
		{
			mo.PrismThrow();
			mo.AltFlash();
		}
		else if (mo && mo.AltPay()) SpawnPlayerMissile("GleanOrb");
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
		if (isFrozen() || bDestroyed || age < 20 || age % 3 || InStateSequence(CurState, FindState("Death")) || InStateSequence(CurState, FindState("Expire"))) return;
		if (age == 21) A_StartSound("switches/normbutn", CHAN_BODY);		// live
		let it = BlockThingsIterator.Create(self, 96);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || Distance3D(m) > 80 + m.radius || !CheckSight(m)) continue;
			SetStateLabel("Death");
			return;
		}
		if (age > 35 * 90) SetStateLabel("Expire");
	}

	// it is yours: it stings, but it doesn't kill you from full health
	override int DoSpecialDamage(Actor victim, int damage, Name damagetype)
	{
		return victim == target ? min(damage / 5, 20) : damage;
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
	Expire:
		ROCK A 1
		{
			A_StartSound("glean/mineout", CHAN_BODY, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.5);
			for (int i = 0; i < 6; i++)
			{
				let part = Spawn("GleanMinePart", pos + (0, 0, i < 2 ? 18 - 7 * i : i < 4 ? 6 : 1), ALLOW_REPLACE);
				if (!part) continue;
				part.frame = i;
				part.vel = (AngleToVector(i * 60 + random[Mine](0, 30), frandom[Mine](0.6, 1.8)), frandom[Mine](1.5, 4));
			}
			Spawn("GleanMineSmoke", pos + (0, 0, 10), ALLOW_REPLACE);
		}
		Stop;
	}
}

class GleanMinePart : Actor
{
	Default
	{
		Radius 2;
		Height 2;
		BounceType "Doom";
		BounceFactor 0.4;
		+NOBLOCKMAP
		+DROPOFF
		+NOTELEPORT
	}
	States
	{
	Spawn:
		GLMN # 45;
		GLMN # 1 A_FadeOut(0.06);
		Wait;
	}
}

class GleanMineSmoke : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		RenderStyle "Translucent";
		Alpha 0.6;
		VSpeed 0.7;
	}
	States
	{
	Spawn:
		PUFF BCD 7;
		Stop;
	}
}

class GleanTorch : SpotLight
{
	Default
	{
		DynamicLight.SpotInnerAngle 7;
		DynamicLight.SpotOuterAngle 24;
		+DYNAMICLIGHT.NOSHADOWMAP
		+NOINTERACTION
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		args[0] = 255;
		args[1] = 236;
		args[2] = 196;
		args[3] = 560;
	}
}

class GleanBeamHit : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 0.8;
	}
	States
	{
	Spawn:
		PLSE ABCDE 2 Bright;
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

// The fists, timed: whoever is hit flies, and what stops him hurts.
extend class DoomPlayer
{
	Actor PunchThrough(double ang, double range, double slope, double force, bool full = false)
	{
		FTranslatedLineTarget t;
		int damage = int(random[Punch](55, 90) * force * (FindInventory("PowerStrength") ? 2.5 : 1.));
		LineAttack(ang, range, slope, damage, 'Melee', "GleanPunch", LAF_ISMELEEATTACK, t);
		let m = t.linetarget;
		if (!m) return null;
		A_StartSound("*fist", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.75);
		A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.7);
		if (m.bIsMonster) Throw(m, ang, 29 * force, force, full);
		return m;
	}
}

class GleanPunch : BulletPuff
{
	Default
	{
		+NOEXTREMEDEATH			// the wall does that
		+PUFFGETSOWNER
	}
}

// follows someone who was punched until something is in the way
class GleanThrown : Thinker
{
	Actor who;
	DoomPlayer by;
	Vector2 last;
	double force;
	int age, stun;

	void Splat(double speed)
	{
		Vector3 way = (last.Unit(), 0);
		int blood = who.bNoBlood ? 0 : 8;
		for (int i = 0; i < blood; i++)
		{
			let b = Actor.Spawn("Blood", who.pos + (frandom[Splat](-12, 12), frandom[Splat](-12, 12), who.height * frandom[Splat](0.2, 0.9)), ALLOW_REPLACE);
			if (b) b.vel = (frandom[Splat](-5, 5) - way.x * 4, frandom[Splat](-5, 5) - way.y * 4, frandom[Splat](1, 6));
		}
		if (blood) for (int i = 0; i < 12; i++)
			who.A_SprayDecal(glean_xmas ? "GleanSnowSplat" : "BloodSplat", 96, (0, 0, who.default.height * frandom[Splat](0.3, 1.2)), (way.xy, 0) + (frandom[Splat](-0.9, 0.9), frandom[Splat](-0.9, 0.9), frandom[Splat](-0.3, 0.5)));
		who.A_StartSound(blood ? "misc/gibbed" : "weapons/rocklx", CHAN_BODY, CHANF_DEFAULT, 1., ATTN_NORM, blood ? 1. : 1.5);
		bool alive = who.health > 0;
		if (alive) who.DamageMobj(by, by, int((20 + 3 * speed) * force), 'Melee');
		if (alive && stun > 0 && who && who.health > 0) GleanStun.Give(who, stun);
		if (who && who.health <= 0 && !who.bDontGib)
		{
			State burst = who.FindState("XDeath");
			if (burst && !who.InStateSequence(who.CurState, burst)) who.SetState(burst);
		}
	}

	override void Tick()
	{
		if (!who || !by || ++age > 45)
		{
			Destroy();
			return;
		}
		double now = who.vel.xy.Length(), was = last.Length();
		if (was > 5 && now < was * 0.5)
		{
			let m = who.BlockingMobj;
			if (m && m != by && m.bIsMonster && m.bShootable && m.health > 0)
			{
				// a pin: he takes the blow and some of the speed
				m.DamageMobj(by, by, int((15 + 2 * was) * force), 'Melee');
				if (m) m.vel.xy += last * 0.6;
			}
			Splat(was);
			Destroy();
			return;
		}
		last = who.vel.xy;
		if (age > 8 && now < 3) Destroy();
	}
}

extend class DoomPlayer
{
	// Chainsaw: nobody stops you, and everyone you pass is cut. They stand aside while you move.
	bool hopThru;
	void RunThrough()
	{
		vel.xy = AngleToVector(angle, clamp(vel.xy.Length(), 20., 24.));
		hopThru = true;
		int step = hopAltStep++;
		if (step % 2) return;
		Array<Actor> cut;
		let it = BlockThingsIterator.Create(self, 80);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || Distance2D(m) > m.radius + radius + 22) continue;
			if (m.pos.z > pos.z + height || m.pos.z + m.height < pos.z) continue;
			cut.Push(m);
		}
		for (int i = 0; i < cut.Size(); i++)
		{
			let m = cut[i];
			if (!m) continue;
			m.SpawnBlood(m.pos + (0, 0, m.height * 0.6), AngleTo(m), 20);
			m.DamageMobj(self, self, 6 * random[Saw](2, 5), 'Melee');
		}
		A_StartSound(cut.Size() ? "weapons/sawhit" : "weapons/sawfull", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1.1);
	}

	override bool CanCollideWith(Actor other, bool passive)
	{
		if (hopThru && other && other.bIsMonster) return false;
		return Super.CanCollideWith(other, passive);
	}

	void ThruThink()
	{
		if (!hopThru) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		State run = player.ReadyWeapon ? player.ReadyWeapon.FindState("Alt") : null;
		if (player.ReadyWeapon is "Chainsaw" && UltOn() && health > 0 && psp && psp.CurState.InStateSequence(run)) return;
		// not while still inside of someone
		let it = BlockThingsIterator.Create(self, 80);
		while (it.Next())
		{
			let m = it.thing;
			if (m != self && m.bIsMonster && m.bSolid && m.health > 0 && abs(m.pos.x - pos.x) < m.radius + radius && abs(m.pos.y - pos.y) < m.radius + radius) return;
		}
		hopThru = false;
	}
}

// Stands still and sees nothing.
class GleanStun : Inventory
{
	int left, held;

	static void Give(Actor m, int tics)
	{
		let s = GleanStun(m.FindInventory("GleanStun"));
		if (!s)
		{
			m.GiveInventory("GleanStun", 1);
			s = GleanStun(m.FindInventory("GleanStun"));
			if (!s) return;
		}
		s.left = max(s.left, tics);
		State pain = m.FindState("Pain");
		if (pain) m.SetState(pain);
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner || owner.health <= 0 || left-- <= 0)
		{
			Destroy();
			return;
		}
		if (owner.tics >= 0) owner.tics++;		// its clock stands still
		owner.reactiontime = 8;
		if (left % 8 == 0)
		{
			double way = left * 23;
			let s = Actor.Spawn("GleanDaze", owner.pos + (cos(way) * owner.radius * 0.7, sin(way) * owner.radius * 0.7, owner.height + 6), ALLOW_REPLACE);
		}
	}

	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
	}
}

class GleanDaze : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Scale 0.35;
	}
	States
	{
	Spawn:
		PUFF A 6 Bright;
		PUFF B 6 Bright;
		Stop;
	}
}

class GleanPrism : Actor
{
	int lit;

	Default
	{
		Radius 13;
		Height 20;
		Speed 22;
		Projectile;
		-ACTIVATEIMPACT
		-ACTIVATEPCROSS
		RenderStyle "Add";
		Alpha 0.8;
		Scale 1.8;
		SeeSound "weapons/plasmaf";
		DeathSound "weapons/plasmax";
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || bDestroyed) return;
		let mo = DoomPlayer(target);
		if (!mo || !mo.UltOn())
		{
			Spawn("GleanBeamHit", pos, ALLOW_REPLACE);
			Destroy();
			return;
		}
		if (GetAge() == 14) vel = (0, 0, 0);
		lit = max(0, lit - 1);
		A_SetScale(1.8 + 0.25 * lit + frandom[Beam](0, 0.15));
	}

	// passes through people, stops at walls
	override int SpecialMissileHit(Actor victim)
	{
		return 1;
	}

	void Split(DoomPlayer mo, int damage)
	{
		lit = 5;
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(self, 512);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bIsMonster || !m.bShootable || m.health <= 0 || Distance3D(m) > 512 || !CheckSight(m)) continue;
			int at = hit.Size();
			while (at > 0 && Distance3D(hit[at - 1]) > Distance3D(m)) at--;
			hit.Insert(at, m);
		}
		for (int i = 0; i < min(hit.Size(), 8); i++)
		{
			let m = hit[i];
			if (!m) continue;
			Vector3 way = Vec3To(m) + (0, 0, m.height * 0.5 - 8);
			int steps = min(int(way.Length() / 11), 40);
			for (int j = 1; j < steps; j++)
			{
				let s = Spawn("GleanRay", Vec3Offset(way.x * j / steps, way.y * j / steps, 8 + way.z * j / steps));
				if (s) s.A_SetScale(0.95 - 0.45 * j / steps);
			}
			Spawn("GleanBeamHit", m.pos + (0, 0, m.height * 0.5), ALLOW_REPLACE);
			m.DamageMobj(self, mo, damage, 'None');
		}
	}

	States
	{
	Spawn:
		PLSS AB 3 Bright;
		Loop;
	Death:
		PLSS A 0 Bright { vel = (0, 0, 0); }
		Goto Spawn;
	}
}

// a piece of a split beam
class GleanRay : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 0.9;
	}
	States
	{
	Spawn:
		PLSS A 3 Bright;
		Stop;
	}
}

// The fists, set off in the air: straight down, and whoever is near when you land flies.
extend class DoomPlayer
{
	int hopSlam;					// tics of falling + 1
	double hopSlamTop;

	void SlamStart()
	{
		if (pos.z < floorz + 8 || bOnMobj || waterlevel >= 2) return;
		hopSlam = 1;
		hopSlamTop = pos.z;
		vel.z = -26;				// down and on
		A_StartSound("weapons/rocklf", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 0.7);
	}

	void SlamThink()
	{
		if (hopSlam <= 0) return;
		if (health <= 0 || ++hopSlam > 70 || waterlevel >= 2)
		{
			hopSlam = 0;
			return;
		}
		if (pos.z > floorz && !bOnMobj)
		{
			vel.z = min(vel.z, -26);
			return;
		}
		hopSlam = 0;
		hopKeep = max(hopKeep, 35);
		for (int h = 0; h < 2; h++)
		{
			handPhase[h] = HAND_Strike;
			handCharge[h] = 0;
			handTime[h] = 2;
		}
		// the deeper the fall the bigger the blow
		double fall = clamp(hopSlamTop - pos.z, 0, 256), reach = 176 + fall * 0.6;
		A_QuakeEx(4, 4, 5, 14, 0, 500, "", 0);
		A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.75);
		A_StartSound("glean/lock", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.6);
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(self, reach + 64);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || Distance2D(m) - m.radius > reach || abs(m.pos.z - pos.z) > 72 || !CheckSight(m)) continue;
			hit.Push(m);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			double close = 1 - 0.6 * max(Distance2D(m) - m.radius, 0) / reach;
			m.DamageMobj(self, self, int((70 + fall * 0.3) * close), 'Melee');
			if (m && m.bIsMonster) Throw(m, AngleTo(m), 26 * close, 1., fall > 90);

		}
		for (int i = 0; i < 30; i++)
		{
			let d = Spawn("GleanDust", pos + (AngleToVector(i * 12, 20), 4), ALLOW_REPLACE);
			if (d) d.vel = (AngleToVector(i * 12, reach / 14), frandom[Slam](0, 1.5));
		}
	}

	// Bosses don't move. The heavy ones only stagger, unless it was all you had.
	void Throw(Actor m, double ang, double speed, double force, bool full = false, int stun = 0)
	{
		if (m.bBoss || m.bDontThrust) return;
		if (m.Mass >= 1000 && !full)
		{
			m.vel.xy += AngleToVector(ang, 4);
			return;
		}
		double weight = clamp(sqrt(200. / max(m.Mass, 1)), 0.45, 1.);
		Vector2 way = AngleToVector(ang, min(speed * weight, 30));
		m.vel = (way, max(m.vel.z, (3 + 2 * force) * weight));
		let f = GleanThrown(new("GleanThrown"));
		f.who = m;
		f.by = self;
		f.last = way;
		f.force = force;
		f.stun = stun;
	}
}

class GleanDust : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Translucent";
		Alpha 0.7;
		Scale 1.6;
	}
	States
	{
	Spawn:
		PUFF BCD 5;
		Stop;
	}
}

// The two fists. Fire is the right one, alt fire the left. A tap is a jab. Held, the fist is drawn back and charges, on
// foot you slow down for it, and letting go leaps forward behind it.
extend class DoomPlayer
{
	enum EHand { HAND_Rest, HAND_Drawn, HAND_Strike, HAND_Back }
	int handPhase[2], handTime[2], handShown[2];
	double handCharge[2];				// 0 = a jab, up to 1
	bool handOld[2];
	int handNext;						// the click that is waiting: 0 none, 1 right, 2 left
	int handTic, handLastUsed;			// when the last punch went out, and from which hand
	int handHitTic, handHitBy, handCombo;	// hits from alternating hands, each harder than the one before
	const FIST_RHYTHM = 18;
	const FIST_GAP = 6;					// no faster than this
	int handHits[2];
	Actor handLast;
	double handBefore;					// speed before the leap
	const FIST_TAP = 6;					// tics
	const FIST_FULL = 28;
	const PSP_HANDS = 21;				// and 22

	bool FistBusy()
	{
		return hopSlam > 0 || handPhase[0] != HAND_Rest || handPhase[1] != HAND_Rest;
	}

	bool FistCharging()
	{
		if (!(player.ReadyWeapon is "Fist")) return false;
		for (int h = 0; h < 2; h++) if (handPhase[h] == HAND_Drawn && handTime[h] >= FIST_TAP) return true;
		return false;
	}

	// one hand at a time. The other one may go as soon as a jab has landed, the same one has to come back first.
	private bool HandFree(int h)
	{
		// (unless the other one went in between)
		if (handPhase[h] != HAND_Rest && !(handPhase[h] == HAND_Back && handLastUsed != h)) return false;
		int o = 1 - h;
		if (handPhase[o] == HAND_Drawn) return false;
		return handPhase[o] != HAND_Strike || (handCharge[o] <= 0 && handTime[o] >= 2);
	}

	private double HandLanded(int h)
	{
		handCombo = handHitTic > 0 && handHitBy != h && Level.maptime - handHitTic <= FIST_RHYTHM ? min(handCombo + 1, 3) : 0;
		handHitTic = Level.maptime;
		handHitBy = h;
		return 1. + handCombo / 6.;
	}

	void FistReset()
	{
		for (int h = 0; h < 2; h++)
		{
			handPhase[h] = HAND_Rest;
			handNext = 0;
			if (handShown[h] == 0) continue;
			handShown[h] = 0;
			player.SetPsprite(PSP_HANDS + h, null);
		}
	}

	private void ShowHand(int h, int frame, double x, double y)
	{
		if (handShown[h] != frame)
		{
			handShown[h] = frame;
			State s = frame == 1 ? player.ReadyWeapon.FindState("HandB") : frame == 2 ? player.ReadyWeapon.FindState("HandC") : frame == 3 ? player.ReadyWeapon.FindState("HandD") : null;
			player.SetPsprite(PSP_HANDS + h, s);
		}
		let p = player.FindPSprite(PSP_HANDS + h);
		if (!p) return;
		p.bFlip = p.bMirror = h == 0;	// Doom drew the left one
		p.x = x;
		p.y = y;
	}

	void FistThink()
	{
		if (!(player.ReadyWeapon is "Fist") || health <= 0 || player.PendingWeapon != WP_NOCHANGE && !FistBusy())
		{
			FistReset();
			handOld[0] = handOld[1] = true;
			return;
		}
		let main = player.FindPSprite(PSP_WEAPON);
		bool up = main && main.y <= WEAPONTOP + 1;
		bool ult = UltOn();
		for (int h = 0; h < 2; h++)
		{
			bool down = h == 0 ? hopFireOld : hopAltOld;
			if (down && !handOld[h] && up) handNext = h + 1;
			handOld[h] = down;
			if (hopSlam > 0 || hopSpentTic == Level.maptime)
			{
				// both fists over your head
				handNext = 0;
				handPhase[h] = hopSlam > 0 ? HAND_Back : HAND_Rest;
				handTime[h] = 0;
				if (hopSlam > 0) ShowHand(h, 1, -18, -34);
				continue;
			}
			if (player.PendingWeapon != WP_NOCHANGE && handPhase[h] != HAND_Strike)
			{
				// a swap doesn't wait
				handNext = 0;
				handPhase[h] = HAND_Rest;
				ShowHand(h, 0, 0, 0);
				continue;
			}
			if (handPhase[h] == HAND_Back && handNext == h + 1 && HandFree(h)) handPhase[h] = HAND_Rest;
			switch (handPhase[h])
			{
			case HAND_Rest:
				if (handNext != h + 1 || !HandFree(h))
				{
					if (handShown[h]) ShowHand(h, 0, 0, 0);
					break;
				}
				handNext = 0;
				if (handPhase[1 - h] == HAND_Strike) Drop(1 - h, 1);
				ShowHand(1 - h, 0, 0, 0);		// never two on the screen
				handPhase[h] = HAND_Drawn;
				if (main) player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Hands"));
				handTime[h] = 0;
			case HAND_Drawn:
				if (down)
				{
					int was = handTime[h];
					handTime[h] += ult && was >= FIST_TAP ? 2 : 1;
					double c = clamp((handTime[h] - FIST_TAP) / double(FIST_FULL - FIST_TAP), 0, 1);
					if (was < FIST_TAP && handTime[h] >= FIST_TAP) A_StartSound("glean/draw", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NORM, 0.8);
					if (was < FIST_FULL && handTime[h] >= FIST_FULL) A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.3);
					double shake = c * 1.6;
					ShowHand(h, 1, -14 * c + frandom[Fist](-shake, shake), 12 * c + frandom[Fist](-shake, shake));
					break;
				}
				if (Level.maptime - handTic < FIST_GAP && handTic <= Level.maptime)
				{
					ShowHand(h, 1, 0, 0);
					break;
				}
				handTic = Level.maptime;
				handLastUsed = h;
				handCharge[h] = handTime[h] < FIST_TAP ? 0 : clamp(0.15 + 0.85 * (handTime[h] - FIST_TAP) / (FIST_FULL - FIST_TAP), 0, 1);
				handPhase[h] = HAND_Strike;
				handTime[h] = handHits[h] = 0;
				SoundAlert(self);
				PlayAttacking();
				if (handCharge[h] > 0) Leap(handCharge[h], ult);
			case HAND_Strike:
				ShowHand(h, handTime[h] < 1 ? 2 : 3, 0, 0);
				if (handCharge[h] <= 0)
				{
					if (handTime[h] == 1) Jab(h, ult);
					if (++handTime[h] > 5) Drop(h, 0);
				}
				else
				{
					if (LeapHit(h, ult)) break;
					if (++handTime[h] > 14)
					{
						LeapEnd();
						Drop(h, -9);			// missed: that takes a moment
					}
				}
				break;
			case HAND_Back:
				if (handPhase[1 - h] == HAND_Drawn || handPhase[1 - h] == HAND_Strike) ShowHand(h, 0, 0, 0);
				else ShowHand(h, handTime[h] < 4 ? 2 : 1, 0, max(0, handTime[h] - 4) * 5);
				if (++handTime[h] >= (ult ? 6 : 9))
				{
					handPhase[h] = HAND_Rest;
					ShowHand(h, 0, 0, 0);
				}
				break;
			}
		}
	}

	private void Drop(int h, int time)
	{
		handPhase[h] = HAND_Back;
		handTime[h] = time;
	}

	private void Jab(int h, bool ult)
	{
		double range = MeleeRange + MELEEDELTA;
		FTranslatedLineTarget t;
		if (ult)
		{
			double slope = AimLineAttack(angle, range + 24, t, 0., ALF_CHECK3D);
			PunchThrough(angle, range + 24, slope, t.linetarget ? HandLanded(h) : 1.);
			return;
		}
		double slope = AimLineAttack(angle, range, t, 0., ALF_CHECK3D), more = t.linetarget ? HandLanded(h) : 1.;
		int damage = int(random[Punch](5, 12) * 2 * more) * (FindInventory("PowerStrength") ? 10 : 1);
		LineAttack(angle, range, slope, damage, 'Melee', "BulletPuff", LAF_ISMELEEATTACK, t);
		if (t.linetarget) A_StartSound("*fist", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1. + 0.08 * handCombo);
	}

	private void Leap(double charge, bool ult)
	{
		handBefore = vel.xy.Length();
		handLast = null;
		hopKeep = max(hopKeep, 20);
		vel.xy = AngleToVector(angle, max((ult ? 20. : 13.) + (ult ? 9. : 13.) * charge, handBefore));
		vel.z = max(vel.z, 2.5 + 2 * charge);
		A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.3 - 0.4 * charge);
	}

	private void LeapEnd()
	{
		// the leap is not a faster way to travel
		double speed = vel.xy.Length(), most = max(handBefore, HOP_NOW * 0.6);
		if (speed > most) vel.xy *= most / speed;
	}

	private bool LeapHit(int h, bool ult)
	{
		double charge = handCharge[h], range = MeleeRange + 24;
		FTranslatedLineTarget t;
		double slope = AimLineAttack(angle, range, t, 0., ALF_CHECK3D);
		if (!t.linetarget || t.linetarget == handLast) return false;
		let m = t.linetarget;
		bool full = charge >= 1;
		double more = HandLanded(h);
		if (ult) PunchThrough(angle, range, slope, (1. + 1.2 * charge) * more, full);
		else
		{
			int damage = int(random[Punch](10, 18) * (2 + 5 * charge) * more) * (FindInventory("PowerStrength") ? 10 : 1);
			LineAttack(angle, range, slope, damage, 'Melee', "BulletPuff", LAF_ISMELEEATTACK, t);
			A_StartSound("*fist", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 1.1 - 0.3 * charge);
			if (m)
			{
				ChargeHit(m);
				ChargeShove(5 + 6 * charge, 2 + 2 * charge);
			}
		}
		handLast = m;
		// all you had, with burning fists: on to the next one
		if (ult && full && ++handHits[h] < 2) return false;
		LeapEnd();
		vel.xy *= 0.4;
		Drop(h, 0);
		return true;
	}
}
