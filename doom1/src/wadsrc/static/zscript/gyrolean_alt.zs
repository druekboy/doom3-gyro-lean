// Gyro Lean: every gun has a second way to fire that costs more. Spending the arrows has its own button (+user1).
extend class DoomPlayer
{
	bool hopAltLate;				// it was pressed for the gun that comes up now, or in a kick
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
		hopBoost = 12;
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
		else if (hopSliding && vel.xy.Length() > 1 && -(way dot vel.xy.Unit()) > 0.2)
		{
			// fired the other way it drives the slide
			vel.xy += vel.xy.Unit() * back * -(way dot vel.xy.Unit()) * (arrows > 0 ? 0.6 : 0.8);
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
		if (altNow)
		{
			hopFireAsk = 0;
			hopAltAsk = PRESS_KEEP;
			hopAltLate = hopKicking > 0 || Swapping();
		}
		FireBuffer(fireNow && !altNow);
		if (hopWind > 0) return;
		if (hopKicking > 0 || Swapping())
		{
			if (hopAltAsk > 0 && !Swapping() && --hopAltAsk == 0) hopAltLate = false;
			return;
		}
		if (!w || AltCost(w) < 0)
		{
			hopAltAsk = 0;
			return;
		}
		if (hopAltLate && hopAltAsk > 0 && (AltReady() || --hopAltAsk == 0))
		{
			altNow = hopAltAsk > 0;
			hopAltLate = false;
		}
		if (hopBeam > 0)
		{
			if (altNow) PrismThrow();
			hopAltAsk = 0;
			return;
		}
		bool ask = altNow;
		if (w is "Pistol" || w is "Chaingun" || w is "ID24Incinerator" && UltOn() || w is "ID24CalamityBlade" && hopBlade) hopAltAsk = 0;		// they act on the press itself
		if (w is "Fist" && hopDash > 0)
		{
			// a little early still counts
			if (ask && hopDash > PRESS_KEEP) A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.35);
			if (hopDash > PRESS_KEEP) hopAltAsk = 0;
			return;
		}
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
			// an arrow in the motor: it is at full speed at once
			if (ask && ArrowPay())
			{
				hopSpinPaid = true;
				hopSpin = 1;
				hopLeakGun = Level.maptime + 105;
			}
			if (!alt) hopSpinPaid = false;
			if (alt && !fire && hopSpinPaid && AltReady()) player.SetPsprite(PSP_WEAPON, w.FindState("Fire"));
			return;
		}
		if (w is "ID24Incinerator" && UltOn())
		{
			if (ask) TrailErupt();
			return;
		}
		if (w is "ID24CalamityBlade" && hopBlade) return;		// it is still out there
		if (ask) hopAltAsk = max(hopAltAsk, PRESS_KEEP);
		else if (alt && !fire && w is "Fist") hopAltAsk = max(hopAltAsk, 1);		// held. The guns want a pull for every arrow
		if (hopAltAsk <= 0) return;
		if (!PressWaits()) hopAltAsk--;
		if (AltReady() || Reloading() || w is "Fist" && ShotOut()) AltBegin();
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
		if (Warded(inflictor, source, damage, flags)) return 0;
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
		if (!(w is "Fist") && !ArrowPay()) return false;		// the dash is legs, not a gun
		if (w is "Fist" && hopHeld > 0) GleanArcade.Bits(pos + (AngleToVector(angle, 20), 20), 2 + hopHeld, 5, 4, 8, 16, 4);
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
		if (!hopTorchOn && !ArrowPay()) return;		// off is free
		hopTorchOn = !hopTorchOn;
		A_StartSound("glean/torch", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, hopTorchOn ? 1.7 : 1.45);
	}

	void TorchThink()
	{
		bool on = hopTorchOn && health > 0 && player.ReadyWeapon is "Pistol";
		if (on && !hopTorch) hopTorch = Spawn("GleanTorch", pos);
		if (!on && hopTorch) hopTorch.Destroy();
		if (hopTorch && HopArrows())
		{
			// its lamp runs on an arrow, and shows it a little
			Color c = GleanArcade.Hue(hopAltOf);
			double part = 0.2 + 0.12 * sin(Level.maptime * 9) + (random[Arcade](0, 40) == 0 ? 0.4 : 0);
			hopTorch.args[0] = int(255 + (c.r - 255) * part);
			hopTorch.args[1] = int(236 + (c.g - 236) * part);
			hopTorch.args[2] = int(196 + (c.b - 196) * part);
		}
		if (hopTorch) hopTorch.SetOrigin((pos.xy, player.viewz), true);
	}

	// The minigun's barrels
	double hopSpin;					// 0 - 1
	bool hopSpinPaid;				// the alt fire turns it, for as long as you hold it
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
		mo.hopLeakTic = Level.maptime;
		if (mo.hopAltStep % 2 == 0) GleanArcade.Bits((pos.xy + AngleToVector(angle, 30), player.viewz - 14), 1, 4, 5, 5, 14, 3.5, mo.hopAltOf);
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
		mo.UltTrace(angle, BulletSlope(), mo.hopBigShot++, 6);
		mo.UltTrace(angle, BulletSlope(), mo.hopBigShot + 2, 3, false);
		mo.hopDipping = 0;
		let ring = GleanArcade.Show("ArcadeRing", (pos.xy + AngleToVector(angle, 70), player.viewz - 10 - 70 * tan(BulletSlope())), 0.18 + 0.045 * mo.hopPower);
		if (ring) ring.vel = vel + (AngleToVector(angle, 9), 0);
		GleanArcade.Flare(pos + (AngleToVector(angle, 40), 36), mo.hopBigShot, 60 + 14 * mo.hopPower, 6);
		for (int i = 0; i < 24 && left > 0; i++)
		{
			FTranslatedLineTarget t;
			LineAttack(angle, PLAYERMISSILERANGE, BulletSlope(), left, 'Hitscan', "ArcadeBulletPuff", 0, t);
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
		if (!mo.UltOn()) mo.hopLeakTic = Level.maptime;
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
		bool fire = !!(player.cmd.buttons & BT_ATTACK) && health > 0 && (mo.hopMount == 0 || up), turn = fire || mo.hopAltOld && mo.hopSpinPaid;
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
			LineAttack(ang, PLAYERMISSILERANGE, BulletSlope(), 5 * random[GunShot](1, 3), 'Hitscan', ult ? "ArcadeBulletPuff" : "BulletPuff", 0, t);
			if (ult) mo.UltTrace(ang, BulletSlope(), mo.hopBigShot++, up ? 4.5 : 3.4);
			else if (mo.hopLeakGun > Level.maptime && mo.hopLeakGun < Level.maptime + 106 && mo.hopBigShot++ % 4 == 0) mo.UltTrace(ang, BulletSlope(), mo.hopAltOf, 3);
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

class ArcadeBulletPuff : BulletPuff
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "P");
	}
	Default { RenderStyle "Normal"; Alpha 1; +FORCEXYBILLBOARD }
	States { Spawn: #### ABCDE 2 Bright; Stop; Melee: #### BCDE 2 Bright; Stop; }
}

