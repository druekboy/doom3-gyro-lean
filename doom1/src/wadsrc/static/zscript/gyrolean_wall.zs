// Doom Zoom: running along a wall. Whoever flies into one, at whatever angle and whatever he presses, it has him: as fast as he came and as high as he
// was, for a while (glean_wall_time). Then he slips, faster and faster, and what he had along it is soon gone. Jump, and you are off it, up and away; also right
// after you touched it, and a moment after you have left it. Crouched you touch nothing.
// The same wall only holds what it has left until you have stood on the ground again, or on another wall: you can't climb up a single one.
// Options - Movement has the numbers.

extend class DoomPlayer
{
	int wallSide;					// 0: none, 1: it is at your right, -1: at your left
	int wallTic, wallUsed;			// how long you have been on this one; how much of its time is gone
	int wallLeft;					// when you left it
	double wallFast, wallHigh;		// how fast you are on it; how high you were when it got you
	Vector2 wallNormal, wallGoes;	// away from it, and along it
	Vector3 wallWas;				// the last one: where it stands (its normal, and how far out)
	const WALL_COYOTE = 6;			// so long after the end of it a jump still counts
	const WALL_EARLY = 5;			// ... and so long before it

	bool OnWall() { return wallSide != 0; }
	private static double WallTune(Name what) { let c = CVar.FindCVar(what); return c ? c.GetFloat() : 1; }

	// is there a wall in that direction? Its normal, and how far your side is from it
	private bool, Vector2, double WallAt(double way, double far = 64)
	{
		FLineTraceData d;
		if (!LineTrace(way, far, 0, TRF_THRUACTORS | TRF_NOSKY, 26 * player.crouchfactor, 0, 0, d) || d.HitType != d.TRACE_HitWall || !d.HitLine) return false, (0, 0), 0;
		Vector2 along = d.HitLine.delta.Unit(), n = (along.y, -along.x);
		if ((pos.xy - d.HitLine.v1.p) dot n < 0) n = -n;
		// (you are a box: how far your middle is off it when you touch it)
		double off = (pos.xy - d.HitLine.v1.p) dot n - radius * (abs(n.x) + abs(n.y));
		return true, n, off;
	}

	// true: the wall has you, and this tic is done
	private bool WallThink(UserCmd cmd, Vector2 wish, double push, double speed, double walk, bool jumpNow)
	{
		if (player.onground || health <= 0 || hopScene != SCENE_None || !CVar.FindCVar('glean_wallrun').GetBool())
		{
			if (wallSide != 0) WallOff();
			if (player.onground) { wallUsed = 0; wallWas = (0, 0, 0); wallLeft = 0; }
			return false;
		}
		// the sword has other plans
		bool busy = SwordUp() && (swMove == MV_Float || swMove == MV_Fall || swMove == MV_Stab || swMove == MV_Lunge || swMove == MV_Carry);
		if (wallSide == 0)
		{
			// just off it: that jump still counts
			if (jumpNow && wallLeft > 0 && Level.maptime - wallLeft <= WALL_COYOTE) { WallJump(speed); return true; }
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
				if (into < 0.05 || off_ > into * 1.15 + 2 || off_ / into >= soon) continue;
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
			if (again && (pos.z > wallHigh + 2 || wallLeft > 0 && Level.maptime - wallLeft < 8)) return false;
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
			A_StartSound("glean/step3", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.75);
			WallDust(5);
			// (you were quicker than the wall)
			if (hopJumpAge <= WALL_EARLY && hopAir > WALL_EARLY + 1) { WallJump(speed); return true; }
		}
		else
		{
			if (jumpNow) { WallJump(wallFast); return true; }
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
				WallOff();
				return false;
			}
			if (n != wallNormal)
			{
				// (it bends, and you with it)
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
		if (slips > 0) wallFast *= 1 - clamp(WallTune('glean_wall_drag'), 0, 1);
		else if (ahead > 0.3) wallFast += max(0, walk * 1.15 - wallFast) * 0.25;
		else if (ahead < -0.3) wallFast *= 0.9;
		bool there;
		Vector2 n;
		double off;
		[there, n, off] = WallAt(VectorAngle(-wallNormal.x, -wallNormal.y));
		vel.xy = wallGoes * wallFast - wallNormal * (there ? clamp((off - 1) * 0.5, -3, 4) : 0);
		if (slips <= 0) vel.z = vel.z > 0 ? vel.z * 0.78 : vel.z * 0.35;
		else vel.z = max(vel.z - 0.25 * WallTune('glean_wall_slip'), -WallTune('glean_wall_slip') * min(14, 2 + slips / 9.));
		Gravity = 0;
		bNoFriction = true;
		hopCarve = 0;
		player.Vel *= 0.9;
		// what you hear: feet, or what they drag when it goes down
		int step = wallFast > 15 ? 7 : 9;
		if (slips > 0) { if (wallTic % 11 == 0) { A_StartSound("glean/slide", CHAN_7, CHANF_DEFAULT, 0.25); WallDust(3); } }
		else if (wallFast > 3 && wallTic % step == 0)
		{
			A_StartSound(String.Format("glean/step%d", 1 + wallTic / step % 5), CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, 1.05);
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
		A_StartSound("glean/step1", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 0.8);
		A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.55, ATTN_NORM, 1.25);
		WallDust(9);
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
