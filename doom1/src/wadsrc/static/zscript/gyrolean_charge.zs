// Gyro Lean: spending the chain. Fire and alt fire together, in two ways:
//  - power: one shot, right away, that is bigger the more arrows go into it
//  - time: the arrows burn down one by one, a second each, and while they do fire is something else. The clock runs
//    whether you shoot or not. A new arrow adds a whole one, a kill a bit less, but it burns faster and faster.
//    It never holds more arrows than went into it, so a small one stays small.
extend class DoomPlayer
{
	int hopAsk;						// the button was pressed, for a few tics
	int hopSpent, hopSpentTic;		// arrows in the last charged shot
	int hopCharge;					// waiting for the shot to leave the gun
	int hopUlt;						// tics left of a timed one
	Weapon hopUltGun;
	int hopUltOf;					// arrows that went into it
	double hopUltAge, hopUltRest;	// how long it has been burning
	bool hopUltWeak, hopUltStill;	// (and: the clock stands)
	int hopFeedTic;					// a kill has just fed it
	const ULT_ARROW = 35;
	const ULT_MORE = 35;			// (a whole arrow is a whole arrow)
	int hopGlow;					// 0 - 255, how bright the gun is
	Weapon hopGun;
	bool hopUser;
	transient Array<Actor> hopHits;

	enum EUlt { ULT_None, ULT_Power, ULT_Time }

	static int UltKind(Weapon w)
	{
		if (w is "Chaingun" || w is "PlasmaRifle" || w is "Chainsaw" || w is "Fist" || w is "Pistol" || w is "ID24Incinerator") return ULT_Time;
		if (w is "Shotgun" || w is "SuperShotgun" || w is "RocketLauncher" || w is "BFG9000" || w is "ID24CalamityBlade") return ULT_Power;
		return ULT_None;
	}

	// this gun is in a timed one
	clearscope bool UltOn() const
	{
		return hopUlt > 0 && hopUltGun && player.ReadyWeapon == hopUltGun;
	}

	// the clock stands still while all you can do is wait for the gun
	bool UltWaits()
	{
		if (!UltOn()) return false;
		if (SwordUp() && (FinalWaits() || swMove == MV_Side || swMove == MV_Sweep && swTic < 4)) return true;		// (held back for the long one: until it has gone off)
		if (hopBeam > 0 && hopBeam <= BEAM_CHARGE) return true;
		if ((hopMount != 0 && hopMount != MOUNT_UP) || hopSlam > 0) return true;
		let psp = player.FindPSprite(PSP_WEAPON);
		State raise = hopUltGun.FindState("Select");
		return psp && psp.CurState && raise && psp.CurState.InStateSequence(raise);
	}

	void UltThink()
	{
		if (StillGiven() && UltOn())
		{
			hopUltStill = true;
			hopUltAge++;
			hopUltOf = hopChain = HOP_MOST;
			hopUlt = ULT_ARROW * HOP_MOST;
			hopKeep = max(hopKeep, 90);
			return;
		}
		hopUltStill = hopUlt > 0 && UltWaits();
		if (hopUlt <= 0 || hopUltStill) return;
		hopUltAge++;
		hopUltRest += UltBurn();
		int burnt = int(hopUltRest);
		hopUltRest -= burnt;
		hopUlt = max(0, hopUlt - burnt);
		if (hopUlt == 0 && !hopArcade) A_StartSound("glean/ultend", CHAN_AUTO, CHANF_DEFAULT, 0.7);
		int left = (hopUlt + ULT_ARROW - 1) / ULT_ARROW;
		if (left < hopChain && left > 0) A_StartSound("glean/ulttick", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 0.7 + 0.08 * left);
		hopChain = left;
	}

	// What burns in a tic. As long as it was paid for: one. After that more and more, and with few arrows sooner
	clearscope double UltBurn() const
	{
		double over = max(0, hopUltAge / 35 - hopUltOf);
		return 1 + over * (0.10 + 0.03 * (6 - hopUltOf)) + over * over * 0.008;
	}

	void UltAdd(double tics)
	{
		hopUlt = min(hopUlt + int(tics), ULT_ARROW * max(1, hopUltOf));
		hopChain = (hopUlt + ULT_ARROW - 1) / ULT_ARROW;
	}

	// a kill: the bigger the more, and all of it only for a full one
	void UltFeed(Actor m)
	{
		static const Sound step[] = { "glean/step1", "glean/step2", "glean/step3", "glean/step4", "glean/step5" };
		double worth = hopUltGun is "Fist" ? 35 : min(35, 8 + 0.85 * sqrt(m.SpawnHealth()));
		UltAdd(worth * (0.4 + 0.1 * hopUltOf) * (hopScene == SCENE_Back || hopScene == SCENE_Still ? 1.8 : 1));		// (in there it feeds you)
		if (Level.maptime - hopFeedTic > 3) A_StartSound(step[clamp(hopChain, 1, 5) - 1], CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.5);
		hopFeedTic = Level.maptime;
	}

	// one arrow hits less hard than six
	void UltPower()
	{
		static const double part[] = { 0.65, 0.65, 0.74, 0.82, 0.89, 0.95, 1. };
		bool weak = UltOn() && hopUltOf < 6 && !SwordUp();
		if (weak) DamageMultiply = part[clamp(hopUltOf, 0, 6)];
		else if (hopUltWeak) DamageMultiply = 1;
		hopUltWeak = weak;
	}

	static double ChargeDamage(int arrows)
	{
		static const double times[] = { 1., 1.15, 1.35, 1.6, 1.95, 2.4, 3. };
		return times[clamp(arrows, 0, 6)];
	}

	int TakeCharge()
	{
		int n = hopCharge;
		hopCharge = 0;
		return n;
	}

	void SpendChain()
	{
		let w = player.ReadyWeapon;
		// the only way out of a kick
		if (hopKicking > 0 && hopChain > 0 && hopUlt <= 0 && UltKind(w) != ULT_None) KickEnd();
		if (!w || player.PendingWeapon != WP_NOCHANGE || hopWind > 0 || hopCharge > 0 || hopBeam > 0 || UltOn()) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (!psp || psp.y > WEAPONTOP + 1) return;		// still coming up
		int kind = UltKind(w), n = min(hopChain, 6);
		if (n < 1 || kind == ULT_None || hopUlt > 0 || !w.CheckAmmo(Weapon.PrimaryFire, false, true))
		{
			hopAsk = 0;
			A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			return;
		}
		hopAsk = 0;
		WindStart(w, n);
	}

	// the arrows are in: it goes off
	void SpendNow(Weapon w, int n)
	{
		int kind = UltKind(w);
		hopSpent = n;
		hopSpentTic = Level.maptime;
		StillSpent();
		if (kind == ULT_Time)
		{
			hopUlt = ULT_ARROW * n;
			hopUltOf = n;
			hopUltAge = hopUltRest = 0;
			hopUltGun = w;
			hopChain = n;
			if (w is "Fist" && hopWindAir && !SwordUp()) SlamStart();
		}
		else
		{
			hopChain = max(0, hopChain - n);		// their speed stays
			hopGun = w;
			hopCharge = n;
			hopArcadeLeft = 20 + 9 * n;
		}
		player.refire = 0;
		w.bAltFire = false;
		PlayAttacking();
		State ult = w.FindState("Ult");
		player.SetPsprite(PSP_WEAPON, SwordUp() ? w.GetReadyState() : ult ? ult : w.GetAtkState(false));
		player.BonusCount = max(player.BonusCount, 2 * n);
		UltShow(n);
	}

	override void PlayerThink()
	{
		SceneThink();
		SceneButtons();
		ClockFix();
		StopThink();
		bool user = !!(player.cmd.buttons & BT_USER1);
		if (user && !hopUser)
		{
			hopAsk = 12;
			hopFireAsk = hopAltAsk = 0;
		}
		hopUser = user;
		if (health > 0 && HopOn())
		{
			MeleeButton();
			AltButtons();
			if (hopAsk > 0)
			{
				if (!Swapping()) hopAsk--;
				SpendChain();
			}
			if (player.ReadyWeapon != hopGun || player.PendingWeapon != WP_NOCHANGE) hopCharge = 0;
			SwordThink();
			UltThink();
			WindThink();
		}
		else
		{
			hopWind = 0;
			hopAsk = hopCharge = hopUlt = hopMeleeAsk = hopFireAsk = 0;
			// without slide hopping the fists still want to know
			hopFireOld = !!(player.cmd.buttons & BT_ATTACK);
			hopAltOld = !!(player.cmd.buttons & BT_ALTATTACK);
		}
		UltPower();
		if (hopBeam > 0) player.cmd.buttons &= ~(BT_JUMP | BT_CROUCH);
		MountButtons();
		if (UltOn()) hopGlow = 110 + min(hopUlt, 45) * 3;		// dies down in its last second
		else if (hopWind > 0) hopGlow = 60 + 32 * hopLocked;
		else if (hopCharge > 0 || hopArcadeLeft > 14) hopGlow = 255;
		else hopGlow = max(0, hopGlow - 7);		// it cools down slowly
		SwapGun();
		KickLock();
		Super.PlayerThink();
		KickUnlock();
		if (hopScene == SCENE_Still) StillOver();
		FireBufferDone();
		MeleeThink();
		BeamThink();
		SpinThink();
		MountThink();
		SlamThink();
		FistThink();
		ThruThink();
		TrailThink();
		PowerThink();
		DipThink();
		ArcadeThink();
		ShowsThink();
		ShineThink();
	}

	// what a charged shot hit gets pushed away and loses its step
	void ChargeHit(Actor m)
	{
		if (m && m.bIsMonster && hopHits.Find(m) == hopHits.Size()) hopHits.Push(m);
	}

	void ChargeShove(double force, double up)
	{
		for (int i = 0; i < hopHits.Size(); i++)
		{
			let m = hopHits[i];
			if (!m) continue;
			if (m.bBoss || m.bDontThrust) continue;
			double weight = clamp(100. / max(m.Mass, 1), 0.3, 1.2);
			m.vel.xy += Vec2To(m).Unit() * force * weight;
			m.vel.z += up * weight;
			if (m.health > 0 && !m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		}
		hopHits.Clear();
	}
}

// Bigger, and it carries you instead of hurting you.
class GleanRocket : Rocket
{
	int Arrows()
	{
		let mo = DoomPlayer(target);
		return mo ? mo.hopSpent : 1;
	}

	override int DoSpecialDamage(Actor victim, int damage, Name damagetype)
	{
		return victim == target ? 0 : int(damage * DoomPlayer.ChargeDamage(Arrows()));
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen() || !bMissile || GetAge() < 2) return;
		Vector3 way = vel.Unit();
		for (int i = 0; i < 2; i++) GleanArcade.Bits(pos - way * (6 + 10 * i) + (0, 0, 4), 1 + Arrows() / 3, 1.5, 1, 3, 16, 5, GetAge() + i);
		if (GetAge() % 3 == 0) GleanArcade.Show("ArcadePuff", pos - way * 14, 0.9);
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanLight.On(self, 70 + 8 * Arrows(), 4);
	}

	void Blast()
	{
		int n = Arrows();
		let mo = DoomPlayer(target);
		if (mo)
		{
			mo.hopNeonTic = Level.maptime;
			mo.hopArcadeLeft = max(mo.hopArcadeLeft, 24 + 6 * n);
		}
		GleanArcade.Blast(pos, 1.6 + 0.35 * n, 24 + 9 * n);
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 1 + 0.5 * n);
		for (int i = 0; i < n; i++) GleanArcade.Chevrons(pos, i * 360. / n, -20, 3, 16 + 2 * n, 24, 20);
		A_QuakeEx(2 + n * 0.6, 2 + n * 0.6, 2 + n * 0.6, 8 + 2 * n, 0, 900, "", QF_SCALEDOWN);
		double reach = 128 * (1 + 0.25 * n);		// up to two and a half times as wide
		A_SetScale(1 + 0.25 * n);
		A_Explode(128, int(reach), 0, false, int(reach * 0.35));
		for (int i = 0; i < 3 * n; i++)
		{
			double way = i * 137.5 + random[Boom](0, 40);
			let b = Spawn("GleanBoom", Vec3Offset(cos(way) * reach * frandom[Boom](0.3, 0.75), sin(way) * reach * frandom[Boom](0.3, 0.75), frandom[Boom](-8, 48)), ALLOW_REPLACE);
			if (b && target && b.Distance2D(target) < 150) b.Destroy();		// not in your face
			else if (b) {
				b.tics = 1 + i * 2 / 3 + random[Boom](0, 3);
				b.special2 = i;
			}
		}
		if (!target || target.health <= 0) return;
		Vector3 way = target.pos + (0, 0, target.height * 0.5) - pos;
		double far = way.Length();
		// only right next to you: a jump at your feet, not a shove across the room
		double near = min(1.25 - far / 128, 1);
		if (near > 0 && far > 0)
		{
			way *= near / far;
			target.vel.xy += way.xy * (6 + 1.5 * n);
			target.vel.z += (5 + n) * near;
		}
	}

	States
	{
	Death:
		TNT1 A 18 Blast;
		Stop;
	}
}

