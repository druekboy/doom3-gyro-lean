// Gyro Lean: the knight's sword. He came to kill the dragon with it; then her machine burst, and it broke. What is missing of it is her: every arrow
// you have makes it longer. You can't run out of it, and you can't be without it: with no arrows it is a stump, and one hop later it isn't.
//  fire: three cuts, one after the other, and each carries you on. With the third you leap, and who is near when you come down flies.
//    A cut takes an arrow with it. Kill somebody with it and you have it back.
//  alt fire: her thread goes out, to whoever or whatever is before you, and pulls you there. With jump held: up, onto what is ahead of you.
//    In the air, with crouch held: straight down.
//  ult: the pieces come back, and it is whole, and more than that. The moment it closes nothing gets past it, and what comes then goes back
//    (Parry, gyrolean_arcade.zs: no other gun can do that). Every cut is free, and wide. And at the end of it all of it goes out in one.
// The pictures: sculpt/swordart.py. Where the blade runs in them: gyrolean_swordat.zs. What is light in it is drawn here (SwordDraw)
extend class DoomPlayer
{
	bool hopSword;					// it is yours
	int hopCutNext, hopCutWaits;		// which cut comes next, 0 to 2; and how long it waits for it
	int hopCut, hopCutTic;			// the cut you are in, 1 to 3, 4: the last one; and since when
	bool hopCutPaid, hopCutOut;		// it took an arrow; it is through: from here on you may do something else
	int hopCutKills;
	transient Array<Actor> hopCutHit;
	int hopPull;					// tics that her thread has been pulling you
	Actor hopPullWho;
	bool hopPullUp;					// up onto something
	Vector3 hopPullTo, hopPullWas;
	int hopFinal;					// tics into the last one
	int hopWhole;					// tic at which the pieces were back
	int hopFinalWaits;
	int hopPicOf;					// the picture that is up, and if it is the big one
	bool hopPicBig;

	// (where nothing is told you have it from the beginning, like everything else)
	clearscope bool HasSword() const { return hopSword || hopScene == SCENE_None; }
	clearscope bool SwordUp() const { return player && player.ReadyWeapon is "Fist" && HasSword(); }
	// how much of it is there, in arrows
	clearscope int SwordLong() const { return hopAsleep ? 0 : clamp(hopChain, 0, 6); }

	double SwordReach() { return UltOn() ? 176 + 6 * hopUltOf : 74 + 9 * SwordLong(); }

	void SwordBegin(int which)
	{
		hopCut = which;
		hopCutTic = Level.maptime;
		hopCutHit.Clear();
		hopCutOut = false;
		hopCutKills = 0;
		bool ult = UltOn();
		hopCutPaid = !ult && !hopAsleep && HopArrows() && hopChain > 0;
		int had = SwordLong();
		static const Sound cuts[] = { "glean/cut1", "glean/cut2", "glean/cut3" };
		A_StartSound(cuts[clamp(which, 1, 3) - 1], CHAN_WEAPON, CHANF_DEFAULT, 0.9, ATTN_NORM, ult ? 0.78 : frandom[Sword](0.95, 1.06));
		if (ult || had > 0) A_StartSound("glean/cutlight", CHAN_AUTO, CHANF_DEFAULT, ult ? 0.8 : 0.25 + 0.07 * had, ATTN_NORM, ult ? 0.8 : 1.2 - 0.04 * had);
		hopReachNow = SwordReach();
		hopCutHad = ult ? 7 : had;
		// it takes you along: where you are going, or where you look
		UserCmd cmd = player.cmd;
		Vector2 wish = AngleToVector(angle, cmd.forwardmove / 6400.) + AngleToVector(angle - 90, cmd.sidemove / 6144.);
		if (wish.Length() > 1) wish = wish.Unit();
		if (StillHolds()) return;
		Vector2 on = wish.Length() > 0.1 ? wish.Unit() : AngleToVector(angle);
		double speed = vel.xy dot on, much = (which == 3 ? 15 : 11.5) * (ult ? 1.25 : 1);
		if (speed < much) vel.xy += on * (much - max(speed, 0)) * (which == 3 ? 1 : 0.85);
		hopBoost = max(hopBoost, 9);
		hopKeep = max(hopKeep, 30);
		if (which == 3)
		{
			vel.z = max(vel.z, ult ? 9 : 7.5);
			hopFlung = max(hopFlung, 10);
			A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 0.9);
		}
	}
	double hopReachNow;
	int hopCutHad;

	// one third of the way: whoever stands in it
	void SwordSweep(int part)
	{
		double wide = UltOn() ? 84 : 62, from, to;
		if (hopCut == 1) { from = -wide + part * wide * 2 / 3; to = from + wide * 2 / 3; }			// (to the left is more)
		else if (hopCut == 2) { to = wide - part * wide * 2 / 3; from = to - wide * 2 / 3; }
		else { from = -46; to = 46; }
		double reach = hopReachNow * (hopCut == 3 ? 1.1 : 1);
		Array<Actor> who;
		let it = BlockThingsIterator.Create(self, reach + 80);
		while (it.Next())
		{
			let m = it.thing;
			if (m == self || !m.bShootable || m.health <= 0 || hopCutHit.Find(m) != hopCutHit.Size()) continue;
			double far = Distance2D(m) - m.radius - radius * 0.5;
			if (far > reach || m.pos.z > pos.z + height + 40 + reach * 0.5 || m.pos.z + m.height < pos.z - 40 - reach * 0.3) continue;
			double a = deltaangle(angle, AngleTo(m)), more = atan2(m.radius, max(far + radius, 14));
			if (far > 6 && (a + more < from || a - more > to) || far <= 6 && abs(a) > 110) continue;
			if (!CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++) if (who[i]) SwordHit(who[i]);
	}

	void SwordHit(Actor m)
	{
		hopCutHit.Push(m);
		double way = AngleTo(m);
		if (StillStrike(m, way, 16)) return;
		bool ult = UltOn();
		int had = hopCutHad, hurts = ult ? 190 + 14 * hopUltOf : had > 0 ? 105 + 13 * had : 34;
		if (hopCut == 3) hurts = int(hurts * 1.5);
		if (FindInventory("PowerStrength")) hurts = int(hurts * (had > 0 || ult ? 1.8 : 4));
		Vector3 at = m.pos + (0, 0, m.height * 0.58);
		A_StartSound(had > 0 || ult ? "glean/cuthit" : "glean/thud", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, frandom[Sword](0.92, 1.08) * (ult ? 0.85 : 1));
		hopDipping -= 3;
		ChainHit();
		player.BonusCount = max(player.BonusCount, 3);
		// her light goes through him, from one side to the other
		double lean = hopCut == 1 ? 14 : hopCut == 2 ? -14 : 62;
		if (had > 0 || ult) GleanCut.Line(self, m, lean, ult);
		if (!m.bIsMonster)
		{
			m.DamageMobj(self, self, hurts, 'Melee');
			return;
		}
		bool dies = (had > 0 || ult) && hurts >= m.health && !m.bBoss && !m.bInvulnerable;
		if (dies) hopCutKills++;
		if (dies && !(m.FindInventory("GleanCutting")))
		{
			GleanCut.On(self, m, lean, hurts, way, hopCut == 3);
			return;
		}
		m.DamageMobj(self, self, hurts, 'Melee');
		if (!m || m.health <= 0)
		{
			if (!dies) hopCutKills++;
			return;
		}
		if (!m.bBoss && m.FindState("Pain")) m.SetStateLabel("Pain");
		if (hopCut == 3) Throw(m, way, ult ? 24 : 15, ult ? 1.2 : 0.9, false, 16);
		else Throw(m, way, ult ? 15 : 7, 0.2, false, 10);
	}

	// the third one comes down
	void SwordLands()
	{
		if (StillHolds()) return;
		double reach = hopReachNow;
		bool ult = UltOn();
		Vector3 at = (pos.xy + AngleToVector(angle, reach * 0.42), floorz + 1);
		A_QuakeEx(ult ? 5 : 3, ult ? 5 : 3, ult ? 6 : 4, ult ? 12 : 8, 0, 300, "", QF_SCALEDOWN);
		A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, ult ? 0.8 : 1.1);
		for (int i = 0; i < 12; i++)
		{
			let d = Spawn("GleanDust", at + (AngleToVector(i * 30, 14), 4), ALLOW_REPLACE);
			if (d) d.vel = (AngleToVector(i * 30, 5), frandom[Sword](0, 1.5));
		}
		if (hopCutHad > 0) for (int i = 0; i < 54; i++) GleanRay.Photon(Level, at + (AngleToVector(i * 360. / 54, 8), 3), 3.4, 11, 0.9, (AngleToVector(i * 360. / 54, reach / 15), 0));
	}

	// through. What did it bring?
	void SwordOver()
	{
		if (hopCutOut) return;
		hopCutOut = true;
		hopCutNext = hopCut % 3;
		hopCutWaits = Level.maptime + (hopCut == 3 ? 0 : 26);
		if (!hopCutPaid || UltOn()) return;
		if (hopCutKills > 0)
		{
			// it comes back to you
			A_StartSound("glean/kept", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 1.2);
			ChainHold();
			return;
		}
		hopChain = max(0, hopChain - 1);
		hopAltOf = clamp(hopChain, 0, 5);
		hopAltTic = Level.maptime;
	}

	// ---- her thread
	const PULL_FAR = 860.;
	const PULL_FAST = 34.;
	bool PullStart()
	{
		hopDash = 6;
		if (StillHolds()) return false;
		Actor who;
		hopPullUp = false;
		double best = 1e9;
		bool up = !!(player.cmd.buttons & BT_JUMP);
		Vector3 eye = (pos.xy, pos.z + 36), to;
		if (!up)
		{
			let it = BlockThingsIterator.Create(self, PULL_FAR);
			while (it.Next())
			{
				let m = it.thing;
				if (!m.bIsMonster || !m.bShootable || m.health <= 0) continue;
				double far = Distance2D(m), off = abs(deltaangle(angle, AngleTo(m)));
				if (far > PULL_FAR || off > 7 + atan2(m.radius, max(far, 20)) || far < 70) continue;
				if (!CheckSight(m, SF_IGNOREVISIBILITY)) continue;
				double w = far + 14 * off;
				if (w < best) { best = w; who = m; }
			}
			if (who) to = who.pos + (0, 0, who.height * 0.55);
		}
		FLineTraceData d;
		if (!who)
		{
			// up: the furthest thing ahead that you could stand on
			bool found;
			LineTrace(angle, PULL_FAR, 0, TRF_THRUACTORS, 40, 0, 0, d);
			for (double far = 40; up && far < 620; far += 20)
			{
				Vector2 at = pos.xy + AngleToVector(angle, far);
				let s = Level.PointInSector(at);
				double f = s.floorplane.ZAtPoint(at), c = s.ceilingplane.ZAtPoint(at);
				if (f < pos.z + 20 || f > pos.z + 300 || c - f < 58) continue;
				// (and nothing between you and it)
				Vector3 way = ((at, f + 14) - (pos.xy, pos.z + 40));
				FLineTraceData e;
				double pitch_ = -atan2(way.z, way.xy.Length());
				if (LineTrace(angle, way.Length() - 24, pitch_, TRF_THRUACTORS, 40, 0, 0, e) && e.HitType != TRACE_HitNone) continue;
				found = true;
				to = (at + AngleToVector(angle, 10), f + 100);			// (over the edge of it, and then down on it)
				hopPullUp = true;
				break;
			}
			if (!found)
			{
				if (up) LineTrace(angle, PULL_FAR, -34, TRF_THRUACTORS, 40, 0, 0, d);
				else LineTrace(angle, PULL_FAR, 0, TRF_THRUACTORS, 34, 0, 0, d);
				to = d.HitLocation;
				if (d.HitType == TRACE_HitNone || d.Distance > PULL_FAR - 1) to = eye + (AngleToVector(angle, PULL_FAR * 0.6), up ? 180 : 0);
				if ((to - eye).Length() < 90) return false;
			}
		}
		if (!ArrowPay()) return false;
		hopPull = 1;
		hopPullWho = who;
		hopPullTo = to;
		hopPullWas = pos;
		A_StartSound("glean/lightdraws", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.3);
		A_StartSound("glean/dodge", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.25);
		return true;
	}
	// true: you are there
	bool PullThink()
	{
		if (hopPull <= 0) return true;
		int t = ++hopPull;
		if (hopPullWho && hopPullWho.health > 0) hopPullTo = hopPullWho.pos + (0, 0, hopPullWho.height * 0.55);
		Vector3 me = pos + (0, 0, 34), to = hopPullTo - me;
		double far = to.Length(), near = hopPullWho ? hopPullWho.radius + 52 : 46;
		bool there = far < near + PULL_FAST * 0.6, stuck = t > 5 && (pos - hopPullWas).Length() < 5;
		hopPullWas = pos;
		// the line itself
		Vector2 look = AngleToVector(angle);
		Vector3 hand = (pos.xy + look * 20 + (look.y, -look.x) * 9, player.viewz - 9), on = hopPullTo - hand;
		int n = int(clamp(on.Length() / 5, 4, 150));
		for (int i = 0; i < n; i++)
		{
			double k = (i + frandom[Sword](0, 1)) / n;
			Vector3 at = hand + on * k;
			double a = k * 1500 + t * 50, wide = 2.2 * sin(180 * k) * max(0, 1 - t / 9.);
			GleanRay.Photon(Level, at + (look.y * cos(a) * wide, -look.x * cos(a) * wide, sin(a) * wide), clamp(k * on.Length() * 0.010, 0.25, 3), 2, 0.95);
		}
		if (t < 4) { vel *= 0.5; return false; }			// it has to get there first
		if (there || stuck || t > 42)
		{
			hopPull = 0;
			double speed = vel.xy.Length();
			if (hopPullUp)
			{
				vel.xy = AngleToVector(angle, 8);
				vel.z = 3;
			}
			else if (!hopPullWho) vel.z = clamp(vel.z, 5, 9);
			else
			{
				vel.xy *= 0.45;
				vel.z = max(vel.z, 3);
			}
			hopBoost = 14;
			hopKeep = max(hopKeep, 45);
			hopFlung = max(hopFlung, 6);
			hopDash = 8;
			return true;
		}
		vel = to / far * min(PULL_FAST, PULL_FAST * (0.45 + 0.14 * (t - 4)));
		bOnMobj = false;
		player.onground = false;
		hopBoost = 12;
		hopKeep = max(hopKeep, 30);
		hopFlung = 4;
		return false;
	}

	// nothing else in your hand
	void SwordTake()
	{
		let w = Weapon(FindInventory("Fist"));
		if (!w || player.ReadyWeapon == w || player.PendingWeapon == w || player.PendingWeapon != WP_NOCHANGE) return;
		player.PendingWeapon = w;
	}

	// ---- whole again
	void SwordThink()
	{
		if (hopScene == SCENE_None) hopSword = true;
		if (hopCutWaits && Level.maptime > hopCutWaits) hopCutNext = hopCutWaits = 0;
		if (hopPull > 0 && (!SwordUp() || health <= 0)) hopPull = 0;
		if (hopFinal > 0) { FinalThink(); return; }
		if (!SwordUp() || !UltOn() || hopSlam > 0)
		{
			hopFinalWaits = 0;
			return;
		}
		if (hopUltAge < 2 && hopWhole < Level.maptime - 20)
		{
			hopWhole = Level.maptime;
			A_StartSound("glean/reforged", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			GleanArcade.Flare(pos + (0, 0, 40), 1, 280, 16);
		}
		// it gives off light, and now and then a spark
		if (Level.maptime % 3 == 0)
		{
			Vector2 look = AngleToVector(angle);
			GleanRay.Photon(Level, (pos.xy + look * 40 + (look.y, -look.x) * frandom[Sword](-6, 16), player.viewz + frandom[Sword](-12, 16)), frandom[Sword](0.5, 1.4), 16, 0.9, vel + (0, 0, 0.4));
		}
		bool asked = hopAsk > 0 && hopUltAge > 24;
		if (asked) hopAsk = 0;
		if (!asked && hopUlt > 10) return;
		// the first time somebody has to be there for it
		if (hopScene == SCENE_Still && hopBig && hopBig.health > 0 && hopStillStep < 5)
		{
			if (hopStillStep < 4 || !CheckSight(hopBig, SF_IGNOREVISIBILITY) || Distance2D(hopBig) > 900)
			{
				hopUlt = max(hopUlt, 10);
				if (++hopFinalWaits < 260) return;
			}
		}
		FinalStart();
	}
	// (gyrolean_charge.zs asks: the clock stands still for it)
	bool FinalWaits() { return hopFinal > 0 || hopFinalWaits > 0 || StillHolds(); }

	void FinalStart()
	{
		hopFinal = 1;
		hopFinalWaits = 0;
		hopUlt = max(hopUlt, 4);
		hopCut = 4;
		hopCutTic = Level.maptime;
		hopPull = 0;
		player.SetPsprite(PSP_WEAPON, player.ReadyWeapon.FindState("SwFinal"));
		A_StartSound("glean/finaldraw", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
	}
	const FINAL_GOES = 13;
	private void FinalThink()
	{
		int t = ++hopFinal;
		hopKeep = max(hopKeep, 40);
		hopBoost = max(hopBoost, 4);
		if (t < FINAL_GOES)
		{
			// (the first time it looks for him by itself)
			if (hopScene == SCENE_Still && hopStillStep < 5 && hopBig && hopBig.health > 0) A_SetAngle(angle + clamp(deltaangle(angle, AngleTo(hopBig)) * 0.35, -26, 26), SPF_INTERPOLATE);
			vel.xy *= 0.86;
			Vector2 look = AngleToVector(angle);
			for (int i = 0; i < 7; i++)
			{
				// all of it comes together in the blade
				Vector3 to = (pos.xy + look * 34 + (look.y, -look.x) * 20, player.viewz + 4), off = (frandom[Sword](-60, 60), frandom[Sword](-60, 60), frandom[Sword](-30, 40));
				GleanRay.Photon(Level, to + off, frandom[Sword](1, 2.6), 7, 0.9, -off / 7 + vel);
			}
			return;
		}
		if (t == FINAL_GOES) FinalGoes();
		if (t < FINAL_GOES + 9) return;
		hopFinal = 0;
	}
	private void FinalGoes()
	{
		int n = clamp(hopUltOf, 1, 6);
		A_StartSound("glean/finalgoes", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		A_QuakeEx(4 + n * 0.6, 4 + n * 0.6, 4 + n * 0.6, 16, 0, 64, "", QF_SCALEDOWN);
		hopNeonTic = Level.maptime;
		GleanSlash.Goes(self, n);
		vel.xy -= AngleToVector(angle, pos.z > floorz + 1 ? 9 : 4);
		if (hopScene == SCENE_Still && hopStillStep < 5)
		{
			// the cyberdemon learns what it is
			hopStillStep = 5;
			if (hopBig && hopBig.health > 1700)
			{
				GleanCut.Line(self, hopBig, 8, true);
				hopBig.health = 1600;
				hopBig.A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, 0.1, 1.15);
				if (hopBig.FindState("Pain")) hopBig.SetStateLabel("Pain");
			}
		}
	}
	// and it breaks, as it has broken before
	void FinalOver()
	{
		hopUlt = 0;
		hopChain = 0;
		Vector2 look = AngleToVector(angle);
		Vector3 at = (pos.xy + look * 30 + (look.y, -look.x) * -8, player.viewz - 4);
		A_StartSound("glean/bladebreaks", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		for (int i = 0; i < 40; i++) GleanRay.Lets(Level, at + (frandom[Sword](-9, 9), frandom[Sword](-9, 9), frandom[Sword](-5, 9)), (look * 2, 0.4) + vel * 0.5, 1.1);
	}

	// ---- what you see of her in it: drawn over the picture, as fine as the screen is
	private ui static Vector2 SwordPoint(bool big, int pic, int i)
	{
		return big ? (SwordAt1(pic, i * 2), SwordAt1(pic, i * 2 + 1)) : (SwordAt0(pic, i * 2), SwordAt0(pic, i * 2 + 1));
	}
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
		Ray2(t, a, b, 2.5 * k, 0.9 * much, 1.2 * k);
		Ray2(t, a, b, 7 * k, 0.24 * much, 3 * k);
		Ray2(t, a, b, 20 * k, 0.055 * much, 8 * k);
	}
	ui static void SwordDraw(DoomPlayer mo, double frac)
	{
		if (!mo.SwordUp() || mo.health <= 0 || players[consoleplayer].camera != mo || (mo.player.cheats & CF_CHASECAM) || automapactive) return;
		let psp = mo.player.FindPSprite(PSP_WEAPON);
		if (!psp || !psp.CurState) return;
		if (int(psp.Sprite) != mo.hopPicOf) return;
		bool big = mo.hopPicBig;
		int pic = psp.Frame;
		let t = TexMan.CheckForTexture("GNPHO", TexMan.Type_Any);
		double sy = Screen.GetHeight() / 200., sx = Screen.GetHeight() / 240., k = Screen.GetHeight() / 720., now = Level.maptime + frac;
		Vector2 off = (psp.oldx + (psp.x - psp.oldx) * frac, psp.oldy + (psp.y - psp.oldy) * frac) + SwordBob(mo, frac), mid = (Screen.GetWidth() / 2., 0);
		Vector2 p[25];
		for (int i = 0; i < (big ? 25 : 13); i++)
		{
			Vector2 v = SwordPoint(big, pic, i) + off;
			p[i] = (mid.x + (v.x - 160) * sx, (v.y - 32) * sy);
		}
		double beat = 0.88 + 0.12 * sin(now * 9);
		SwordTrail(mo, big, now, off, mid, sx, sy, k, t);
		if (big)
		{
			double come = clamp((now - mo.hopWhole) / 9., 0, 1);
			for (int i = 1; i < 5; i++) Light2(t, p[i], p[i + 1], k, 0.9 * beat);
			for (int s = 0; s < 2; s++)
			{
				int a = s ? 9 : 6;
				Light2(t, p[a], p[a + 1], k * 1.15, beat);
				Light2(t, p[a + 1], p[a + 2], k * 1.15, beat);
				Light2(t, p[a + 2], p[12], k * 1.15, beat);
			}
			for (int i = 0; i < 4; i++) for (int j = 0; j < 2; j++) Light2(t, p[13 + i * 3 + j], p[14 + i * 3 + j], k * 1.1, 0.7 + 0.5 * sin(now * 14 + i * 80));
			Light2(t, p[0], p[3], k, 0.7);
			Ray2(t, p[3], p[12], 46 * k, 0.07 * beat, 14 * k);
			Ray2(t, p[12], p[12] + (1, 0), 15 * k, 0.9 * beat, 2);
			if (come < 1) { Ray2(t, p[0], p[12], 70 * k * (1 - come) + 8 * k, 0.35 * (1 - come), 9 * k); }
			return;
		}
		// winding up: it grows out of the break, one piece with each arrow that goes in
		double n = mo.hopWind > 0 ? max(mo.hopLocked, 0) : mo.SwordLong();
		if (n <= 0)
		{
			// (there is always a spark left in it)
			Ray2(t, p[3], p[3] + (1, 0), 2.2 * k, 0.5 + 0.4 * sin(now * 5), 2);
			return;
		}
		double grown = clamp((now - mo.hopGrewTic) / 7., 0, 1), f = (n - 1 + grown) / 6.;
		for (int i = 1; i < 5; i++) Light2(t, p[i], p[i + 1], k, 0.8 * beat);
		Light2(t, p[0], p[3], k * 0.9, 0.45 + 0.05 * n);
		Vector2 e[2];
		for (int s = 0; s < 2; s++)
		{
			int a = s ? 9 : 6;
			Vector2 q[4];
			for (int i = 0; i < 3; i++) q[i] = p[a + i];
			q[3] = p[12];
			double all = (q[1] - q[0]).Length() + (q[2] - q[1]).Length() + (q[3] - q[2]).Length(), left = all * f;
			for (int i = 0; i < 3 && left > 0; i++)
			{
				double l = (q[i + 1] - q[i]).Length();
				if (l <= 0) continue;
				Vector2 to = q[i] + (q[i + 1] - q[i]) * min(1, left / l);
				Light2(t, q[i], to, k, beat);
				left -= l;
				e[s] = to;
			}
		}
		if (f < 0.99) Light2(t, e[0], e[1], k * 0.8, 0.8);
		// and dust between them, that goes up it
		for (int i = 0; i < int(7 * n); i++)
		{
			double u = (i * 0.6180339 + now * 0.011) % 1., v = (i * 0.7548777) % 1.;
			Vector2 a = p[6] + (e[0] - p[6]) * u, b = p[9] + (e[1] - p[9]) * u, at = a + (b - a) * (0.1 + 0.8 * v);
			Ray2(t, at, at + (1, 0), k * (0.8 + 1.1 * ((i * 7919) % 10) * 0.1), 0.25 + 0.5 * abs(sin(now * 6 + i * 50)), 2);
		}
		Ray2(t, (p[6] + p[9]) / 2, (e[0] + e[1]) / 2, 30 * k, 0.05 * beat, 12 * k);
		Ray2(t, (e[0] + e[1]) / 2, (e[0] + e[1]) / 2 + (1, 0), 7 * k, 0.8, 2);
	}
	// the way it has just come: a crescent
	private ui static void SwordTrail(DoomPlayer mo, bool big, double now, Vector2 off, Vector2 mid, double sx, double sy, double k, TextureID t)
	{
		static const int pics[] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 };
		static const double at[] = { 0, 2, 3, 5, 0, 2, 3, 5, 0, 5, 6, 8 };
		int c = mo.hopCut;
		if (c < 1) return;
		double age = now - mo.hopCutTic, n = mo.hopCutHad;
		if (c == 4) { age -= FINAL_GOES - 2; c = 1; n = 8; }
		else if (big) age *= 1.35;
		if (n <= 0 || age < 1.4 || age > 13) return;
		int first = (c - 1) * 4;
		double end = min(age, at[first + 3] + 0.4), fade = clamp((13 - age) / 7., 0, 1);
		for (int j = 0; j < 46; j++)
		{
			double when = end - j * 0.085;
			if (when < 0.8) break;
			int i = first;
			while (i < first + 2 && when > at[i + 1]) i++;
			double f = clamp((when - at[i]) / (at[i + 1] - at[i]), 0, 1), a = (1 - j / 46.) ** 1.6 * fade;
			Vector2 p0 = SwordPoint(big, pics[i], 3), p1 = SwordPoint(big, pics[i + 1], 3), q0 = SwordPoint(big, pics[i], 12), q1 = SwordPoint(big, pics[i + 1], 12);
			Vector2 root = p0 + (p1 - p0) * f + off, tip = q0 + (q1 - q0) * f + off;
			if (!big) tip = root + (tip - root) * (0.25 + 0.125 * n);
			Vector2 r = (mid.x + (root.x - 160) * sx, (root.y - 32) * sy), e = (mid.x + (tip.x - 160) * sx, (tip.y - 32) * sy);
			r = r + (e - r) * (0.15 + 0.65 * j / 46.);
			Ray2(t, r, e, (big ? 15 : 9) * k, 0.22 * a, (big ? 12 : 8) * k);
			Ray2(t, e, e + (1, 0), (big ? 6 : 4) * k, a, 2);
		}
	}
}

