/*
** weaponssg.zs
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
// Super Shotgun
//
// --------------------------------------------------------------------------

class SuperShotgun : DoomWeapon
{
	Default
	{
		Weapon.SelectionOrder 400;
		Weapon.AmmoUse 2;
		Weapon.AmmoGive 8;
		Weapon.AmmoType "Shell";
		Inventory.PickupMessage "$GOTSHOTGUN2";
		Obituary "$OB_MPSSHOTGUN";
		Tag "$TAG_SUPERSHOTGUN";
	}
	States
	{
	Ready:
		SHT2 A 1 A_WeaponReady;
		Loop;
	Deselect:
		SHT2 A 1 A_Lower;
		Loop;
	Select:
		SHT2 A 1 A_Raise;
		Loop;
	Fire:
		SHT2 A 3;
		SHT2 A 7 A_FireShotgun2;
		SHT2 B 7;
		SHT2 C 7 A_CheckReload;
		SHT2 D 7 A_OpenShotgun2;
		SHT2 E 7;
		SHT2 F 7 A_LoadShotgun2;
		SHT2 G 6;
		SHT2 H 6 A_CloseShotgun2;
		SHT2 A 5 A_ReFire;
		Goto Ready;
	Ult:
		SHT2 A 1;
		Goto Fire+1;
	Alt:
		SHT2 A 3;
		SHT2 A 7 A_AltBounce;
		SHT2 B 7;
		SHT2 C 7;
		SHT2 D 7 A_OpenShotgun2;
		SHT2 E 7;
		SHT2 F 7 A_LoadShotgun2;
		SHT2 G 6;
		SHT2 H 6 A_CloseShotgun2;
		SHT2 A 5 A_ReFire;
		Goto Ready;
	// unused states
		SHT2 B 7;
		SHT2 A 3;
		Goto Deselect;
	Flash:
		SHT2 I 4 Bright A_Light1;
		SHT2 J 3 Bright A_Light2;
		Goto LightDone;
	Spawn:
		SGN2 A -1;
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
	action void A_FireShotgun2()
	{
		if (player == null)
		{
			return;
		}

		A_StartSound ("weapons/sshotf", CHAN_WEAPON);
		Weapon weap = player.ReadyWeapon;
		if (weap != null && invoker == weap && stateinfo != null && stateinfo.mStateType == STATE_Psprite)
		{
			if (!weap.DepleteAmmo (weap.bAltFire, true))
				return;

			player.SetPsprite(PSP_FLASH, weap.FindState('Flash'), true);
		}
		player.mo.PlayAttacking2 ();

		double pitch = BulletSlope ();

		let mo = DoomPlayer(self);
		int arrows = mo ? mo.TakeCharge() : 0;
		if (arrows > 0) mo.hopNeonTic = Level.maptime;
		for (int i = 0 ; i < 20 + 10 * arrows ; i++)		// and a wide wall, for everyone
		{
			int damage = int(5 * random[FireSG2](1, 3) * (1. + 0.55 * arrows));
			double ang = angle + Random2[FireSG2]() * (11.25 / 256);

			// Doom adjusts the bullet slope by shifting a random number [-255,255]
			// left 5 places. At 2048 units away, this means the vertical position
			// of the shot can deviate as much as 255 units from nominal. So using
			// some simple trigonometry, that means the vertical angle of the shot
			// can deviate by as many as ~7.097 degrees.

			FTranslatedLineTarget t;
			double slope = pitch + Random2[FireSG2]() * (7.097 / 256);
			LineAttack (ang, PLAYERMISSILERANGE, slope, damage, 'Hitscan', arrows > 0 ? "ArcadeBulletPuff" : "BulletPuff", 0, t);
			if (arrows > 0 && i % 2) mo.UltTrace(ang, slope, i / 2, 4.4, false);
			if (arrows > 0 && t.linetarget && Distance2D(t.linetarget) < 400) mo.ChargeHit(t.linetarget);
		}
		if (arrows > 0)
		{
			mo.ChargeShove(5 + 2.5 * arrows, 0.5 * arrows);
			// and it kicks you the other way
			mo.Kick(6 + 2.7 * arrows, 2 + 0.6 * arrows, arrows);
		}
	}


	action void A_OpenShotgun2()
	{
		A_StartSound("weapons/sshoto", CHAN_WEAPON);
	}

	action void A_LoadShotgun2()
	{
		A_StartSound("weapons/sshotl", CHAN_WEAPON);
	}

	action void A_CloseShotgun2()
	{
		A_StartSound("weapons/sshotc", CHAN_WEAPON);
		A_Refire();
	}
}
