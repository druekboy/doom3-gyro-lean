// Gyro Lean: the knight's sword. He came to kill the dragon with it; then her machine burst, and it broke. You find it among the pieces in the warehouse; and it is on the practice range.
//  The hand is Drue's: he filmed every one of these with a ruler, and sculpt/swing.py does what his arm did. Which picture is which: sculpt/swordpack2.py.
//  left: tapped, a level cut, to the left and then back, and the third is the hilt: it stops him in what he does, and you start again. Held, it goes up, and comes straight down; who stands exactly behind the blade is two.
//    crouched: from below, and it takes you up, and him with you; held it gets stronger, and standing up or crouching turns the one into the other. In a slide, held: level, from the left.
//    In the air: tapped with crouch, the point first, down into the ground.
//    Held, you hang there and rise, both of you, and then it comes down.
//  right: held, the point. The left one stabs with it, and what you have drawn stays drawn. Let go, you go after it, and who is small goes with you to the wall.
//  ult: an arrow is a piece of the blade. They come back, and her light holds them; it reaches that much further. When time runs out (or the button
//    again) all of it goes out in one, straight down and straight ahead, and it is broken again. In the moment it closes nothing gets past it (Parry, gyrolean_arcade.zs)
extend class DoomPlayer
{
	enum ESwordMove { MV_Rest, MV_Left, MV_Right, MV_Raise, MV_Chop, MV_Low, MV_Rise, MV_Point, MV_Stab, MV_Float, MV_Fall, MV_Aim, MV_Lunge, MV_Carry, MV_Out, MV_Return, MV_Hilt, MV_Side, MV_Sweep, MV_Jab }
	bool hopSword;					// (saves from before: there everybody had one)
	int hopSlimed;					// it still has the dragon's stomach on it. Her light takes that off, the first time it goes through the blade
	int swPure;
	bool hopOwnSword;					// it is yours: you took it up in the warehouse
	bool hopCutOut;					// it is through: from here on you may do something else
	int hopCutWaits;
	int hopFinal, hopFinalWaits;	// tics into the last one
	int hopWhole;					// tic at which the pieces were back

	int swMove, swTic;				// what it does, and since when
	int swShown;
	int swPic, swWas;				// the picture (sculpt/swordpack2.py), -1: none
	double swOffX, swOffY;
	bool swFire, swAlt, swTwo, swFloated, swDead;
	int swFireAge, swFireAsk, swAltAsk, swChain, swLate;
	int swStep;						// which one of the three this is
	bool swWasRight, swJumpWas, swFromRest;
	int swRaised;					// when it was up for the last time
	double swFast, swCame;					// how fast you were before you went after the point
	double swCharge, swLeft, swFallTop;
	Actor swWho;					// he is on it, or goes up with you
	int swHold;						// 1 he hangs there, 2 on the blade, 3 under it
	double swWay;
	Vector2 swHeldWas;
	double swViewX, swViewY, swViewR, swToX, swToY, swToR, swEase;
	int swBroke;					// the tic at which it broke again
	transient Array<Actor> swHit, swTwos;

	clearscope bool HasSword() const { return hopOwnSword || hopSword && hopScene != SCENE_None || hopScene == SCENE_None && GleanRange.On(); }
	clearscope bool SwordUp() const { return player && player.ReadyWeapon is "Fist" && HasSword(); }
	// what leaves the blade takes an arrow with it: a second of the ult. (A kill brings one back, as ever.) With the last one it is over
	private bool SwPays()
	{
		if (StillHolds()) return false;			// (nothing flies now)
		if (!UltOn() || hopUlt <= 10 || FinalWaits()) return false;
		if (StillGiven()) return true;
		hopAltOf = clamp((hopUlt + ULT_ARROW - 1) / ULT_ARROW - 1, 0, 5);
		hopAltTic = Level.maptime;
		hopUlt = max(4, hopUlt - ULT_ARROW);
		hopChain = (hopUlt + ULT_ARROW - 1) / ULT_ARROW;
		AltLeak();
		return true;
	}
	// so many pieces of it are back
	clearscope int SwordLong() const
	{
		if (hopWind > 0) return clamp(hopLocked, 0, 6);
		return hopFinal > 0 || hopUlt > 0 && hopUltGun is "Fist" ? clamp(hopUltOf, 0, 6) : 0;
	}
	private bool SwGround() { return player.onground || pos.z <= floorz || bOnMobj; }
	private bool SwCrouch() { return !!(player.cmd.buttons & BT_CROUCH); }
	private void SwGo(int m, int t = 0)
	{
		swMove = m;
		swTic = t;
		swHit.Clear();
		hopCutOut = false;
	}
	// (Options - Sword: how it feels is for you to say. Seconds there, tics here)
	static double SwTune(Name what) { let c = CVar.FindCVar(what); return c ? c.GetFloat() : 1; }
	static int SwTics(Name what) { return int(round(SwTune(what) * TICRATE)); }
	// what you have asked for and has not begun yet
	private bool SwAsks() { return swFireAsk > 0 || swAltAsk > 0; }
	private void SwView(double x, double y, double r, double ease = 0.45) { swToX = x; swToY = y; swToR = r; swEase = ease; }
	// behind the point of it nothing holds you back
	bool SwGoesOn() { return (swMove == MV_Lunge || swMove == MV_Carry) && SwordUp(); }
	// steel meets something: for a blink nothing moves
	private void SwStop(int n)
	{
		if (hopStop > 0) return;
		hopStop = n;
		Level.SetFrozen(true);
	}
	void SwordTake()
	{
		let w = Weapon(FindInventory("Fist"));
		if (!w || player.ReadyWeapon == w || player.PendingWeapon == w || player.PendingWeapon != WP_NOCHANGE) return;
		player.PendingWeapon = w;
	}
	void SwordRest()
	{
		SwGo(MV_Rest);
		SwLetGo();
		SwView(0, 0, 0);
		hopCutOut = true;
		swOffX = swOffY = 0;
		swPic = PIC_rest;
	}
	private void SwLetGo()
	{
		if (swWho && swWho.health > 0) swWho.tics = max(1, min(swWho.tics, 8));
		swWho = null;
		swHold = 0;
	}

	// ---- every tic
	void SwordThink()
	{
		if (!SwordUp())
		{
			if (swMove != MV_Rest || swWho) SwordRest();
			if (swDead) return;
			swDead = true;
			SwLayers();
			A_SetViewAngle(0);
			A_SetViewPitch(0);
			A_SetViewRoll(0);
			swViewX = swViewY = swViewR = 0;
			swFire = swAlt = true;
			return;
		}
		swDead = false;
		// (hopFireOld, hopAltOld: what the buttons really are)
		if (hopFireOld && !swFire) { swFireAsk = max(2, SwTics('glean_sword_buffer')); swFireAge = 0; swAltAsk = 0; }
		else if (hopFireOld) swFireAge++;
		if (hopAltOld && !swAlt) { swAltAsk = max(2, SwTics('glean_sword_buffer')); swFireAsk = 0; }
		swFire = hopFireOld;
		swAlt = hopAltOld;
		if (hopStop > 0) { SwordShow(); return; }
		swOffX = swOffY = 0;
		if (SwGround() && swMove != MV_Rise) swFloated = false;
		if (health <= 0) SwordRest();
		else if (hopWind > 0)
		{
			if (swMove != MV_Rest) SwordRest();
			// up with it, as high as your arm goes. Every arrow that gets there pushes it down a little
			swPic = hopWind < 3 ? PIC_K1 : hopWind < 6 ? PIC_K2 : hopLocked > 0 && Level.maptime - hopLockTic < (hopLocked == hopWindOf ? 3 : 1) ? PIC_K4 : PIC_K3;
			if (hopLocked < hopWindOf || Level.maptime - hopLockTic > 3) SwView(0, hopWind < 6 ? 20 : -62, 0, 0.2);
			swRaised = Level.maptime;
			swFireAsk = swAltAsk = 0;
		}
		else if (hopFinal > 0) FinalThink();
		else
		{
			SwordUlt();
			if (hopFinal <= 0) SwordMoves();
		}
		if (swFireAsk > 0) swFireAsk--;
		if (swAltAsk > 0) swAltAsk--;
		SwHolds();
		// your head goes along a little
		swViewX += (swToX - swViewX) * swEase;
		swViewY += (swToY - swViewY) * swEase;
		swViewR += (swToR - swViewR) * swEase;
		A_SetViewAngle(-swViewX * 0.061, SPF_INTERPOLATE);
		A_SetViewPitch(swViewY * 0.061, SPF_INTERPOLATE);
		A_SetViewRoll(swViewR, SPF_INTERPOLATE);
		swJumpWas = !!(player.cmd.buttons & BT_JUMP);
		SwordShow();
	}

	// which one starts, out of what you hold and where you are
	int swPause;
	private bool SwStarts()
	{
		if (hopKicking > 0) return false;
		// (another gun is asked for: nothing new with this one)
		if (player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != player.ReadyWeapon) return false;
		// (the point is held back: then the left one is a stab with it)
		if (swAltAsk > 0 || swAlt && swFireAsk > 0)
		{
			int stab = swAlt ? swFireAsk : 0;
			SwAims();
			swFireAsk = stab;
			return true;
		}
		// (held all the while)
		if (swFire && swFireAge > 6)
		{
			swFireAsk = 0;
			SwCharges(false);
			return true;
		}
		// (and the right one, when what came between is over)
		if (swAlt && swFireAsk <= 0) { SwAims(); return true; }
		// one, two, three, and a breath. Who asks a little early gets it as soon as it is over
		if (swFireAsk <= 0 || Level.maptime < swPause) return false;
		swFireAsk = 0;
		if (!SwGround() && SwCrouch() && (swHold == 1 || pos.z - floorz > 40)) { SwGo(MV_Point); return true; }
		if (swHold != 1) SwLetGo();
		if (SwGround() && (SwCrouch() || hopSliding)) { SwGo(MV_Low); return true; }
		bool on = swChain > 0 && Level.maptime <= swLate, rest = swMove == MV_Rest;
		if (on && swChain == 2) { SwGo(MV_Hilt); return true; }
		swStep = on ? 2 : 1;
		bool right = on && !swWasRight;
		swTwo = on && !right;
		swFromRest = right && rest;
		SwGo(right ? MV_Right : MV_Left);
		return true;
	}
	private void SwAims()
	{
		swAltAsk = swFireAsk = 0;
		SwLetGo();
		SwGo(MV_Aim);
		swCharge = 0;
	}
	// whatever it was about to do, you would rather have something else. true: and that has begun
	private bool SwDrops()
	{
		if (player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != player.ReadyWeapon) { SwordRest(); return true; }
		if (swMove != MV_Aim && swAltAsk > 0) { SwAims(); SwordMoves(); return true; }
		if (swMove == MV_Aim && swFireAsk > 0 && swTic > 3)
		{
			swFireAsk = 0;
			SwGo(MV_Jab);
			SwordMoves();
			return true;
		}
		return false;
	}
	// it is no tap any more
	private void SwCharges(bool point)
	{
		swCharge = 0;
		swPause = 0;
		if (hopSliding || SwCrouch() && SwGround())
		{
			SwGo(hopSliding ? MV_Side : MV_Low, hopSliding ? 0 : LOW_HELD);
			A_StartSound("glean/swordup", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, hopSliding ? 1.25 : 0.95);
			return;
		}
		if (!SwGround() && !swFloated)
		{
			swFloated = true;
			SwGo(MV_Float, point || swHold == 1 ? 0 : 20);
			swTwo = point || swHold == 1;
			A_StartSound("glean/swordup", CHAN_AUTO, CHANF_DEFAULT, 0.4, ATTN_NORM, 1.1);
			return;
		}
		SwGo(MV_Raise);
		A_StartSound("glean/swordup", CHAN_AUTO, CHANF_DEFAULT, 0.35, ATTN_NORM, 1.1);
	}

	// held up or held low: what you do with your legs says which, and what it has stays in it
	const LOW_HELD = 50;
	private void SwTurns(int m, int t, double pitch)
	{
		SwGo(m, t);
		A_StartSound("glean/swordup", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NORM, pitch);
		SwordMoves();
	}
	private void SwordMoves()
	{
		int t = swTic++, n = SwordLong();
		double was = swCharge, swStepUp = 1. / max(3, SwTics('glean_sword_charge'));
		switch (swMove)
		{
		case MV_Rest:
			swPic = n > 0 ? PIC_G0 : PIC_rest;
			// it stays up there until it burns
			if (n > 0 && Ignites() && Level.maptime - swRaised <= 1 && !SwAsks() && !swFire && !swAlt)
			{
				swPic = PIC_K3;
				swRaised = Level.maptime;
				SwView(0, -62, 0, 0.2);
				if (Level.maptime - hopLitTic >= LIT_AT) { swOffX = frandom[Sword](-0.7, 0.7); swOffY = frandom[Sword](-0.5, 0.5); }
				hopCutOut = true;
				return;
			}
			if (swRaised > 0 && n > 0 && Level.maptime - swRaised < 7) { int down = Level.maptime - swRaised; swPic = down < 3 ? PIC_K4 : down < 5 ? PIC_K2 : PIC_K1; }
			SwView(0, 0, 0);
			hopCutOut = true;
			if (swHold == 1 && SwGround()) SwLetGo();
			if (SwStarts()) SwordMoves();
			return;

		case MV_Return:			// out of the picture, and then up again from below
			hopCutOut = true;
			if (SwStarts()) { SwordMoves(); return; }
			if (t < 6) { swPic = -1; return; }
			swPic = n > 0 ? PIC_G0 : PIC_rest;
			swOffY = 110 * (1 - (t - 5) / 7.) ** 2;
			SwView(0, 0, 0);
			if (t >= 11) SwGo(MV_Rest);
			return;

		// ---- level, with the floor, where your bullets go
		case MV_Left:
		case MV_Right:
		{
			bool left = swMove == MV_Left;
			bool first = !left && swStep == 1;		// (out of a slide)
			int back = left ? (swTwo ? 6 : 4) : first ? 5 : 9;
			if (t == 0) SwView(left ? 10 : -10, 0, left ? -0.5 : 0.5);
			if (t < back)
			{
				if (swFromRest && t < 2) { swPic = t == 0 ? (n > 0 ? PIC_G0 : PIC_rest) : -1; swOffY = 45; }
				else if (left) swPic = swTwo ? (t < 3 ? PIC_BX : PIC_L2) : t < 2 ? PIC_L1 : PIC_L2;
				else if (first) swPic = t < 2 ? PIC_T0 : swFire || t < 3 ? PIC_T1 : t < 4 ? PIC_T2 : PIC_R2;
				else swPic = t < 2 ? PIC_T0 : t < 5 ? PIC_T1 : t < 7 ? PIC_T2 : PIC_R2;
				if (swFire && swFireAge >= 7) SwCharges(false);
				return;
			}
			// (still down: a tap or not? a blink more)
			if (t == back && swFire && swFireAge < 7) { swTic--; return; }
			if (swFire && swFireAge >= 7 && t == back) { SwCharges(false); return; }
			int c = t - back;
			static const int l[] = { PIC_L3, PIC_L4, PIC_L5, PIC_L6, PIC_LX };
			static const int r[] = { PIC_R3, PIC_R4, PIC_R5, PIC_R6, PIC_RX };
			if (c == 0)
			{
				A_StartSound(left ? "glean/cut1" : "glean/cut2", CHAN_WEAPON, CHANF_DEFAULT, 0.85, ATTN_NORM, (left ? 0.95 : 1.) * (1 - 0.03 * n));
				if (n > 0) A_StartSound("glean/cutlight", CHAN_AUTO, CHANF_DEFAULT, 0.3 + 0.08 * n, ATTN_NORM, 1.1 - 0.05 * n);
				SwView(left ? -38 : 38, 4, left ? 1.6 : -1.6, 0.6);
			}
			if (c < 5)
			{
				swPic = left ? l[c] : r[c];
				if (c == 1 || c == 2) SwSlash(left, c == 1);
				if (c < 4) return;
				// it is through. From here on it is yours again
				SwView(left ? -14 : 14, 0, left ? 0.5 : -0.5, 0.3);
				hopCutOut = true;
				swChain = swStep;
				swWasRight = !left;
				swLate = Level.maptime + SwTics('glean_sword_chain');
				if (SwAsks() && SwStarts()) SwordMoves();
				return;
			}
			SwGo(MV_Return);
			hopCutOut = true;
			swPic = -1;
			return;
		}

		// ---- three: the hilt, in his face. It hardly hurts, but he forgets what he was about to do; and it brings your hand home
		case MV_Hilt:
		{
			if (t == 0) SwView(12, 0, 0);
			if (t < 4)
			{
				swPic = PIC_H1;
				if (swFire && swFireAge >= 7) SwCharges(false);
				return;
			}
			if (t == 4 && swFire && swFireAge < 7) { swTic--; return; }
			if (t == 4 && swFire) { SwCharges(false); return; }
			if (t == 4)
			{
				A_StartSound("glean/whoosh", CHAN_WEAPON, CHANF_DEFAULT, 0.9, ATTN_NORM, 1.1);
				SwView(-6, -12, 0, 0.6);
			}
			swPic = t == 4 ? PIC_H3 : t < 10 ? PIC_H2 : PIC_H3;
			if (t == 5) SwHilt();
			if (t == 8) SwView(0, 0, 0, 0.3);
			swChain = 0;
			if (t >= 9) { hopCutOut = true; swPause = Level.maptime + 13 - t + SwTics('glean_sword_pause'); if (swAltAsk > 0 && SwStarts()) { SwordMoves(); return; } }
			if (t < 13) return;
			SwordRest();
			return;
		}

		// ---- up, and straight down
		case MV_Raise:
			hopCutOut = true;
			if (SwDrops()) return;
			if (swFire && SwCrouch() && SwGround())
			{
				if (hopSliding) SwTurns(MV_Side, 0, 1.25);
				else SwTurns(MV_Low, LOW_HELD - 2, 0.95);
				return;
			}
			swPic = t < 3 ? PIC_O1 : t < 6 ? PIC_O2 : PIC_O4;
			SwView(0, t < 6 ? 6 : 15, 0, 0.3);
			swCharge = min(1, swCharge + swStepUp);
			if (swCharge >= 1) { swOffX = (t & 1) ? 1 : -1; swOffY = (t & 1) ? 1 : 0; }
			if (swCharge >= 1 && was < 1) SwReady(t);
			if (swFire || t < 3) return;
			SwGo(!SwGround() && pos.z - floorz > 40 ? MV_Fall : MV_Chop);
			SwordMoves();
			return;
		case MV_Chop:
			if (t == 0) { A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.72 - 0.02 * n); SwView(0, -34, 0, 0.7); if (n > 0) A_StartSound("glean/cutlight", CHAN_AUTO, CHANF_DEFAULT, 0.4 + 0.08 * n, ATTN_NORM, 0.8); }
			swPic = t < 2 ? PIC_O3 : t < 3 ? PIC_S1 : t < 5 ? PIC_S2 : t < 6 ? PIC_S3 : t < 7 ? PIC_S4 : PIC_S5;
			if (t == 3) SwChop(false);
			if (t == 7)
			{
				A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 0.8);
				A_QuakeEx(1.5 + swCharge, 1.5 + swCharge, 1, 6, 0, 64, "", QF_SCALEDOWN);
				SwView(0, 0, 0, 0.16);
			}
			// (to miss costs you a moment)
			if (t >= (swHit.Size() ? 13 : 19)) { hopCutOut = true; swPic = PIC_U1; if (SwStarts()) { SwordMoves(); return; } }
			if (t >= (swHit.Size() ? 18 : 24)) SwordRest();
			return;

		// ---- held in a slide: drawn back to the left, and it waits there as long as you like, also when the slide is long over
		case MV_Side:
			hopCutOut = true;
			if (SwDrops()) return;
			swPic = t < 3 ? PIC_T0 : PIC_T1;			// (upright at your left: drawn all the way back you would not see it any more)
			SwView(t < 4 ? -8 : -18, 2, 0.6, 0.3);
			swCharge = min(1, swCharge + swStepUp);
			if (swCharge >= 1) { swOffX = (t & 1) ? 1 : -1; swOffY = (t & 1) ? 1 : 0; }
			if (swCharge >= 1 && was < 1) SwReady(t);
			if (swFire || t < 4) return;
			SwGo(MV_Sweep);
			SwordMoves();
			return;
		case MV_Sweep:
		{
			static const int r[] = { PIC_T2, PIC_R3, PIC_R4, PIC_R5, PIC_R6, PIC_RX };
			if (t == 0)
			{
				A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.95 - 0.15 * swCharge - 0.02 * n);
				if (n > 0) A_StartSound("glean/cutlight", CHAN_AUTO, CHANF_DEFAULT, 0.3 + 0.08 * n, ATTN_NORM, 1.);
				SwView(46, 4, -2.2, 0.6);
			}
			if (t < 6)
			{
				swPic = r[t];
				if (t == 2 || t == 3) SwSlash(false, t == 2, 1 + 1.5 * swCharge);
				if (t == 3 && n > 0 && SwPays())
				{
					A_StartSound("glean/finalgoes", CHAN_AUTO, CHANF_DEFAULT, 0.3 + 0.05 * n, ATTN_NORM, 1.75 - 0.05 * n);
					GleanSlash.Small(self, n, swCharge, swHit);
				}
				if (t < 5) return;
				SwView(14, 0, -0.5, 0.3);
				hopCutOut = true;
				swChain = 1;
				swWasRight = true;
				swLate = Level.maptime + SwTics('glean_sword_chain');
				if (SwAsks() && SwStarts()) SwordMoves();
				return;
			}
			SwGo(MV_Return);
			hopCutOut = true;
			swPic = -1;
			return;
		}

		// ---- from below
		case MV_Low:
			// (crouched, a slide too: a tap is this one, at once. Held it gets stronger; in a slide, held, it is the long one from the left)
			if (t < LOW_HELD - 2)
			{
				swPic = PIC_V0;
				SwView(0, 4, 0, 0.3);
				if (swFire && swFireAge >= 7) { SwCharges(false); return; }
				if (swFire || t < 2) return;
				swCharge = 0.6;
				SwGo(MV_Rise);
				SwordMoves();
				return;
			}
			hopCutOut = true;
			if (SwDrops()) return;
			if (swFire && hopSliding) { SwTurns(MV_Side, 0, 1.25); return; }
			if (swFire && !SwCrouch()) { SwTurns(MV_Raise, 0, 1.1); return; }
			swPic = t < LOW_HELD ? PIC_O1 : PIC_V0;
			SwView(0, 9, 0, 0.3);
			swCharge = min(1, swCharge + swStepUp);
			if (swCharge >= 1) { swOffX = (t & 1) ? 1 : -1; swOffY = (t & 1) ? 1 : 0; }
			if (swCharge >= 1 && was < 1) SwReady(t);
			if (swFire || t < LOW_HELD) return;
			// (never less than the tap)
			swCharge = 0.6 + 0.7 * swCharge;
			SwGo(MV_Rise);
			SwordMoves();
			return;
		case MV_Rise:
			if (t == 0)
			{
				A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.85 - 0.02 * n);
				SwView(0, 26, 0, 0.6);
			}
			if (t == 1) SwLift();
			swPic = t < 1 ? PIC_V1 : t < 2 ? PIC_V2 : t < 3 ? PIC_V3 : t < 4 ? PIC_V4 : t < 6 ? PIC_V5 : t < 9 ? PIC_V6 : -1;
			if (t == 7) SwView(0, 0, 0, 0.3);
			if (t < 6) return;
			hopCutOut = true;
			if (SwStarts()) { SwordMoves(); return; }
			if (t > 18 || t > 9 && SwGround()) { if (SwGround()) SwLetGo(); SwGo(MV_Return, 5); }
			return;

		// ---- in the air: the point
		case MV_Point:			// (tapped or held?)
			swPic = PIC_D0;
			vel.z = max(vel.z, vel.z * 0.6);
			if (swFire && swFireAge >= 7) { SwCharges(true); return; }
			if (swFire || t < 2) return;
			SwGo(MV_Stab);
			SwordMoves();
			return;
		case MV_Stab:
			if (t == 0)
			{
				swFallTop = pos.z;
				SwUnder();
				A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.62);
				SwView(0, -20, 0);
			}
			swPic = PIC_D1;
			vel.xy *= 0.94;
			vel.z = t < 2 ? 0 : -24;
			if (t == 1 && swWho) { swWho.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.2); GleanDrop.Burst(self, swWho.pos + (0, 0, swWho.height * 0.6), 18, 5); SwStop(2); }
			if (t < 2 || !SwGround() && t < 90) return;
			SwStabLands();
			SwGo(MV_Out, 100);
			return;
		case MV_Float:
			hopCutOut = !swWho;
			if (SwDrops()) return;
			// from the end of the cut that took you up, or from any other place
			if (swTwo) swPic = t < 2 ? PIC_W0 : t < 4 ? PIC_W1 : t < 6 ? PIC_W2 : PIC_O4;
			else swPic = t < 23 ? PIC_O1 : t < 26 ? PIC_O2 : PIC_O4;
			if (!swTwo) t -= 20;
			SwView(0, 8, 0, 0.3);
			swCharge = min(1, swCharge + swStepUp * 0.75);
			if (t > 30) { swOffX = (t & 1) ? 1 : -1; swOffY = (t & 1) ? 1 : 0; }
			if (t == 30) SwReady(t);
			{
				// it rises with you as long as it has anything left, and then it has to come down
				double to = 1.75 * cos(min(90, t * 90 / 38.));
				vel.z += (to - vel.z) * 0.35;
				vel.xy *= 0.93;
				hopFlung = max(hopFlung, 3);
			}
			if (swWho && t % 2 == 0) GleanDrop.One(self, swWho.pos + (frandom[Sword](-10, 10), frandom[Sword](-10, 10), swWho.height * 0.3), (0, 0, 0));
			if ((swFire || t < 5) && t < 42) return;
			SwGo(MV_Fall);
			SwordMoves();
			return;
		case MV_Fall:
			if (t == 0) { swFallTop = pos.z; A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.62 - 0.02 * n); SwView(0, -24, 0, 0.7); }
			swPic = t < 1 ? PIC_O3 : t < 2 ? PIC_S1 : t < 4 ? PIC_S2 : t < 5 ? PIC_S3 : t < 6 ? PIC_S4 : PIC_S5;
			if (t == 2) SwChop(true);
			vel.z = t < 3 ? 0 : -min(34, 9 + 5 * (t - 3));
			vel.xy *= 0.95;
			if (t < 4 || !SwGround() && t < 90) return;
			SwFallLands();
			SwGo(MV_Out, 200);
			return;

		// ---- the point, and you after it
		case MV_Aim:
			hopCutOut = true;
			if (SwDrops()) return;
			swPic = t < 3 ? PIC_Q1 : t < 12 ? PIC_Q2 : PIC_Q3;
			SwView(0, t < 12 ? 5 : 10, 0, 0.3);
			if (t > 2) swCharge = min(1, swCharge + 1. / max(3, SwTics('glean_sword_aim')));
			if (swCharge >= 1) { swOffX = (t & 1) ? 1 : -1; swOffY = (t & 1) ? 1 : 0; }
			if (swCharge >= 1 && was < 1) SwReady(t);
			if (swAlt || t < 3 || Level.maptime < swPause) return;
			SwGo(MV_Lunge);
			SwordMoves();
			return;
		// the point, out and back, and your hand is where it was: what you have drawn for the lunge stays
		case MV_Jab:
		{
			if (t == 0)
			{
				A_StartSound("glean/cut2", CHAN_WEAPON, CHANF_DEFAULT, 0.85, ATTN_NORM, 1.25 - 0.03 * n);
				if (n > 0) A_StartSound("glean/cutlight", CHAN_AUTO, CHANF_DEFAULT, 0.3 + 0.06 * n, ATTN_NORM, 1.3);
				SwView(0, -12, 0, 0.7);
			}
			swPic = t < 1 ? PIC_Y1 : t < 4 ? PIC_Y2 : t < 5 ? PIC_Y3 : t < 6 ? PIC_Y1 : PIC_Q3;
			if (t == 1)
			{
				SwJab();
				// whole and alight: the fire goes on where the steel ends
				if (n >= 6 && SwPays())
				{
					SpawnPlayerMissile("GleanBladeBall");
					A_StartSound("glean/bladeball", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, frandom[Sword](0.95, 1.05));
				}
			}
			if (t == 4) SwView(0, 10, 0, 0.3);
			if (t < 4) return;
			hopCutOut = true;
			if (player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != player.ReadyWeapon) { SwordRest(); return; }
			if (!swAlt && swFireAsk <= 0) { SwGo(MV_Lunge); SwordMoves(); return; }
			if (t + 1 >= max(7, SwTics('glean_sword_jab'))) SwGo(MV_Aim, 12);
			return;
		}
		case MV_Lunge:
		{
			if (t == 0)
			{
				// let go in the air it goes further, and furthest from the very top of the jump
				bool air = !SwGround() && pos.z - floorz > 10;
				double top = air ? clamp((7 - abs(vel.z)) / 4.5, 0, 1) : 0, more = air ? 1 + SwTune('glean_sword_apex') * (0.3 + 0.7 * top) : 1;
				swWay = angle;
				swCame = vel.xy.Length();
				swLeft = (90 + 260 * swCharge + 14 * n) * SwTune('glean_sword_lunge') * more;
				// (never slower than you came)
				swFast = max(20 + 15 * swCharge + n + 4 * top, vel.xy dot AngleToVector(angle) + 4);
				A_StartSound("glean/cut2", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.8 - 0.02 * n);
				A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.4 + 0.3 * swCharge, ATTN_NORM, 1);
				if (top >= 1)
				{
					A_StartSound("glean/wingbeat", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.3);
					A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.9);
				}
				SwView(0, -10, 0, 0.7);
			}
			double fast = swFast;
			// anything else you do ends it, and how fast you are stays yours
			bool jumps = (player.cmd.buttons & BT_JUMP) && !swJumpWas, swaps = player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != player.ReadyWeapon;
			if (t > 0 && (jumps || swaps || hopKicking > 0 || SwAsks()))
			{
				hopKeep = max(hopKeep, 30);
				if (swaps) { SwordRest(); return; }
				SwGo(MV_Out, 4);
				hopCutOut = true;
				if (SwStarts()) SwordMoves();
				return;
			}
			swPic = t < 1 ? PIC_Y1 : PIC_Y2;
			// (something stopped you)
			bool stuck = t > 1 && vel.xy.Length() < fast * 0.35;
			if (!stuck && swLeft > 0) SwGoes(min(fast, max(swLeft, fast * 0.7)));
			swLeft -= fast;
			if (SwSkewer(fast)) return;
			if (swLeft > 0 && !stuck) return;
			if (!SwCrouch() && !stuck) vel.xy *= max(SwGround() ? 0.55 : 0.8, min(1, swCame / max(vel.xy.Length(), 1)));			// (crouched, all of it goes on into the slide)
			if (stuck) { A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 0.9); A_QuakeEx(1.5, 1.5, 1.5, 5, 0, 64, "", QF_SCALEDOWN); }
			SwGo(MV_Out, 2);
			return;
		}
		case MV_Carry:
			SwCarry(t);
			return;
		case MV_Out:
			if (t >= 200)			// down from the air, blade first
			{
				t -= 200;
				swPic = t < 9 ? PIC_S5 : PIC_U1;
				if (t == 5) SwView(0, 0, 0, 0.16);
				if (t < 7) return;
				hopCutOut = true;
				if (SwStarts()) { SwordMoves(); return; }
				if (t > 14) SwordRest();
				return;
			}
			if (t >= 100)			// ... point first
			{
				t -= 100;
				swPic = t < 2 ? PIC_D2 : t < 11 ? PIC_D3 : PIC_U1;
				if (t == 3) SwView(0, 0, 0, 0.16);
				if (t < 8) return;
				hopCutOut = true;
				if (SwStarts()) { SwordMoves(); return; }
				if (t > 16) SwordRest();
				return;
			}
			swPic = t < 3 ? PIC_Y3 : t < 5 ? PIC_Y1 : t < 7 ? PIC_Q3 : PIC_Q1;
			SwView(0, 0, 0, 0.3);
			if (t < 4) return;
			hopCutOut = true;
			if (SwStarts()) { SwordMoves(); return; }
			if (t > 9) SwordRest();
			return;
		}
	}
	// it can't get any stronger: you hear it
	private void SwReady(int t)
	{
		A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.5);
	}
	private void SwGoes(double fast)
	{
		vel.xy = AngleToVector(swWay, fast);
		if (!SwGround()) vel.z = clamp(vel.z, -1, 2);
		hopBoost = max(hopBoost, 9);
		hopKeep = max(hopKeep, 30);
		hopFlung = max(hopFlung, 4);
	}

	// ---- who is hit
	private bool SwSees(Actor m) { return m != self && m.bShootable && m.health > 0 && m != swWho && CheckSight(m, SF_IGNOREVISIBILITY); }
	private double SwEdge(Actor m) { return Distance2D(m) - m.radius - radius; }
	private int SwMuch(double d)
	{
		if (FindInventory("PowerStrength")) d *= 2;
		return int(d * frandom[Sword](0.93, 1.07));
	}
	// small ones: a man can lift them
	private bool SwSmall(Actor m) { return m.bIsMonster && !m.bBoss && !m.bDontThrust && m.Mass < 1000 && m.SpawnHealth() <= 150; }
	private bool SwLifts(Actor m) { return m.bIsMonster && !m.bBoss && !m.bDontThrust && m.Mass < 1000 && m.SpawnHealth() <= 400; }

	// (who can't be hurt now doesn't bleed either: it rings)
	private bool SwRings(Actor m)
	{
		if (!m.bInvulnerable) return false;
		A_StartSound("glean/clash", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.2);
		return true;
	}
	// true: he is gone
	private bool SwHurts(Actor m, double much, int cut, double way, double push, bool stops = true)
	{
		int hurts = SwMuch(much);
		ChainHit();
		if (!m.bIsMonster) { m.DamageMobj(self, self, hurts, 'Melee'); return true; }
		if (SwRings(m)) return false;
		Vector3 at = m.pos + (0, 0, m.height * 0.6);
		if (SwordLong() > 0) GleanCut.Line(self, m, cut == 3 ? 88 : 0, false);
		if (hurts >= m.health && cut >= 0 && GleanGore.Cuts(self, m, cut, hurts, way, push)) return true;
		GleanDrop.Burst(self, at, 9 + hurts / 9, 4);
		m.DamageMobj(self, self, hurts, 'Melee', DMG_THRUSTLESS | (stops ? 0 : DMG_NO_PAIN));
		if (!m || m.health <= 0) return true;
		if (stops && !m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		return false;
	}
	// at which height it goes through him: it is as high as your gun is
	private int SwHeight(Actor m)
	{
		double at = pos.z + 36 * player.crouchfactor - m.pos.z;
		return at > 41 ? 0 : at > 27 ? 1 : 2;
	}
	// (hard: 1 a tap, up to 2.5 when it was held. Then it goes through all of them, and they feel it)
	private void SwSlash(bool left, bool first, double hard = 1)
	{
		int n = SwordLong();
		double reach = 62 + 16 * n + 10 * (hard - 1), level_ = pos.z + 36 * player.crouchfactor;
		Array<Actor> who;
		Array<double> far;
		let it = BlockThingsIterator.Create(self, reach + 100);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || swHit.Find(m) != swHit.Size() || !m.bShootable || m.health <= 0 || m.player) continue;
			double d = SwEdge(m);
			// (up and down a step it goes with him, like a bullet does)
			if (d > reach || m.pos.z > level_ + 34 + d * 0.3 || m.pos.z + m.height < level_ - 30 - d * 0.3) continue;
			if (abs(deltaangle(angle, AngleTo(m))) > 58 + atan2(m.radius, max(Distance2D(m), 20)) || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			int i = 0;
			while (i < who.Size() && far[i] < d) i++;
			who.Insert(i, m);
			far.Insert(i, d);
		}
		// the first one gets all of it, and what is behind him what is left. Whole again it knows no difference
		bool hit;
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			double much = (40 + 12 * n) * hard * (swHit.Size() == 0 || n > 0 || hard > 1.5 ? 1 : 0.5);
			swHit.Push(m);
			hit = true;
			SwHurts(m, much, SwHeight(m), angle + (left ? 50 : -50), 2 + hard, hard > 1.5);
			if (i > 7) break;
		}
		if (!hit) return;
		A_StartSound("imp/melee", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, frandom[Sword](0.82, 0.92));
		if (first) { SwStop(hard > 1.5 ? 4 : 2); Impact(null, hard > 1.5 ? 1 : 0); }
	}
	// one of them, the first in line
	private void SwJab()
	{
		int n = SwordLong();
		double reach = 80 + 17 * n, level_ = pos.z + 36 * player.crouchfactor;
		Actor best;
		let it = BlockThingsIterator.Create(self, reach + 100);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || m.player) continue;
			double d = SwEdge(m), off = abs(deltaangle(angle, AngleTo(m)));
			if (d > reach || m.pos.z > level_ + 24 + d * 0.3 || m.pos.z + m.height < level_ - 24 - d * 0.3) continue;
			if (off > 80 || Distance2D(m) * sin(off) > m.radius + 7 || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			reach = d;
			best = m;
		}
		if (!best) return;
		swHit.Push(best);
		GleanDrop.Burst(self, best.pos + (0, 0, best.height * 0.6), 10, 5);
		SwHurts(best, 32 + 9 * n, -1, angle, 4, false);
		A_StartSound("imp/melee", CHAN_AUTO, CHANF_DEFAULT, 0.85, ATTN_NORM, 1.05);
		SwStop(2);
		Impact(best, 0);
	}
	private void SwHilt()
	{
		int n = SwordLong();
		double least = 58 + 8 * n;
		Actor best;
		let it = BlockThingsIterator.Create(self, least + 100);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || m.player || abs(m.pos.z - pos.z) > 60) continue;
			double d = SwEdge(m);
			if (d > least || abs(deltaangle(angle, AngleTo(m))) > 30 + atan2(m.radius, max(Distance2D(m), 20)) || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			least = d;
			best = m;
		}
		if (!best) return;
		let m = best;
		swHit.Push(m);
		ChainHit();
		A_StartSound("glean/bang", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.25);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 1);
		A_QuakeEx(2, 2, 2, 6, 0, 64, "", QF_SCALEDOWN);
		if (m.bIsMonster && !SwRings(m)) GleanDrop.Burst(self, m.pos + (0, 0, m.height * 0.8), 8, 4);
		m.DamageMobj(self, self, SwMuch(15 + 5 * n), 'Melee', DMG_THRUSTLESS);
		if (m && m.bIsMonster && m.health > 0 && !m.bBoss)
		{
			if (m.FindState("Pain")) m.SetStateLabel("Pain");
			GleanStun.Give(m, 30);
			m.vel.xy += AngleToVector(AngleTo(m), 7 * clamp(sqrt(200. / max(m.Mass, 1)), 0.3, 1.1));
		}
		SwStop(4);
		Impact(m, 1);
	}
	// straight down. Exactly behind the blade: that is two of him
	private void SwChop(bool air)
	{
		int n = SwordLong();
		double reach = 74 + 17 * n + (air ? 20 : 0);
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, reach + 100);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || m.player) continue;
			double d = SwEdge(m);
			if (d > reach || m.pos.z > pos.z + 84 || m.pos.z + m.height < pos.z - (air ? 90 : 40)) continue;
			double off = abs(deltaangle(angle, AngleTo(m))), aside = Distance2D(m) * sin(min(off, 90));
			if (off > 75 || aside > m.radius + 9 || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		bool hit, two;
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			double off = abs(deltaangle(angle, AngleTo(m))), aside = Distance2D(m) * sin(min(off, 90)), way = AngleTo(m);
			bool exact = aside <= max(4.5, m.radius * 0.24);
			double much = 60 + 40 * swCharge + 24 * n + (air ? 30 : 0);
			if (exact) much *= 2;
			swHit.Push(m);
			hit = true;
			bool mine = m == swWho;
			if (mine) SwLetGo();
			if (exact && m.bIsMonster) { two = true; m.A_StartSound("glean/cuthit", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.8); }
			if (!SwHurts(m, much, exact ? 3 : -1, angle, air ? -20 : 0) && m && !m.bBoss)
			{
				if (air && SwLifts(m)) m.vel = (AngleToVector(angle, 3), -26);
				else if (m.Mass < 1000) m.vel.xy += AngleToVector(angle, 5);
			}
		}
		if (!hit) return;
		A_StartSound("imp/melee", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.65);
		SwStop(two ? 5 : 3);
		Impact(null, 1);
	}
	// up, and who stands there goes along
	private void SwLift()
	{
		int n = SwordLong();
		double reach = 72 + 16 * n, best = 1e9;
		bool ground = SwGround();
		double up = ground ? 9.5 + 4 * swCharge + min(3.5, vel.xy.Length() * 0.14) : 7;
		vel.z = max(vel.z, up);
		vel.xy *= hopSliding ? 0.95 : 0.62;
		player.onground = false;
		hopFlung = max(hopFlung, 10);
		hopKeep = max(hopKeep, 40);
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, reach + 100);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || m.player || SwEdge(m) > reach || abs(m.pos.z - pos.z) > 64) continue;
			double off = abs(deltaangle(angle, AngleTo(m)));
			if (off > 24 + atan2(m.radius, max(Distance2D(m), 20)) || !CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		Actor one;
		for (int i = 0; i < who.Size(); i++)
		{
			double d = Distance2D(who[i]) + 2 * abs(deltaangle(angle, AngleTo(who[i])));
			if (SwLifts(who[i]) && d < best) { best = d; one = who[i]; }
		}
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			swHit.Push(m);
			int hurts = SwMuch((34 + 12 * n) * (1 + max(0, swCharge - 0.6)));
			ChainHit();
			GleanDrop.Burst(self, m.pos + (0, 0, m.height * 0.5), 16, 6);
			// (who goes up with you lives until you have decided what becomes of him)
			if (m == one) hurts = min(hurts, m.health - 1);
			if (hurts > 0) m.DamageMobj(self, self, hurts, 'Melee', DMG_THRUSTLESS);
			if (!m || m.health <= 0) continue;
			if (!m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
			if (SwLifts(m)) m.vel = (AngleToVector(AngleTo(m), 2), vel.z * 0.95);
		}
		if (one && one.health > 0)
		{
			swWho = one;
			swHold = 1;
			swWay = AngleTo(one) + frandom[Sword](-5, 5);
		}
		if (who.Size() == 0) return;
		A_StartSound("imp/melee", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.8);
		SwStop(swCharge > 1 ? 4 : 3);
		Impact(one, 1);
	}
	// who is on it is where it is
	private void SwHolds()
	{
		if (!swWho) { swHold = 0; return; }
		if (swWho.health <= 0 || swHold == 1 && (Distance2D(swWho) > 220 || swMove == MV_Aim)) { SwLetGo(); return; }
		let m = swWho;
		m.tics = 4;
		double far = m.radius + radius + (swHold == 2 ? 3 : 6), z;
		if (swHold == 1)
		{
			// he sways a little there: you have to find the middle of him
			double a = swWay + 9 * sin(Level.maptime * 5.1);
			Vector2 to = pos.xy + AngleToVector(a, max(far + 14, 74)) - m.pos.xy;
			if (to.Length() > 14) to = to.Unit() * 14;
			m.vel = (vel.xy + to * 0.25, vel.z + clamp((pos.z + 2 - m.pos.z) * 0.3, -6, 6));
			return;
		}
		if (swHold == 3)
		{
			far = m.radius + 10;
			z = pos.z - 14;
		}
		else z = pos.z + 2;
		Vector2 to = pos.xy + vel.xy + AngleToVector(swWay, far) - m.pos.xy;
		if (to.Length() > 50) to = to.Unit() * 50;
		m.vel = (to, clamp(max(z, m.floorz) + vel.z - m.pos.z, -40, 20));
	}
	// under the point
	private void SwUnder()
	{
		if (swHold == 1 && swWho) { swHold = 3; swWay = angle; return; }
		Actor best;
		double least = 90;
		let it = BlockThingsIterator.Create(self, 160);
		while (it.Next())
		{
			let m = it.thing;
			if (!SwSees(m) || !SwLifts(m) || abs(m.pos.z - pos.z) > 70 || m.pos.z <= m.floorz + 4) continue;
			double d = SwEdge(m);
			if (d > least || abs(deltaangle(angle, AngleTo(m))) > 50) continue;
			least = d;
			best = m;
		}
		if (best) { swWho = best; swHold = 3; swWay = angle; }
	}
	private void SwQuake(double deep)
	{
		A_QuakeEx(3 + deep * 0.012, 3 + deep * 0.012, 4, 12, 0, 300, "", QF_SCALEDOWN);
		A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.7);
		A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 1.1);
		Vector2 at = pos.xy + AngleToVector(angle, 46);
		for (int i = 0; i < 16; i++)
		{
			let d = Spawn("GleanDust", (at + AngleToVector(i * 22.5, 14), floorz + 4), ALLOW_REPLACE);
			if (d) d.vel = (AngleToVector(i * 22.5, 4 + deep * 0.02), frandom[Sword](0, 1.8));
		}
		vel.z = 0;
		hopKeep = max(hopKeep, 35);
		// (still crouched: it goes on into the slide)
		if (SwCrouch()) hopBoost = max(hopBoost, 12);
	}
	private void SwAround(double deep, double much)
	{
		double reach = 120 + deep * 0.4 + 12 * SwordLong();
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, reach + 64);
		while (it.Next())
		{
			let m = it.thing;
			if (!SwSees(m) || Distance2D(m) - m.radius > reach || abs(m.pos.z - pos.z) > 64 || swHit.Find(m) != swHit.Size()) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			m.DamageMobj(self, self, SwMuch(much), 'Melee');
			if (m && m.bIsMonster) Throw(m, AngleTo(m), 15, 0.6, false, 12);
		}
	}
	private void SwStabLands()
	{
		double deep = clamp(swFallTop - pos.z, 0, 260);
		SwView(0, -40, 0, 0.9);
		SwQuake(deep);
		let m = swWho;
		SwLetGo();
		if (m && m.health > 0)
		{
			swHit.Push(m);
			m.vel = (0, 0, 0);
			GleanDrop.Burst(self, m.pos + (0, 0, 14), 46, 9);
			m.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 1);
			A_StartSound("weapons/rocklx", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.3);
			m.DamageMobj(self, self, SwMuch(130 + deep * 0.5 + 24 * SwordLong()), 'Melee', DMG_THRUSTLESS);
			State burst = m ? m.FindState("XDeath") : null;
			if (m && m.health <= 0 && burst && !m.InStateSequence(m.CurState, burst)) m.SetState(burst);
			if (m && m.health > 0 && !m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		}
		SwAround(deep, 26 + deep * 0.1);
		SwStop(m ? 4 : 2);
	}
	private void SwFallLands()
	{
		double deep = clamp(swFallTop - pos.z, 0, 260);
		SwView(0, -40, 0, 0.9);
		SwQuake(deep + 20);
		for (int i = 0; i < swHit.Size(); i++) if (swHit[i] && swHit[i].health > 0 && Distance2D(swHit[i]) < 200)
		{
			// he comes down as hard as you do
			let m = swHit[i];
			GleanDrop.Burst(self, m.pos + (0, 0, 10), 20, 6);
			m.DamageMobj(self, self, SwMuch(20 + deep * 0.35), 'Melee', DMG_THRUSTLESS);
		}
		SwAround(deep, 30 + deep * 0.15);
		SwStop(4);
	}

	// ---- on the point of it
	private bool SwSkewer(double fast)
	{
		Actor best;
		double least = 46 + 9 * SwordLong() + fast * 0.5;
		let it = BlockThingsIterator.Create(self, least + 140);
		while (it.Next())
		{
			let m = it.thing;
			if (!SwSees(m) || m.player || m.pos.z > pos.z + 60 || m.pos.z + m.height < pos.z + 4) continue;
			double d = SwEdge(m), off = abs(deltaangle(swWay, AngleTo(m)));
			if (d > least || off > 90 || Distance2D(m) * sin(off) > m.radius + 11) continue;
			least = d;
			best = m;
		}
		if (!best) return false;
		let m = best;
		swHit.Push(m);
		int n = SwordLong();
		Vector3 at = m.pos + (0, 0, m.height * 0.6);
		A_StartSound("imp/melee", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.75);
		ChainHit();
		if (SwSmall(m))
		{
			int hurts = min(SwMuch(40 + 25 * swCharge + 12 * n), m.health - 1);
			GleanDrop.Burst(self, at, 22, 5);
			if (hurts > 0) m.DamageMobj(self, self, hurts, 'Melee', DMG_THRUSTLESS);
			if (!m || m.health <= 0) return false;
			if (m.FindState("Pain")) m.SetStateLabel("Pain");
			swWho = m;
			swHold = 2;
			swHeldWas = m.pos.xy;
			double rest = max(swLeft, 0) + 90 + 120 * swCharge;
			SwGo(MV_Carry);
			swLeft = rest;
			swHit.Push(m);
			SwStop(3);
			Impact(m, 1);
			return true;
		}
		// he is bigger than you: that is where it ends
		if (!SwRings(m)) GleanDrop.Burst(self, at, 26, 5);
		if (SwordLong() > 0) GleanCut.Line(self, m, 88, false);
		m.DamageMobj(self, self, SwMuch(70 + 70 * swCharge + 24 * n), 'Melee', DMG_THRUSTLESS);
		if (m && m.health > 0 && !m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		vel.xy = AngleToVector(swWay, -3);
		A_QuakeEx(2.5, 2.5, 2.5, 7, 0, 64, "", QF_SCALEDOWN);
		SwGo(MV_Out);
		SwStop(4);
		Impact(m, 1);
		return true;
	}
	private void SwCarry(int t)
	{
		swPic = PIC_Y2;
		let m = swWho;
		if (!m) { SwGo(MV_Out); return; }
		double fast = max(swFast, 20), went = (m.pos.xy - swHeldWas).Length();
		swHeldWas = m.pos.xy;
		// (he doesn't go on: there is a wall behind him, or somebody)
		if (t > 2 && went < fast * 0.45)
		{
			SwLetGo();
			Vector3 way = (AngleToVector(swWay), 0);
			for (int i = 0; i < 10; i++) m.A_SprayDecal(i < 3 ? "BloodSmear" : "BloodSplat", 96, (0, 0, m.height * frandom[Sword](0.3, 1)), way + (frandom[Sword](-0.6, 0.6), frandom[Sword](-0.6, 0.6), frandom[Sword](-0.3, 0.4)));
			GleanDrop.Burst(self, m.pos + (0, 0, m.height * 0.6), 40, 8);
			A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.75);
			m.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 1);
			A_QuakeEx(4, 4, 4, 9, 0, 64, "", QF_SCALEDOWN);
			if (m.BlockingMobj && m.BlockingMobj.bIsMonster && m.BlockingMobj.bShootable && m.BlockingMobj.health > 0) m.BlockingMobj.DamageMobj(self, self, SwMuch(40), 'Melee');
			m.vel = (0, 0, 0);
			m.DamageMobj(self, self, SwMuch(75 + 30 * swCharge + 20 * SwordLong()), 'Melee', DMG_THRUSTLESS);
			if (m && m.health > 0 && m.FindState("Pain")) m.SetStateLabel("Pain");
			vel.xy = (0, 0);
			SwView(0, -34, 0, 0.9);
			SwGo(MV_Out);
			SwStop(5);
			Impact(m, 1);
			return;
		}
		SwGoes(fast);
		swLeft -= fast;
		// (enough of him: off it, and on with whatever you want)
		bool off = t > 1 && (SwAsks() || hopKicking > 0 || (player.cmd.buttons & BT_JUMP) && !swJumpWas || player.PendingWeapon != WP_NOCHANGE && player.PendingWeapon != player.ReadyWeapon);
		if (off) swLeft = 0;
		if (t % 2 == 0) GleanDrop.Burst(self, m.pos + (0, 0, m.height * 0.6), 4, 3);
		if (swLeft > 0) return;
		// off it again
		SwLetGo();
		GleanDrop.Burst(self, m.pos + (0, 0, m.height * 0.6), 20, 5);
		m.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.2);
		m.DamageMobj(self, self, SwMuch(40 + 20 * swCharge), 'Melee', DMG_THRUSTLESS);
		if (m) { m.vel = (AngleToVector(swWay, 13), 3); if (m.health > 0 && m.FindState("Pain")) m.SetStateLabel("Pain"); }
		if (!SwCrouch() && !off) vel.xy *= 0.4;
		SwGo(MV_Out, off ? 4 : 0);
	}

	// ---- whole again
	private void SwordUlt()
	{
		if (!UltOn())
		{
			hopFinalWaits = 0;
			if (swWhole) SwBreaks();
			swWhole = false;
			return;
		}
		if (!swWhole) hopLitTic = Level.maptime;
		swWhole = true;
		int lit = Level.maptime - hopLitTic;
		if (lit == LIT_AT)
		{
			A_StartSound("glean/ladyfire", CHAN_AUTO, CHANF_UI, 0.45 + 0.08 * hopUltOf, ATTN_NONE, 1.35 - 0.05 * hopUltOf);
			double shake = 0.5 + 0.12 * hopUltOf;
			A_QuakeEx(shake, shake, shake, LitOver(hopUltOf) - LIT_AT, 0, 64, "", 0);
		}
		if (lit == LIT_AT + 3) A_StartSound("glean/bladelit", CHAN_AUTO, CHANF_UI, 0.4 + 0.08 * hopUltOf, ATTN_NONE, 1.25 - 0.04 * hopUltOf);
		if (hopUltAge < 2 && hopWhole < Level.maptime - 40)
		{
			hopWhole = Level.maptime;
			A_StartSound("glean/reforged", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			GleanArcade.Flare(pos + (0, 0, 40), 1, 160 + 20 * hopUltOf, 16);
		}
		bool asked = hopAsk > 0 && hopUltAge > (StillHolds() ? FINAL_FROM : 24);
		if (asked) hopAsk = 0;
		if (asked && hopFinalRest > 0)
		{
			A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			asked = false;
		}
		// (the last one is for a whole blade: six arrows)
		if (hopUltOf < 6)
		{
			if (asked) A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			if (!hopCutOut) hopUlt = max(hopUlt, 2);		// (what you have begun you may end)
			return;
		}
		if (!asked && hopUlt > 10 && hopFinalWaits == 0) return;
		// (what you have begun you may end)
		if (!hopCutOut || swWho) { hopFinalWaits++; hopUlt = max(hopUlt, 4); return; }
		FinalStart();
	}
	// (gyrolean_charge.zs asks: the clock stands still for it)
	bool FinalWaits() { return hopFinal > 0 || hopFinalWaits > 0; }
	const FINAL_FROM = 52;				// (the first time you are to see what it has become)
	int hopFinalLong;					// how long it stays up
	void FinalStart()
	{
		hopFinalLong = FINAL_GOES;
		if (StillHolds())
		{
			// (and everything draws its breath. It comes down on the beat)
			hopFinalLong = 27 + (SONG_BEAT - (hopSong + 27) % SONG_BEAT) % SONG_BEAT;
		}
		SwordRest();
		hopFinal = 1;
		hopFinalWaits = 0;
		hopUlt = max(hopUlt, 4);
		hopCutOut = false;
		A_StartSound("glean/finaldraw", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
	}
	const FINAL_GOES = 14;
	private void FinalThink()
	{
		int t = ++hopFinal;
		hopKeep = max(hopKeep, 40);
		hopBoost = max(hopBoost, 4);
		hopUlt = max(hopUlt, 4);
		if (hopFinalLong < FINAL_GOES) hopFinalLong = FINAL_GOES;
		if (t < hopFinalLong)
		{
			if (StillHolds() && t == hopFinalLong - 26) A_StartSound("glean/timegoes", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			// up once more: all the light there is. Then over your head, and straight down
			swPic = t < 2 ? PIC_K1 : t < 3 ? PIC_K2 : t < hopFinalLong - 4 ? PIC_K3 : t < hopFinalLong - 3 ? PIC_O2 : PIC_O4;
			SwView(0, -50, 0, 0.3);
			if (t > 3) { swOffX = frandom[Sword](-0.9, 0.9); swOffY = frandom[Sword](-0.7, 0.7); }
			vel.xy *= 0.86;
			Vector2 look = AngleToVector(angle);
			for (int i = 0; i < 7; i++)
			{
				// all of it comes together in the blade
				Vector3 to = (pos.xy + look * 34 + (look.y, -look.x) , player.viewz + 8), off = (frandom[Sword](-60, 60), frandom[Sword](-60, 60), frandom[Sword](-30, 40));
				GleanRay.Photon(Level, to + off, frandom[Sword](1, 2.6), 7, 0.9, -off / 7 + vel);
			}
			return;
		}
		t -= hopFinalLong;
		if (t == 0) StillGoes();
		if (t == 0) { A_StartSound("glean/cut3", CHAN_WEAPON, CHANF_DEFAULT, 1, ATTN_NORM, 0.7); SwView(0, 46, 0, 0.6); }
		if (t == 1) FinalGoes();
		if (t < 6) { swPic = t == 0 ? PIC_O3 : t == 1 ? PIC_S1 : t < 4 ? PIC_S2 : t < 5 ? PIC_S3 : PIC_S4; return; }
		// (the first time it stays down for a while: you are to see what it does)
		if (hopFinalLong > FINAL_GOES) { if (t < 48) { swPic = -1; SwView(0, 0, 0, 0.2); return; } t -= 38; }
		if (t < 10) { swPic = -1; SwView(0, 0, 0, 0.2); return; }
		// it comes up once more, and then it is what it was
		swPic = PIC_G0;
		if (t < 17) { swOffY = 110 * (1 - (t - 9) / 8.) ** 2; return; }
		if (t < 24) { swOffX = (t & 1) ? 1 : -1; return; }
		FinalOver();
		hopFinal = 0;
		SwordRest();
		swPic = PIC_G0;
	}
	private void FinalGoes()
	{
		int n = clamp(hopUltOf, 1, 6);
		A_StartSound("glean/finalgoes", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		A_QuakeEx(4 + n * 0.6, 4 + n * 0.6, 4 + n * 0.6, 16, 0, 64, "", QF_SCALEDOWN);
		hopNeonTic = Level.maptime;
		GleanSlash.Goes(self, n);
		vel.xy -= AngleToVector(angle, pos.z > floorz + 1 ? 9 : 4);
	}
	// and it breaks, as it has broken before
	bool swWhole;
	private void SwBreaks()
	{
		swBroke = Level.maptime;
		A_StartSound("glean/bladebreaks", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		Vector2 look = AngleToVector(angle);
		Vector3 at = (pos.xy + look * 30 + (look.y, -look.x) * -2, player.viewz - 2);
		for (int i = 0; i < 7 * hopUltOf; i++) GleanRay.Lets(Level, at + (frandom[Sword](-9, 9), frandom[Sword](-9, 9), frandom[Sword](-5, 9)), (look * 2, 0.4) + vel * 0.5, 1.1);
		GleanArcade.Bits(at, 4 * hopUltOf, 6, 5, 5, 22, 3);
	}
	void FinalOver()
	{
		if (StillGiven()) { hopFinalRest = 100; return; }			// (she stays)
		hopUlt = 0;
		hopChain = 0;
		SwBreaks();
		swWhole = false;
	}

	// ---- the pictures: the hand with what it has, and a layer for every piece that is back
	const PSP_PIECES = 31;
	void SwordShow()
	{
		let gun = player.FindPSprite(PSP_WEAPON);
		if (!gun || !gun.CurState) return;
		int pic = swPic;
		if (pic != swShown) { swWas = swShown; swShown = pic; swPicTic = Level.maptime; }
		if (pic < 0) { gun.sprite = GetSpriteIndex('TNT1'); gun.frame = 0; }
		else { gun.sprite = GetSpriteIndex(pic < 26 ? 'KSWC' : pic < 52 ? 'KSWD' : 'KSWE'); gun.frame = pic % 26; }
		State down = player.ReadyWeapon.FindState("Deselect"), up = player.ReadyWeapon.FindState("Select");
		if (!gun.CurState.InStateSequence(down) && !gun.CurState.InStateSequence(up)) { gun.x = swOffX; gun.y = WEAPONTOP + swOffY + (hopKicking > 0 ? 26 : 0); }
		SwLayers();
	}
	clearscope static TranslationID Steel(int i) { return Translate.GetID(SteelName(i)); }			// (any number will do: it goes round)
	clearscope static Name SteelName(int i)
	{
		i = ((i % 12) + 12) % 12;
		static const Name all[] = { 'GleanSteel0', 'GleanSteel1', 'GleanSteel2', 'GleanSteel3', 'GleanSteel4', 'GleanSteel5', 'GleanSteel6', 'GleanSteel7', 'GleanSteel8', 'GleanSteel9', 'GleanSteel10', 'GleanSteel11' };
		return all[i];
	}
	private static Name PieceName(int i, int set)
	{
		static const Name one[] = { 'K1WC', 'K2WC', 'K3WC', 'K4WC', 'K5WC', 'K6WC' };
		static const Name other[] = { 'K1WD', 'K2WD', 'K3WD', 'K4WD', 'K5WD', 'K6WD' };
		static const Name third[] = { 'K1WE', 'K2WE', 'K3WE', 'K4WE', 'K5WE', 'K6WE' };
		return set == 2 ? third[i] : set == 1 ? other[i] : one[i];
	}
	private void SwLayers()
	{
		bool here = SwordUp() && health > 0;
		int n = here ? SwordLong() : 0, gone = Level.maptime - swBroke;
		bool breaks = here && n == 0 && swBroke > 0 && gone >= 0 && gone < 16;
		for (int i = 0; i < 6; i++)
		{
			double x, y, a = 1;
			bool on = i < n;
			if (breaks && i < hopUltOf)
			{
				on = true;
				x = gone * (i * 1.7 - 2.5) + gone * gone * 0.05 * (i - 3);
				y = -gone * (5 - i * 0.5) + gone * gone * 0.85;
				a = clamp((16 - gone) / 8., 0, 1);
			}
			let p = player.FindPSprite(PSP_PIECES + i);
			if (!on || swPic < 0)
			{
				if (p) player.SetPsprite(PSP_PIECES + i, null);
				continue;
			}
			if (!p)
			{
				player.SetPsprite(PSP_PIECES + i, player.ReadyWeapon.FindState("SwPiece"));
				p = player.FindPSprite(PSP_PIECES + i);
				if (!p) continue;
				p.oldx = x;
				p.oldy = y;
			}
			int pic = swPic;
			p.sprite = GetSpriteIndex(PieceName(i, pic / 26));
			p.frame = pic % 26;
			p.x = x;
			p.y = y;
			player.mo.A_OverlayFlags(PSP_PIECES + i, PSPF_ALPHA | PSPF_FORCEALPHA, true);
			p.alpha = a;
			// (they aren't steel, and not from here: the colors of the arcade run up them)
			p.Translation = Steel(i * 2 - int(GleanArcade.Clock(Level.maptime)));
		}
		SwSlime(here);
	}
	const PSP_SLIME = 30;
	private void SwSlime(bool here)
	{
		int gone = swPure > 0 ? Level.maptime - swPure : 0;
		if (hopSlimed && here && swPure == 0 && hopWind <= 0 && SwordLong() > 0 && Level.maptime - hopLitTic > LIT_AT)
		{
			// it boils, and is gone: for good
			swPure = Level.maptime;
			A_StartSound("glean/spit", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE, 0.8);
			A_StartSound("glean/starlight", CHAN_AUTO, CHANF_UI, 0.7, ATTN_NONE);
		}
		if (swPure > 0 && (gone > 26 || gone < 0)) { hopSlimed = 0; swPure = 0; }
		let p = player.FindPSprite(PSP_SLIME);
		if (!here || !hopSlimed || swPic < 0)
		{
			if (p) player.SetPsprite(PSP_SLIME, null);
			return;
		}
		if (!p)
		{
			player.SetPsprite(PSP_SLIME, player.ReadyWeapon.FindState("SwPiece"));
			p = player.FindPSprite(PSP_SLIME);
			if (!p) return;
		}
		p.sprite = GetSpriteIndex(swPic < 26 ? 'KSLC' : swPic < 52 ? 'KSLD' : 'KSLE');
		p.frame = swPic % 26;
		p.x = p.y = 0;
		A_OverlayFlags(PSP_SLIME, PSPF_ALPHA | PSPF_FORCEALPHA, true);
		p.alpha = clamp(1 - gone / 24., 0, 1);
		Vector2 look = AngleToVector(angle), side = (look.y, -look.x);
		Vector3 at = (pos.xy + look * 26, player.viewz - 6);
		if (swPure > 0)
		{
			for (int i = 0; i < 4; i++) GleanRay.Photon(Level, at + (side * frandom[Sword](-2, 10), frandom[Sword](-8, 9)), frandom[Sword](0.8, 2.2), 14, 1, (0, 0, 0.5) + vel, (0, 0, 0.03));
			return;
		}
		// it drips; and when you swing it flies
		bool swings = swMove != MV_Rest && swMove != MV_Return && !hopCutOut;
		if (random[Drop](0, swings ? 1 : 22) != 0) return;
		FSpawnParticleParams d;
		d.style = STYLE_Normal;
		d.color1 = random[Drop](0, 2) ? 0x5aa828 : 0xa8d838;
		d.startalpha = 1;
		d.pos = at + (side * frandom[Drop](swings ? -14 : 3, swings ? 14 : 8), swings ? frandom[Drop](-6, 4) : -3);
		d.vel = vel + (swings ? (look * frandom[Drop](1, 5) + side * frandom[Drop](-4, 4), frandom[Drop](-1, 2)) : (0, 0, 0));
		d.accel = (0, 0, -0.5);
		d.lifetime = 22;
		d.size = frandom[Drop](0.8, swings ? 2 : 1.3);
		Level.SpawnParticle(d);
	}

	// ---- her light in it: drawn over the picture, as fine as the screen is
	private ui static Vector2 SwordBob(DoomPlayer mo, double frac)
	{
		let p = mo.player;
		let w = p.ReadyWeapon;
		if (!w || w.bDontBob || p.GetWBobSpeed() == 0 || mo.curbob == 0) return (0, 0);
		Vector2 at[2];
		for (int i = 0; i < 2; i++)
		{
			double a = (w.BobSpeed * 128 * p.GetWBobSpeed() * 35 / TICRATE * (p.BobTimer - 1 + i)) * (360. / 8192.), much = (p.WeaponState & WF_WEAPONBOBBING) ? 1. : p.GetWBobFire(), v = i == 0 ? mo.prevBob : p.bob;
			at[i] = (v * much * w.BobRangeX * mo.ViewBob * cos(a), v * much * w.BobRangeY * mo.ViewBob * abs(sin(a)));
		}
		return at[0] * (1 - frac) + at[1] * frac;
	}
	private ui static void Ray2(TextureID t, Vector2 a, Vector2 b, double size, double alpha, double step)
	{
		Vector2 d = b - a;
		double far = d.Length();
		int n = int(ceil(far / step));
		for (int i = 0; i < n; i++)
		{
			Vector2 at = a + d * (i / double(n));
			Screen.DrawTexture(t, false, at.x - size, at.y - size, DTA_TopLeft, true, DTA_DestWidthF, size * 2, DTA_DestHeightF, size * 2, DTA_Alpha, alpha, DTA_LegacyRenderStyle, STYLE_Add);
		}
	}
	// a line of light: a thin white one in a wider golden one
	private ui static void Light2(TextureID t, Vector2 a, Vector2 b, double k, double much)
	{
		Ray2(t, a, b, 2.4 * k, 0.9 * much, 1.2 * k);
		Ray2(t, a, b, 6.5 * k, 0.24 * much, 3 * k);
		Ray2(t, a, b, 18 * k, 0.05 * much, 8 * k);
	}
	// where on your screen it is: crack number c (0: where it is broken off, 6: the point), or what lies between two
	ui static Vector2, bool BladeAt(DoomPlayer mo, double c, double frac)
	{
		let psp = mo.player.FindPSprite(PSP_WEAPON);
		if (!psp || mo.swPic < 0) return (0, 0), false;
		int a = int(clamp(c, 0, 5)), b = a + 1, i = a * 5 + 2, j = b > 5 ? 30 : b * 5 + 2;
		double x0 = SwordAt(mo.swPic, i * 2), y0 = SwordAt(mo.swPic, i * 2 + 1), x1 = SwordAt(mo.swPic, j * 2), y1 = SwordAt(mo.swPic, j * 2 + 1);
		if (x0 < -900 || x1 < -900) return (0, 0), false;
		Vector2 off = (psp.oldx + (psp.x - psp.oldx) * frac, psp.oldy + (psp.y - psp.oldy) * frac) + SwordBob(mo, frac), p = (x0, y0) + ((x1, y1) - (x0, y0)) * (c - a) + off;
		return (Screen.GetWidth() / 2. + (p.x - 160) * Screen.GetHeight() / 240., (p.y - 32) * Screen.GetHeight() / 200.), true;
	}
	// ---- her fire
	// her fire, in big dots behind your hand (shaders/glean/fire.fp): on the steel until it breaks, and the breath that lights it
	ui static void FireSet(DoomPlayer mo, double frac)
	{
		bool on = mo && mo.SwordUp() && mo.health > 0 && mo.hopWind <= 0 && mo.SwordLong() > 0 && players[consoleplayer].camera == mo && !(mo.player.cheats & CF_CHASECAM) && !automapactive;
		int n = on ? mo.SwordLong() : 0, pic = on ? mo.swPic : -1;
		let psp = on ? mo.player.FindPSprite(PSP_WEAPON) : null;
		double lit = on ? Level.maptime + frac - mo.hopLitTic : 0, over = LitOver(n), up = on ? clamp((lit - LIT_AT - 2) / max(1, (over - LIT_AT) * 0.7), 0, 1) : 0;
		on = on && psp && pic >= 0 && lit >= LIT_AT;
		PPShader.SetEnabled("gleanfire", on);
		if (!on) return;
		double px = Screen.GetHeight() / 120., part = 0.25 + 0.125 * n;			// (so much of the blade is there)
		Vector2 off = (psp.oldx + (psp.x - psp.oldx) * frac, psp.oldy + (psp.y - psp.oldy) * frac) + SwordBob(mo, frac);
		Vector2 a = (Screen.GetWidth() / 2. / px + (SwordRoot(pic, 0) + off.x - 160) * 0.5, (SwordRoot(pic, 1) + off.y - 32) * 0.6), m = (SwordRoot(pic, 2) * 0.5, SwordRoot(pic, 3) * 0.6) * part;
		double deep = SwordRoot(pic, 4) * part;
		// (on every second tic: drawn fire is)
		double quick = 0.42, t = int(Level.maptime * quick / 2) * 2 % 8400 + 300, wide = (5.4 + 0.3 * n) * (mo.hopFinal > 0 ? 1.3 : 1);
		PPShader.SetUniform4f("gleanfire", "blade", (a.x, a.y, m.x, m.y));
		PPShader.SetUniform4f("gleanfire", "how", (wide * 640 / max(SwordRoot(pic, 5), 60), up, t, deep));
		PPShader.SetUniform2f("gleanfire", "flat_", (wide, 72 * part));
		let bar = DoomStatusBar(StatusBar);
		bool jet = mo.hopFinal <= 0 && lit < over + 5;
		if (jet)
		{
			Vector2 from = bar && bar.ladyMouthTic >= gametic - 12 ? bar.ladyMouth / px : (Screen.GetWidth() * 0.06 / px, 125), to = a + m * (up * 0.95 / max(0.2, 1 + up * 0.95 * deep));
			PPShader.SetUniform4f("gleanfire", "jetA", (from.x, from.y, from.x + (to.x - from.x) * 0.55, from.y + (to.y - from.y) * 0.15 + 8));
			PPShader.SetUniform4f("gleanfire", "jetB", (to.x, to.y, clamp((lit - LIT_AT + 1) / 4, 0.02, 1.15), clamp((lit - over) / 5, 0, 1)));
		}
		else PPShader.SetUniform4f("gleanfire", "jetB", (0, 0, 0, 0));
	}
	// the way it has just come, in big pixels: from the last picture to this one
	private ui static void SwordSweep(DoomPlayer mo, int n, Vector2 off, Vector2 mid, double sx, double sy, double now)
	{
		if (mo.swWas < 0 || mo.swPic < 0 || mo.swWas == mo.swPic || Level.maptime - mo.swPicTic > 1) return;
		int m = mo.swMove;
		if (!(m == MV_Left || m == MV_Right || m == MV_Chop || m == MV_Rise || m == MV_Fall || mo.hopFinal > 0)) return;
		int end = (n < 6 ? n * 5 + 2 : 30) * 2;
		Vector2 a0 = (SwordAt(mo.swWas, 4), SwordAt(mo.swWas, 5)), a1 = (SwordAt(mo.swWas, end), SwordAt(mo.swWas, end + 1)), b0 = (SwordAt(mo.swPic, 4), SwordAt(mo.swPic, 5)), b1 = (SwordAt(mo.swPic, end), SwordAt(mo.swPic, end + 1));
		if (a0.x < -900 || a1.x < -900 || b0.x < -900 || b1.x < -900) return;
		double w = Screen.GetHeight() / 100., most = max((b1 - a1).Length(), (b0 - a0).Length());
		if (most > 420) return;
		int across = int(clamp(most / 2.6, 2, 60));
		for (int i = 0; i < across; i++)
		{
			double u = (i + 0.5) / across;
			Vector2 p = a0 + (b0 - a0) * u, q = a1 + (b1 - a1) * u;
			double long_ = (q - p).Length();
			int steps = int(clamp(long_ / 2.2, 2, 70));
			for (int j = 0; j < steps; j++)
			{
				double v = (j + 0.5) / steps;
				if (v < 1 - u * 0.9 - 0.1 && (i + j) % 2) continue;			// (thinner behind, and at the root)
				Vector2 at = p + (q - p) * v + off;
				double x = floor((mid.x + (at.x - 160) * sx) / w) * w, y = floor((at.y - 32) * sy / w) * w;
				Screen.Dim(GleanArcade.Hue(int(v * 6 + GleanArcade.Clock(now)) % 6), (0.10 + 0.5 * u * u) * (0.35 + 0.65 * v), int(x), int(y), int(ceil(w)), int(ceil(w)));
			}
		}
	}
	int swPicTic;
	ui static void SwordDraw(DoomPlayer mo, double frac)
	{
		if (!mo.SwordUp() || mo.health <= 0 || players[consoleplayer].camera != mo || (mo.player.cheats & CF_CHASECAM) || automapactive) return;
		int pic = mo.swPic, n = mo.SwordLong();
		if (pic < 0 || n <= 0) return;
		let psp = mo.player.FindPSprite(PSP_WEAPON);
		if (!psp) return;
		let t = TexMan.CheckForTexture("GNPHO", TexMan.Type_Any);
		double sy = Screen.GetHeight() / 200., sx = Screen.GetHeight() / 240., k = Screen.GetHeight() / 720., now = Level.maptime + frac;
		Vector2 off = (psp.oldx + (psp.x - psp.oldx) * frac, psp.oldy + (psp.y - psp.oldy) * frac) + SwordBob(mo, frac), mid = (Screen.GetWidth() / 2., 0);
		// thirty-one points: five on every crack from edge to edge, and the tip
		Vector2 p[31];
		bool see[31];
		for (int i = 0; i < 31; i++)
		{
			double x = SwordAt(pic, i * 2), y = SwordAt(pic, i * 2 + 1);
			see[i] = x > -900;
			p[i] = (mid.x + (x + off.x - 160) * sx, (y + off.y - 32) * sy);
		}
		SwordSweep(mo, n, off, mid, sx, sy, now);
		double fresh = clamp(1 - (now - mo.hopWhole) / 14., 0, 1);
		for (int c = 0; c < n; c++)
		{
			double lit = 0.75 + 0.25 * sin(now * 13 + c * 80), grow = mo.hopWind > 0 && c == n - 1 ? clamp((now - mo.hopLockTic) / 5., 0, 1) : 1;
			lit *= 1 + 1.2 * (1 - grow) + 0.8 * fresh;
			for (int i = 0; i < 4; i++) if (see[c * 5 + i] && see[c * 5 + i + 1]) Light2(t, p[c * 5 + i], p[c * 5 + i + 1], k * (1.15 + 0.5 * (1 - grow)), lit);
			// along both edges, to the next one
			for (int s = 0; s < 2; s++)
			{
				int a = c * 5 + 4 * s, b = c < 5 ? a + 5 : 30;
				if (see[a] && see[b]) Ray2(t, p[a], p[b], 2.0 * k, 0.5 + 0.5 * fresh, 1.4 * k);
				if (see[a] && see[b]) Ray2(t, p[a], p[b], 9 * k, 0.07 + 0.12 * fresh, 5 * k);
			}
		}
		// what is not there yet: it looks for it
		if (n < 6)
		{
			for (int i = 0; i < 4; i++) if (see[n * 5 + i] && see[n * 5 + i + 1]) Ray2(t, p[n * 5 + i], p[n * 5 + i + 1], 2 * k, 0.55, 1.6 * k);
			for (int i = 0; i < 5; i++)
			{
				double u = (i * 0.618 + now * 0.05) % 1.;
				int at = n * 5 + i;
				if (see[at] && see[n * 5 + 2]) Ray2(t, p[at] + (p[at] - p[max(0, at - 5)]) * u * 0.5, p[at] + (p[at] - p[max(0, at - 5)]) * u * 0.5 + (1, 0), 1.8 * k, 1 - u, 2);
			}
		}
		else if (see[30]) Ray2(t, p[30], p[30] + (1, 0), 13 * k, 0.8, 2);
		if (fresh > 0) for (int c = 0; c < n; c++) if (see[c * 5 + 2]) Ray2(t, p[c * 5 + 2], p[c * 5 + 2] + (1, 0), 60 * k * fresh, 0.3 * fresh, 2);
	}
}

// ---- blood: it flies, and what has fallen stays for a while
class GleanDrop : Actor
{
	int age;
	Default { Radius 1; Height 1; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +DONTSPLASH +THRUACTORS }
	States { Spawn: BLUD ABC -1; Stop; }
	private static bool Bleeds() { let mo = DoomPlayer(players[consoleplayer].mo); return !mo || !mo.hopArcade; }		// (nobody does in there)
	static void One(Actor by, Vector3 at, Vector3 go)
	{
		if (!Bleeds()) return;
		let d = GleanDrop(Actor.Spawn("GleanDrop", at, ALLOW_REPLACE));
		if (!d) return;
		d.frame = random[Drop](0, 2);
		d.scale = (1, 1) * frandom[Drop](0.4, 0.95);
		d.bXFlip = random[Drop](0, 1);
		d.vel = go;
	}
	static void Burst(Actor by, Vector3 at, int n, double hard)
	{
		if (!Bleeds()) { GleanArcade.Bits(at, 3 + n / 4, hard, 4, 5, 20, 5); return; }
		for (int i = 0; i < n; i++)
		{
			Vector2 w = Actor.AngleToVector(frandom[Drop](0, 360), hard * frandom[Drop](0.1, 1));
			One(by, at + (w, frandom[Drop](-6, 6)), (w, hard * frandom[Drop](-0.2, 1.1)));
		}
	}
	override void Tick()
	{
		if (isFrozen()) return;
		age++;
		if (age < 0)
		{
			if (age == -1) Destroy();
			else if (age > -35) { A_SetRenderStyle(-age / 35., STYLE_Translucent); }
			return;
		}
		Vector3 to = pos + vel;
		vel.z -= 1;
		if (age > 90 || !Level.IsPointInLevel(to)) { Destroy(); return; }
		SetOrigin(to, true);
		double low = CurSector.floorplane.ZAtPoint(pos.xy);
		if (pos.z > low) return;
		SetOrigin((pos.xy, low), true);
		vel = (0, 0, 0);
		frame = 2;
		scale = (scale.x * 1.2, scale.y * 0.5);
		age = -35 * random[Drop](8, 16);
	}
}

// ---- what is left of them. The pictures are rules about Doom's own (textures.glean.gore.txt, made by gore/gorepack.py)
// what falls out of the arcade's machines when they are cut: a gear, a spring, a chip, a lamp
class GleanPart : Actor
{
	double turn;
	int age;
	Default { Radius 2; Height 2; +NOBLOCKMAP +NOGRAVITY +ROLLSPRITE +ROLLCENTER +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT +DROPOFF +THRUACTORS +BRIGHT }
	States { Spawn: GDPT ABCD -1; Stop; }
	override void Tick()
	{
		if (isFrozen()) return;
		if (++age > 40) alpha = age % 4 < 2 ? 1 : 0;
		if (age > 56) { Destroy(); return; }
		if (vel == (0, 0, 0)) return;
		if (!TryMove(pos.xy + vel.xy, true)) vel.xy *= -0.4;
		double low = Level.PointInSector(pos.xy).floorplane.ZAtPoint(pos.xy) + 4, z = pos.z + vel.z;
		vel.z -= 0.8;
		A_SetRoll(roll + turn, SPF_INTERPOLATE);
		if (z > low) { SetZ(z); return; }
		SetZ(low);
		if (vel.z > -3) { vel = (0, 0, 0); return; }
		vel = (vel.xy * 0.6, vel.z * -0.45);
		turn *= 0.5;
	}
}

class GleanGore : Actor
{
	int kind, age, wide, high, late;
	double turn, to, side_, up_, way;
	Vector3 base;
	Vector2 right;
	double fall;
	bool rests;
	Default { Radius 3; Height 3; +NOBLOCKMAP +NOGRAVITY +ROLLSPRITE +ROLLCENTER +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT +DROPOFF +THRUACTORS }
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Known:
		GCPH AB 1; GCPC AB 1; GCPW AB 1; GCPS AB 1; GCSH AB 1; GCSC AB 1; GCSW AB 1; GCSS AB 1;
		GCTH AB 1; GCTC ABCD 1; GCTW AB 1; GCTS AB 1; GCDH AB 1; GCDC ABC 1; GCDW AB 1; GCDS AB 1;
		GDAH ABCD 1; GDBH ABCD 1; GDCH ABCD 1; GDDH ABCD 1; GDEH ABCD 1; GDFH ABCD 1; GDGH ABCD 1; GDHH ABCD 1; GDIH ABCD 1; GDJH ABCD 1; GDKH ABCD 1; GDLH ABCD 1; GDMH ABCD 1; GDNH ABCD 1; GDOH ABCD 1; GDPH ABCD 1; GDQH ABCD 1; GDRH ABCD 1;
		Stop;
	}
	static int Of(Actor m)
	{
		let c = m.GetClass();
		if (c == "ZombieMan") return 0;
		if (c == "ShotgunGuy") return 1;
		if (c == "DoomImp") return 2;
		if (c == "Demon" || c == "Spectre") return 3;
		return -1;
	}
	// cut: 0 his head, 1 his chest, 2 his waist, 3 down the middle. False: not this one, or he is still alive
	// (too much of him for one blow of steel: only the last one, with all the light in it, goes through)
	static bool Large(Actor m) { return m.bBoss || m.Mass >= 1000 || m.SpawnHealth() > 400; }
	static bool Cuts(Actor by, Actor m, int cut, int hurts, double way, double push, bool last = false)
	{
		if (!last && Large(m)) return false;
		let mo = DoomPlayer(by);
		if (mo && mo.hopArcade) return Toons(mo, m, cut, hurts, way);
		int who = Of(m);
		if (who < 0) return false;
		static const Name pics[] = { 'GCPH', 'GCPC', 'GCPW', 'GCPS', 'GCSH', 'GCSC', 'GCSW', 'GCSS', 'GCTH', 'GCTC', 'GCTW', 'GCTS', 'GCDH', 'GCDC', 'GCDW', 'GCDS' };
		int set = who * 4 + cut;
		Vector3 at = m.pos;
		Vector2 size = m.scale, was = m.vel.xy;
		double floor = m.floorz, a = m.alpha;
		int style = m.GetRenderStyle();
		let tr = m.Translation;
		double tall = m.height;
		m.DamageMobj(by, by, hurts, 'Melee', DMG_THRUSTLESS);
		if (m && m.health > 0) return false;
		if (m)
		{
			m.A_Scream();
			m.A_NoBlocking();
			if (!m.bCorpse || true) for (int i = 0; i < 5; i++) m.A_SprayDecal("BloodSplat", 160, (0, 0, tall * frandom[Drop](0.4, 1)), (Actor.AngleToVector(way + frandom[Drop](-40, 40)), frandom[Drop](-0.3, 0.3)));
		}
		by.A_StartSound("misc/gibbed", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, cut == 3 ? 0.9 : 1);
		Vector2 right = Actor.AngleToVector(by.angle - 90), near = Actor.AngleToVector(by.angle + 180);
		int n = At(set, 0);
		for (int i = 0; i < n; i++)
		{
			int j = 1 + i * 5;
			double x = At(set, j + 1) * size.x, z = At(set, j + 2) * size.y;
			let p = GleanGore(Actor.Spawn("GleanGore", at + (right * x + near * (0.4 * i), z), ALLOW_REPLACE));
			if (!p) continue;
			p.sprite = Actor.GetSpriteIndex(pics[set]);
			p.frame = i;
			p.scale = size;
			p.A_SetRenderStyle(a, style);
			p.Translation = tr;
			p.kind = At(set, j);
			p.wide = At(set, j + 3);
			p.high = At(set, j + 4);
			p.side_ = x;
			p.up_ = z;
			p.right = right;
			p.base = at + (near * (0.4 * i), 0);
			p.way = way;
			double lean = (Actor.AngleToVector(way) dot right) < 0 ? 1 : -1;			// (to the left: that way round)
			switch (p.kind)
			{
			case 0:			// what is above goes the way the blade went
			case 3:
				p.vel = (Actor.AngleToVector(way, p.kind == 3 ? 3.2 : 2.2) + was * 0.3, p.kind == 3 ? 6.5 : 4.2);
				p.turn = lean * (p.kind == 3 ? 17 : 6);
				p.to = lean * (p.kind == 3 ? 255 : 96);
				break;
			case 2:			// arms just drop
				p.vel = (right * (x < 0 ? -1.3 : 1.3), 1);
				p.turn = x < 0 ? 5 : -5;
				p.to = x < 0 ? 82 : -82;
				break;
			default:
				p.fall = push;
				if (p.kind == 1 && at.z > floor + 8) { p.kind = 2; p.vel = (right * lean * 0.8 + was * 0.3, 1); p.turn = -lean * 4; p.to = -lean * 80; }
			}
		}
		GleanDrop.Burst(by, at + (0, 0, tall * (cut == 0 ? 0.85 : cut == 1 ? 0.65 : cut == 2 ? 0.45 : 0.6)), cut == 3 ? 60 : 44, 6);
		if (m) m.Destroy();
		// (not more than a battlefield)
		int count;
		GleanGore old, g;
		let it = ThinkerIterator.Create("GleanGore");
		while (g = GleanGore(it.Next())) { count++; if (!old || g.SpawnTime < old.SpawnTime) old = g; }
		if (count > 150 && old) old.Destroy();
		return true;
	}
	// in the arcade they are somebody else, and there nobody bleeds: they are machines. Wires hang out of them, and it sparks until they are gone
	int toon;
	double cutX, cutZ, cutLong;
	bool cutUp;
	private static bool Toons(DoomPlayer by, Actor m, int cut, int hurts, double way)
	{
		static const String all[] = { "GUN", "SHO", "NAZ", "GRU", "IMP", "GHO", "PIG", "SOU", "EYE", "PAI", "HRN", "SONG_BAR", "BON", "FAT", "SPI", "FLM", "BIG", "MAS" };
		static const Name pics[] = { 'GDAH', 'GDBH', 'GDCH', 'GDDH', 'GDEH', 'GDFH', 'GDGH', 'GDHH', 'GDIH', 'GDJH', 'GDKH', 'GDLH', 'GDMH', 'GDNH', 'GDOH', 'GDPH', 'GDQH', 'GDRH' };
		String k = ArcadeSkin.DoubleOf(m.GetClass());
		int who = 0;
		while (who < 18 && all[who] != k) who++;
		if (who == 18) return false;
		Vector3 at = m.pos;
		Vector2 size = m.scale;
		double tall = m.height, high_ = m.floorz + 8;
		by.swTwos.Push(m);
		m.DamageMobj(by, by, hurts, 'Melee', DMG_THRUSTLESS);
		if (m && m.health > 0) { by.swTwos.Pop(); return false; }
		if (m)
		{
			// (he himself is out of sight until it is over, like the others)
			let s = ArcadeSkin.Get(m);
			if (s) { s.gone = true; s.flash = 0; s.far = by.Distance2D(m); }
			m.A_SetRenderStyle(0, STYLE_None);
		}
		Vector2 right = Actor.AngleToVector(by.angle - 90), near = Actor.AngleToVector(by.angle + 180);
		double lean = (Actor.AngleToVector(way) dot right) < 0 ? 1 : -1;
		for (int i = 0; i < 2; i++)
		{
			int n = (cut == 3 ? 2 : 0) + i, j = (who * 4 + n) * 7;
			double x = AtToon(j) * size.x, z = AtToon(j + 1) * size.y;
			let p = GleanGore(Actor.Spawn("GleanGore", at + (right * x + near * (1 - i), z), ALLOW_REPLACE));
			if (!p) continue;
			p.sprite = Actor.GetSpriteIndex(pics[who]);
			p.frame = n;
			p.scale = size;
			p.bBright = true;
			p.toon = 1;
			p.A_SetRenderStyle(1, STYLE_Translucent);
			p.cutX = AtToon(j + 4) * size.x;
			p.cutZ = AtToon(j + 5) * size.y;
			p.cutLong = AtToon(j + 6) * size.x;
			p.cutUp = n > 1;
			p.side_ = x;
			p.up_ = z;
			p.right = right;
			p.base = at + (near * (1 - i), 0);
			p.way = way;
			if (cut == 3) p.kind = 4 + i;
			else if (i == 0)
			{
				p.kind = 0;
				p.vel = (right * -lean * 2.6 + Actor.AngleToVector(by.angle, 1.5), 7.5);
				p.turn = lean * 5;
				p.to = lean * 175;
				p.high = p.wide = int(AtToon(j + 3));
			}
			else if (at.z > high_) { p.kind = 2; p.vel = (right * lean, 2); p.turn = -lean * 3; p.to = -lean * 40; p.wide = int(AtToon(j + 3)); }
			else p.kind = 1;
		}
		// the line that it left
		for (double u = -1; u <= 1; u += 0.05)
		{
			Vector3 on = cut == 3 ? (at.xy + near * 4, at.z + tall * (0.55 + 0.6 * u)) : (at.xy + near * 4 + right * u * m_wide(tall), at.z + tall * 0.55);
			GleanRay.Photon(by.Level, on, 3.2 * (1.05 - u * u), 7, 1);
		}
		GleanArcade.Bits(at + (0, 0, tall * 0.55), 6, 8, 5, 6, 22, 5);
		int parts = clamp(int(tall / 11), 3, 9);
		for (int i = 0; i < parts; i++)
		{
			let b = GleanPart(Actor.Spawn("GleanPart", at + (right * frandom[Drop](-10, 10) + near * 6, tall * frandom[Drop](0.4, 0.7)), ALLOW_REPLACE));
			if (!b) continue;
			b.frame = i % 4;
			b.scale = size * frandom[Drop](0.9, 1.4);
			b.vel = (right * frandom[Drop](-5, 5) + near * frandom[Drop](-1, 3), frandom[Drop](3, 9));
			b.turn = frandom[Drop](-28, 28);
		}
		by.A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 1.25);
		return true;
	}
	private static double m_wide(double tall) { return tall * 0.7; }
	private bool ToonGoes()
	{
		if (toon == 0) return false;
		if (++toon > 66) alpha = toon % 4 < 2 ? 1 : 0;
		else alpha = players[consoleplayer].mo && Distance2D(players[consoleplayer].mo) < 46 ? 0.25 : 1;		// (you run through it: see where you go)
		if (toon < 80)
		{
			// (often at first, and then it runs dry)
			if (alpha > 0 && random[Drop](0, 5 + toon / 5) == 0) Sparks();
			return false;
		}
		GleanArcade.Show("ArcadePuff", pos, 0.9 * scale.x);
		GleanArcade.Bits(pos, 7, 5, 5, 6, 18, 5);
		Destroy();
		return true;
	}
	// somewhere along the cut it jumps from one wire to another
	private Vector3 CutAt(double u)
	{
		double x = cutX + (cutUp ? 0 : u * cutLong), z = cutZ + (cutUp ? u * cutLong : 0), a = -roll;
		return (pos.xy + right * (x * cos(a) - z * sin(a)) - AngleToVector(VectorAngle(-right.y, right.x), 2), pos.z + x * sin(a) + z * cos(a));
	}
	private void Sparks()
	{
		double u = frandom[Drop](-0.8, 0.5), v = u + frandom[Drop](0.3, 0.8);
		Vector3 a = CutAt(u), b = CutAt(v), last = a, c;
		for (int i = 1; i <= 4; i++)
		{
			c = a + (b - a) * (i / 4.);
			if (i < 4) c += (right * frandom[Drop](-5, 5), frandom[Drop](-5, 7));
			for (int j = 0; j < 4; j++) GleanRay.Photon(Level, last + (c - last) * (j / 4.), 2.2, 3, 1);
			last = c;
		}
		// bright ones, they fall and go out
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.accel = (0, 0, -0.5);
		int n = random[Drop](4, 8);
		for (int i = 0; i < n; i++)
		{
			p.color1 = i % 3 == 0 ? 0xffffff : i % 3 == 1 ? 0xffe060 : 0x80f0ff;
			p.pos = a;
			p.vel = (right * frandom[Drop](-4, 4) + (frandom[Drop](-2, 2), frandom[Drop](-2, 2)), frandom[Drop](0.5, 6));
			p.lifetime = random[Drop](8, 17);
			p.size = frandom[Drop](2.5, 4.5);
			p.sizestep = -p.size / (p.lifetime + 4);
			Level.SpawnParticle(p);
		}
		A_StartSound("glean/zap", CHAN_BODY, CHANF_DEFAULT, 0.22, ATTN_NORM, frandom[Drop](1.3, 1.9));
	}
	private double Low() { return Level.PointInSector(pos.xy).floorplane.ZAtPoint(pos.xy); }
	override void Tick()
	{
		if (isFrozen() || ToonGoes()) return;
		if (rests)
		{
			// (the floor may go)
			double low = Low() + late * 0.01;
			if (Level.maptime % 8 == 0 && abs(pos.z - low) > 1 && late) SetOrigin((pos.xy, low), true);
			return;
		}
		int t = age++;
		if (kind == 4 || kind == 5)
		{
			// two halves, on one foot each: first only a line, and then they part
			double down = Level.PointInSector(base.xy).floorplane.ZAtPoint(base.xy);
			if (fall < 0 && base.z > down) { fall = max(fall - 4, -30); base.z = max(down, base.z + fall); }
			bool air = base.z > down + 1;
			if (!air && late == 0) late = t + 1;
			double u = max(0, t - 2), l = late ? t + 1 - late : 0, a = min(84, (fall < 0 || air ? 3 + 0.55 * u : 4 + u) + (l > 2 ? 0.42 * (l - 2) ** 2 : 0)), sg = kind == 4 ? 1 : -1, far = min(1.4 + 0.45 * u, 11);
			if (t < 3) { a = 0; far = 0; }
			double x = side_ * cos(a) - sg * up_ * sin(a), z = sg * side_ * sin(a) + up_ * cos(a), flat = 1 - 0.35 * (a / 84) ** 2;
			roll = -sg * a;
			scale.x = default.scale.x;
			SetOrigin((base.xy + right * (x - sg * far), base.z + max(z * flat, 4)), true);
			A_SetRoll(-sg * a, SPF_INTERPOLATE);
			if (a >= 84)
			{
				A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.3, ATTN_NORM, 1.2);
				rests = true;
				late = int((pos.z - Low()) * 100);
			}
			return;
		}
		if (kind == 1)
		{
			// legs: they stand, and then they remember
			if (t < 9) return;
			double u = min(1, (t - 9) / 9.), flat = 1 - 0.7 * u * u;
			scale.y = scale.x * flat;
			double low = Low();
			SetOrigin((pos.xy, low + max(3, up_ * flat)), true);
			A_SetRoll(-20 * u * (way % 2 < 1 ? 1 : -1), SPF_INTERPOLATE);
			if (u >= 1) { rests = true; late = int((pos.z - low) * 100); }
			return;
		}
		// it flies, and turns over
		Vector2 on = pos.xy + vel.xy;
		if (!TryMove(on, true)) vel.xy *= -0.3;
		double low = Low(), lies = max(3, (kind == 3 ? high : wide) * 0.28 * scale.x), z = pos.z + vel.z;
		vel.z -= 1;
		if (abs(roll - to) > abs(turn)) A_SetRoll(roll + turn, SPF_INTERPOLATE);
		else A_SetRoll(to, SPF_INTERPOLATE);
		if (t % 2 == 0 && t < 16) GleanDrop.One(self, pos, (vel.xy * 0.4, 0.5));
		if (z > low + lies) { SetZ(z); return; }
		SetZ(low + lies);
		if (vel.z < -5) { vel.z *= -0.25; vel.xy *= 0.5; A_StartSound("glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.25, ATTN_NORM, 1.4); return; }
		A_SetRoll(to, SPF_INTERPOLATE);
		vel = (0, 0, 0);
		rests = true;
		late = int(lies * 100);
	}
}

// ---- a piece of her machine. It hangs there, until somebody lets go of it
class WhPiece : Actor
{
	Vector3 go;
	double turn;
	int falls;
	Default { Radius 2; Height 2; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +ROLLSPRITE +ROLLCENTER +DONTSPLASH }
	States { Spawn: KSHD ABCDEFGHIJKL -1; Stop; }
	// it still eats at it, and comes down in drops
	static void Juice(Actor m, double wide, double up, int seldom)
	{
		if (random[Drop](0, seldom) != 0) return;
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.color1 = random[Drop](0, 2) ? 0x5aa828 : 0xa8d838;
		p.startalpha = 1;
		p.pos = m.pos + (frandom[Drop](-wide, wide), frandom[Drop](-wide, wide), up);
		double low = m.CurSector.floorplane.ZAtPoint(p.pos.xy);
		p.accel = (0, 0, -0.35);
		p.lifetime = clamp(int(sqrt(max(p.pos.z - low, 1) * 2 / 0.35)), 2, 40);
		p.size = frandom[Drop](1.6, 2.6);
		m.Level.SpawnParticle(p);
	}
	override void Tick()
	{
		if (!isFrozen() && frame > 7) Juice(self, 6, 0, falls == 0 ? 14 : 60);
		if (isFrozen() || falls < 0) return;
		if (falls == 0)
		{
			A_SetRoll(roll + turn * 0.004, SPF_INTERPOLATE);			// (nothing is ever quite still)
			return;
		}
		if (falls > 1) { falls--; return; }
		go.z -= 1;
		Vector3 to = pos + go;
		double low = CurSector.floorplane.ZAtPoint(to.xy) + (frame > 7 ? 7.5 : 1.5);
		if (to.z <= low)
		{
			to.z = low;
			if (go.z < -3) { if (frame > 7) A_StartSound("glean/clash", CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 0.8); go = (go.xy * 0.5, -go.z * 0.28); turn *= 0.5; }
			else
			{
				falls = -1;
				SetOrigin(to, true);
				if (frame > 7) A_SetRoll(clamp(roll % 360, -24, 24), SPF_INTERPOLATE);
				return;
			}
		}
		SetOrigin(to, true);
		A_SetRoll(roll + turn, SPF_INTERPOLATE);
	}
}
// empty it was, and now nobody holds on to the sword but you
class WhGlove : Actor
{
	double turn;
	int age;
	bool held;				// it still hangs on the sword
	Default { Radius 4; Height 4; Scale 0.5; +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP +ROLLSPRITE +ROLLCENTER +DONTSPLASH +DROPOFF +THRUACTORS }
	States { Spawn: KSWL B -1; Stop; }
	static void Off(DoomPlayer mo)
	{
		Vector2 look = AngleToVector(mo.angle), side = (-look.y, look.x);
		let g = WhGlove(Spawn("WhGlove", (mo.pos.xy + look * 42 - side * 7, mo.player.viewz - 7), NO_REPLACE));
		if (!g) return;
		g.vel = (mo.vel.xy + look * 2.4 + side * 2.2, 4);
		g.turn = 23;
	}
	override void Tick()
	{
		if (isFrozen() || held) return;
		WhPiece.Juice(self, 8, 0, age++ < 40 ? 1 : 80);
		if (vel == (0, 0, 0)) return;
		if (!TryMove(pos.xy + vel.xy, true)) vel.xy *= -0.3;
		double low = CurSector.floorplane.ZAtPoint(pos.xy) + 7, z = pos.z + vel.z;
		vel.z -= 0.9;
		A_SetRoll(roll + turn, SPF_INTERPOLATE);
		if (z > low) { SetZ(z); return; }
		SetZ(low);
		A_StartSound("glean/clash", CHAN_AUTO, CHANF_DEFAULT, vel.z < -4 ? 0.9 : 0.4, ATTN_NORM, vel.z < -4 ? 0.85 : 1.15);
		if (vel.z > -3) { vel = (0, 0, 0); A_SetRoll(0, SPF_INTERPOLATE); return; }
		vel = (vel.xy * 0.45, vel.z * -0.32);
		turn *= 0.35;
	}
}
// the knight's sword, and his glove still holds it. He isn't in it any more
class WhFallen : Actor
{
	int falls;
	Default { Radius 4; Height 4; Scale 0.5; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +ROLLSPRITE +ROLLCENTER +DONTSPLASH }
	States { Spawn: KSWL A -1; Stop; }
	override void Tick()
	{
		if (!isFrozen()) WhPiece.Juice(self, 12, 0, falls == 0 ? 7 : 40);
		if (isFrozen() || falls <= 0)
		{
			if (!isFrozen() && falls == 0) A_SetRoll(roll + 0.08, SPF_INTERPOLATE);
			return;
		}
		int t = falls++;
		double k = min(1, t / 11.);
		Vector3 to = (DoomPlayer.SWORD_X, DoomPlayer.SWORD_Y, floorz + 1);
		if (t == 1) { way = pos; was = roll; }
		if (t <= 11) SetOrigin((way.xy + (to.xy - way.xy) * k, way.z + (to.z - way.z) * k * k), true);
		else if (t < 32) SetOrigin(to + (0, 0, t < 20 ? 7 * sin((t - 11) * 20) : 2.4 * max(0, sin((t - 20) * 30))), true);
		A_SetRoll(t <= 11 ? was + (360 - was) * k : 360 + 9 * sin((t - 11) * 40) * exp(-(t - 11) * 0.16), SPF_INTERPOLATE);
		if (t == 11)
		{
			A_StartSound("glean/swordfalls", CHAN_AUTO, CHANF_DEFAULT, 1, 0.3);
			for (int i = 0; i < 6; i++)
			{
				let d = Spawn("GleanDust", pos + (AngleToVector(i * 60, 8), 1), ALLOW_REPLACE);
				if (d) d.vel = (AngleToVector(i * 60, 1.6), 0.4);
			}
		}
		if (t > 60) { falls = -2; SetOrigin(to, false); roll = 0; }
	}
	Vector3 way;
	double was;
}

// ---- cut through: he doesn't know it yet. A line across him, and then what is on both sides of it lets go
class GleanCut : Thinker
{
	Actor who;
	DoomPlayer by;
	int t, hurts, tics;
	double lean, way;
	bool up;
	static void Line(DoomPlayer by, Actor m, double lean, bool big)
	{
		Vector2 look = Actor.AngleToVector(by.AngleTo(m)), side = (-look.y, look.x);
		Vector3 mid = m.pos + (-look * (m.radius + 3), m.height * 0.58);
		double wide = m.radius * (big ? 2.1 : 1.5);
		for (double k = -1; k <= 1; k += 0.022)
		{
			double a = 1 - k * k;
			GleanRay.Photon(Level_(by), mid + (side * k * wide * cos(lean), k * wide * sin(lean)), (big ? 3.4 : 2.2) * (0.35 + 0.65 * a), 8, 1, (side * k * 1.5, 0));
		}
	}
	private static LevelLocals Level_(Actor a) { return a.Level; }
	static void On(DoomPlayer by, Actor m, double lean, int hurts, double way, bool up)
	{
		let c = new("GleanCut");
		c.who = m;
		c.by = by;
		c.lean = lean;
		c.hurts = hurts;
		c.way = way;
		c.up = up;
		c.tics = m.tics;
		m.GiveInventory("GleanCutting", 1);
		m.vel = (0, 0, m.vel.z);
		m.tics = -1;
	}
	override void Tick()
	{
		if (Level.isFrozen()) return;
		if (!who || who.health <= 0) { Destroy(); return; }
		t++;
		who.vel.xy = (0, 0);
		if (t < 6) return;
		who.tics = max(1, tics);
		who.TakeInventory("GleanCutting", 1);
		let m = who;
		Destroy();
		if (GleanGore.Cuts(by, m, 1, max(hurts, m.health + 1), way, 5)) return;
		m.DamageMobj(by, by, max(hurts, m.health + m.SpawnHealth() + 1), 'Melee');			// (that much that nothing holds together)
		if (!m) return;
		m.vel.xy = Actor.AngleToVector(way, 5);
		m.vel.z = up ? 9 : 4;
	}
}
class GleanCutting : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNTOSSABLE } }

// ---- the last one: a level arc that opens like a fan, and it goes through all of it. Who dies of it is two
class GleanArcBit : Actor
{
	Default { Radius 1; Height 1; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +DONTSPLASH +BRIGHT }
	States { Spawn: KARC AB -1 Bright; Stop; }
	override void Tick() {}
}
class GleanSlash : Thinker
{
	DoomPlayer by;
	Vector3 at;
	double way, wide, gone;
	double first, most, far, size;	// how wide it starts, how wide it gets, how far it goes, how thick it is
	int t, n, much;
	bool met;				// (the first of them gets the picture)
	bool up;				// it stands on its edge: tall, and no wider than a man
	Array<Actor> hit;
	Array<GleanArcBit> bits;
	double fast;
	const SPAN = 72.;
	static void Goes(DoomPlayer mo, int n)
	{
		let s = new("GleanSlash");
		s.fast = 25;
		s.by = mo;
		s.n = n;
		s.way = mo.angle;
		s.at = (mo.pos.xy, mo.pos.z + 34);
		s.up = true;
		s.first = s.wide = 60;
		s.most = 190;
		s.far = 1150;
		s.size = 1;
		s.much = 300 + 40 * n;
		if (mo.hopFinalLong > DoomPlayer.FINAL_GOES) s.fast = 14;			// (time has only just begun to run again)
	}
	// the small one, off the blade when it was held back in a slide: every arrow in it carries it further
	static void Small(DoomPlayer mo, int n, double charge, Array<Actor> had)
	{
		let s = new("GleanSlash");
		s.fast = 25;
		double k = 0.45 + 0.55 * charge;
		s.by = mo;
		s.n = n;
		s.way = mo.angle;
		s.at = (mo.pos.xy, mo.pos.z + 34 * mo.player.crouchfactor + 4);
		s.first = s.wide = 30;
		s.most = (70 + 22 * n) * k;
		s.far = (160 + 90 * n) * k;
		s.size = 0.5 + 0.03 * n;
		s.much = int((60 + 22 * n) * k);
		s.hit.Copy(had);				// (who had the steel doesn't get the light as well)
	}
	private void A_Shakes() { by.A_QuakeEx(5, 5, 5, 12, 0, 64, "", QF_SCALEDOWN); }
	private void Ends()
	{
		for (int i = 0; i < bits.Size(); i++) if (bits[i])
		{
			if (i % 6 == 0) GleanArcade.Bits(bits[i].pos, 2, 5, 4, 3, 16, 5, i % 6);
			bits[i].Destroy();
		}
		Destroy();
	}
	override void Tick()
	{
		if (!by) { Ends(); return; }
		if (Level.isFrozen()) return;
		t++;
		Vector2 on = Actor.AngleToVector(way), side = (-on.y, on.x);
		FLineTraceData d;
		bool ends = gone > far;
		by.LineTrace(way, gone + fast + 20, 0, TRF_THRUACTORS, 30, 0, 0, d);
		if (d.HitType == TRACE_HitWall && t > 1 && d.Distance < gone + fast) ends = true;
		gone += fast;
		at.xy += on * fast;
		wide = min(most, first + gone * (up ? 0.36 : 0.62));
		// whoever stands in it
		Array<Actor> who;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 64, wide + 80, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!m.bShootable || m.health <= 0 || m == by || m.player || hit.Find(m) != hit.Size()) continue;
			Vector2 off = m.pos.xy - at.xy;
			double along = off dot on, aside = abs(off dot side);
			if (up)
			{
				if (along < -fast - m.radius - 24 || along > m.radius + 12 || aside > (by.hopScene == DoomPlayer.SCENE_Still && m == by.hopBig ? 22 : 11) + m.radius) continue;
				if (m.pos.z > at.z + wide || m.pos.z + m.height < at.z - wide || !by.CheckSight(m, SF_IGNOREVISIBILITY)) continue;
				who.Push(m);
				continue;
			}
			if (along < -fast - m.radius - wide * 0.5 || along > m.radius + 12 || aside > wide + m.radius) continue;
			if (m.pos.z > at.z + 70 || m.pos.z + m.height < at.z - 60) continue;
			if (!by.CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		if (up)
		{
			// and what flies at you: that, too
			Array<Actor> shots;
			let mi = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
			Actor b;
			while (b = Actor(mi.Next())) if (b.bMissile && b.target && b.target != by)
			{
				Vector2 off = b.pos.xy - at.xy;
				if (abs(off dot on) < fast * 2 + 20 && abs(off dot side) < 34) shots.Push(b);
			}
			for (int i = 0; i < shots.Size(); i++) { GleanArcade.Bits(shots[i].pos, 6, 5, 4, 4, 18, 4); shots[i].Destroy(); }
		}
		for (int i = 0; i < who.Size(); i++)
		{
			let m = who[i];
			if (!m) continue;
			hit.Push(m);
			// the more is gone of him already the less is left to hold him
			int hurts = much + (size < 1 ? 0 : min(900, int(max(0, m.SpawnHealth() - m.health) * 0.35)));
			GleanArcade.Bits(m.pos + (0, 0, m.height * 0.6), 10, 8, 6, 8, 22, 5);
			if (up)
			{
				// through the middle of him, and he is two, however big he is
				bool large = GleanGore.Large(m), exact = abs((m.pos.xy - at.xy) dot side) <= (large ? max(7, m.radius * 0.3) : m.radius * 0.8);
				// (in the warehouse it is enough that you have hit him: that is what you are to see there)
				if (by.hopScene == DoomPlayer.SCENE_Still && m == by.hopBig) exact = true;
				if (large && m.bIsMonster && n >= 6) hurts = exact ? max(hurts, m.health + 1) : max(hurts, m.health * 7 / 10);
				if (m.bIsMonster && exact && hurts >= m.health)
				{
					m.A_StartSound("glean/cuthit", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.7);
					if (GleanGore.Cuts(by, m, 3, hurts, way, 4, true)) { A_Shakes(); if (!met) { met = true; by.Impact(null, 1); } continue; }
				}
			}
			else if (m.bIsMonster && hurts >= m.health && GleanGore.Cuts(by, m, 1, hurts, by.AngleTo(m), 4)) continue;
			GleanDrop.Burst(by, m.pos + (0, 0, m.height * 0.6), 24, 6);
			m.DamageMobj(by, by, hurts, 'Melee');
			if (m && m.bIsMonster && m.health > 0) by.Throw(m, way, size < 1 ? 9 : 18, 0.8, false, 20);
		}
		if (ends) { Ends(); return; }
		// what you see: slabs of color side by side, thick in the middle, and two paler ones behind it
		int many = int(clamp(wide * 2 * SPAN * 0.0174533 / 5.5, size < 1 ? 26 : 44, 110)), need = many * 3;
		while (bits.Size() < need)
		{
			let b = GleanArcBit(Actor.Spawn("GleanArcBit", at, NO_REPLACE));
			if (!b) break;
			bits.Push(b);
		}
		for (int i = 0; i < bits.Size(); i++)
		{
			let b = bits[i];
			if (!b) continue;
			int l = i % 3, j = i / 3;
			double u = (j + 0.5) / many * 2 - 1, a = u * SPAN, r = wide * (1 - 0.07 * l), thick = (1 - u * u) ** 0.7;
			if (j >= many || t < 2) { b.A_SetRenderStyle(0, STYLE_Translucent); continue; }
			if (up)
			{
				// (the same ribbon, standing)
				b.SetOrigin((at.xy + on * ((cos(a) - 1) * r * 0.95 - l * 7), at.z + sin(a) * r), t > 2);
				b.bWallSprite = true;
				b.angle = way;
b.scale = (max(0.12, (l == 0 ? 1.5 : l == 1 ? 0.75 : 0.28) * thick * (0.55 + gone / 130)), wide * 2 * SPAN * 0.0174533 / many / 2.9);
				b.A_SetTranslation(DoomPlayer.SteelName((int(abs(u) * 11) + int(GleanArcade.Clock(Level.maptime)) + l * 4) % 12));
				b.A_SetRenderStyle(1, STYLE_Normal);
				b.frame = 1;
				continue;
			}
			Vector2 p = at.xy + on * (cos(a) - 1) * r * 0.95 + side * sin(a) * r - on * l * 7;
			b.SetOrigin((p, at.z - 1.5 * l), t > 2);
			b.bWallSprite = true;					// (a ribbon bent round him, no cards turned to his face: those leave gaps at the ends)
			b.angle = way + a;
			b.scale = (wide * 2 * SPAN * 0.0174533 / many / 2.9, max(0.12, (l == 0 ? 1.7 : l == 1 ? 0.8 : 0.28) * thick * size * (0.55 + gone / 120) * (size < 1 ? clamp((far - gone) / 90, 0.25, 1) : 1)));
			b.A_SetTranslation(DoomPlayer.SteelName((int(abs(u) * 11) + int(GleanArcade.Clock(Level.maptime)) + l * 4) % 12));
			b.A_SetRenderStyle(1, STYLE_Normal);			// (each one smaller, and before the one it follows: a rainbow in a rainbow)
			b.frame = 0;
		}
		if (up)
		{
			// it goes through the floor as well: sparks along the line
			double low = Level.PointInSector(at.xy).floorplane.ZatPoint(at.xy);
			GleanArcade.Bits((at.xy, low + 2), 5, 3, 7, 5, 20, 5);
			GleanArcade.Bits(at + (0, 0, frandom[Sword](-0.2, 0.9) * wide), 3, 5, 3, 4, 18, 4);
		}
		else if (t % 2 == 0) for (int i = 0; i < 3; i++) GleanArcade.Bits(at + (side * frandom[Sword](-1, 1) * wide * 0.8 - on * 30, 0), 2, 4, 3, 4, 18, 4);
		GleanArcade.Flare(at, (t / 2) % 6, size < 1 ? 70 : 120, 3);
	}
}
// what goes off the point of it when it is whole and burns: a ball of her fire
class GleanBladeBall : Actor
{
	Default
	{
		Radius 8; Height 12; Speed 34; Projectile; +BRIGHT +FORCEXYBILLBOARD
		DamageFunction 60;
		DeathSound "glean/bladeburst";
		Scale 1;
		Obituary "$OB_MPFIST";
	}
	States
	{
	Spawn: GFBD ABCDEFGH 2 Bright; Loop;
	Death: TNT1 A 1 Bright Bursts(); Stop;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen() || !bMissile) return;
		int age = GetAge();
		A_SetScale(age < 2 ? 0.6 : 1.5);			// (not in front of your own eyes)
		if (age < 3) return;
		for (int i = 0; i < 4; i++) GleanBladeFlame.At(pos - vel * (0.3 + i / 4.) + (frandom[Sword](-4, 4), frandom[Sword](-4, 4), frandom[Sword](-3, 5)), vel * 0.45 + (0, 0, 0.25), frandom[Sword](0.8, 1.35), age * 5 + i * 3);
		if (age % 2 == 0) GleanArcade.Bits(pos, 2, 1.5, 1.5, 3, 14, 4);
	}
	void Bursts()
	{
		A_Explode(36, 84, 0);
		for (int i = 0; i < 12; i++) GleanBladeFlame.At(pos + (0, 0, 4), (Actor.AngleToVector(i * 30, frandom[Sword](1.5, 4)), frandom[Sword](-0.5, 3.5)), frandom[Sword](1.6, 2.8), i);
		GleanArcade.Bits(pos, 14, 7, 6, 5, 22, 5);
		GleanArcade.Flare(pos, Level.maptime % 6, 90, 6);
	}
}
class GleanBladeFlame : Actor
{
	int hue;
	Default { Radius 1; Height 1; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +DONTSPLASH +BRIGHT }
	States
	{
	Spawn: GFBA ABCDEFGH 2 Bright; Stop;
	Looks: GFBB A 0; GFBC A 0; Stop;
	}
	static void At(Vector3 where, Vector3 go, double size, int hue)
	{
		let f = GleanBladeFlame(Actor.Spawn("GleanBladeFlame", where, NO_REPLACE));
		if (!f) return;
		f.vel = go;
		f.hue = hue;
		f.A_SetScale(size);
		f.bXFlip = (hue & 1) != 0;
		static const Name looks[] = { 'GFBA', 'GFBB', 'GFBC' };
		f.sprite = Actor.GetSpriteIndex(looks[((hue % 3) + 3) % 3]);
	}
	override void Tick()
	{
		let was = sprite;
		Super.Tick();
		if (!bDestroyed) sprite = was;
	}

}