// ---- a piece of her machine. It hangs there, until somebody lets go of it
class WhPiece : Actor
{
	Vector3 go;
	double turn;
	int falls;
	Default { Radius 2; Height 2; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +ROLLSPRITE +ROLLCENTER +DONTSPLASH }
	States { Spawn: KSHD ABCDEFGH -1; Stop; }
	override void Tick()
	{
		if (isFrozen() || falls < 0) return;
		if (falls == 0)
		{
			A_SetRoll(roll + turn * 0.004, SPF_INTERPOLATE);			// (nothing is ever quite still)
			return;
		}
		if (falls > 1) { falls--; return; }
		go.z -= 1;
		Vector3 to = pos + go;
		double low = CurSector.floorplane.ZAtPoint(to.xy) + 1.5;
		if (to.z <= low)
		{
			to.z = low;
			if (go.z < -3) { go = (go.xy * 0.5, -go.z * 0.28); turn *= 0.5; }
			else
			{
				falls = -1;
				SetOrigin(to, true);
				return;
			}
		}
		SetOrigin(to, true);
		A_SetRoll(roll + turn, SPF_INTERPOLATE);
	}
}
// the knight's sword, and his glove still holds it. He isn't in it any more
class WhFallen : Actor
{
	int falls;
	Default { Radius 4; Height 4; Scale 0.44; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +ROLLSPRITE +ROLLCENTER +DONTSPLASH }
	States { Spawn: KSWL A -1; Stop; }
	override void Tick()
	{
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
		m.DamageMobj(by, by, max(hurts, m.health + m.SpawnHealth() + 1), 'Melee');			// (that much that nothing holds together)
		if (!m) return;
		m.vel.xy = Actor.AngleToVector(way, 5);
		m.vel.z = up ? 9 : 4;
	}
}
class GleanCutting : Inventory { Default { Inventory.MaxAmount 1; +INVENTORY.UNTOSSABLE } }

