// Doom Zoom: running along a wall. Whoever flies into one, at whatever angle and whatever he presses, it has him: as fast as he came and as high as he
// was, for a while (glean_wall_time). After that it costs him: little by little he gets slower, and little by little he slips. But it never throws him
// off: as long as there is wall he may stay. Jump, and you are off it, up and away; also right after you touched it, and a moment after you have left it.
// Crouched you touch nothing. Once you have jumped off a wall it won't have you again, until you have stood on the ground or on another wall.
// Where a wall ends and turns away from you its edge is cut off, for your feet, not for your eyes: whoever jumps in the very moment in which he gets past it
// pushes himself off that slant, and it throws him forward. That is as good as a clean hop: an arrow. How exact you have to be is up to the skill.
// Options - Movement has the numbers.

extend class DoomPlayer
{
	int wallSide;					// 0: none, 1: it is at your right, -1: at your left
	int wallTic, wallUsed;			// how long you have been on this one; how much of its time is gone
	int wallLeft;					// when you left it
	double wallFast, wallHigh;		// how fast you are on it; how high you were when it got you
	Vector2 wallNormal, wallGoes;	// away from it, and along it
	Vector3 wallWas;				// the last one: where it stands (its normal, and how far out)
	bool wallJumped;				// you have pushed yourself off it: it won't have you again
	const WALL_COYOTE = 6;			// so long after the end of it a jump still counts
	const WALL_EARLY = 5;			// ... and so long before it

	int cornerTic;					// when you got past the edge of one, and how much earlier than that tic it really was
	double cornerPast, cornerFast;
	Vector2 cornerGoes, cornerNormal;
	// so long before the edge, and after it. In tics
	static double CornerWin()
	{
		static const double most[] = { 0.15, 0.12, 0.09, 0.06, 0.06 };
		return most[clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4)] * TICRATE * WallTune('glean_corner_time');
	}

	bool OnWall() { return wallSide != 0; }
	private static double WallTune(Name what) { let c = CVar.FindCVar(what); return c ? c.GetFloat() : 1; }

	// is there a wall in that direction? Its normal, and how far your side is from it
	private bool, Vector2, double WallAt(double way, double far = 64, double along = 0)
	{
		FLineTraceData d;
		if (!LineTrace(way, far, 0, TRF_THRUACTORS | TRF_NOSKY, 26 * player.crouchfactor, 0, along == 0 ? 0 : along * (wallGoes dot AngleToVector(way - 90)), d) || d.HitType != d.TRACE_HitWall || !d.HitLine) return false, (0, 0), 0;
		Vector2 along = d.HitLine.delta.Unit(), n = (along.y, -along.x);
		if ((pos.xy - d.HitLine.v1.p) dot n < 0) n = -n;
		// (you are a box: how far your middle is off it when you touch it)
		double off = (pos.xy - d.HitLine.v1.p) dot n - radius * (abs(n.x) + abs(n.y));
		return true, n, off;
	}

	// where you will be then: do you really touch it there, or only what it would be if it were longer?
	private bool WallTouch(Vector2 n, double soon)
	{
		Vector2 go = vel.xy * clamp(soon, 0, 1.2), ahead = -n, right = (ahead.y, -ahead.x);
		for (int i = -1; i <= 1; i++)
		{
			FLineTraceData d;
			if (!LineTrace(VectorAngle(ahead.x, ahead.y), 48, 0, TRF_THRUACTORS | TRF_NOSKY, 26 * player.crouchfactor, go dot ahead, (go dot right) + i * (radius - 1), d) || d.HitType != d.TRACE_HitWall || !d.HitLine) continue;
			Vector2 a = d.HitLine.delta.Unit();
			if (abs(a dot n) < 0.1 && d.Distance < radius * (abs(n.x) + abs(n.y)) + 6) return true;
		}
		return false;
	}
	// so far along it from here: still the same wall?
	private bool WallGoesOn(double along)
	{
		bool there;
		Vector2 n;
		double off;
		[there, n, off] = WallAt(VectorAngle(-wallNormal.x, -wallNormal.y), 64, along);
		return there && off <= 20 && (n dot wallNormal) > 0.77;
	}
	// does it end within so many units, and turn away from you there?
	private bool WallEnds(double far)
	{
		FLineTraceData d;
		if (LineTrace(VectorAngle(wallGoes.x, wallGoes.y), far + 1, 0, TRF_THRUACTORS | TRF_NOSKY, 26 * player.crouchfactor, 0, 0, d) && d.HitType == d.TRACE_HitWall) return false;		// (something stands there)
		if (WallGoesOn(far)) return false;
		bool there;
		Vector2 n;
		double off;
		[there, n, off] = WallAt(VectorAngle(-wallNormal.x, -wallNormal.y), 64, far);
		return !there || off > 20 || (n dot wallGoes) > -0.1;
	}
	// you have just got past it
	private void CornerPassed(double fast)
	{
		double a = 0, b = fast * 1.5 + 4;
		if (WallGoesOn(-b)) for (int i = 0; i < 7; i++)
		{
			double m = (a + b) / 2;
			if (WallGoesOn(-m)) b = m;
			else a = m;
		}
		else b = fast * 0.5;
		cornerTic = Level.maptime;
		cornerPast = b / max(fast, 1);
		cornerFast = fast;
		cornerGoes = wallGoes;
		cornerNormal = wallNormal;
	}
	private bool CornerNow() { return cornerTic > 0 && cornerTic <= Level.maptime && cornerPast + Level.maptime - cornerTic <= CornerWin(); }

	// true: the wall has you, and this tic is done
	private bool WallThink(UserCmd cmd, Vector2 wish, double push, double speed, double walk, bool jumpNow)
	{
		if (player.onground || health <= 0 || hopScene != SCENE_None || !CVar.FindCVar('glean_wallrun').GetBool())
		{
			if (wallSide != 0) WallOff();
			if (player.onground) { wallJumped = false; wallUsed = 0; wallWas = (0, 0, 0); wallLeft = cornerTic = 0; }
			return false;
		}
		// the sword has other plans
		bool busy = SwordUp() && (swMove == MV_Float || swMove == MV_Fall || swMove == MV_Stab || swMove == MV_Lunge || swMove == MV_Carry);
		if (wallSide == 0)
		{
			// just off it: that jump still counts
			if (jumpNow && CornerNow()) { CornerHop(); return true; }
			if (jumpNow && wallLeft > 0 && wallLeft != cornerTic && Level.maptime - wallLeft <= WALL_COYOTE) { WallJump(speed); return true; }
			if (busy || hopAir < 2 || (cmd.buttons & BT_CROUCH) || pos.z - floorz < 12) return false;
			// (thrown up by something else than a wall: that comes first)
			if (hopFlung > 0 && vel.z > 8 && (wallLeft <= 0 || Level.maptime - wallLeft > 20)) return false;
			// what you will touch in this very tic, and the first of them: all the way from ahead to both sides of where you fly. Or you lean on it
			bool there, one;
			Vector2 n, n_;
			double off, off_, soon = 1e9, fly = vel.xy.Length();
			if (fly > 0.1) for (int i = -2; i <= 2; i++)
			{
				[one, n_, off_] = WallAt(VectorAngle(vel.x, vel.y) + 45 * i, 64 + fly);
				double into = one ? -(vel.xy dot n_) : 0;
				if (into < 0.05 || off_ > into * 1.15 + 2 || off_ / into >= soon || !WallTouch(n_, off_ / into)) continue;
				soon = off_ / into;
				there = true;
				n = n_;
				off = off_;
			}
			if (!there && push > 0.1)
			{
				[there, n, off] = WallAt(VectorAngle(wish.x, wish.y));
				if (!there || off > 5 + max(0, -(vel.xy dot n)) || wish dot n > -0.3) return false;
			}
			if (!there) return false;
			// the same one again? It has only got what it had left, and not any higher
			Vector3 it = (n, pos.xy dot n - off);
			bool again = wallWas != (0, 0, 0) && (it.xy dot wallWas.xy) > 0.98 && abs(it.z - wallWas.z) < 24;
			if (again && (wallJumped || pos.z > wallHigh + 2)) return false;
			bool goesOn = again && wallLeft > 0 && Level.maptime - wallLeft < 12;			// (only a gap in it)
			if (!again) { wallUsed = 0; wallHigh = pos.z + 40; }
			wallWas = it;
			wallSide = (AngleToVector(angle - 90) dot n) < 0 ? 1 : -1;
			wallTic = 0;
			wallNormal = n;
			// along it, the way you go; and if you don't go, the way you look
			wallGoes = (-n.y, n.x);
			double goes = vel.xy dot wallGoes;
			if (abs(goes) < 1.5) goes = AngleToVector(angle) dot wallGoes;
			if (goes < 0) wallGoes = -wallGoes;
			// it takes nothing off your speed, unless you run straight into it
			double flat = abs(vel.xy dot wallGoes);
			wallFast = flat > speed * 0.35 ? speed : flat;
			wallJumped = false;
			if (!goesOn) FeetGrab(it);
			WallDust(5);
			// (you were quicker than the wall)
			if (hopJumpAge <= WALL_EARLY && hopAir > WALL_EARLY + 1) { WallJump(speed); return true; }
		}
		else
		{
			if (jumpNow)
			{
				if (!CornerNow() && wallFast > 1.5 && WallEnds(wallFast * CornerWin()))
				{
					cornerTic = Level.maptime;
					cornerPast = 0;
					cornerFast = wallFast;
					cornerGoes = wallGoes;
					cornerNormal = wallNormal;
				}
				if (CornerNow()) CornerHop();
				else WallJump(wallFast);
				return true;
			}
			// away from it, or down: it lets go
			double from = push > 0.1 ? wish dot wallNormal : 0;
			bool away = from > 0.3 && cmd.sidemove * wallSide < -1500 || from > 0.5 && cmd.forwardmove < 0 || from > 0.85;
			if (busy || away || (cmd.buttons & BT_CROUCH)) { WallOff(); return false; }
			bool there;
			Vector2 n;
			double off;
			[there, n, off] = WallAt(VectorAngle(-wallNormal.x, -wallNormal.y));
			if (!there || off > 20 || (n dot wallNormal) < 0.6)
			{
				// it ends here. What you have you keep
				if (!there || off > 20 || (n dot wallGoes) > -0.1) CornerPassed(wallFast);
				WallOff();
				return false;
			}
			if (n != wallNormal)
			{
				// (it bends, and you with it. Sharply enough, and away from you: that is an edge too)
				if ((n dot wallNormal) < 0.77 && (n dot wallGoes) > 0) CornerPassed(wallFast);
				Vector2 t = (-n.y, n.x);
				wallGoes = (t dot wallGoes) < 0 ? -t : t;
				wallNormal = n;
			}
			// something in the way
			if (wallTic > 2 && wallFast > 4 && abs(vel.xy dot wallGoes) < wallFast * 0.3) { WallOff(); return false; }
		}
		wallTic++;
		wallUsed++;
		hopAir++;
		hopKeep = max(hopKeep, 12);			// (your arrows are safe)
		int holds = int(round(WallTune('glean_wall_time') * TICRATE)), slips = wallUsed - holds;
		// forward: you run. And who only hangs there stays where he is. When its time is over nothing helps: it drags on you
		double ahead = push > 0.1 ? wish dot wallGoes : 0;
		if (slips > 0) wallFast *= 1 - clamp(WallTune('glean_wall_fade'), 0, 1) * min(1, slips / 35.);
		else if (ahead > 0.3) wallFast += max(0, walk * 1.15 - wallFast) * 0.25;
		else if (ahead < -0.3) wallFast *= 0.9;
		bool there;
		Vector2 n;
		double off;
		[there, n, off] = WallAt(VectorAngle(-wallNormal.x, -wallNormal.y));
		vel.xy = wallGoes * wallFast - wallNormal * (there ? clamp((off - 1) * 0.5, -3, 4) : 0);
		if (slips <= 0) vel.z = vel.z > 0 ? vel.z * 0.78 : vel.z * 0.35;
		else vel.z = max(vel.z - 0.25 * max(1, WallTune('glean_wall_slip')), -WallTune('glean_wall_slip') * min(10, 1.5 * (slips / 35.) ** 1.3));
		Gravity = 0;
		bNoFriction = true;
		hopCarve = 0;
		player.Vel *= 0.9;
		// what you hear: feet, or what they drag when it goes down
		int step = wallFast > 15 ? 7 : 9;
		if (slips > 0)
		{
			if (wallTic % 11 == 0)
			{
				if (ArcadeFeet()) A_StartSound(String.Format("glean/afeet%d", 1 + hopNote % 5), CHAN_AUTO, CHANF_DEFAULT, 0.45, ATTN_NORM, 2. ** (hopNote / 5) * max(0.25, 1 - slips / 90.));		// (it runs down)
				else A_StartSound("glean/slide", CHAN_7, CHANF_DEFAULT, 0.25);
				WallDust(3);
			}
		}
		else if (wallFast > 3 && wallTic % step == 0)
		{
			if (ArcadeFeet()) FeetStep(0.6);
			else A_StartSound(String.Format("glean/boot%d", 1 + wallTic / step % 5), CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, 1.05);
			WallDust(2);
		}
		return true;
	}

	private void WallOff()
	{
		wallSide = 0;
		wallLeft = Level.maptime;
		wallHigh = min(wallHigh, pos.z);
		Gravity = Default.Gravity * (hopGravity > 0 ? hopGravity : 1);
		bNoFriction = false;
	}

	// up, and away from it
	private void WallJump(double speed)
	{
		WallOff();
		double away = 7.5 * WallTune('glean_wall_push');
		Vector2 along = wallGoes * speed;
		vel.xy = along + wallNormal * away;
		vel.z = HOP_JUMP * 1.45 * WallTune('glean_wall_jump') * (hopGravity > 0 ? hopGravity ** 0.35 : 1);
		hopJumpAge = 99;
		hopAir = 1;
		hopFlung = max(hopFlung, 6);			// (strafing into it doesn't take that away again)
		hopKeep = max(hopKeep, 25);
		wallLeft = Level.maptime;
		wallJumped = true;
		if (ArcadeFeet()) Note("aleap", hopNote, 0.7);
		else
		{
			A_StartSound("glean/boot1", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.8);
			A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.55, ATTN_NORM, 1.25);
		}
		WallDust(9);
	}

	// off the slant of its edge
	private void CornerHop()
	{
		double push = WallTune('glean_corner_push'), fast = max(cornerFast, vel.xy dot cornerGoes);
		wallGoes = cornerGoes;
		wallNormal = cornerNormal;
		WallOff();
		vel.xy = cornerGoes * (fast + 9 * push) + cornerNormal * 5 * push;
		vel.z = HOP_JUMP * 1.45 * WallTune('glean_wall_jump') * (hopGravity > 0 ? hopGravity ** 0.35 : 1);
		hopJumpAge = 99;
		hopAir = 1;
		hopFlung = max(hopFlung, 6);
		hopKeep = max(hopKeep, 30);
		wallUsed = 0;
		wallWas = (0, 0, 0);			// (the next one is another one, whichever it is)
		wallLeft = Level.maptime;
		cornerTic = 0;
		// (no arrow for it: how far it throws you is the reward)
		if (ArcadeFeet()) Note("acorner", hopNote, 0.85);
		else A_StartSound("glean/cornerhop", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM);
		A_QuakeEx(1.5, 1.5, 1.5, 5, 0, 64, "", QF_SCALEDOWN);
		WallDust(12);
		Vector3 at = (pos.xy - wallNormal * radius, pos.z + 10);
		if (hopArcade)
		{
			GleanArcade.Bits(at, 16, 7, 5, 4, 20, 5);
			GleanArcade.Flare(at, hopChain % 6, 90, 6);
			return;
		}
		// bits of its edge
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.startalpha = 1;
		p.accel = (0, 0, -0.6);
		for (int i = 0; i < 14; i++)
		{
			int g = random[Wall](60, 130);
			p.color1 = g << 16 | (g - 8) << 8 | (g - 18);
			p.pos = at + (0, 0, frandom[Wall](-6, 10));
			p.vel = (wallGoes * frandom[Wall](-5, 1) + wallNormal * frandom[Wall](-1, 4), frandom[Wall](0, 5));
			p.lifetime = random[Wall](14, 26);
			p.size = frandom[Wall](1.5, 3.5);
			Level.SpawnParticle(p);
		}
	}

	private void WallDust(int n)
	{
		if (hopArcade) { GleanArcade.Bits((pos.xy - wallNormal * radius, pos.z + 6), n, 4, 3, 4, 14, 4); return; }
		FSpawnParticleParams p;
		p.style = STYLE_Translucent;
		p.startalpha = 0.75;
		p.fadestep = -1;
		p.accel = (0, 0, -0.12);
		for (int i = 0; i < n; i++)
		{
			int g = random[Wall](70, 120);
			p.color1 = g << 16 | (g - 8) << 8 | (g - 18);
			p.pos = (pos.xy - wallNormal * (radius - 1) + wallGoes * frandom[Wall](-8, 8), pos.z + frandom[Wall](0, 12));
			p.vel = (wallNormal * frandom[Wall](0.3, 1.6) + wallGoes * frandom[Wall](-1, 1), frandom[Wall](-0.5, 1));
			p.lifetime = random[Wall](12, 24);
			p.size = frandom[Wall](2, 4.5);
			Level.SpawnParticle(p);
		}
	}
}