class GleanArc : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		RenderStyle "Add";
		Alpha 0.75;
		DeathSound "weapons/plasmax";
	}
	States
	{
	Spawn:
		PLSE A 4 Bright A_Scream;
		PLSE BCDE 4 Bright;
		Stop;
	}
}

// the big rocket's ring of smaller ones, for the eye only
class GleanBoom : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		DeathSound "weapons/rocklx";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		#### A 2 Bright
		{
			GleanArcade.Tint(self, "X");
			static const Sound pop[] = { "glean/burst1", "glean/burst2", "glean/burst3", "glean/burst4", "glean/burst5", "glean/burst6", "glean/burst7", "glean/burst8" };
			if (special2 % 2 == 0) A_StartSound(pop[min(special2 / 2, 7)], CHAN_BODY, CHANF_DEFAULT, 0.45);
			if (random[Boom](0, 2) == 0) A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 1.3);
			A_SetScale(frandom[Boom](0.7, 1.15));
			GleanArcade.Bits(pos, 5, 5, 6, 6, 20, 5, special2);
			if (special2 % 3 == 0) GleanArcade.Flare(pos, special2, 80, 8);
		}
		#### B 2 Bright;
		#### CDEFGHI 3 Bright;
		Stop;
	}
}

// Every arrow makes it bigger, and its spray hits harder, wider and further.
class GleanBFGBall : BFGBall
{
	Default
	{
		RenderStyle "Normal";
		Alpha 1;
	}

