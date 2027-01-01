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
		GHND A 1 { A_SwordPic(0); A_WeaponReady(); }
		Loop;
	Deselect:
		GHND A 1 { A_SwordPic(0); A_Lower(); }
		Loop;
	Select:
		GHND A 1 { A_SwordPic(0); A_Raise(); }
		Loop;
	Fire:
		GHND B 4 { if (A_HasSword()) return A_SwordCut(); A_UltQuick(); return ResolveState(null); }
		GHND C 4 A_Punch;
		GHND D 5 A_UltQuick;
		GHND C 4 A_UltQuick;
		GHND B 5 { A_UltQuick(); A_ReFire(); }
		Goto Ready;
	Alt:
		GHND B 2 { if (A_HasSword()) return A_SwordAlt(); return ResolveState(null); }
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
	// (the knight's sword, gyrolean_sword.zs. B to E: from the right to the left, F to I: back, J to M: down, N: ahead, O, P: whole again)
	SwCut1:
		KSWA B 2 { A_SwordPic(1); A_UltQuick(); }
		KSWA C 1 { A_SwordPic(2); A_SwordSweep(0); }
		KSWA D 1 { A_SwordPic(3); A_SwordSweep(1); }
		KSWA D 1 { A_SwordPic(3); A_SwordSweep(2); }
		KSWA E 3 { A_SwordPic(4); A_SwordOver(); }
		KSWA E 4 { A_SwordPic(4); A_UltQuick(); }
		KSWA E 0 A_ReFire;
		Goto Ready;
	SwCut2:
		KSWA F 2 { A_SwordPic(5); A_UltQuick(); }
		KSWA G 1 { A_SwordPic(6); A_SwordSweep(0); }
		KSWA H 1 { A_SwordPic(7); A_SwordSweep(1); }
		KSWA H 1 { A_SwordPic(7); A_SwordSweep(2); }
		KSWA I 3 { A_SwordPic(8); A_SwordOver(); }
		KSWA I 4 { A_SwordPic(8); A_UltQuick(); }
		KSWA I 0 A_ReFire;
		Goto Ready;
	SwCut3:
		KSWA J 5 { A_SwordPic(9); A_UltQuick(); }
		KSWA K 1 { A_SwordPic(10); A_SwordSweep(0); }
		KSWA L 2 { A_SwordPic(11); A_SwordSweep(1); A_SwordLands(); }
		KSWA M 4 { A_SwordPic(12); A_SwordSweep(2); A_SwordOver(); }
		KSWA M 6 { A_SwordPic(12); A_UltQuick(); }
		KSWA M 0 A_ReFire;
		Goto Ready;
	SwPull:
		KSWA N 1 { A_SwordPic(13); return A_SwordPull(); }
		Loop;
	SwSlam:
		KSWA J 1 { A_SwordPic(9); return A_SwordSlam(); }
		Loop;
	SwSlamHit:
		KSWA L 3 A_SwordPic(11);
		KSWA M 9 A_SwordPic(12);
		KSWA M 0 A_ReFire;
		Goto Ready;
	SwFinal:
		KSWA B 11 A_SwordPic(1);
		KSWA C 1 A_SwordPic(2);
		KSWA D 2 A_SwordPic(3);
		KSWA E 7 A_SwordPic(4);
		KSWA E 6 { A_SwordFinal(); A_SwordPic(4); }
		Goto Ready;
	SwWhole:			// (so that the engine knows it)
		KSWB ABCDEFGHIJKLMNOP 1;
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

	action bool A_HasSword()
	{
		let mo = DoomPlayer(self);
		return mo && mo.HasSword();
	}
	// which of its pictures, and which of the two swords
	action void A_SwordPic(int pic)
	{
		let mo = DoomPlayer(self);
		let gun = player ? player.FindPSprite(OverlayID()) : null;
		if (!mo || !gun || !mo.HasSword()) return;
		bool whole = mo.UltOn();
		if (pic == 0 && mo.hopWind > 0)
		{
			pic = 14;			// it is before you, and closes
			whole = mo.hopWind > mo.WindOver(mo.hopWindOf) - 3;
		}
		else if (pic == 0 && whole && Level.maptime - mo.hopWhole < 12) pic = 15;
		gun.sprite = GetSpriteIndex(whole ? 'KSWB' : 'KSWA');
		gun.frame = pic;
		mo.hopPicOf = int(gun.sprite);
		mo.hopPicBig = whole;
	}
	action State A_SwordCut()
	{
		let mo = DoomPlayer(self);
		if (!mo) return ResolveState(null);
		mo.SwordBegin(mo.hopCutNext + 1);
		static const StateLabel cuts[] = { "SwCut1", "SwCut2", "SwCut3" };
		return ResolveState(cuts[clamp(mo.hopCut - 1, 0, 2)]);
	}
	action void A_SwordSweep(int part) { let mo = DoomPlayer(self); if (mo) mo.SwordSweep(part); }
	action void A_SwordLands() { let mo = DoomPlayer(self); if (mo) mo.SwordLands(); }
	action void A_SwordOver() { let mo = DoomPlayer(self); if (mo) mo.SwordOver(); }
	action void A_SwordFinal() { let mo = DoomPlayer(self); if (mo) mo.FinalOver(); }
	action State A_SwordAlt()
	{
		let mo = DoomPlayer(self);
		if (!mo) return ResolveState(null);
		if ((player.cmd.buttons & BT_CROUCH) && pos.z > floorz + 14 && !bOnMobj && waterlevel < 2 && !mo.StillHolds())
		{
			mo.hopDash = 10;
			mo.SlamStart();
			return ResolveState("SwSlam");
		}
		return mo.PullStart() ? ResolveState("SwPull") : ResolveState("Ready");
	}
	action State A_SwordSlam()
	{
		let mo = DoomPlayer(self);
		return mo && mo.hopSlam > 0 ? ResolveState(null) : ResolveState("SwSlamHit");
	}
	action State A_SwordPull()
	{
		let mo = DoomPlayer(self);
		if (!mo || !mo.PullThink()) return ResolveState(null);
		if (!mo.hopPullWho || mo.hopPullWho.health <= 0) return ResolveState("Ready");
		// you come with the blade first
		mo.hopCutNext = 1;
		return A_SwordCut();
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
