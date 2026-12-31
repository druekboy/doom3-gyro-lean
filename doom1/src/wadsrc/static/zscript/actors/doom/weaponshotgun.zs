/*
** weaponshotgun.zs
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
// Shotgun
//
// --------------------------------------------------------------------------

class Shotgun : DoomWeapon
{
	Default
	{
		Weapon.SelectionOrder 1300;
		Weapon.AmmoUse 1;
		Weapon.AmmoGive 8;
		Weapon.AmmoType "Shell";
		Inventory.PickupMessage "$GOTSHOTGUN";
		Obituary "$OB_MPSHOTGUN";
		Tag "$TAG_SHOTGUN";
	}
	States
	{
	Ready:
		SHTG A 1 A_WeaponReady;
		Loop;
	Deselect:
		SHTG A 1 A_Lower;
		Loop;
	Select:
		SHTG A 1 A_Raise;
		Loop;
	Fire:
		SHTG A 3;
		SHTG A 7 A_FireShotgun;
		SHTG BC 5;
		SHTG D 4;
		SHTG CB 5;
		SHTG A 3;
		SHTG A 7 A_ReFire;
		Goto Ready;
	Ult:
		SHTG A 1;
		Goto Fire+1;
	Alt:
		SHTG A 3;
		SHTG A 9 A_AltBlast;
		SHTG BC 6;
		SHTG D 5;
		SHTG CB 6;
		SHTG A 10;
		SHTG A 0 A_ReFire;
		Goto Ready;
	Flash:
		SHTF A 4 Bright A_Light1;
		SHTF B 3 Bright A_Light2;
		Goto LightDone;
	Spawn:
		SHOT A -1;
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

	action void A_FireShotgun()
	{
		if (player == null)
		{
			return;
		}

		A_StartSound ("weapons/shotgf", CHAN_WEAPON);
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
		// every arrow is another load, and makes it wider: from two of them side by side to everybody in front of you. Three of five
		// go evenly over all of it, so that nobody in there is left out, the others stay in the middle
		int many = 7 + 10 * arrows, even = arrows > 0 ? many * 3 / 5 : 0;
		double wide = 30 + 12 * (clamp(arrows, 1, 6) - 1);
		for (int i = 0; i < many; i++)
		{
			double aside = 0, slope = pitch;
			if (i < even) aside = wide * ((i + 0.5) / even - 0.5);
			else if (arrows > 0) aside = frandom[GunShot](-0.5, 0.5) * frandom[GunShot](0.2, 1) * min(wide * 0.5, 30);
			if (abs(aside) > 5)
			{
				// (out there you can't aim up and down yourself)
				FTranslatedLineTarget t;
				double at = AimLineAttack(angle + aside, PLAYERMISSILERANGE, t, 24);
				if (t.linetarget) slope = at;
			}
			GunShot (false, "BulletPuff", slope, arrows, arrows > 0 ? 0.2 : 1., 1. + 0.5 * arrows, aside);
		}
		if (arrows > 0) for (int i = 0; i < 3 + 2 * arrows; i++)
		{
			double aside = wide * (i / (2. + 2 * arrows) - 0.5);
			GleanArcade.Chevrons(pos + (AngleToVector(angle + aside, 22), player.viewheight - 9), angle + aside, pitch, 1, 26, 0, 13, 9);
		}
		if (arrows > 0)
		{
			mo.hopHits.Clear();
			mo.Kick(5 + 2.5 * arrows, 2 + 0.5 * arrows, arrows);
			mo.hopQuickTic = Level.maptime;
		}
	}

}
