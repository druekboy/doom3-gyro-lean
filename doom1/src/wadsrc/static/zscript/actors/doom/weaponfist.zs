/*
** weaponfist.zs
**
**
**
**---------------------------------------------------------------------------
**
** Copyright 1993-1996 id Software
** Copyright 1999-2016 Marisa Heit
** Copyright 2006-2016 Christoph Oelckers
** Copyright 2017-2025 GZDoom Maintainers and Contributors
** Copyright 2025-2026 UZDoom Maintainers and Contributors
**
** SPDX-License-Identifier: GPL-3.0-or-later
**
**---------------------------------------------------------------------------
**
*/

// --------------------------------------------------------------------------
//
// Fist
//
// --------------------------------------------------------------------------

class Fist : Weapon
{
	Default
	{
		Weapon.SelectionOrder 3700;
		Weapon.Kickback 100;
		Obituary "$OB_MPFIST";
		Tag "$TAG_FIST";
		+WEAPON.WIMPY_WEAPON
		+WEAPON.MELEEWEAPON
		+WEAPON.NOAUTOSWITCHTO
	}
	States
	{
	Ready:
		GHND A 1 { if (A_SwordHand()) A_WeaponReady(WRF_NOFIRE); else A_WeaponReady(); }
		Loop;
	Deselect:
		GHND A 1 { A_SwordHand(); A_Lower(); }
		Loop;
	Select:
		GHND A 1 { A_SwordHand(); A_Raise(); }
		Loop;
	Fire:
		GHND B 4 { if (A_SwordHand()) return ResolveState("Ready"); A_UltQuick(); return ResolveState(null); }
		GHND C 4 A_Punch;
		GHND D 5 A_UltQuick;
		GHND C 4 A_UltQuick;
		GHND B 5 { A_UltQuick(); A_ReFire(); }
		Goto Ready;
	Alt:
		GHND B 2 { if (A_SwordHand()) return ResolveState("Ready"); return ResolveState(null); }
		GHND C 1 A_Dash;
		GHND DDDDDDDDDDDD 1 A_DashHit;
		GHND C 6;		// missed: that takes a moment
		GHND B 6;
		GHND B 0 A_ReFire;
		Goto Ready;
	AltHit:
		GHND D 5 A_UltQuick;
		GHND C 4 A_UltQuick;
		GHND B 4 A_UltQuick;
		GHND B 0 A_ReFire;
		Goto Ready;
	// (the knight's sword, gyrolean_sword.zs: it picks its pictures itself)
	SwPiece:
		TNT1 A -1;
		Stop;
	SwKnown:			// (so that the engine knows them)
		KSWC ABCDEFGHIJKLMNOPQRSTUVWXYZ 1;
		KSWD ABCDEFGHIJKLMNOPQRSTUVWXYZ 1;
		KSLC ABCDEFGHIJKLMNOPQRSTUVWXYZ 1;
		KSLD ABCDEFGHIJKLMNOPQRSTUVWXYZ 1;
		KSWE ABCD 1;
		KSLE ABCD 1;
		K1WC A 1;
		K1WD A 1;
		K2WC A 1;
		K2WD A 1;
		K3WC A 1;
		K3WD A 1;
		K4WC A 1;
		K4WD A 1;
		K5WC A 1;
		K5WD A 1;
		K6WC A 1;
		K6WD A 1;
		K1WE A 1;
		K2WE A 1;
		K3WE A 1;
		K4WE A 1;
		K5WE A 1;
		K6WE A 1;
		Stop;
	Hands:			// both over your head, see FistThink
		TNT1 A 1;
		Loop;
	HandB:
		GHND B -1;
		Stop;
	HandC:
		GHND C -1;
		Stop;
	HandD:
		GHND D -1;
		Stop;
	}
}

extend class StateProvider
{
	action void A_UltQuick()
	{
		let mo = DoomPlayer(self);
		let gun = player ? player.FindPSprite(PSP_WEAPON) : null;
		if (mo && gun && mo.UltOn()) gun.tics = max(1, gun.tics * 2 / 3);
	}

	// the sword is in it: then that is what you see
	action bool A_SwordHand()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.HasSword()) return false;
		mo.SwordShow();
		return true;
	}

	// a leap with a punch at the end of it
	action void A_Dash()
	{
		let mo = DoomPlayer(self);
		if (!mo) return;
		bool ult = mo.UltOn();
		mo.hopDash = ult ? mo.DASH_WAIT / 3 : mo.DASH_WAIT;
		double speed = vel.xy dot AngleToVector(angle);
		vel.xy = AngleToVector(angle, max(ult ? 24. : 16., speed + 3));
		vel.z = max(vel.z, 4.);
		mo.hopBoost = 12;
		mo.hopKeep = max(mo.hopKeep, 20);
		A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.1);
	}

	action State A_DashHit()
	{
		let mo = DoomPlayer(self);
		if (!mo) return ResolveState(null);
		FTranslatedLineTarget t;
		double range = MeleeRange + 24;
		double slope = AimLineAttack(angle, range, t, 0., ALF_CHECK3D);
		if (!t.linetarget) return ResolveState(null);
		if (mo.UltOn()) mo.PunchThrough(angle, range, slope, 1.5);
		else
		{
			int damage = random[Punch](8, 20) * 3;
			if (FindInventory("PowerStrength")) damage *= 10;
			LineAttack(angle, range, slope, damage, 'Melee', "BulletPuff", LAF_ISMELEEATTACK, t);
			A_StartSound("*fist", CHAN_WEAPON);
			mo.ChargeHit(t.linetarget);
			mo.ChargeShove(9, 3);
		}
		// with crouch held most of it goes on into the slide
		vel.xy *= player.cmd.buttons & BT_CROUCH ? 0.8 : 0.35;
		return ResolveState("AltHit");
	}
}


//===========================================================================
//
// Code (must be attached to Actor)
//
//===========================================================================

extend class Actor
{
	action void A_Punch()
	{
		FTranslatedLineTarget t;

		if (player != null)
		{
			Weapon weap = player.ReadyWeapon;
			if (weap != null && !weap.bDehAmmo && invoker == weap && stateinfo != null && stateinfo.mStateType == STATE_Psprite)
			{
				if (!weap.DepleteAmmo (weap.bAltFire))
					return;
			}
		}

		int damage = random[Punch](1, 10) << 1;

		if (FindInventory("PowerStrength"))
			damage *= 10;


		double ang = angle + Random2[Punch]() * (5.625 / 256);
		double range = MeleeRange + MELEEDELTA;
		let mo = DoomPlayer(self);
		if (mo && mo.UltOn())
		{
			mo.PunchThrough(angle, range + 24, AimLineAttack(angle, range + 24, null, 0., ALF_CHECK3D), 1.);
			return;
		}
		double pitch = AimLineAttack (ang, range, null, 0., ALF_CHECK3D);

		LineAttack (ang, range, pitch, damage, 'Melee', "BulletPuff", LAF_ISMELEEATTACK, t);

		// turn to face target
		if (t.linetarget)
		{
			A_StartSound ("*fist", CHAN_WEAPON);
			angle = t.angleFromSource;
		}
	}

}