// ---- the last one: as wide as the room, and it goes through all of it
class GleanSlash : Thinker
{
	DoomPlayer by;
	Vector3 at;
	double way, wide, gone;
	int t, n;
	Array<Actor> hit;
	const FAST = 36.;
	static void Goes(DoomPlayer mo, int n)
	{
		let s = new("GleanSlash");
		s.by = mo;
		s.n = n;
		s.way = mo.angle;
		s.at = (mo.pos.xy, mo.pos.z + 30);
		s.wide = 90;
	}
	override void Tick()
	{
		if (!by) { Destroy(); return; }
		if (Level.isFrozen()) return;
		t++;
		Vector2 on = Actor.AngleToVector(way), side = (-on.y, on.x);
		FLineTraceData d;
		double go = FAST;
		bool ends = t > 46;
		by.LineTrace(way, gone + FAST + 20, 0, TRF_THRUACTORS, 30, 0, 0, d);
		if (d.HitType == TRACE_HitWall && t > 1 && d.Distance < gone + FAST) ends = true;
		gone += go;
		at.xy += on * go;
		wide = min(150 + 22 * n, wide + 24);
		// whoever stands in it
		let it = ThinkerIterator.Create("Actor", Thinker.STAT_DEFAULT);
		Actor m;
		Array<Actor> who;
		while (m = Actor(it.Next()))
		{
			if (!m.bShootable || m.health <= 0 || m == by || hit.Find(m) != hit.Size()) continue;
			Vector2 off = m.pos.xy - at.xy;
			double along = off dot on, aside = abs(off dot side);
			if (along < -go - m.radius || along > m.radius + 10 || aside > wide + m.radius) continue;
			if (m.pos.z > at.z + 90 || m.pos.z + m.height < at.z - 80) continue;
			if (!by.CheckSight(m, SF_IGNOREVISIBILITY)) continue;
			who.Push(m);
		}
		for (int i = 0; i < who.Size(); i++)
		{
			m = who[i];
			if (!m) continue;
			hit.Push(m);
			// the more is gone of him already the less is left to hold him
			int hurts = 240 + 30 * n + min(900, int(max(0, m.SpawnHealth() - m.health) * 0.35));
			GleanCut.Line(by, m, 0, true);
			if (m.bIsMonster && !m.bBoss && hurts >= m.health) GleanCut.On(by, m, 0, hurts, way, true);
			else
			{
				m.DamageMobj(by, by, hurts, 'Melee');
				if (m && m.bIsMonster && m.health > 0) by.Throw(m, way, 20, 1, false, 20);
			}
		}
		// what you see: a crescent, three lines of it, and light on the floor below
		double flat = by.Level.maptime;
		for (int l = 0; l < 3; l++) for (double a = -74; a <= 74; a += 1.9)
		{
			double r = wide * (1 - 0.05 * l), back = 1 - cos(a), thin = cos(a * 1.18);
			Vector3 p = at + (on * (-back * r * 0.72 - l * 7) + side * sin(a) * r, l * 1.6 + 3 * sin(a * 3 + t * 30));
			GleanRay.Photon(Level, p, (l ? 4.2 : 6.4) * max(0.2, thin), l ? 5 : 3, l ? 0.5 : 1, (on * go * (l ? 0.4 : 1), 0), (0, 0, 0), true);
		}
		if (t % 2 == 0) for (int i = 0; i < 10; i++) GleanRay.Lets(Level, at + (side * frandom[Sword](-1, 1) * wide * 0.9 - on * 20, frandom[Sword](-6, 6)), (on * 9, 0.6), 1.3);
		GleanArcade.Flare(at, 1, 200, 5);
		if (!ends) return;
		for (int i = 0; i < 90; i++) GleanRay.Lets(Level, at + (side * frandom[Sword](-1, 1) * wide * 0.8, frandom[Sword](-8, 20)), (-on * 4, 2), 2.6);
		Destroy();
	}
}