extend class DoomPlayer { int hopBigShot; }		// which colour is next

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
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "P");
	}
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 0.8;
		Scale 0.65;
	}
	States
	{
	Spawn:
		#### ABCDE 2 Bright { if (random[Beam](0, 3) == 0) GleanArcade.Bits(pos, 1, 4, 5, 2, 14, 4); }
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
		Vector3 blow = m.pos + (0, 0, m.height * 0.6);
		GleanArcade.Show("ArcadeStar", blow - (AngleToVector(ang, m.radius + 4), 0), (0.6 + 0.12 * hopPower) * force);
		GleanArcade.Chevrons(blow, ang, -8, 3 + hopPower, 14 + 1.6 * hopPower, 22, 12, 11);
		hopDipping -= 4;
		A_StartSound("*fist", CHAN_WEAPON, CHANF_DEFAULT, 1., ATTN_NORM, 0.75);
		A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.7);
		if (m.bIsMonster) Throw(m, ang, 29 * force, force, full);
		return m;
	}
}

class GleanPunch : BulletPuff
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "P");
	}
	States { Spawn: Melee: #### ABCDE 2 Bright; Stop; }
	Default
	{
		RenderStyle "Normal";
		Alpha 1;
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
		bool arcade = by && by.hopArcade;
		if (arcade) GleanArcade.Blast(who.pos + (0, 0, who.height * 0.5) - way * 6, 0.5 + 0.1 * by.hopPower, 6 + 3 * by.hopPower);
		int blood = who.bNoBlood || arcade ? 0 : 8;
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
		GleanArcade.Chevrons(pos + (0, 0, 12), angle + 180, -6, 1 + hopPower / 3, 6, 20, 14, 12);
		GleanArcade.Bits(pos + (AngleToVector(angle, -10), 6), 1 + hopPower / 2, 3, 4, 14, 18, 5);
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
			if (!hopArcade) m.SpawnBlood(m.pos + (0, 0, m.height * 0.6), AngleTo(m), 20);
			GleanArcade.Bits(m.pos + (0, 0, m.height * 0.6), 2 + hopPower * 2 / 3, 7, 8, 8, 20, 5);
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
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "O");
	}
	int lit;

	Default
	{
		Radius 13;
		Height 20;
		Speed 22;
		Projectile;
		-ACTIVATEIMPACT
		-ACTIVATEPCROSS
		Scale 0.7;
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
		A_SetScale(0.7 + 0.1 * lit + frandom[Beam](0, 0.06));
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
			GleanArcade.Streak(pos + (0, 0, 8), m.pos + (0, 0, m.height * 0.5), mo.hopBigShot++, 5, 13);
			Spawn("GleanBeamHit", m.pos + (0, 0, m.height * 0.5), ALLOW_REPLACE);
			m.DamageMobj(self, mo, damage, 'None');
		}
	}

	States
	{
	Spawn:
		#### ABCDEF 2 Bright;
		Loop;
	Death:
		#### A 0 Bright { vel = (0, 0, 0); }
		Goto Spawn;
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
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), reach / 55 * (0.6 + 0.07 * hopPower));
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 2), reach / 95);
		for (int i = 0; i < 6 + hopPower; i++) GleanArcade.Chevrons(pos + (0, 0, 8), i * 360. / (6 + hopPower), -6, 1 + hopPower / 3, reach / 9, 12, 18);
		GleanArcade.Bits(pos + (0, 0, 6), 10 + 7 * hopPower, 8 + hopPower, 7 + hopPower, 16, 34, 4 + 0.5 * hopPower);
		GleanArcade.Flare(pos + (0, 0, 20), 0, reach, 16);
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

