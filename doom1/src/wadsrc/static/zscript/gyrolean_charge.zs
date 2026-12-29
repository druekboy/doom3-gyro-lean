// Gyro Lean: spending the chain. Fire and alt fire together, in two ways:
//  - power: one shot, right away, that is bigger the more arrows go into it
//  - time: the arrows burn down one by one, a second each, and while they do fire is something else. The clock runs
//    whether you shoot or not. A new arrow adds half a second.
extend class DoomPlayer
{
	int hopAsk;						// the button was pressed, for a few tics
	int hopSpent, hopSpentTic;		// arrows in the last charged shot
	int hopCharge;					// waiting for the shot to leave the gun
	int hopUlt;						// tics left of a timed one
	Weapon hopUltGun;
	const ULT_ARROW = 35;
	const ULT_MORE = 17;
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
	bool UltOn()
	{
		return hopUlt > 0 && hopUltGun && player.ReadyWeapon == hopUltGun;
	}

	// the clock stands still while all you can do is wait for the gun
	bool UltWaits()
	{
		if (!UltOn()) return false;
		if (hopBeam > 0 && hopBeam <= BEAM_CHARGE) return true;
		if ((hopMount != 0 && hopMount != MOUNT_UP) || hopSlam > 0) return true;
		let psp = player.FindPSprite(PSP_WEAPON);
		State raise = hopUltGun.FindState("Select");
		return psp && psp.CurState && raise && psp.CurState.InStateSequence(raise);
	}

	void UltThink()
	{
		if (hopUlt <= 0 || UltWaits()) return;
		if (--hopUlt == 0) A_StartSound("glean/ultend", CHAN_AUTO, CHANF_DEFAULT, 0.7);
		int left = (hopUlt + ULT_ARROW - 1) / ULT_ARROW;
		if (left < hopChain && left > 0) A_StartSound("glean/ulttick", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 0.7 + 0.08 * left);
		hopChain = left;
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
		if (!w || player.PendingWeapon != WP_NOCHANGE || hopCharge > 0 || hopBeam > 0 || UltOn()) return;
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
		hopSpent = n;
		hopSpentTic = Level.maptime;
		if (kind == ULT_Time)
		{
			hopUlt = ULT_ARROW * n;
			hopUltGun = w;
			if (w is "Fist") SlamStart();
		}
		else
		{
			hopChain = 0;		// their speed stays
			hopGun = w;
			hopCharge = n;
		}
		player.refire = 0;
		w.bAltFire = false;
		PlayAttacking();
		State ult = w.FindState("Ult");
		player.SetPsprite(PSP_WEAPON, ult ? ult : w.GetAtkState(false));
		player.BonusCount = max(player.BonusCount, 2 * n);
		A_StartSound("glean/spend", CHAN_AUTO, CHANF_DEFAULT, 0.4 + 0.1 * n, ATTN_NORM, 0.9 + 0.1 * n);
	}

	override void PlayerThink()
	{
		ClockFix();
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
			UltThink();
		}
		else
		{
			hopAsk = hopCharge = hopUlt = hopMeleeAsk = hopFireAsk = 0;
			// without slide hopping the fists still want to know
			hopFireOld = !!(player.cmd.buttons & BT_ATTACK);
			hopAltOld = !!(player.cmd.buttons & BT_ALTATTACK);
		}
		if (hopBeam > 0) player.cmd.buttons &= ~(BT_JUMP | BT_CROUCH);
		MountButtons();
		if (UltOn()) hopGlow = 110 + min(hopUlt, 45) * 3;		// dies down in its last second
		else if (hopCharge > 0) hopGlow = 255 * hopSpent / 6;
		else hopGlow = max(0, hopGlow - 24);
		SwapGun();
		KickLock();
		Super.PlayerThink();
		KickUnlock();
		FireBufferDone();
		MeleeThink();
		BeamThink();
		SpinThink();
		MountThink();
		SlamThink();
		FistThink();
		ThruThink();
		TorchThink();
		ChainRattle();
		TrailThink();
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

	void Blast()
	{
		int n = Arrows();
		double reach = 128 * (1 + 0.25 * n);		// up to two and a half times as wide
		A_SetScale(1 + 0.25 * n);
		A_Explode(128, int(reach), 0, false, int(reach * 0.35));
		for (int i = 0; i < 2 * n; i++)
		{
			double way = i * 137.5 + random[Boom](0, 40);
			let b = Spawn("GleanBoom", Vec3Offset(cos(way) * reach * frandom[Boom](0.3, 0.75), sin(way) * reach * frandom[Boom](0.3, 0.75), frandom[Boom](-8, 48)), ALLOW_REPLACE);
			if (b && target && b.Distance2D(target) < 150) b.Destroy();		// not in your face
			else if (b) b.tics = 1 + i * 2 / 3 + random[Boom](0, 3);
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
		MISL B 8 Bright Blast;
		MISL C 6 Bright;
		MISL D 4 Bright;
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
		MISL B 6 Bright { if (random[Boom](0, 2) == 0) A_StartSound("weapons/rocklx", CHAN_BODY, CHANF_DEFAULT, 0.4, ATTN_NORM, 1.3); }
		MISL C 5 Bright;
		MISL D 4 Bright;
		Stop;
	}
}

// Every arrow makes it bigger, and its spray hits harder, wider and further.
class GleanBFGBall : BFGBall
{
	int Arrows()
	{
		let mo = DoomPlayer(target);
		return mo ? mo.hopSpent : 1;
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_SetScale(1 + 0.2 * Arrows());
	}

	States
	{
	Death:
		BFE1 AB 8 Bright;
		BFE1 C 8 Bright A_BFGSpray("BFGExtra", 40 + 4 * Arrows(), 15 + int(1.5 * Arrows()), 90 + 12 * Arrows(), 1024 + 128 * Arrows());
		BFE1 DEF 8 Bright;
		Stop;
	}
}
