/*
** weaponpistol.zs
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
// Pistol
//
// --------------------------------------------------------------------------

class Pistol : DoomWeapon
{
	Default
	{
		Weapon.SelectionOrder 1900;
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 20;
		Weapon.AmmoType "Clip";
		Obituary "$OB_MPPISTOL";
		+WEAPON.WIMPY_WEAPON
		Inventory.Pickupmessage "$PICKUP_PISTOL_DROPPED";
		Tag "$TAG_PISTOL";
	}
	States
	{
	Ready:
		PISG A 1 A_WeaponReady;
		Loop;
	Deselect:
		PISG A 1 A_Lower;
		Loop;
	Select:
		PISG A 1 A_Raise;
		Loop;
	Fire:
		PISG A 0 A_BigCheck;
		PISG A 4;
		PISG B 6 A_FirePistol;
		PISG C 4;
		PISG B 5 A_ReFire;
		Goto Ready;
	Alt:
		PISG A 3 A_PinLoad;
		PISG A 1 A_WeaponOffset(0, 5, WOF_ADD);
		PISG A 1 A_WeaponOffset(0, 5, WOF_ADD);
		PISG B 2 A_PinShoot;
		PISG C 4;
		PISG C 1 A_WeaponOffset(0, 32);
		PISG B 4;
		Goto Ready;
	Big:
		PISG A 1;
		PISG B 3 A_BigShot;
		PISG CCCCCCCC 1 A_BigSettle;
		PISG BBBBBB 1 A_BigSettle;
		PISG AAAA 1 A_BigSettle;
	BigWait:
		PISG A 1 A_BigWait;
		Loop;
	Flash:
		PISF A 7 Bright A_Light1;
		Goto LightDone;
		PISF A 7 Bright A_Light1;
		Goto LightDone;
 	Spawn:
		PIST A -1;
		Stop;
	}
}

//===========================================================================
//
// Code (must be attached to StateProvider)
//
//===========================================================================

extend class StateProvider
{
	//===========================================================================
	// This is also used by the shotgun and chaingun
	//===========================================================================

	protected action void GunShot(bool accurate, Class<Actor> pufftype, double pitch, int arrows = 0, double spread = 1., double harder = 1., double aside = 0)
	{
		int damage = int(5 * random[GunShot](1, 3) * harder);
		double ang = angle + aside;

		if (!accurate)
		{
			ang += Random2[GunShot]() * (5.625 / 256) * spread;

			if (GetCVar ("vertspread") && !sv_novertspread)
			{
				pitch += Random2[GunShot]() * (3.549 / 256);
			}
		}

		FTranslatedLineTarget t;
		if (arrows > 0) pufftype = "ArcadeBulletPuff";
		let still = DoomPlayer(self);
		if (still && still.StillPellet(ang, pitch, damage, arrows, pufftype)) return;		// (it hangs there: gyrolean_still.zs)
		LineAttack(ang, PLAYERMISSILERANGE, pitch, damage, 'Hitscan', pufftype, 0, t);
		if (arrows > 0)
		{
			let mo = DoomPlayer(self);
			mo.ChargeHit(t.linetarget);
			if (mo.hopBigShot++ % 2) mo.UltTrace(ang, pitch, mo.hopBigShot / 2, 4.4, false);
		}
	}

	//===========================================================================
	action void A_FirePistol()
	{
		bool accurate;

		if (player != null)
		{
			Weapon weap = player.ReadyWeapon;
			if (weap != null && invoker == weap && stateinfo != null && stateinfo.mStateType == STATE_Psprite)
			{
				if (!weap.DepleteAmmo (weap.bAltFire, true))
					return;

				player.SetPsprite(PSP_FLASH, weap.FindState('Flash'), true);
			}
			player.mo.PlayAttacking2 ();

			accurate = !player.refire;
		}
		else
		{
			accurate = true;
		}

		A_StartSound ("weapons/pistol", CHAN_WEAPON);
		GunShot (accurate, "BulletPuff", BulletSlope ());
	}
}