// The fists: fire is Doom's own punch, alt fire a dash that needs a moment before the next one.
extend class DoomPlayer
{
	int hopDash;						// tics until the next one
	const DASH_WAIT = 52;
	int handShown[2];
	bool handSlam;
	const PSP_HANDS = 21;				// and 22

	private void ShowHand(int h, bool on)
	{
		if (!on)
		{
			if (handShown[h]) player.SetPsprite(PSP_HANDS + h, null);
			handShown[h] = 0;
			return;
		}
		if (!handShown[h] || !player.FindPSprite(PSP_HANDS + h)) player.SetPsprite(PSP_HANDS + h, player.ReadyWeapon.FindState("HandB"));
		handShown[h] = 1;
		let p = player.FindPSprite(PSP_HANDS + h);
		if (!p) return;
		p.bFlip = p.bMirror = h == 0;	// Doom drew the left one
		p.x = -18;
		p.y = -34;
	}

	void FistThink()
	{
		if (hopDash > 0 && --hopDash == 0 && player.ReadyWeapon is "Fist") A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 1.5);
		bool slam = hopSlam > 0 && health > 0 && player.ReadyWeapon is "Fist";
		if (slam && !handSlam) player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("Hands"));
		if (slam || handSlam) for (int h = 0; h < 2; h++) ShowHand(h, slam);
		if (!slam && handSlam && health > 0 && player.ReadyWeapon is "Fist") player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("AltHit"));
		handSlam = slam;
	}
}
