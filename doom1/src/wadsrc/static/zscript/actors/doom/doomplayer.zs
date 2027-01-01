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
	// On foot you are slow. Jump, press crouch right before you land, let go of it and jump again:
	//  - crouch pressed just before the landing turns it into a slide with a burst of speed. Holding crouch
	//    all the way gives next to nothing.
	//  - a jump shortly after letting go is a clean one and earns an arrow. The longer you slid the higher it goes, in
	//    three steps. While you hold the slide your arrows are safe, even when you have come to a stop, and a jump out
	//    of it without letting go is low and keeps them. Let go too early or too late after a long one and all are gone.
	//  - every arrow raises the top speed and lets a slide keep its speed for longer.
	//  - during a slide (landing in it too) you go where you point, at full speed. With glean_slide_limit only
	//    for turns of up to 90 degrees; more than that costs speed, and straight back stops you.
	const HOP_NOW = 25. / 3;			// Doom's walking speed, units per tic
	const HOP_JUMP = 7.;
	const OVER_MOST = 12.;				// past the arrows' speed, and no further
	int hopBoost;						// tics since something threw you, counting down
	const HOP_GAIN = 0.35;				// of what is missing to the top speed
	int hopCame;		// how many arrows the last hop brought
	int hopTiming, hopChain, hopTic, hopAir, hopGround, hopSlide, hopJumpAge, hopSlideAge, hopOld, hopLetGo;
	bool hopLanded, hopSliding;
	double hopFloor, hopDuck, hopGravity;
	// The chain: perfect hops, dodges and baited monsters add to it, kills give it time
	int hopKeep;						// tics that nothing breaks it
	int hopFed, hopDodged;				// when the last kill and the last dodge were

	native static clearscope void DrawBlade(double left, double top, double dx, double dy, double hue, double lit, double seen, bool ghost, double time, double fill, double wild, double turn);
	native static int LevelSong();
	native static Color, double GunSparks();
	native static clearscope int HiScore(int score);
	native static clearscope void DrawArcade(TextureID tex, double left, double top, double dx, double dy, int style, double cover, double time);
	native static clearscope void DrawEndless(double left, double top, double dx, double dy, double cover, double time);
	native static Vector2 LeanBody(Actor mo);	// how far the body is over while leaning

	// hopChain are the arrows you can spend. Spent ones stay as empty ones, that still hold your speed; new ones fill
	// them again. hopHeld are both together.
	// Breaking it off gives a moment, longer the more there are. Then they go one after the other, faster and faster.
	// A new one in time saves the rest.
	const HOP_MOST = 6;
	int hopHeld, hopGrewTic;
	int hopFade, hopFadeOf;				// tics until the next one goes, and how many it had; 0 = holding
	int hopFadeStep, hopFadeFrom, hopPopTic;
	int hopFallTic, hopFallAt;			// when the last one broke off, and which
	int hopDropTic, hopDropOf;			// when all of them did, and how many
	bool hopCalm;						// a held slide keeps them where they are for now
	int hopGrace, hopIdle;				// tics before the first one goes; tics on foot that a kill has covered
	int hopBleed;						// tics in which the speed that went with an arrow goes
	bool hopKick;						// a new one pushes
	bool hopOverEdge;					// slid off something, still holding on
	const SLIDE_LONG = 10;				// tics; up to here the jump is low and quick
	const SLIDE_MID = 19;				// and then a step every quarter of a second
	const SLIDE_FULL = 28;
	const SLIDE_OVER = 16;				// how long the highest one waits for you

	// How exact a hop has to be, by difficulty, in tics (35 a second): how early before the landing you may press slide,
	// how late after it, when a jump counts once slide is let go, from and to, and how long a jump waits for its turn
	enum EHopWindow { HOPW_Early, HOPW_Late, HOPW_From, HOPW_To, HOPW_Wait }
	static int HopWindow(int which)
	{
		static const int tics[] = {
			30, 8, 0, 12, 12,		// I'm too young to die
			16, 4, 0, 9, 8,			// Hey, not too rough
			9, 2, 1, 6, 6,			// Hurt me plenty
			6, 0, 2, 5, 5,			// Ultra-violence
			6, 0, 2, 5, 5 };		// Nightmare
		return tics[clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4) * 5 + which];
	}

	clearscope static int SlideLevel(int tics)
	{
		return tics <= SLIDE_LONG ? 0 : tics < SLIDE_MID ? 1 : tics < SLIDE_FULL ? 2 : 3;
	}

	// let go of a long slide and nothing came of it
	void ChainLose()
	{
		if (hopKeep > 0) ChainBreak();
		else ChainDrop();
	}

	double HopTop()
	{
		double least = CVar.FindCVar('glean_move_none').GetFloat(), most = CVar.FindCVar('glean_move_six').GetFloat();
		return HOP_NOW * max(CVar.FindCVar('glean_move_walk').GetFloat(), least + (most - least) * hopHeld / HOP_MOST);
	}

	void ChainAdd(int arrows = 1)
	{
		static const Sound step[] = { "glean/step1", "glean/step2", "glean/step3", "glean/step4", "glean/step5" };
		int before = hopChain;
		if (hopScene == SCENE_Back || hopScene == SCENE_Still) arrows *= 2;		// (so close to where it comes from)
		ChainHold();
		hopCame = 0;
		if (hopUlt > 0)
		{
			// time instead of arrows, and the speed still grows
			UltAdd(ULT_MORE * arrows);
			if (hopHeld < HOP_MOST)
			{
				hopHeld = min(max(hopHeld, hopChain) + 1, HOP_MOST);
				hopGrewTic = Level.maptime;
			}
			hopTic = Level.maptime;
			hopKick = true;
			A_StartSound(step[clamp(hopChain, 1, 5) - 1], CHAN_AUTO, CHANF_DEFAULT, 0.7);
			return;
		}
		hopChain = min(hopChain + arrows, HOP_MOST);
		hopCame = hopChain - before;
		if (hopChain > hopHeld)
		{
			hopHeld = hopChain;
			hopGrewTic = Level.maptime;
		}
		hopTic = Level.maptime;		// for the arrows on the screen
		hopKick = true;
		if (hopChain == HOP_MOST && before < HOP_MOST)
		{
			hopPopTic = Level.maptime;
			// the big sound comes when the last one snaps in, see SwayTick
		}
		A_StartSound(step[clamp(hopChain, 1, 5) - 1], CHAN_AUTO, CHANF_DEFAULT, 0.7);
	}

	void ChainHold()
	{
		hopFade = hopFadeOf = hopGrace = hopIdle = 0;
	}

	void ChainBreak()
	{
		if (hopHeld <= 0 || hopFadeOf > 0 || hopGrace > 0 || hopMount != 0) return;
		if (hopKeep > 0) hopIdle++;
		else hopGrace = max(18 + 9 * hopHeld - hopIdle, 9);		// 0.75 to 2 seconds
	}

	private void ChainFall()
	{
		hopFadeFrom = hopHeld;
		hopFadeStep = 0;
		hopFade = hopFadeOf = 26;
	}

	void ChainFade()
	{
		static const int wait[] = { 26, 21, 17, 15, 14, 12 };
		static const Sound fall[] = { "glean/fall1", "glean/fall2", "glean/fall3", "glean/fall4", "glean/fall5", "glean/fall6" };
		hopCalm = hopSliding && hopTiming == 2 && (hopOld & BT_CROUCH) || hopMount != 0;
		if (hopCalm) return;		// holding on
		if (hopGrace > 0 && hopKeep <= 0 && --hopGrace == 0) ChainFall();
		if (hopFadeOf <= 0 || --hopFade > 0) return;
		A_StartSound(fall[clamp(HOP_MOST - hopHeld, 0, 5)], CHAN_AUTO, CHANF_DEFAULT, 0.7);
		// the same tic for the ear, the eye and the speed
		hopHeld--;
		hopFallTic = Level.maptime + 1;		// what is drawn next
		hopFallAt = hopHeld;
		if (hopUlt <= 0) hopChain = min(hopChain, hopHeld);		// the empty ones go first
		hopFadeStep++;
		hopBleed = 10;
		hopFade = hopFadeOf = hopHeld > 0 ? wait[min(hopFadeStep, 5)] : 0;
	}

	// They tremble, without a sound: the time to save them is running
	clearscope bool ChainLoose() const
	{
		return health > 0 && !hopCalm && hopHeld > 0 && hopKeep <= 0 && (hopGrace > 0 && hopUlt <= 0 || hopFadeOf > 0 && !(hopUlt > 0 && hopChain >= hopHeld));
	}

	// All these times belong to the level they were set in. The next one starts at zero, and so does an autosave from
	// there: whatever would lie in the future never happened.
	void ClockFix()
	{
		int now = Level.maptime;
		if (hopTic > now) hopTic = -99;
		if (hopGrewTic > now) hopGrewTic = -99;
		if (hopPopTic > now) hopPopTic = 0;
		if (hopSpentTic > now) hopSpentTic = 0;
		if (hopLockTic > now + 1) hopLockTic = 0;
		if (hopAltTic > now) hopAltTic = 0;
		if (hopNoTic > now) hopNoTic = 0;
		if (hopTallyTic > now) hopTallyTic = 0;
		if (hopArcadeTic > now) hopArcadeTic = 0;
		if (hopFeedTic > now) hopFeedTic = 0;
		if (hopJackTic > now) hopJackTic = 0;
		if (hopFeastTic > now) hopFeastTic = 0;
		if (hopComboTic > now) hopComboTic = hopCombo = 0;
		if (hopScoreTic > now) hopScoreTic = 0;
		if (hopNeonTic > now) hopNeonTic = 0;
		if (hopFallTic > now) hopFallTic = 0;
		if (hopDropTic > now) hopDropTic = 0;
		if (hopParryTic > now) hopParryTic = 0;
		if (hopWindTic > now + 1) hopWindTic = 0;
		if (hopWardTic > now) hopWardTic = 0;
		if (hopPinTic > now) hopPinTic = 0;
		if (hopPinBackTic > now) hopPinBackTic = 0;
		if (hopPinMulti > now) hopPinMulti = 0;
		if (hopFed > now) hopFed = 0;
		if (hopDodged > now) hopDodged = 0;
		if (hopQuickTic > now) hopQuickTic = 0;
		if (hopSpinTic > now) hopSpinTic = 0;
		if (hopBeamTic > now) hopBeamTic = 0;
		if (hopWasTic > now) hopWasTic = 0;
	}

	// all of them, at once
	void ChainDrop()
	{
		if (hopHeld > 0)
		{
			A_StartSound("glean/shatter", CHAN_AUTO, CHANF_DEFAULT, 0.55 + 0.075 * hopHeld, ATTN_NORM, 1.24 - 0.04 * hopHeld);
			hopDropTic = Level.maptime + 1;
			hopDropOf = hopHeld;
		}
		hopChain = hopHeld = hopKeep = hopFade = hopFadeOf = hopGrace = hopIdle = 0;
	}

	// a shot you dodged started a fight between two of them
	void ChainBait()
	{
		if (health <= 0 || !HopOn()) return;
		ChainAdd(2);
		hopKeep = max(hopKeep, 88);
	}

	// As long as you do somebody harm nothing falls off, and what was about to stays. Then you have all the time again that you ever had
	void ChainHit()
	{
		if (hopHeld <= 0) return;
		ChainHold();
		hopKeep = max(hopKeep, 52);
	}

	void ChainKill()
	{
		hopFed = Level.maptime;
		if (hopHeld <= 0) return;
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
		CarveEnd();
		LeanThink();
		bNoFriction = false;
		Gravity = Default.Gravity;
		hopSliding = false;
		ChainDrop();
		BeamStop();
		SpinThink();
		hopKicking = 0;
		LegThink();
		HallDead();
		if (!hopArcade && hopTube <= 0 && (hopShine || hopTuneLoud > 0)) ArcadeOff();
		if (VisitHolds()) player.cmd.buttons &= ~BT_USE;
		else if (hopTurnTic > 0) player.cmd.buttons |= BT_USE;
		Super.DeathThink();
	}

	bool HopOn()
	{
		return !Plain() && CVar.FindCVar('glean_slidehop').GetBool() && !(bNoGravity || bFly || waterlevel >= 2 || Alternative || (player.cheats & (CF_NOCLIP2 | CF_FROZEN | CF_TOTALLYFROZEN)));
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
			ChainDrop();
			Super.MovePlayer();
			return;
		}
		if (hopKeep > 0) hopKeep--;
		ChainFade();
		UserCmd cmd = player.cmd;
		Angle += cmd.yaw * (360. / 65536.);
		player.onground = (pos.z <= floorz) || bOnMobj || bMBFBouncer;

		double walk = HOP_NOW * CVar.FindCVar('glean_move_walk').GetFloat() * (Spinning() ? 0.6 : 1.);		// the minigun weighs you down on foot
		double top = HopTop();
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

		// leaning into a curve (gyrolean_carve.zs): the way follows your eyes, in the air and in the slide after it
		bool wall = WallThink(cmd, wish, push, speed, walk, jumpNow);
		if (!wall && CarveThink(cmd, speed > walk * 0.95)) toward = Angle;

		if (hopKick && speed > walk * 0.9 && speed < top)
		{
			Vel.xy *= (speed + (top - speed) * 0.6) / speed;
			speed = Vel.xy.Length();
		}
		hopKick = false;
		if (hopBleed > 0 && --hopBleed >= 0 && speed > top)
		{
			Vel.xy *= max(top, speed - max(0.3, (speed - top) * 0.25)) / speed;
			speed = Vel.xy.Length();
		}

		// The arrows are the speed you hold. A blast or a dash may take you past it, and that wears off: slowly in a
		// slide or in the air, and every hop costs some.
		if (hopBoost > 0) hopBoost--;
		if (wall) speed = Vel.xy.Length();
		else if (speed > top && (hopSliding || !player.onground) && !SwGoesOn())
		{
			double now = top + min((speed - top) * (hopSliding ? 0.982 : 0.99), OVER_MOST);
			Vel.xy *= now / speed;
			speed = now;
		}

		if (wall) {}			// (gyrolean_wall.zs)
		else if (player.onground)
		{
			if (hopAir > 0)
			{
				hopLanded = hopAir >= 4;		// steps and stairs are not landings
				hopGround = 0;
				if (hopAir >= 8 && !slideHeld) FeetSay("aland", 0.45);
			}
			hopAir = 0;
			hopFlung = 0;
			hopCarved = false;
			hopGround = min(hopGround + 1, 99);
			hopFloor = pos.z;
			int late = HopWindow(HOPW_Late);
			if (!hopSliding && hopGround > max(5, late + 2)) ChainBreak();		// back on foot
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

			// thrown by a blast you don't need a landing to slide on it, only to crouch
			bool blown = hopBoost > 0 && !hopLanded && hopSlideAge <= 6;
			if (blown) hopKeep = max(hopKeep, 10);
			if (!hopSliding && slideHeld && (hopLanded && hopGround <= max(4, late + 1) && speed > walk * 0.5 || blown && speed > walk * 0.5))
			{
				// 2: crouch came just before the landing, 1: a bit early or late, 0: simply held down
				int early = HopWindow(HOPW_Early);
				hopTiming = blown ? 2 : hopGround > 1 + late ? 1 : hopSlideAge <= early || hopOverEdge ? 2 : hopSlideAge <= early * 2 ? 1 : 0;
				int slid = hopOverEdge ? hopSlide : 0;
				hopOverEdge = false;
				if (hopTiming > 0) speed += max(0., top - speed) * (hopTiming == 2 ? HOP_GAIN : 0.2);
				else speed += (HOP_NOW * 0.75 - speed) * 0.2;		// settles below Doom's normal walk
				double before = heading;
				heading = SlideTurn(heading, toward, push, 0);
				speed *= SlideKeep(before, heading);
				hopSliding = true;
				hopLanded = false;
				hopSlide = slid;
				hopLetGo = 0;
				if (hopTiming < 2) ChainBreak();
				if (!FeetSay("aslide", 0.45)) A_StartSound("glean/slide", CHAN_AUTO, CHANF_DEFAULT, 0.35);
				SlideTouch();
			}

			if (hopSliding)
			{
				hopSlide++;
				if (speed > walk * 1.2)
				{
					hopWas = Vel.xy;
					hopWasTic = Level.maptime;
				}
				hopLetGo = slideHeld ? 0 : hopLetGo + 1;
				bool good = hopTiming == 2;
				int hold = good ? SLIDE_FULL + SLIDE_OVER : 9 + 3 * hopHeld;		// a slide that will be a jump costs nothing
				if (good && hopSlide > hold + 20) speed *= 0.94;
				else if (hopSlide > hold && !(good && speed > top)) speed *= good ? 0.988 : max(0.93, 0.99 - (hopSlide - hold) * 0.004);
				int level = SlideLevel(hopSlide);
				if (good && slideHeld && level > 1 && level != SlideLevel(hopSlide - 1)) A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, level == 2 ? 1. : 1.5);
				double before = heading;
				heading = SlideTurn(heading, toward, push, hopSlide > 1 ? cmd.yaw * (360. / 65536.) : 0);
				if (hopCarve != 0) hopBent = clamp(hopBent + deltaangle(before, heading) * hopCarve, hopBent, max(hopBent, CARVE_FULL - 1));		// it counts, and it ends in the air
				speed *= SlideKeep(before, heading);
				Vel.xy = AngleToVector(heading, speed);
				if (hopLetGo > HopWindow(HOPW_To))
				{
					hopSliding = false;
					if (good && hopSlide - hopLetGo > SLIDE_LONG) ChainLose();
				}
				else if (!good && (hopSlide > 35 || speed < walk)) hopSliding = false;
			}

			if (hopJumpAge <= HopWindow(HOPW_Wait) && (!hopSliding || hopSlide >= 2) && (hopSliding || !slideHeld || hopGround > max(4, late + 1)))
			{
				double up = HOP_JUMP;
				if (!hopSliding)
				{
					if (speed > walk) Vel.xy *= max(walk / speed, 0.8);		// no slide: the speed goes
					ChainBreak();
				}
				else
				{
					static const double height[] = { 0.9, 1.12, 1.55, 2.1 };
					int level = SlideLevel(hopSlide - hopLetGo);
					bool good = hopTiming == 2;
					if (good && hopLetGo >= HopWindow(HOPW_From))
					{
						ChainAdd();
						top = HopTop();
						speed = speed > top ? top + (speed - top) * 0.85 : speed + (top - speed) * 0.6;
						hopKick = false;
						up *= height[level];
						if (level == 3) A_StartSound("weapons/rocklf", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 1.3);
					}
					else
					{
						up *= 0.9;
						if (good && slideHeld)		// still holding: low, and nothing is lost
						{
							if (hopHeld > 0 && hopFadeOf <= 0) A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 0.75);
						}
						else
						{
							if (good && level > 0) ChainLose();
							else ChainBreak();
							speed *= 1. - 0.015 * clamp(hopGround - 4, 0, 10);
						}
					}
					Vel.xy = AngleToVector(heading, speed);
				}
				if (hopSliding) HopSplash(speed);
				// low gravity makes a hop slow; a softer push keeps it from going much higher
				hopGravity = clamp(CVar.FindCVar('glean_hop_gravity').GetFloat(), 0.2, 1.);
				Vel.z = up * hopGravity ** 0.35;
				Gravity = Default.Gravity * hopGravity;
				bOnMobj = false;
				player.onground = false;
				hopJumpAge = 99;
				hopSliding = hopLanded = hopOverEdge = false;
				hopAir = 1;
				if (hopTic != Level.maptime) FeetSay("ajump", 0.5);			// (an arrow says it by itself)
			}
			else if (!hopSliding && !(hopLanded && hopGround <= max(3, late)) && push > 0)
			{
				// Doom's own way of walking, only slower
				double friction, movefactor;
				[friction, movefactor] = GetFriction();
				double thrust = 25 * movefactor * walk / HOP_NOW * (player.crouchfactor < 0.75 ? 0.6 : 1.);
				Vel.xy += wish * thrust;
				player.Vel += wish * thrust;
			}
			bNoFriction = hopSliding || !player.onground || (hopLanded && hopGround <= max(3, late));
		}
		else
		{
			hopAir++;
			if (hopSliding && hopTiming == 2 && slideHeld) hopOverEdge = true;
			if (!slideHeld) hopOverEdge = false;
			if (pos.z < hopFloor) Gravity = Default.Gravity;		// jumped off something: fall normally
			hopSliding = false;
			bNoFriction = false;
			if (hopFlung > 0) hopFlung--;
			else if (push > 0.1)
			{
				double bend = 2.5;
				if (hopCarve != 0) bend += 2.5 * min(hopHeld, HOP_MOST) / HOP_MOST;		// the more arrows the tighter
				double off = abs(deltaangle(heading, toward));
				if (speed < walk) Vel.xy += wish * walk * 0.12;
				else if (off > 100) Vel.xy *= 0.93;						// pulling back brakes
				else
				{
					double now = HopTurn(heading, toward, bend);
					if (hopCarve != 0) speed = CarveBend(deltaangle(heading, now), speed, top);
					Vel.xy = AngleToVector(now, speed);
				}
			}
			player.Vel *= 0.85;		// the gun calms down
		}
		if (!wall) FeetThink(speed);
		SmearThink();
		LeanThink();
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
