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
		PUNG A 1 A_WeaponReady;
		Loop;
	Deselect:
		PUNG A 1 A_Lower;
		Loop;
	Select:
		PUNG A 1 A_Raise;
		Loop;
	Fire:
		PUNG B 4 A_UltQuick;
		PUNG C 4 A_Punch;
		PUNG D 5 A_UltQuick;
		PUNG C 4 A_UltQuick;
		PUNG B 5 { A_UltQuick(); A_ReFire(); }
		Goto Ready;
	Alt:
		PUNG B 3;
		PUNG C 1 A_AltLunge;
		PUNG DDDDDDDDDDDD 1 A_AltLungeHit;
		PUNG C 9;		// missed: that takes a moment
		PUNG B 9;
		PUNG B 0 A_ReFire;
		Goto Ready;
	AltHit:
		PUNG D 5 A_UltQuick;
		PUNG C 4 A_UltQuick;
		PUNG B 4 A_UltQuick;
		PUNG B 0 A_ReFire;
		Goto Ready;
	}
}


//===========================================================================
//
// Code (must be attached to Actor)
//
//===========================================================================

extend class StateProvider
{
	action void A_UltQuick()
	{
		let mo = DoomPlayer(self);
		let gun = player ? player.FindPSprite(PSP_WEAPON) : null;
		if (mo && gun && mo.UltOn()) gun.tics = max(1, gun.tics * 2 / 3);
	}
}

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

		let mo = DoomPlayer(self);

		double ang = angle + Random2[Punch]() * (5.625 / 256);
		double range = MeleeRange + MELEEDELTA;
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