	int Arrows()
	{
		let mo = DoomPlayer(target);
		return mo ? mo.hopSpent : 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "O");
		A_SetScale(0.8 + 0.25 * Arrows());
		GleanLight.On(self, 130 + 15 * Arrows(), 4);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		let mo = DoomPlayer(target);
		if (mo && mo.hopArcadeLeft > 0) mo.hopArcadeLeft = max(mo.hopArcadeLeft, 12);		// until it lands
		if (!bMissile) return;
		// blocks circle around it
		int age = GetAge();
		for (int i = 0; i < 2; i++)
		{
			double way = age * 34 + i * 180, side = angle + 90, far = 16 * scale.x;
			GleanArcade.Bits(pos + (cos(side) * cos(way) * far, sin(side) * cos(way) * far, 4 + sin(way) * far), 2, 0.6, 0.8, 2, 18, 5, age / 2 + i * 3);
		}
	}

	void Burst()
	{
		int n = Arrows();
		let mo = DoomPlayer(target);
		if (mo) mo.hopArcadeLeft = max(mo.hopArcadeLeft, 60 + 4 * n);
		A_QuakeEx(3 + n * 0.5, 3 + n * 0.5, 3 + n * 0.5, 24, 0, 1500, "", QF_SCALEDOWN);
		GleanArcade.Blast(pos, 2.4 + 0.3 * n, 50 + 10 * n);
		for (int i = 0; i < 3; i++)
		{
			let r = ArcadeRing(GleanArcade.Show("ArcadeRing", pos, 2 + i * 1.3));
			if (r) r.wait = 3 + i * 4;
		}
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 3 + 0.4 * n);
		GleanArcade.Chevrons(pos, 0, -10, 8 * n, 26, 180, 26, 16);
	}

	void Spray()
	{
		let mo = DoomPlayer(target);
		if (mo) mo.hopNeonTic = Level.maptime;
		A_BFGSpray("ArcadeSpray", 40 + 4 * Arrows(), 15 + int(1.5 * Arrows()), 90 + 12 * Arrows(), 1024 + 128 * Arrows());
	}

	States
	{
	Spawn:
		#### ABCDEF 2 Bright;
		Loop;
	Death:
		TNT1 A 16 Bright Burst;
		TNT1 A 32 Bright Spray;
		Stop;
	}
}

// what the BFG's spray looks like on each of them
class ArcadeSpray : BFGExtra
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "S");
	}
	Default { RenderStyle "Normal"; Alpha 1; +FORCEXYBILLBOARD }
	States { Spawn: #### ABCDEFG 2 Bright; Stop; }
}
