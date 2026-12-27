/*
** doomplayer.zs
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

//===========================================================================
//
// Player
//
//===========================================================================
class DoomPlayer : PlayerPawn
{
	// Gyro Lean: slide hopping in the style of Krunker.
	// On foot you are slow. Jump, crouch right before you land, and jump again right as you touch down:
	//  - crouch pressed just before the landing turns it into a slide with a burst of speed. Holding crouch
	//    all the way gives next to nothing.
	//  - the closer the jump is to the landing, the more speed it keeps. After a quarter second the slide slows down.
	//  - both on time is a perfect hop. Only those get past the top speed.
	//  - during a slide (landing in it too) you go where you point, at full speed. With glean_slide_limit only
	//    for turns of up to 90 degrees; more than that costs speed, and straight back stops you.
	//  - letting go of crouch before the jump makes it high and long, jumping out of the crouch keeps it low and quick.
	const HOP_NOW = 25. / 3;			// Doom's walking speed, units per tic
	const HOP_JUMP = 7.;
	const HOP_GAIN = 0.35;				// of what is missing to the top speed
	int hopTiming, hopChain, hopTic, hopAir, hopGround, hopSlide, hopJumpAge, hopSlideAge, hopOld, hopLetGo;
	bool hopLanded, hopSliding;
	double hopFloor, hopDuck, hopGravity;
	// The chain: perfect hops, dodges and baited monsters add to it, kills give it time
	int hopKeep;						// tics that nothing breaks it
	int hopFed, hopDodged;				// when the last kill and the last dodge were

	native static Vector2 LeanBody(Actor mo);	// how far the body is over while leaning

	// Breaking it off lets the arrows go one after the other, faster and faster. A new one in time saves the rest.
	const HOP_HISS = 5607;				// the sound channel of that
	int hopFade, hopFadeOf;				// tics until the next one goes, and how many it had; 0 = holding
	int hopFadeStep, hopFadeFrom, hopPopTic;

	static double HopNote(int arrow)
	{
		static const double notes[] = { 1., 1.189, 1.335, 1.498, 1.782 };
		return notes[clamp(arrow, 1, 5) - 1];
	}

	void ChainAdd(int arrows = 1)
	{
		static const Name kind[] = { "punch", "riff", "arcade", "anvil" };
		int before = hopChain;
		ChainHold();
		hopChain += arrows;
		hopTic = Level.maptime;		// for the arrows on the screen
		bool pop = hopChain >= 6 && before < 6;
		if (pop) hopPopTic = Level.maptime;
		int set = CVar.FindCVar('glean_arrow_sound').GetInt();
		double loud = pop ? 1. : 0.7;
		if (set >= 0 && set < 4) A_StartSound(pop ? "glean/" .. kind[set] .. "pop" : "glean/" .. kind[set] .. clamp(hopChain, 1, 5), CHAN_AUTO, CHANF_DEFAULT, loud);
		else
		{
			A_StartSound(pop ? "glean/doompop" : "glean/doomhit", CHAN_AUTO, CHANF_DEFAULT, loud, ATTN_NORM, pop ? 1.15 : 1.35);
			A_StartSound(pop ? "glean/spend" : "glean/perfect", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, pop ? 1.2 : 0.95 * HopNote(hopChain));
		}
	}

	void ChainHold()
	{
		if (hopFadeOf > 0) A_StopSound(HOP_HISS);
		hopFade = hopFadeOf = 0;
	}

	void ChainBreak()
	{
		if (hopKeep > 0 || hopChain <= 0 || hopFadeOf > 0) return;
		hopChain = hopFadeFrom = min(hopChain, 6);
		hopFadeStep = 0;
		hopFade = hopFadeOf = 16;
		ChainHiss();
	}

	void ChainHiss()
	{
		static const Sound kind[] = { "glean/turbo", "glean/winddown", "glean/doomlost" };
		A_StartSound(kind[clamp(CVar.FindCVar('glean_lost_sound').GetInt(), 0, 2)], HOP_HISS, CHANF_DEFAULT, 0.4 + 0.1 * min(hopChain, 6));
	}

	void ChainFade()
	{
		static const int wait[] = { 16, 9, 7, 5, 4, 3 };
		static const Sound kind[] = { "glean/turbotick", "glean/windtick", "glean/doomtick" };
		if (hopFadeOf <= 0 || --hopFade > 0) return;
		hopChain--;
		hopFadeStep++;
		int set = clamp(CVar.FindCVar('glean_lost_sound').GetInt(), 0, 2);
		A_StartSound(kind[set], CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, (set == 2 ? 1.5 : 1.2) - 0.08 * hopFadeStep);
		hopFade = hopFadeOf = hopChain > 0 ? wait[min(hopFadeStep, 5)] : 0;
	}

	// all of them, at once
	void ChainDrop()
	{
		if (hopChain > 0) ChainHiss();
		hopChain = hopKeep = hopFade = hopFadeOf = 0;
	}

	// a shot you dodged started a fight between two of them
	void ChainBait()
	{
		if (health <= 0 || !HopOn()) return;
		ChainAdd(2);
		hopKeep = max(hopKeep, 88);
	}

	void ChainKill()
	{
		hopFed = Level.maptime;
		if (hopChain <= 0) return;
		ChainHold();
		hopKeep = max(hopKeep, 70);
	}

	// Something that would have hit you flies past because you lean: that is worth an arrow.
	void CheckDodge(Array<Actor> shots, Array<Actor> dodged)
	{
		if (health <= 0 || !HopOn()) return;
		Vector2 lean = LeanBody(self);
		if (lean.Length() < 8) return;
		for (int i = 0; i < shots.Size(); i++)
		{
			let m = shots[i];
			if (!m || !m.bMissile || !m.target || m.target == self || !m.target.bIsMonster) continue;
			Vector2 way = m.vel.xy - vel.xy;
			double speed = way.Length();
			if (speed < 1) continue;
			way /= speed;
			Vector2 upright = Vec2To(m), body = upright - lean;
			double along = body dot way;
			if (along <= 0 || along > speed) continue;		// it goes past right now
			double reach = radius + m.radius;
			if (abs(upright.x * way.y - upright.y * way.x) > reach + 8) continue;	// would have missed anyway
			if (abs(body.x * way.y - body.y * way.x) > reach + 24) continue;
			if (m.pos.z > pos.z + height + 8 || m.pos.z + m.height < pos.z - 8) continue;
			dodged.Push(m);
			if (Level.maptime - hopDodged < 12) continue;		// a volley counts once
			hopDodged = Level.maptime;
			ChainAdd();
			hopKeep = max(hopKeep, 88);
			m.A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 1.7);
		}
	}


	static double HopTurn(double from, double to, double most)
	{
		return from + clamp(deltaangle(from, to), -most, most);
	}

	// The stick sets the way outright. Barely pushed (or springing back) it doesn't; then the
	// slide turns along with the view.
	static double SlideTurn(double heading, double toward, double push, double turned)
	{
		return push >= 0.3 ? toward : heading + turned;
	}

	// What a turn leaves of the speed: 90 degrees all of it, 135 two thirds, 180 nothing.
	static double SlideKeep(double from, double to)
	{
		if (!CVar.FindCVar('glean_slide_limit').GetBool()) return 1.;
		double past = (abs(deltaangle(from, to)) - 90) / 90;
		return past > 0 ? 1. - min(past, 1.) ** 1.5 : 1.;
	}

	override void DeathThink()
	{
		bNoFriction = false;
		Gravity = Default.Gravity;
		hopSliding = false;
		hopChain = hopKeep = 0;
		ChainHold();
		Super.DeathThink();
	}

	bool HopOn()
	{
		return CVar.FindCVar('glean_slidehop').GetBool() && !(bNoGravity || bFly || waterlevel >= 2 || Alternative || (player.cheats & (CF_NOCLIP2 | CF_FROZEN | CF_TOTALLYFROZEN)));
	}

	// unlike the original, jump and crouch may be held together
	override void CheckCrouch(bool totallyfrozen)
	{
		if (!HopOn() || player.health <= 0)
		{
			Super.CheckCrouch(totallyfrozen);
			return;
		}
		player.crouching = 0;
		if (!totallyfrozen)
		{
			if (player.cmd.buttons & BT_CROUCH)
			{
				if (player.crouchfactor > 0.5) CrouchMove(-1);
			}
			else if (player.crouchfactor < 1 && pos.z + (player.onground ? Height : Height * 45 / 56) < ceilingz) CrouchMove(1);
		}
		player.crouchoffset = -ViewHeight * (1 - player.crouchfactor);
	}

	override void CheckJump()
	{
		if (!HopOn()) Super.CheckJump();
	}

	override void MovePlayer()
	{
		if (!HopOn())
		{
			bNoFriction = false;
			Gravity = Default.Gravity;
			MaxStepHeight = Default.MaxStepHeight;
			hopSliding = false;
			hopChain = 0;
			ChainHold();
			Super.MovePlayer();
			return;
		}
		if (hopKeep > 0) hopKeep--;
		ChainFade();
		UserCmd cmd = player.cmd;
		Angle += cmd.yaw * (360. / 65536.);
		player.onground = (pos.z <= floorz) || bOnMobj || bMBFBouncer;

		double walk = HOP_NOW * CVar.FindCVar('glean_move_walk').GetFloat();
		double most = HOP_NOW * CVar.FindCVar('glean_move_perfect').GetFloat();
		double top = max(walk, HOP_NOW * CVar.FindCVar('glean_move_top').GetFloat());
		// where the stick wants to go, 0-1
		Vector2 wish = AngleToVector(Angle, cmd.forwardmove / 6400.) + AngleToVector(Angle - 90, cmd.sidemove / 6144.);
		double push = wish.Length();
		if (push > 1) { wish /= push; push = 1; }

		bool jumpNow = (cmd.buttons & BT_JUMP) && !(hopOld & BT_JUMP);
		bool slideHeld = !!(cmd.buttons & BT_CROUCH);
		hopJumpAge = jumpNow ? 0 : min(hopJumpAge + 1, 99);
		hopSlideAge = slideHeld && !(hopOld & BT_CROUCH) ? 0 : min(hopSlideAge + 1, 99);
		if (hopOld == 0 && hopGround == 0 && hopAir == 0) hopJumpAge = max(hopJumpAge, jumpNow ? 0 : 99);
		hopOld = cmd.buttons & (BT_JUMP | BT_CROUCH);

		double speed = Vel.xy.Length();
		double heading = speed > 0.1 ? VectorAngle(Vel.x, Vel.y) : Angle;
		double toward = push > 0.1 ? VectorAngle(wish.x, wish.y) : Angle;

		if (player.onground)
		{
			if (hopAir > 0)
			{
				hopLanded = hopAir >= 4;		// steps and stairs are not landings
				hopGround = 0;
			}
			hopAir = 0;
			hopGround = min(hopGround + 1, 99);
			hopFloor = pos.z;
			if (!hopSliding && hopGround > 5) ChainBreak();		// back on foot
			Gravity = Default.Gravity;

			// acid: no slide, no chain, no speed (unless you wear the suit)
			if (CurSector.damageamount > 0 && pos.z <= CurSector.floorplane.ZAtPoint(pos.xy) && !FindInventory("PowerIronFeet", true))
			{
				hopSliding = hopLanded = false;
				ChainDrop();
				if (speed > walk)
				{
					Vel.xy *= walk / speed;
					speed = walk;
				}
			}

			if (!hopSliding && hopLanded && slideHeld && hopGround <= 4 && speed > walk * 0.5)
			{
				// 2: crouch came just before the landing, 1: a bit early or late, 0: simply held down
				hopTiming = hopGround > 1 ? 1 : hopSlideAge <= 6 ? 2 : hopSlideAge <= 12 ? 1 : 0;
				if (hopTiming > 0) speed += max(0., top - speed) * (hopTiming == 2 ? HOP_GAIN : 0.2);
				else speed += (HOP_NOW * 0.75 - speed) * 0.2;		// settles below Doom's normal walk
				double before = heading;
				heading = SlideTurn(heading, toward, push, 0);
				speed *= SlideKeep(before, heading);
				hopSliding = true;
				hopLanded = false;
				hopSlide = hopLetGo = 0;
				A_StartSound("glean/slide", CHAN_AUTO, CHANF_DEFAULT, 0.35);
			}

			if (hopSliding)
			{
				hopSlide++;
				hopLetGo = slideHeld ? 0 : hopLetGo + 1;
				if (hopSlide > 9) speed *= max(0.93, 0.99 - (hopSlide - 9) * 0.004);
				double before = heading;
				heading = SlideTurn(heading, toward, push, hopSlide > 1 ? cmd.yaw * (360. / 65536.) : 0);
				speed *= SlideKeep(before, heading);
				Vel.xy = AngleToVector(heading, speed);
				if (hopLetGo > 5 || hopSlide > 35 || speed < walk) hopSliding = false;
			}

			if (hopJumpAge <= 5 && (!hopSliding || hopSlide >= 2) && (hopSliding || !slideHeld || hopGround > 4))
			{
				double up = HOP_JUMP;
				if (!hopSliding)
				{
					if (speed > walk) Vel.xy *= max(walk / speed, 0.8);		// no slide: the speed goes
					ChainBreak();
				}
				else
				{
					// tics between touching down and pressing jump, either way
					int off = abs((hopGround - 1) - hopJumpAge);
					double keep = 1. - 0.015 * clamp(off - 3, 0, 10);
					if (hopTiming == 2 && off <= 3)
					{
						if (speed < most) speed = min(most, speed + HOP_NOW * 0.06);
						ChainAdd();
					}
					else
					{
						if (speed > top) speed = top + (speed - top) * 0.5;
						ChainBreak();
					}
					Vel.xy = AngleToVector(heading, speed * keep);
					up *= hopLetGo >= 2 ? 1.12 : 0.9;
				}
				// low gravity makes a hop slow; a softer push keeps it from going much higher
				hopGravity = clamp(CVar.FindCVar('glean_hop_gravity').GetFloat(), 0.2, 1.);
				Vel.z = up * hopGravity ** 0.35;
				Gravity = Default.Gravity * hopGravity;
				bOnMobj = false;
				player.onground = false;
				hopJumpAge = 99;
				hopSliding = hopLanded = false;
				hopAir = 1;
			}
			else if (!hopSliding && !(hopLanded && hopGround <= 3) && push > 0)
			{
				// Doom's own way of walking, only slower
				double friction, movefactor;
				[friction, movefactor] = GetFriction();
				double thrust = 25 * movefactor * walk / HOP_NOW * (player.crouchfactor < 0.75 ? 0.6 : 1.);
				Vel.xy += wish * thrust;
				player.Vel += wish * thrust;
			}
			bNoFriction = hopSliding || !player.onground || (hopLanded && hopGround <= 3);
		}
		else
		{
			hopAir++;
			if (pos.z < hopFloor) Gravity = Default.Gravity;		// jumped off something: fall normally
			hopSliding = false;
			bNoFriction = false;
			if (push > 0.1)
			{
				double off = abs(deltaangle(heading, toward));
				if (speed < walk) Vel.xy += wish * walk * 0.12;
				else if (off > 100) Vel.xy *= 0.93;						// pulling back brakes
				else Vel.xy = AngleToVector(HopTurn(heading, toward, 2.5), speed);
			}
			player.Vel *= 0.85;		// the gun calms down
		}
		// a jump doesn't get you up anything you couldn't step on before
		MaxStepHeight = player.onground ? Default.MaxStepHeight : clamp(Default.MaxStepHeight - max(0., pos.z - max(hopFloor, floorz)), 0., Default.MaxStepHeight);

		if (player.onground && push > 0 && !hopSliding) PlayRunning();
		else PlayIdle();
		if (player.cheats & CF_REVERTPLEASE)
		{
			player.cheats &= ~CF_REVERTPLEASE;
			player.camera = player.mo;
		}
	}

	Default
	{
		Speed 1;
		Health 100;
		Radius 16;
		Height 56;
		Mass 100;
		PainChance 255;
		Player.DisplayName "Marine";
		Player.CrouchSprite "PLYC";
		Player.StartItem "Pistol";
		Player.StartItem "Fist";
		Player.StartItem "Clip", 50;
		Player.WeaponSlot 1, "Fist", "Chainsaw";
		Player.WeaponSlot 2, "Pistol";
		Player.WeaponSlot 3, "Shotgun", "SuperShotgun";
		Player.WeaponSlot 4, "Chaingun";
		Player.WeaponSlot 5, "RocketLauncher";
		Player.WeaponSlot 6, "ID24Incinerator", "PlasmaRifle";
		Player.WeaponSlot 7, "ID24CalamityBlade", "BFG9000";

		Player.ColorRange 112, 127;
		Player.Colorset 0, "$TXT_COLOR_GREEN",		0x70, 0x7F,  0x72;
		Player.Colorset 1, "$TXT_COLOR_GRAY",		0x60, 0x6F,  0x62;
		Player.Colorset 2, "$TXT_COLOR_BROWN",		0x40, 0x4F,  0x42;
		Player.Colorset 3, "$TXT_COLOR_RED",		0x20, 0x2F,  0x22;
		// Doom Legacy additions
		Player.Colorset 4, "$TXT_COLOR_LIGHTGRAY",	0x58, 0x67,  0x5A;
		Player.Colorset 5, "$TXT_COLOR_LIGHTBROWN",	0x38, 0x47,  0x3A;
		Player.Colorset 6, "$TXT_COLOR_LIGHTRED",	0xB0, 0xBF,  0xB2;
		Player.Colorset 7, "$TXT_COLOR_LIGHTBLUE",	0xC0, 0xCF,  0xC2;
	}

	States
	{
	Spawn:
		PLAY A -1;
		Loop;
	See:
		PLAY ABCD 4;
		Loop;
	Missile:
		PLAY E 12;
		Goto Spawn;
	Melee:
		PLAY F 6 BRIGHT;
		Goto Missile;
	Pain:
		PLAY G 4;
		PLAY G 4 A_Pain;
		Goto Spawn;
	Death:
		PLAY H 0 A_PlayerSkinCheck("AltSkinDeath");
	Death1:
		PLAY H 10;
		PLAY I 10 A_PlayerScream;
		PLAY J 10 A_NoBlocking;
		PLAY KLM 10;
		PLAY N -1;
		Stop;
	XDeath:
		PLAY O 0 A_PlayerSkinCheck("AltSkinXDeath");
	XDeath1:
		PLAY O 5;
		PLAY P 5 A_XScream;
		PLAY Q 5 A_NoBlocking;
		PLAY RSTUV 5;
		PLAY W -1;
		Stop;
	AltSkinDeath:
		PLAY H 6;
		PLAY I 6 A_PlayerScream;
		PLAY JK 6;
		PLAY L 6 A_NoBlocking;
		PLAY MNO 6;
		PLAY P -1;
		Stop;
	AltSkinXDeath:
		PLAY Q 5 A_PlayerScream;
		PLAY R 0 A_NoBlocking;
		PLAY R 5 A_SkullPop;
		PLAY STUVWX 5;
		PLAY Y -1;
		Stop;
	}
}
