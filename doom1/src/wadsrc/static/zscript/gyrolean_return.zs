// Doom Zoom: level one, the second time. Everything you can do is new, and Draco shows it to you where you need it: the first door, a barrel.
// At the end of the level the hole is still there. Time has run back for you, not for it. It takes you into the warehouse once more, and
// this time you can win: they come out of the machines, then he does (gyrolean_serpent.zs), and when it is over the hole shuts and the exit works.
//
// A FIRST DRAFT OF WHAT EVERY FIGHT AT A HOLE COULD BE. The numbers are at the top of each part.

extend class DoomPlayer
{
	// ---------------------------------------------------------------- the lessons on the way
	const DOOR_X = 1536.;			// E1M1's first door, and the hall behind it
	const DOOR_Y = -2496.;
	int hopDoorStep, hopBarrelStep;	// 0 not yet, 1 she shows it, 2 you have done it
	int hopBarrelTic;
	Actor hopBarrel;
	GleanSign hopDoorSign, hopBarrelSign;
	Array<GleanSign> hopBarrelWay;
	Array<Actor> hopStill;			// who holds his breath until it flies
	int hopHole;					// 0 not there yet, 1 it hangs there, 2 you are on your way in, 3 it is shut for good
	int hopHoleTic;

	private Sector FirstDoor() { return Level.PointInSector((DOOR_X + 8, DOOR_Y)); }

	void ReturnClear()
	{
		hopDoorStep = hopBarrelStep = hopBarrelTic = hopHole = hopHoleTic = 0;
		hopBarrel = null;
		hopDoorSign = hopBarrelSign = null;
		hopBarrelWay.Clear();
		hopStill.Clear();
		hopDream = DREAM_None;
		hopBack = hopBackTic = hopBackFall = 0;
		hopDragon = null;
	}

	int hopBreakIn;
	void ReturnThink()
	{
		if (hopBreakIn > 0 && --hopBreakIn == 0) FinalOver();			// (out here it is what it was)
		if (hopHole == 3)
		{
			HoleShuts();
			return;
		}
		if (!(Level.MapName ~== "E1M1")) return;
		HopLessonThink();
		DoorLesson();
		BarrelLesson();
		HoleThink();
	}

	// she shows you a run that somebody has really played: see-through, golden, in front of you, and out of his own eyes in hers
	private void HopLessonThink()
	{
		if (hopLesson != 1 || !hopGhost) return;
		if (hopDream == DREAM_None && hopDreamTic == 0) Dream(DREAM_Hop);
		bool done = hopChain >= 2;
		if (!done && FirstRoom()) return;
		hopLesson = 2;
		DreamEnd(DREAM_Hop, done);
		hopGhost.isLast = true;
	}

	// A door like any other, and your hand can't open it. Your foot can
	private void DoorLesson()
	{
		if (hopDoorStep == 2) return;
		let s = FirstDoor();
		if (hopDoorStep == 0)
		{
			if (pos.x < 1215 || pos.x > DOOR_X || pos.y < -2850 || pos.y > -2400) return;
			hopDoorStep = 1;
			if (hopLesson == 1)
			{
				hopLesson = 2;
				if (hopGhost) hopGhost.isLast = true;
			}
			Dream(DREAM_Door);
			hopDoorSign = GleanSign(Spawn("GleanSign", (DOOR_X - 2, DOOR_Y, s.floorplane.ZAtPoint((DOOR_X, DOOR_Y)) + 36), NO_REPLACE));
			hopDoorSign.angle = 180;
			hopDoorSign.bWallSprite = true;
			hopDoorSign.want = 1;
			hopDoorSign.A_StartSound("glean/lightdraws", CHAN_AUTO, CHANF_DEFAULT, 0.8, 0.5);
			BarrelSet();
		}
		if (hopDream == DREAM_Door && hopDoorSign) EyeThread(hopDoorSign.pos + (-1, 0, 72 * 0.115), clamp((hopDreamTic - 12) / 16., 0, 1));
		if (pos.x < DOOR_X + 40 && s.ceilingplane.ZAtPoint((DOOR_X + 8, DOOR_Y)) - s.floorplane.ZAtPoint((DOOR_X + 8, DOOR_Y)) < 14) return;
		hopDoorStep = 2;
		DreamEnd(DREAM_Door, true);
		if (hopDoorSign) hopDoorSign.Bursts();
	}

	// Behind it stands a barrel, and behind that stand three who look the other way. For a moment everybody holds his breath
	private void BarrelSet()
	{
		hopBarrel = Spawn("ExplosiveBarrel", (1860, -2432, 0), NO_REPLACE);
		if (!hopBarrel) return;
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor m;
		while (m = Actor(it.Next()))
		{
			if (!m.bIsMonster || m.health <= 0 || m.pos.x < 1660 || m.pos.x > 2560 || m.pos.y < -2790 || m.pos.y > -2100) continue;
			m.Deactivate(null);
			hopStill.Push(m);
		}
	}
	private void Breathe()
	{
		for (int i = 0; i < hopStill.Size(); i++) if (hopStill[i]) hopStill[i].Activate(null);
		hopStill.Clear();
	}
	private void BarrelLesson()
	{
		if (hopBarrelStep == 2 || hopDoorStep < 2) return;
		hopBarrelTic++;
		if (hopBarrelStep == 0)
		{
			if (hopBarrelTic < 16) return;
			hopBarrelStep = 1;
			if (hopBarrel && hopBarrel.health > 0)
			{
				Dream(DREAM_Barrel);
				hopBarrelSign = GleanSign(Spawn("GleanSign", hopBarrel.pos + (0, 0, 20), NO_REPLACE));
				hopBarrelSign.scale = (0.084, 0.084);
				hopBarrelSign.A_StartSound("glean/lightdraws", CHAN_AUTO, CHANF_DEFAULT, 0.7, 0.5, 1.2);
				hopBarrelSign.want = 1;
			}
		}
		bool flies = !hopBarrel || hopBarrel.health <= 0 || hopBarrel.vel.xy.Length() > 6;
		bool near_ = false;
		for (int i = 0; i < hopStill.Size(); i++) if (hopStill[i] && Distance2D(hopStill[i]) < (hopStill[i].pos.x > 2200 ? 230 : 130)) near_ = true;
		if (flies || near_ || player.cmd.buttons & BT_ATTACK || hopBarrelTic > 35 * 40)
		{
			Breathe();
			hopBarrelStep = 2;
			DreamEnd(DREAM_Barrel, flies);
			if (hopBarrel && hopBarrel.health > 0) BarrelCord(1, 2, true);
			if (hopBarrelSign) { if (flies) hopBarrelSign.Bursts(); else { hopBarrelSign.want = 0; hopBarrelSign.isGoing = true; } }
			for (int i = 0; i < hopBarrelWay.Size(); i++) if (hopBarrelWay[i]) { hopBarrelWay[i].want = 0; hopBarrelWay[i].isGoing = true; }
			return;
		}
		// It always shows where it would go if you kicked it now
		if (hopBarrelSign) hopBarrelSign.SetOrigin(hopBarrel.pos + (AngleToVector(hopBarrel.AngleTo(self), 13), 20), true);
		if (Distance2D(hopBarrel) < 460) BarrelCord(clamp((hopBarrelTic - 20) / 26., 0, 1), 2);
	}
	// a line of light, from the barrel to where it would come down. gone: it isn't drawn any more, it lets go
	private void BarrelCord(double much, int life, bool gone = false)
	{
		Vector2 way = AngleToVector(AngleTo(hopBarrel)), aside = (way.y, -way.x);
		Vector3 eye = (pos.xy, player ? player.viewz : pos.z + 41);
		double t = Level.maptime;
		for (int i = 0; i < 2; i++)
		{
			double k = 0;
			while (k < much)
			{
				double swing = sin(180 * min(1, k * 1.08));
				Vector3 at = hopBarrel.pos + (way * (14 + 392 * k), 16 + 46 * swing);
				if (at.z < hopBarrel.floorz + 2) break;
				// two of them, round each other, and never far
				double turn = k * 900 - t * 9 + 180 * i, wide = (0.5 + 1.3 * swing);
				at += (aside * cos(turn) * wide, sin(turn) * wide);
				double far = (at - eye).Length();
				if (gone) { if (random[Dream](0, 1)) GleanRay.Lets(Level, at, (way * 3, 0.6), 0.5); }
				else GleanRay.Photon(Level, at, clamp(far * 0.0085, 0.7, 2.8), life, (i ? 0.45 : 0.8) * min(1, 3 * (1 - k) + 0.15));
				k += clamp(far * 0.0024, 0.16, 1.1) * (gone ? 3 : 1) / 392;
			}
		}
		if (gone) return;
		// and what runs along it
		for (int i = 0; i < 4; i++)
		{
			double k = (t / 26. + i / 4.) % 1.;
			for (int n = 0; n < 9; n++)
			{
				double q = k - n * 0.006;
				if (q < 0 || q > much) continue;
				Vector3 at = hopBarrel.pos + (way * (14 + 392 * q), 16 + 46 * sin(180 * min(1, q * 1.08)));
				if (at.z > hopBarrel.floorz + 2) GleanRay.Photon(Level, at, n ? 2.2 - 0.18 * n : 4.2, life, n ? 0.5 - 0.05 * n : 1);
			}
		}
	}

	// ---------------------------------------------------------------- the hole at the end of the level
	const HOLE_SEEN = 640;			// from here on it begins
	// your hand on the switch of the last room: nothing comes of it, as long as that thing hangs out there
	bool HoleHolds(Line l)
	{
		if (hopScene != SCENE_Second || hopHole >= 3 || !(Level.MapName ~== "E1M1")) return false;
		FlipSwitch(l);
		Crack(0.3);
		A_StartSound("glean/doorlock", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NONE, 0.8);
		return true;
	}

	private void HoleThink()
	{
		if (hopHole == 0)
		{
			// it has never gone. You only have to come close enough
			if (pos.y > -3700 || pos.x < 2850 || pos.x > 3150) return;
			hopTear = GleanTear.Open(self);
			if (!hopTear) return;
			hopHole = 1;
			hopHoleTic = 0;
			return;
		}
		if (!hopTear) return;
		hopHoleTic++;
		double d = Distance2D(hopTear);
		bool sees = CheckSight(hopTear);
		// the level's own song goes into it, as soon as you see it
		if (sees && d < HOLE_SEEN) hopHoleSung = true;
		if (hopHoleSung)
		{
			hopTaped = true;
			SceneSong();
		}
		if (random[Tear](0, 90) == 0 && d < 900) Crack(frandom[Tear](0.08, 0.3));
		if (hopHoleTic > 40 && sees && d < HOLE_SEEN && !hopHoleDreamt)
		{
			hopHoleDreamt = true;
			hopHoleTic = 1000;
			Dream(DREAM_Hole);
		}
		if (hopDream == DREAM_Hole && (hopHoleTic > 1000 + 330 || d < 150)) DreamEnd(DREAM_Hole, false);
	}
	bool hopHoleSung, hopHoleDreamt;

	// how far from it there is still paint: it goes the way it came
	const HOME_FROM = 34;
	const HOME_TAKES = 78.;
	const HOME_FAR = 560.;
	const HOME_STAYS = 118.;		// that near to where it was there will always be some of it
	clearscope double PaintHome() const
	{
		return hopHole != 3 ? 9999 : HOME_STAYS + (HOME_FAR - HOME_STAYS) * (1 - clamp((hopHoleTic - HOME_FROM) / HOME_TAKES, 0, 1) ** 1.5);
	}
	private void PaintLets()
	{
		// what has just come off the walls, on its way
		double far = PaintHome();
		Vector3 from = (hopTear.pos.xy, floorz + 30);
		static const Color hues[] = { 0x4a1f9e, 0x5a2bc4, 0x7b3df0, 0x3a167e, 0x5a2bc4, 0xa070ff };
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		for (int i = 0; i < 26; i++)
		{
			FLineTraceData hit;
			double way = frandom[Tear](0, 360), up = frandom[Tear](-32, 30);
			if (!hopTear.LineTrace(way, far + 80, up, TRF_THRUACTORS | TRF_ABSPOSITION, from.z, from.x, from.y, hit)) continue;
			if (hit.Distance < far - 50) continue;
			Vector3 off = hopTear.pos - hit.HitLocation;
			p.lifetime = clamp(int(off.Length() / 17), 6, 22);
			p.pos = hit.HitLocation + off * 0.02;
			// (it hangs on for a moment, and then nothing holds it)
			p.vel = off / p.lifetime * 0.35;
			p.accel = off / p.lifetime * 1.3 / p.lifetime;
			p.size = frandom[Tear](1.6, 5.5);
			p.sizestep = -p.size * 0.6 / p.lifetime;
			p.color1 = random[Tear](0, 9) ? hues[random[Tear](0, 5)] : GleanArcade.Hue(random[Tear](0, 6));
			Level.SpawnParticle(p);
		}
	}

	// it is over: what came out of it goes back in, and the last bit of it clicks
	private void HoleShuts()
	{
		if (!hopTear) return;
		int t = ++hopHoleTic;
		if (t == 30)
		{
			hopTear.shuts = 1;
			A_StartSound("glean/tearshut", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		}
		if (t == HOME_FROM) A_StartSound("glean/paintback", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		if (t > HOME_FROM && t < HOME_FROM + HOME_TAKES) PaintLets();
		if (t > 30 && t < 118 && t % 3 == 0)
		{
			// from all sides
			FSpawnParticleParams p;
			p.style = STYLE_Normal;
			p.flags = SPF_FULLBRIGHT;
			p.color1 = 0xffffff;
			p.startalpha = 1;
			for (int i = 0; i < 5; i++)
			{
				Vector2 off = AngleToVector(frandom[Tear](0, 360), frandom[Tear](60, 220));
				p.texture = TexMan.CheckForTexture(String.Format("GNB%dA0", random[Tear](0, 5)), TexMan.Type_Any);
				p.lifetime = 22;
				p.pos = hopTear.pos + (off, frandom[Tear](-50, 60));
				p.vel = -(off, p.pos.z - hopTear.pos.z) / 22;
				p.size = frandom[Tear](2, 5);
				p.sizestep = -p.size / 26;
				Level.SpawnParticle(p);
			}
		}
		if (t == 121)
		{
			GleanArcade.Flare(hopTear.pos, 4, 260, 14);
			A_QuakeEx(4, 4, 5, 18, 0, 64, "", QF_SCALEDOWN);
			hopTear.Destroy();
			TapeClear();
			// not everything was through. One of them stood in it
			WhHalf.Falls((3008, -4222, floorz + 46), (3012, -4226, floorz + 13), 262);
		}
	}

	// whoever comes here from the menu: the sword, and nothing to shoot with
	void AfterArms()
	{
		hopOwnSword = true;
		if (!FindInventory("Fist")) GiveInventory("Fist", 1);
		for (let it = Inv; it; it = it.Inv) if (it is "Ammo") it.Amount = 0;
	}

	// how the level begins when you come out of it
	void AfterStart()
	{
		SceneSet(SCENE_Second);
		hopSceneTic = GIFT_AT + GIFT_DONE + 40;
		hopLesson = hopDoorStep = hopBarrelStep = 2;
		SceneEmpty();
		Level.killed_monsters = Level.total_monsters;
		hopTear = GleanTear.Open(self);
		if (hopTear)
		{
			hopTear.age = 200;
			hopTear.openUp = hopTear.openWide = 1;
		}
		hopHole = 3;
		hopHoleTic = 0;
		// you have come flying, and it still burns in your hand
		let w = Weapon(FindInventory("Fist"));
		if (hopOwnSword && w)
		{
			player.ReadyWeapon = w;
			player.PendingWeapon = WP_NOCHANGE;
			player.SetPsprite(PSP_WEAPON, w.GetReadyState());
			hopUltGun = w;
			hopUltOf = HOP_MOST;
			hopUlt = 200;
			hopUltAge = 100;
			hopLitTic = Level.maptime - 200;
			swWhole = true;
			hopFinal = hopFinalWaits = hopFinalRest = 0;
			hopBreakIn = 34;
		}
		hopChain = hopHeld = HOP_MOST;
		hopKeep = 260;
		SetOrigin((3008, -4330, 0), false);
		SetZ(floorz);
		ClearInterpolation();
		angle = 90;
		A_SetPitch(0);
		vel = (AngleToVector(270, 7), 4);
		player.health = health = max(health, 100);
		A_SetBlend(0xffffff, 1, 40);
	}

	// ... and when somebody wants to begin right before it
	void LateStart()
	{
		SceneSet(SCENE_Second);
		hopSceneTic = GIFT_AT + GIFT_DONE + 40;
		hopLesson = hopDoorStep = hopBarrelStep = 2;
		SetOrigin((3008, -3850, 0), false);
		SetZ(floorz);
		ClearInterpolation();
		angle = 270;
		A_SetPitch(0);
		Arms();
	}
	private void Arms()
	{
		if (!FindInventory("Shotgun"))
		{
			GiveInventory("Shotgun", 1);
			player.PendingWeapon = Weapon(FindInventory("Shotgun"));
		}
		let shells = FindInventory("Shell");
		if (!shells || shells.Amount < 24) SetInventory("Shell", 24);
		let clips = FindInventory("Clip");
		if (!clips || clips.Amount < 60) SetInventory("Clip", 60);
	}

	// ---------------------------------------------------------------- the fight
	const BACK_NEEDS = 16;			// so many of them have to go before he comes himself
	const BACK_MOST = 9;			// so many are there at once
	const BACK_BETWEEN = 7;			// ... and with him, after each third that he has lost
	enum EBack { BACK_Runs, BACK_Swarm, BACK_Dark, BACK_Dragon, BACK_Won }
	int hopBack, hopBackTic, hopBackNext, hopBackKills, hopBackSaid, hopBackAdds, hopBackFall, hopBackFalls;
	bool hopBackUlt;				// she has told you
	GleanSerpent hopDragon;

	void BackStart()
	{
		SceneClear();
		SceneSet(SCENE_Back);
		hopHeavy = 0;
		hopTries = 1;
		hopBeat = hopBeatWait = hopDesk = hopFight = hopFightEnd = 0;
		hopShotOne = hopBrokeAll = true;
		hopBroke = hopBrokeSaid = hopClap = 0;
		hopPlaying = false;
		hopDoomed = false;
		hopHall = GleanHall.Build();
		hopHall.ShutGate(true);
		hopHall.All(WhCab.GLASS_Dark);
		hopHall.Bright(126);
		Pane(PANE_Eye);
		hopTaped = true;
		hopTapeRate = hopTapeGain = 0;
		vel = (0, 0, 0);
		player.health = health = max(health, 100);
		A_SetPitch(0);
		A_SetBlend(0xffffff, 1, 40);
		A_StartSound("glean/hallhum", CHAN_7, CHANF_LOOPING, 0.45, ATTN_NONE);
		hopStepAt = pos;
		hopBack = BACK_Runs;
		hopBackTic = hopBackKills = hopBackSaid = hopBackAdds = hopBackFalls = 0;
		hopBackUlt = false;
		Arms();
	}

	private void BackStep(int which)
	{
		hopBack = which;
		hopBackTic = 0;
		hopBackNext = 0;
		Console.PrintfEx(PRINT_LOG, "  back: step %d, tic %d, kills %d", which, Level.maptime, hopBackKills);
	}

	private void BackThink()
	{
		if (hopBackFall > 0)
		{
			BackFallThink();
			return;
		}
		int t = ++hopBackTic;
		BackWave();
		switch (hopBack)
		{
		case BACK_Runs:
			// The long way in, and you have your speed. Every glass you pass turns to you
			if (t == 40) Say(SAY_YouHere, true);
			else if (t > 80 && hopBackSaid == 0 && Quiet(26))
			{
				hopBackSaid = 1;
				Say(SAY_YouAgain, true);
				Laugh("glean/taunt", 52, 0.6);
			}
			if (pos.x < 2290) break;
			hopTaped = hopTapeChips = true;
			hopTapeRate = 1;
			hopTapeGain = 0.8;
			hopTapeSpeed = 1.3;
			SongAgain();
			hopHall.All(WhCab.GLASS_Hall);
			Pane(PANE_Tremble);
			A_StartSound("glean/press", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.8);
			BackStep(BACK_Swarm);
			break;
		case BACK_Swarm:
			hopHall.Bright(int(126 + 60. * min(1, hopBackKills / double(BACK_NEEDS))));
			if (t > 24) BackCrawl(BACK_MOST, 24);
			if (hopBackSaid == 1 && hopBackKills >= 5 && Quiet(0)) { hopBackSaid = 2; Say(SAY_Cheating, true); }
			if (hopBackSaid == 2 && hopBackKills >= 11 && Quiet(0)) { hopBackSaid = 3; Say(SAY_Helping, true); }
			if (hopBackKills >= BACK_NEEDS) BackStep(BACK_Dark);
			break;
		case BACK_Dark:
			// enough. He does it himself
			if (t == 1)
			{
				hopHall.All(WhCab.GLASS_Dark);
				hopHall.Bright(10);
				hopTapeRate = 0;
				Pane(PANE_Off);
				A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
				BackGone();
			}
			if (t == 46)
			{
				hopHall.big.frame = 1;
				hopHall.boss.SetOrigin((GleanHall.BIG_X - 150, 0, 150), false);
				hopHall.boss.tint = Color(255, 90, 255, 60);
				hopHall.boss.want = 420;
				hopHall.Bright(60);
				A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 1.6);
			}
			if (t == 74) A_StartSound("glean/serproar", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NONE, 0.8);
			if (t > 70 && t % 16 == 0) A_QuakeEx(1 + (t - 70) / 26., 1 + (t - 70) / 26., 1 + (t - 70) / 26., 10, 0, 64, "", QF_SCALEDOWN);
			if (t < 150) break;
			BackBursts();
			BackStep(BACK_Dragon);
			break;
		case BACK_Dragon:
			BackDragon(t);
			break;
		case BACK_Won:
			// as it was in the good days, for one moment
			if (t == 1)
			{
				hopHall.All(WhCab.GLASS_Play);
				hopHall.Bright(240);
				hopHall.Warm(0xffd8a0);
				hopPlaying = true;
				Pane(PANE_Off);
				hopTapeRate = 0;
				hopHall.boss.want = 0;
				A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
				BackGone();
			}
			if (t == 70) Say(SAY_Wait, true);
			if (t == 188) A_StartSound("glean/tearin", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE, 0.8);
			if (t > 188) hopFlash = clamp((t - 188) / 40., 0, 1);
			if (t < 188)
			{
				// everybody is there: every machine has somebody at it, and all of them win
				if (t % 4 == 0)
				{
					static const Sound sounds[] = { "glean/coin1", "glean/coin2", "glean/coin3", "glean/blip", "glean/gstart", "glean/credit", "glean/coinin", "glean/gshot" };
					let c = hopHall.hall[random[Hall](0, hopHall.hall.Size() - 1)];
					if (c && !c.broken) c.A_StartSound(sounds[random[Hall](0, 7)], CHAN_AUTO, CHANF_DEFAULT, 0.45, 0.5, frandom[Hall](0.85, 1.2));
				}
				if (t % 7 == 0) GleanArcade.Bits(pos + (AngleToVector(angle + frandom[Hall](-50, 50), frandom[Hall](120, 420)), 190), 6, 3, 1, 40, 60, 5);
			}
			if (t == 210)
			{
				let cv = CVar.FindCVar('glean_tutorial');
				if (cv) cv.SetInt(6);
			}
			if (t == 232) HallGo("E1M1");
			break;
		}
	}

	// the glass beside you: it comes on as you run past, one after the other. With arrows on you it plays; without, it says what he wants it to say
	private void BackWave()
	{
		if (hopBack != BACK_Runs || Level.maptime % 3) return;
		for (int i = 0; i < hopHall.front.Size(); i++)
		{
			let c = hopHall.front[i];
			if (c.broken || c.pos.x > 2240 || c.pos.x > pos.x + 340) continue;
			int want = hopHeld > 1 ? WhCab.GLASS_Play : WhCab.GLASS_Hall;
			if (c.glass == want || c.glass != WhCab.GLASS_Dark && (c.pos.x < pos.x - 60 || want == WhCab.GLASS_Hall)) continue;
			if (c.glass == WhCab.GLASS_Dark && c.pos.x > pos.x - 200 && i % 3 == 0) c.A_StartSound("glean/neon", CHAN_AUTO, CHANF_DEFAULT, 0.35, 1.2, 0.85 + 0.06 * (i % 5));
			c.Show(want);
		}
	}

	private void BackCrawl(int most, int every)
	{
		if (hopBackTic < hopBackNext || SwarmCount() >= most) return;
		hopBackNext = hopBackTic + max(8, every - hopBackKills / 2);
		static const class<Actor> who[] = { "Zombieman", "Zombieman", "DoomImp", "ShotgunGuy", "DoomImp", "Demon", "DoomImp", "ShotgunGuy", "Demon", "LostSoul" };
		int from = clamp(hopBackKills / 3, 0, 5);
		HallCrawl(who[clamp(random[Hall](from, from + 4), 0, 9)], hopBackKills < 4);
	}

	// Each one that comes apart gives a machine back. The better you are, the brighter it gets in here
	void BackKilled(Actor m)
	{
		hopBackKills++;
		WhCab best;
		double least = 1e9;
		for (int i = 0; i < hopHall.hall.Size(); i++)
		{
			let c = hopHall.hall[i];
			if (c.broken || c.glass == WhCab.GLASS_Play || c.pressed > 0) continue;
			double d = c.Distance2D(m);
			if (d < least) { least = d; best = c; }
		}
		if (best)
		{
			best.Show(WhCab.GLASS_Play);
			best.pressed = 12;
			best.A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_DEFAULT, 0.4, 0.8, 1.2);
		}
		// and something for your gun, or for you
		if (hopBackKills % 2 == 0 && hopScene != SCENE_Still) Spill(m, hopBackKills % 4 == 0 || !FindInventory("Shotgun") ? "Clip" : "Shell");
		if (health < 70 || hopBackKills % 3 == 0) for (int i = 0; i < (health < 50 ? 4 : 2); i++) Spill(m, "GleanBottle");
	}

	private void BackGone()
	{
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory m;
		Array<Actor> gone;
		while (m = Inventory(it.Next())) if (m.owner && m.owner.health > 0 && !(hopScene == SCENE_Still && m.owner == hopBig)) gone.Push(m.owner);
		let ti = ThinkerIterator.Create("GleanCrawler");
		Actor c;
		while (c = Actor(ti.Next())) gone.Push(c);
		ti = ThinkerIterator.Create("GleanVenom");
		while (c = Actor(ti.Next())) gone.Push(c);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			GleanArcade.Blast(gone[i].pos + (0, 0, 28), 0.8, 12, i);
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
	}

	private void BackBursts()
	{
		Vector3 at = (GleanHall.BIG_X - 110, 0, 92);
		A_QuakeEx(8, 8, 8, 40, 0, 64, "", QF_SCALEDOWN);
		A_StartSound("glean/serproar", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
		A_StartSound("glean/glassbreak", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.55);
		A_StartSound("glean/topple", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.6);
		GleanArcade.Blast(at, 2.6, 60, 5);
		for (int i = 0; i < 6; i++) GleanArcade.Bits(at + (frandom[Hall](-10, 30), frandom[Hall](-60, 60), frandom[Hall](-50, 90)), 9, 8, 6, 12, 40, 7);
		hopHall.big.frame = 2;
		for (int i = 0; i < hopHall.front.Size(); i++) if (hopHall.front[i].pos.x > 3300) GleanTopple.After(hopHall.front[i], 6 + int(abs(hopHall.front[i].pos.y) / 15));
		hopDragon = GleanSerpent.Begin(at, 180);
		hopDragon.target = self;
		hopTapeRate = 1;
		hopTapeGain = 0.9;
		hopTapeSpeed = 1.45;
		SongAgain();
		hopHall.All(WhCab.GLASS_Hall);
		Pane(PANE_Shout);
	}

	private void BackDragon(int t)
	{
		if (!hopDragon) return;
		hopHall.boss.SetOrigin(hopDragon.pos, true);
		hopHall.boss.tint = hopDragon.IsSoft() ? Color(255, 255, 180, 50) : Color(255, 120, 60, 255);
		hopHall.boss.want = 300;
		hopHall.Bright(hopDragon.IsSoft() ? 190 : 132);
		// they keep coming, a few of them: you need them, they feed you
		if (hopDragon.mode != GleanSerpent.MODE_Comes) BackCrawl(hopDragon.mode == GleanSerpent.MODE_Hurt ? BACK_BETWEEN : 3 + hopDragon.lost, 60);
		// Your shots bounce off. As soon as you have seen that, she tells you what would help
		if (!hopBackUlt && hopDragon.lost == 0 && (hopDragon.pings > 5 || t > 300) && t > 130)
		{
			hopBackUlt = true;
			Dream(DREAM_Ult);
		}
		if (hopDream == DREAM_Ult && hopDragon.IsSoft()) DreamEnd(DREAM_Ult, true);
	}

	// the arrows are in: whatever they do, he feels it
	void BackUlt(int n)
	{
		if (hopScene == SCENE_Back && hopDragon) hopDragon.Ulted(n);
	}

	// a third of him is gone
	void BackBroken(int lost)
	{
		hopBackNext = hopBackTic + 40;
		Laugh(lost == 1 ? "glean/panic" : "glean/snicker", 44, 0.6);
		if (lost < 3) for (int i = 0; i < 3; i++) Spill(hopDragon, i < 2 ? "Shell" : "Clip");
	}
	void BackDragonGone()
	{
		hopDragon = null;
		BackStep(BACK_Won);
	}

	// ---- You can't die in here. You fall, everything stands still, and somebody has put a coin in for you; it is on a string
	const FALL_LONG = 84;
	int BackHurt(int damage)
	{
		if (hopBackFall > 0 || hopBack == BACK_Won || hopBack == BACK_Dark) return 0;
		if (damage < health) return damage;
		hopBackFall = 1;
		hopBackFalls++;
		SayStop();
		A_StartSound("*death", CHAN_VOICE);
		return 0;
	}
	private void BackFallThink()
	{
		int t = ++hopBackFall;
		vel = (0, 0, 0);
		player.vel = (0, 0);
		if (t == 2)
		{
			if (hopScene == SCENE_Still) StillHold();
			else RewindHold();
			ChainBreak();
			A_StartSound("glean/unplug", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
			A_StartSound("glean/starlight", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
		}
		hopTapeRate = t < 60 ? max(0, 1 - t / 14.) : 1;
		player.viewheight = 41 - 30 * sin(180 * clamp((t - 2) / 70., 0, 1));
		if (t == 50) A_StartSound("glean/coinin", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
		if (t == 62)
		{
			// the step you are in begins again
			A_SetBlend(0xffe0a0, 0.9, 26);
			A_StartSound("glean/reborn", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE, 1.2);
			if (hopScene == SCENE_Still) StillFree();
			BackGone();
			player.health = health = 100;
			Arms();
			if (hopBack == BACK_Swarm) hopBackKills = max(0, hopBackKills - 5);
			if (hopDragon) hopDragon.Again();
			SetOrigin((2320, 0, floorz), false);
			ClearInterpolation();
			angle = 0;
			hopBackNext = hopBackTic + 40;
		}
		if (t < FALL_LONG) return;
		hopBackFall = 0;
		player.viewheight = player.mo.ViewHeight;
		player.deltaviewheight = 0;
	}

	ui static void DrawFall(DoomPlayer mo, double frac)
	{
		double t = mo.hopBackFall + frac;
		if (mo.hopBackFall <= 0) return;
		GleanPage p;
		p.Screen_(Level.maptime + frac);
		double dark = 0.72 * clamp(t / 10, 0, 1) * clamp((66 - t) / 6, 0, 1);
		if (dark > 0) Screen.Dim(0x000000, dark, 0, 0, Screen.GetWidth(), Screen.GetHeight());
		if (t < 8 || t > 74) return;
		// down on its string, into the slot, and up again: she wants it back
		double k = clamp((t - 8) / 26, 0, 1), y = -30 + 122 * (1 - (1 - k) ** 2) + 6 * sin(k * 540) * (1 - k), x = p.wide / 2 + 14 * sin(t * 6) * (1 - k * 0.7), size = 25;
		if (t > 46 && t < 54) y += 16 * sin(180 * (t - 46) / 8);
		if (t > 54) y -= (t - 54) ** 2 * 0.5;
		p.Box(x - 0.35, 0, 0.7, max(0, y - size), Color(255, 210, 170, 90));
		double yaw = t * 13, nx = sin(yaw), nz = max(0.05, abs(cos(yaw)));
		double l = sqrt(nx * nx + nz * nz + 0.02);
		DrawCoin(p.ox + x * p.k, p.oy + y * p.k, p.k * 0.5, size * 2, nx / l, 0.14 / l, nz / l, 0, p.time, true);
	}
}

// a barrel that you have kicked: it flies, and whoever it hits has it
class GleanFlying : Thinker
{
	Actor who, by;
	int age;
	Vector2 way;
	const HOLDS = 20;				// so many tics it doesn't get slower
	static void On(Actor a, Actor by)
	{
		let f = new("GleanFlying");
		f.who = a;
		f.by = by;
		f.way = a.vel.xy;
	}
	override void Tick()
	{
		if (Level.isFrozen()) return;
		if (!who || who.health <= 0 || ++age > 44)
		{
			Destroy();
			return;
		}
		if (age < HOLDS && who.vel.xy.Length() > way.Length() * 0.6) who.vel.xy = way;		// (unless it has met a wall)
		let it = BlockThingsIterator.Create(who, 80);
		while (it.Next())
		{
			let m = it.thing;
			if (m == who || m == by || !m.bIsMonster || m.health <= 0 || !m.bShootable) continue;
			if (m.Distance2D(who) > m.radius + who.radius + (who.vel.xy.Length() < 6 ? 34 : 14) || abs(m.pos.z - who.pos.z) > 56) continue;
			let b = who, k = by;
			Destroy();
			b.vel = (0, 0, 0);
			b.DamageMobj(k, k, 1000, 'Melee');
			return;
		}
		if (age > 4 && who.vel.xy.Length() < 2) Destroy();
	}
}
