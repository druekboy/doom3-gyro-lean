// Gyro Lean: the arcade tears its way in. The first level is plain Doom until you press the switch at its end: then the
// machine that runs all this has too much on its plate, the music dies, and in the hall behind you something rips open.
// It has taken Doom's song and half of your speed. What you see in there is made in tear.fp.

extend class DoomPlayer
{
	native static void ChugStart();
	native static clearscope int, int ChugStage();
	native static void FlipSwitch(Line which);
	native static void ShutDoor(Sector which);
	native static void SongAgain();

	enum EScene
	{
		SCENE_None,
		SCENE_Plain,		// nothing but Doom
		SCENE_Chug,			// the switch has been pressed
		SCENE_Hush,			// and now nothing
		SCENE_Torn,			// it hangs there, and you walk
		SCENE_Through,
		SCENE_Swarm,		// they come out of the machines (gyrolean_hall.zs)
		SCENE_Draco,		// "CONTINUE?" (gyrolean_draco.zs)
		SCENE_Second,		// level one again, with everything you can do
		SCENE_Rewind,		// and how you get there (gyrolean_rewind.zs)
		SCENE_Hall,			// the warehouse, the first time
		SCENE_Again,		// ... and after every death
		SCENE_Back,			// and once more, with everything you can do (gyrolean_return.zs)
		SCENE_Still			// three coins are in: time stands still, and then you fight (gyrolean_still.zs)
	}
	int hopScene, hopSceneTic;
	Line hopSceneLine;
	GleanTear hopTear;
	double hopHeavy;			// how much of your speed it has, 0 to 1
	int hopSlowTic, hopSlowOne;		// when it took it; when the last of its arrows came
	double hopSlowPush;
	const SLOW_AFTER = 22;			// (it is white before your eyes until then)

	// you feel it in everything: how you step, how the gun swings, and what is written over your bar
	private void SlowThink()
	{
		// (until you are through the hole you are as fast as you have always been. He takes it from you as soon as you lie at his feet)
		if (hopScene == SCENE_Hall)
		{
			if (hopSlowTic == -1 && hopSceneTic >= SLOW_AFTER) SlowShow();
			if (hopSlowTic >= 0 && hopHeavy < 1) hopHeavy = min(1, hopHeavy + 0.022);
		}
		bool slow = Plain() && hopHeavy > 0.02 && hopScene != SCENE_Through && hopScene != SCENE_Rewind;
		ViewBobSpeed = default.ViewBobSpeed * (slow ? 1 + hopHeavy : 1);
		if (!slow) return;
		hopSlowPush = vel.xy.Length() > 1 ? hopSlowPush + 1 : 0;
		if (hopSlowPush > 60 && Level.maptime > hopSlowTic + 230 && Level.maptime > hopSlowOne + 190 && !Gaming() && (!hopSaying || hopSaying.HasRead())) hopSlowOne = Level.maptime;
	}
	void SlowShow()
	{
		hopSlowTic = Level.maptime;
		hopSlowOne = -999;
		A_StartSound("glean/turneddown", CHAN_AUTO, CHANF_UI, 0.8, ATTN_NONE);
	}
	override Vector2 BobWeapon(double frac)
	{
		let w = player ? player.ReadyWeapon : null;
		if (!w || hopHeavy <= 0 || !Plain()) return Super.BobWeapon(frac);
		// (half as often, and further)
		double was = w.BobSpeed;
		w.BobSpeed = was * (1 - 0.5 * hopHeavy);
		Vector2 r = Super.BobWeapon(frac) * (1 + 0.5 * hopHeavy);
		w.BobSpeed = was;
		return r;
	}

	// who has the music, and what he does with it (see gyrolean.cpp)
	bool hopTaped, hopTapeChips;
	double hopTapeRate, hopTapeLow, hopTapeGain, hopTapePan, hopTapeWow, hopTapeSpeed, hopTapeUp;

	void TapeClear()
	{
		hopTaped = hopTapeChips = false;
		hopTapeRate = hopTapeLow = hopTapeGain = hopTapeSpeed = 1;
		hopTapePan = hopTapeWow = hopTapeUp = 0;
	}

	void SceneSet(int scene)
	{
		hopScene = scene;
		Console.PrintfEx(PRINT_LOG, "Scene %d, %s, at %d %d, tic %d, try %d", scene, Level.MapName, int(pos.x), int(pos.y), Level.maptime, hopTries);
		hopSceneTic = 0;
	}

	void SceneClear()
	{
		SceneSet(SCENE_None);
		hopHeavy = 0;
		hopStrip = 0;
		hopSlowTic = hopSlowOne = -999;
		hopSlowPush = 0;
		ViewBobSpeed = default.ViewBobSpeed;
		hopTear = null;
		GameClear();
		LessonClear();
		ReturnClear();
		hopHoleSung = hopHoleDreamt = false;
		SayClear();
		hopSceneLine = null;
		hopDoor = hopDoorTic = 0;
		hopDoorUp = 0;
		hopSlab = null;
		hopDoorFlags.Clear();
		hopLockLine.Clear();
		hopLockWas.Clear();
		WayClear();
		TapeClear();
	}

	// Doom's marine: he walks, he shoots, and he opens doors
	clearscope bool Plain() const
	{
		return hopScene != SCENE_None && hopScene != SCENE_Second && hopScene != SCENE_Back && hopScene != SCENE_Still;
	}

	// all that happens now is the machine's doing, and it has every colour
	clearscope bool Theirs() const
	{
		return InHall() || hopScene == SCENE_Rewind || hopScene == SCENE_Second && hopSceneTic < 90;
	}

	// before anybody has seen the buttons
	void SceneButtons()
	{
		if (GleanBuilder.IsBuilding())
		{
			GleanBuilder.Get().Moves(self);
			return;
		}
		if (hopScene == SCENE_Still) { StillButtons(); return; }
		if (hopScene == SCENE_Hall && hopSceneTic < HALL_WAKE)
		{
			// (you lie there. You can look about, and that is all until you are on your feet)
			player.cmd.forwardmove = player.cmd.sidemove = 0;
			player.cmd.buttons &= ~(BT_ATTACK | BT_USE | BT_ALTATTACK | BT_USER1 | BT_USER2 | BT_JUMP | BT_CROUCH);
			vel.xy = (0, 0);
		}
		if (!Plain()) return;
		if (InHall() && hopScene != SCENE_Draco) GameButtons();
		if (hopScene == SCENE_Draco) CoinButtons();
		else if (hopPurse == 0 && hopCoinDown == 0 && !(player.ReadyWeapon is "GleanCoinHand") && FindInventory("GleanCoinHand")) TakeInventory("GleanCoinHand", 1);
		player.cmd.buttons &= ~(BT_JUMP | BT_CROUCH | BT_ALTATTACK | BT_USER1 | BT_USER2);
		if (hopScene == SCENE_Through || hopScene == SCENE_Rewind)
		{
			player.cmd.buttons &= ~(BT_ATTACK | BT_USE);
			if (hopScene == SCENE_Rewind) player.cmd.yaw = player.cmd.pitch = 0;
		}
		if (hopHeavy <= 0 && hopScene != SCENE_Through && hopScene != SCENE_Rewind) return;
		// from a walk down to half of it, however hard you push
		double keep = 1 - 0.5 * hopHeavy;
		if (hopScene == SCENE_Through || hopScene == SCENE_Rewind) keep = 0;
		double most = 6400 + 6400 * (1 - hopHeavy);
		player.cmd.forwardmove = int(clamp(player.cmd.forwardmove, -most, most) * keep);
		player.cmd.sidemove = int(clamp(player.cmd.sidemove, -most * 0.96, most * 0.96) * keep);
	}

	// the switch at the end. true = nothing comes of it
	bool SceneExit(Line l)
	{
		if (HoleHolds(l)) return true;
		if (!Plain()) return false;
		if (hopScene == SCENE_Plain)
		{
			hopSceneLine = l;
			FlipSwitch(l);
			hopFlicks = 0;
			SceneSet(SCENE_Chug);
			hopTaped = true;
			ChugStart();
			DoorLock();
			SceneEmpty();
		}
		else if (hopScene == SCENE_Torn || hopScene == SCENE_Hush && hopSceneTic > 24)
		{
			// it clicks, there and back, as often as you like. That is all it does. (And while it is so quiet, something looks up each time)
			FlipSwitch(l);
			if (hopScene == SCENE_Hush && hopSceneTic < QUIET_FOR) Crack(0.10 + 0.03 * min(hopFlicks++, 6));
		}
		return true;
	}

	// whoever was still alive in this level is not there any more
	private void SceneEmpty()
	{
		let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor m;
		Array<Actor> gone;
		while (m = Actor(it.Next())) if (m != self && (m.bIsMonster && m.health > 0 || m.bMissile)) gone.Push(m);
		for (int i = 0; i < gone.Size(); i++) if (gone[i])
		{
			gone[i].ClearCounters();
			gone[i].Destroy();
		}
	}

	void SceneThink()
	{
		if (hopScene == SCENE_None) return;
		if (hopReturn) HallAgain();
		if (hopSkipTo && hopScene == SCENE_Again) SecondFightNow();
		DeskThink();
		GameThink();
		hopSceneTic++;
		WayMark();
		SlowThink();
		if (hopScene == SCENE_Second) SecondThink();
		DreamThink();
		SongThink();
		if (!(hopScene == SCENE_Still && hopStillPart == STILL_Freeze)) SayThink();		// (he has been stopped in the middle of a word)
		if (health <= 0) return;
		switch (hopScene)
		{
		case SCENE_Plain:
			hopTaped = true;			// it is already listening
			if (hopSceneTic == 1) TexMan.SetCameraToTexture(self, "GNTAPE", 90);			// (and watching)
			hopTapeGain = 0.9999;
			break;
		case SCENE_Chug:
			{
				int n, wait;
				[n, wait] = ChugStage();
				// the motor gives up
				static const double drag[] = { 1, 0.9, 0.5 };
				hopTapeRate = n < 0 ? 0 : drag[clamp(n, 0, 2)];
				HallSteps();
				DoorShuts();
				if (n < 0) SceneSet(SCENE_Hush);
			}
			break;
		case SCENE_Hush:
			HallSteps();
			hopTapeRate = 0;
			if (hopSceneTic == 1) hopBeat = hopBeatWait = 0;
			if (hopSceneTic == 24 && hopSceneLine) FlipSwitch(hopSceneLine);		// it doesn't want to be pressed
			DoorShuts();
			// Nothing. You have time to try the switch again, and again. Then he is in, and he can't believe it himself: he
			// chuckles, he laughs, and it comes from everywhere
			if (hopBeat == 0 && hopSceneTic > SPEAKS_AT) Beat(SAY_Going);
			if (hopSceneTic < QUIET_FOR) break;
			if (hopSceneTic == QUIET_FOR) Laugh("glean/breakin", 306);
			if (hopSceneTic > QUIET_FOR + 70 && hopSceneTic % 12 == 0)
			{
				double k = 0.2 + 1.3 * ((hopSceneTic - QUIET_FOR - 70) / double(BREAKIN - QUIET_FOR - 70)) ** 2;
				A_QuakeEx(k, k, k, 14, 0, 64, "", 0);
				if (hopSceneTic > QUIET_FOR + 130 && random[Tear](0, 2) == 0) Crack(0.10 + 0.14 * k);
			}
			switch (hopBeat)
			{
			case 1:
				if (hopSceneTic < BREAKIN) break;
				// and then, on the other side of the door
				hopTear = GleanTear.Open(self);
				if (!hopTear)
				{
					DoorFree();
					SceneClear();
					break;
				}
				BlastStart();
				SceneSet(SCENE_Torn);
				hopBeat = hopBeatWait = 0;
				break;
			}
			break;
		case SCENE_Torn:
			HallSteps();
			if (hopTear) SceneSong();
			BlastThink();
			if (hopBeat == 0 && hopSceneTic > 46 && !Laughing()) Beat(SAY_Little);		// into the dust
			else if (hopBeat == 1 && hopSceneTic > 275)
			{
				if (hopTear && !CheckSight(hopTear)) Say(SAY_Silly);
				hopBeat = 2;
			}
			break;
		case SCENE_Through:
			vel = (0, 0, 0);
			hopTapeGain = max(0, hopTapeGain - 0.12);
			hopTapeSpeed = min(2, hopTapeSpeed + 0.03);
			// it pulls you off your feet
			if (hopTear) SetOrigin(pos + (hopTear.pos.xy - pos.xy, 0) * 0.12, true);
			if (hopSceneTic == 10 && hopHole > 0)
			{
				// (it takes a moment until that has arrived)
				let cv = CVar.FindCVar('glean_tutorial');
				if (cv) cv.SetInt(5);
			}
			if (hopSceneTic == 24) A_SetBlend(0xffffff, 1, 40);
			if (hopSceneTic == 30)
			{
				// the way so far is kept: some time you will have to go back
				if (hopHole > 0)
				{
					HallGo();
					break;
				}
				WayKeep();
				Remember(0, 0, false);
				HallGo();
			}
			break;
		case SCENE_Swarm:
			HallSwarmThink();
			break;
		case SCENE_Hall:
			HallThink();
			break;
		case SCENE_Again:
			HallAgainThink();
			break;
		case SCENE_Draco:
			DracoThink();
			break;
		case SCENE_Rewind:
			RewindThink();
			break;
		case SCENE_Back:
			BackThink();
			break;
		case SCENE_Still:
			StillThink();
			break;
		}
	}

	// It plays Doom's own song, on what it has, slow and out of tune. Behind the door it is only a murmur
	private void SceneSong()
	{
		if (!hopTapeChips)
		{
			// behind the door there is only its whirr
			if (hopSceneTic < 95 || !CheckSight(hopTear)) return;
			hopTapeChips = true;
			hopTapeGain = 0;
			hopTapeLow = 0.1;
			hopTapeRate = 1;
			SongAgain();
		}
		double d = Distance2D(hopTear), near = clamp(1 - (d - 40) / 400, 0, 1);
		bool seen = CheckSight(hopTear);
		double gain = seen ? 2.2 + 1.8 * near : 1.7, low = seen ? 0.55 + 0.44 * near : 0.28;
		hopTapeGain += clamp(gain - hopTapeGain, -0.05, 0.035);
		hopTapeLow += clamp(low - hopTapeLow, -0.03, 0.02);
		hopTapePan = clamp(sin(deltaangle(angle, AngleTo(hopTear))) * -0.75 * (1 - near * 0.5), -0.75, 0.75);
		if (abs(hopTapePan) < 0.01) hopTapePan = 0.01;
		hopTapeWow = 0.035 - 0.015 * near;
		hopTapeSpeed = 0.46 + 0.16 * near;
		hopTapeUp = 7 + 0.45 * sin(Level.maptime * 1.7) + 0.25 * sin(Level.maptime * 4.9);
	}

	// how much the whole picture suffers, 0 to 1
	clearscope double SceneSick() const { return max(SceneSickness(), hopCrack); }
	private clearscope double SceneSickness() const
	{
		if (hopScene == SCENE_Chug)
		{
			int n, wait;
			[n, wait] = ChugStage();
			static const double bad[] = { 0.25, 0.1, 0.9 };
			return n >= 0 && wait < 70 ? bad[clamp(n, 0, 2)] : 0;		// the moment that stays on the screen
		}
		if (hopScene == SCENE_Torn && hopTear)
		{
			int t = hopSceneTic;
			if (t < 34) return 0.9 * (1 - t / 34.);
			double near = clamp(1 - (Distance2D(hopTear) - 30) / 330, 0, 1);
			int beat = Level.maptime / 3;
			return (beat * 7919 % 97) < 3 + 12 * near ? 0.10 + 0.35 * near : 0;
		}
		if (hopScene == SCENE_Through) return min(1, hopSceneTic / 30.);
		if (hopScene == SCENE_Hall) return max(0, 0.5 * (1 - hopSceneTic / 40.));
		return 0;
	}

	// ---- the blow behind the door. All that is on the other side of it is an arcade, and this little room isn't
	const SPEAKS_AT = 44;					// the music is dead. Then: a question
	const QUIET_FOR = 240;					// ... and when you have read it, he laughs
	const BREAKIN = QUIET_FOR + 268;			// ... and how long he laughs before it comes in after him
	const BLAST_X = 3008.;
	const BLAST_DOOR = -4630.;			// E1M1's last door; the level lies north of it
	const BLAST_FACE = -4648.;			// its side towards you
	const SPLASH = 64.;
	// how far it has come in under the door
	clearscope double Splashed() const
	{
		if (hopScene != SCENE_Torn && hopScene != SCENE_Through) return 0;
		return hopScene == SCENE_Through ? SPLASH : SPLASH * (1 - (1 - clamp((hopSceneTic - 5) / 15., 0, 1)) ** 3);
	}
	// you step into it: it tickles
	double hopBlip;
	private void SplashStep()
	{
		Vector2 off = pos.xy - (BLAST_X, BLAST_FACE);
		if (off.y > 0 || pos.z > floorz + 1 || (max(abs(off.x) - 26, 0), off.y).Length() > Splashed() * 0.62) return;
		hopBlip += vel.xy.Length();
		if (hopBlip < 34) return;
		hopBlip = 0;
		GleanArcade.Bits((pos.xy, floorz + 2), 3, 2.2, 3, 8, 18, 4);
	}
	clearscope bool BlastOpen() const
	{
		let s = Level.PointInSector((BLAST_X, -4640));
		return pos.y > BLAST_DOOR || s.ceilingplane.ZAtPoint((BLAST_X, -4640)) - s.floorplane.ZAtPoint((BLAST_X, -4640)) > 3;
	}

	// The last door shuts behind you, and nothing opens it until that has happened which happens behind it
	Array<int> hopLockLine, hopLockWas;
	private void DoorLock()
	{
		let s = Level.PointInSector((BLAST_X, -4640));
		if (hopLockLine.Size() > 0) return;
		for (int i = 0; i < s.lines.Size(); i++) if (s.lines[i].special != 0)
		{
			hopLockLine.Push(s.lines[i].Index());
			hopLockWas.Push(s.lines[i].special);
			s.lines[i].special = 0;
		}
		// like any door of Doom's, with the sound of it, and no faster
		hopShutting = 0;
		if (!BlastOpen()) return;
		if (s.ceilingdata) s.ceilingdata.Destroy();
		Line l;
		for (int i = 0; i < s.lines.Size() && !l; i++) if (s.lines[i].sidedef[1] && s.lines[i].sidedef[1].sector == s) l = s.lines[i];
		if (!l || !Level.ExecuteSpecial(Door_Close, self, l, false, 0, 16)) ShutDoor(s);
		// (you don't slip out under it any more)
		for (int i = 0; i < s.lines.Size(); i++) if (s.lines[i].backsector) s.lines[i].flags |= Line.ML_BLOCK_PLAYERS;
	}
	int hopShutting, hopFlicks;
	// it is down, and something falls into place
	private void DoorShuts()
	{
		if (hopShutting < 0) return;
		hopShutting++;
		let s = Level.PointInSector((BLAST_X, -4640));
		if (hopShutting < 12 || BlastOpen() && hopShutting < 120) return;
		if (BlastOpen()) ShutDoor(s);
		hopShutting = -1;
		for (int i = 0; i < s.lines.Size(); i++) if (s.lines[i].backsector) s.lines[i].flags &= ~Line.ML_BLOCK_PLAYERS;
		A_StartSound("glean/doorlock", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE);
	}
	private void DoorFree(bool heard = true)
	{
		if (hopLockLine.Size() == 0) return;
		for (int i = 0; i < hopLockLine.Size(); i++) Level.Lines[hopLockLine[i]].special = hopLockWas[i];
		hopLockLine.Clear();
		hopLockWas.Clear();
		if (heard) A_StartSound("glean/doorfree", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NONE);
	}

	// The blow has broken it. It has jumped out of its rails and hangs there, a hand above the floor. Whoever wants out has to
	// make it work once more, and it doesn't want to
	int hopDoor, hopDoorTic;			// 0 whole, 1 hangs, 2 fights, 3 is up for good
	const DOOR_HANG = 7.;
	const DOOR_TILT = 6.5;
	WhDoor hopSlab;						// what hangs there. The real one is open, and its lines let nothing through
	double hopDoorUp;					// how far it is open: so much of the light out there gets in
	Array<int> hopDoorFlags;
	TextureID hopDoorFace;
	int hopDoorLeft, hopDoorHigh;		// where on its picture it begins
	private void SlabStart()
	{
		let s = Level.PointInSector((BLAST_X, -4640));
		hopDoorFlags.Clear();
		for (int i = 0; i < s.lines.Size(); i++)
		{
			let l = s.lines[i];
			hopDoorFlags.Push(l.flags);
			if (!l.backsector) continue;
			l.flags |= Line.ML_BLOCKING | Line.ML_BLOCK_PLAYERS | Line.ML_BLOCKPROJECTILE | Line.ML_BLOCKHITSCAN | Line.ML_BLOCKSIGHT;
			let side = l.sidedef[l.frontsector == s ? 1 : 0];
			if (!side || abs(l.delta.x) < 1) continue;
			TextureID t = side.GetTexture(Side.top);
			if (t.IsValid() && !hopDoorFace.IsValid())
			{
				hopDoorFace = t;
				hopDoorLeft = int(side.GetTextureXOffset(Side.top));
			}
		}
		DoorAt(DoorTop());
		if (hopSlab) hopSlab.Destroy();
		hopSlab = WhDoor(Spawn("WhDoor", (BLAST_X, -4640, 0), NO_REPLACE));
		hopSlab.angle = 270;
	}
	private void SlabEnd()
	{
		let s = Level.PointInSector((BLAST_X, -4640));
		for (int i = 0; i < s.lines.Size() && i < hopDoorFlags.Size(); i++) s.lines[i].flags = hopDoorFlags[i];
		hopDoorFlags.Clear();
		if (hopSlab) hopSlab.Destroy();
	}
	private void SlabAt(double high, double tilt, double aside = 0)
	{
		if (!hopSlab) return;
		let s = Level.PointInSector((BLAST_X, -4640));
		hopSlab.SetOrigin((BLAST_X + aside, -4640, s.floorplane.ZAtPoint((BLAST_X, -4640)) + 36 + high), true);
		hopSlab.roll = tilt;
		hopDoorUp = clamp((high - DOOR_HANG) / 60, 0, 1);
	}
	ui void SlabPaint()
	{
		if (!hopSlab || !hopDoorFace.IsValid()) return;
		let c = TexMan.GetCanvas("GNDOOR");
		if (!c) return;
		Vector2 size = TexMan.GetScaledSize(hopDoorFace);
		c.Clear(0, 0, 64, 72, 0xff000000);
		double x = -(hopDoorLeft % max(1, int(size.x)));
		for (; x < 64; x += size.x) c.DrawTexture(hopDoorFace, false, x, 72 - size.y, DTA_TopLeft, true);
		// it has had enough: a dent and what is left of its paint
		c.Dim(0, 0.45, 41, 50, 9, 2);
		c.Dim(0, 0.35, 38, 52, 14, 4);
		c.Dim(0xffffff, 0.16, 38, 56, 14, 1);
		c.Dim(0, 0.5, 8, 14, 1, 9);
		c.Dim(0, 0.5, 9, 22, 1, 6);
		c.Dim(0, 0.4, 53, 30, 1, 12);
	}
	private void DoorAt(double high)
	{
		let s = Level.PointInSector((BLAST_X, -4640));
		double now = s.ceilingplane.ZAtPoint((BLAST_X, -4640)), want = s.floorplane.ZAtPoint((BLAST_X, -4640)) + high;
		if (abs(now - want) > 0.05) s.MoveCeiling(abs(now - want), want, -1, want > now ? 1 : -1, false);
	}
	private double DoorTop()
	{
		double top; vertex v;
		let s = Level.PointInSector((BLAST_X, -4640));
		[top, v] = s.FindLowestCeilingSurrounding();
		return top - 4 - s.floorplane.ZAtPoint((BLAST_X, -4640));
	}
	private void DoorSparks(int many, double high)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.startalpha = 1;
		p.accel = (0, 0, -0.35);
		for (int i = 0; i < many; i++)
		{
			double side = random[Tear](0, 1) ? 1 : -1;
			p.color1 = random[Tear](0, 2) ? 0xffb040 : 0xfff4c0;
			p.pos = (BLAST_X + side * 31, BLAST_FACE - 1, floorz + high + frandom[Tear](0, 30));
			p.vel = (-side * frandom[Tear](0.4, 3), frandom[Tear](-3.4, -0.4), frandom[Tear](-0.5, 3));
			p.lifetime = random[Tear](10, 24);
			p.fadestep = -1;
			p.size = frandom[Tear](1.2, 2.6);
			Level.SpawnParticle(p);
		}
	}
	private void DoorBreaks(int t)
	{
		static const double jump[] = { 9, 15, 13, 9, 4, 8.5, 9, 7.5, 6, 7 };
		if (hopDoor == 0 && t >= 2)
		{
			hopDoor = 1;
			hopDoorTic = 0;
			SlabStart();
			A_StartSound("glean/doorbreak", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			DoorSparks(26, 6);
		}
		if (hopDoor == 0 || hopDoor == 3) return;
		int d = hopDoorTic++;
		if (hopDoor == 1)
		{
			static const double lean[] = { -2, -7, -4, 3, 9, 11, 8, 5.5, 6, 7 };
			if (d < 10) SlabAt(jump[d], lean[d]);
			else if (d % 97 > 90) SlabAt(DOOR_HANG + (d % 2 ? 0.8 : 0), DOOR_TILT + (d % 2 ? 1.2 : -0.8));		// it hangs by a thread
			else SlabAt(DOOR_HANG, DOOR_TILT + 0.25 * sin(d * 5));
			if (d > 20 && d % 97 == 91)
			{
				A_StartSound("glean/doorcreak", CHAN_AUTO, CHANF_DEFAULT, 0.3, ATTN_NONE, frandom[Tear](0.85, 1.1));
				DoorSparks(4, DOOR_HANG);
			}
			Vector2 off = (BLAST_X, BLAST_FACE) - pos.xy;
			bool press = !!(player.cmd.buttons & BT_USE);
			if (press && !hopDoorPress && d > 40 && off.Length() < 84 && abs(deltaangle(angle, off.Angle())) < 50)
			{
				hopDoor = 2;
				hopDoorTic = 0;
				A_StartSound("glean/doorfight", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
			}
			hopDoorPress = press;
			return;
		}
		// when, and how high: up, it slips, up, it sticks, it slips again, and then it lets go
		static const double when[] = { 0, 6, 20, 26, 29, 42, 54, 70, 73, 86, 100, 112, 118, 123 };
		static const double high[] = { 7, 7, 13, 14, 6, 6, 20, 22, 15, 15, 33, 35, 35, 999 };
		static const double tilt[] = { 6.5, 6.5, 2, 1, 10, 9, -5, -7, 5, 4, -3, -4, -4, 0 };
		double top = 74, h = top, lean = 0;
		for (int i = 0; i < 13; i++) if (d >= when[i] && d < when[i + 1])
		{
			double k = double(d - when[i]) / (when[i + 1] - when[i]);
			h = high[i] + (min(high[i + 1], top) - high[i]) * k;
			lean = tilt[i] + (tilt[i + 1] - tilt[i]) * k;
		}
		bool strains = d < 118 && !(d > 29 && d < 42);
		SlabAt(h + (strains ? d % 2 ? 0.5 : -0.4 : 0), lean + (strains ? d % 2 ? 0.7 : -0.7 : 0), strains ? frandom[Tear](-0.6, 0.6) : 0);
		if (d == 28 || d == 72)
		{
			A_QuakeEx(2, 2, 2, 8, 0, 64, "", QF_SCALEDOWN);
			DoorSparks(16, h);
		}
		if (d > 8 && d < 118 && d % 5 == 0 && !(d > 29 && d < 42)) DoorSparks(3, h);
		if (d < 123) return;
		hopDoor = 3;
		SlabEnd();
		DoorSparks(24, 40);
		A_QuakeEx(4, 4, 4, 12, 0, 64, "", QF_SCALEDOWN);
	}
	bool hopDoorPress;

	Vector2 hopBlastAt;					// where you stood: there is none of it behind you
	private void BlastStart()
	{
		hopBlastAt = pos.xy;
		let h = GleanTearHandler(StaticEventHandler.Find("GleanTearHandler"));
		if (h)
		{
			h.blastAt = pos.xy;
			// what stood in its way out there, and could be somewhere else later
			h.kegs = 0;
			let it = ThinkerIterator.Create("ExplosiveBarrel");
			Actor b;
			while (h.kegs < 3 && (b = Actor(it.Next()))) if (b.health > 0 && abs(b.pos.x - BLAST_X) < 330 && b.pos.y > BLAST_DOOR && b.pos.y < -4020) h.keg[h.kegs++] = b.pos.xy;
			h.kegsSeen = true;
		}
		A_StartSound("glean/splatter", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		A_StartSound("glean/blast", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		A_QuakeEx(9, 9, 9, 46, 0, 64, "", QF_SCALEDOWN);
		vel.z += 5;
		vel.xy += (0, -4);
		A_SetBlend(0xffe0b0, 0.35, 14);
	}

	// what flies past you before it is on the walls
	private void SplashFly(int many)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT | SPF_ROLL;
		p.startalpha = 1;
		p.color1 = 0xffffff;
		p.accel = (0, 0, -0.55);
		for (int i = 0; i < many; i++)
		{
			double way = frandom[Tear](-50, 50), fast = frandom[Tear](13, 36), far = frandom[Tear](60, 210);
			p.texture = TexMan.CheckForTexture(String.Format("GNB%dA0", random[Tear](0, 9) ? 5 : random[Tear](0, 4)), TexMan.Type_Any);
			p.pos = (BLAST_X + frandom[Tear](-14, 14), BLAST_FACE - 3, floorz + frandom[Tear](1, 6));
			p.lifetime = int(clamp(far / fast, 3, 16));
			p.vel = (sin(way) * fast, -cos(way) * fast, 0.275 * p.lifetime + frandom[Tear](0, 22) / p.lifetime);
			p.size = frandom[Tear](1.6, 5.5);
			p.startroll = frandom[Tear](0, 360);
			p.rollvel = frandom[Tear](-20, 20);
			Level.SpawnParticle(p);
		}
	}

	private void BlastThink()
	{
		int t = hopSceneTic;
		DoorBreaks(t);
		if (t >= 2 && t < 9) SplashFly(t < 5 ? 34 : 14);
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		if (t < 70 && pos.y < BLAST_DOOR)
		{
			// dust from the ceiling
			p.startalpha = 0.8;
			for (int i = 0; i < (t < 20 ? 14 : 4); i++)
			{
				p.color1 = random[Tear](0, 1) ? 0x6a5a48 : 0x8c7c66;
				p.pos = (pos.x + frandom[Tear](-120, 120), pos.y + frandom[Tear](-120, 120), ceilingz - 2);
				p.vel = (frandom[Tear](-0.3, 0.3), frandom[Tear](-0.3, 0.3), frandom[Tear](-2, 0));
				p.accel = (0, 0, -0.12);
				p.lifetime = random[Tear](25, 60);
				p.size = frandom[Tear](1, 3.4);
				Level.SpawnParticle(p);
			}
		}
		// light under the door, every colour, and less and less
		p.flags = SPF_FULLBRIGHT;
		SplashStep();
		if (pos.y < BLAST_DOOR && (t < 150 || hopDoor < 3 && t % 2 == 0)) for (int i = 0; i < (t < 60 ? 9 : t < 150 ? 3 : 1); i++)
		{
			p.color1 = GleanArcade.Hue(random[Tear](0, 5));
			p.pos = (BLAST_X + frandom[Tear](-30, 30), BLAST_DOOR - 20, floorz + 1);
			p.vel = (frandom[Tear](-0.5, 0.5), frandom[Tear](-2.6, -0.6) * max(0.35, 1 - t / 170.), frandom[Tear](0, 0.5));
			p.accel = (0, 0, 0);
			p.lifetime = random[Tear](8, 26);
			p.size = frandom[Tear](1, 3);
			p.sizestep = -p.size / p.lifetime;
			p.startalpha = 1;
			Level.SpawnParticle(p);
		}
		// and out there it still rains pixels
		p.sizestep = 0;
		for (int i = 0; i < 3; i++)
		{
			Vector2 at = pos.xy + AngleToVector(angle + frandom[Tear](-60, 60), frandom[Tear](60, 520));
			if (at.y < BLAST_DOOR + 12 || !Level.IsPointInLevel((at, pos.z))) continue;
			let s = Level.PointInSector(at);
			p.texture = TexMan.CheckForTexture(String.Format("GNB%dA0", random[Tear](0, 5)), TexMan.Type_Any);
			p.color1 = 0xffffff;
			p.startalpha = 1;
			p.pos = (at, s.ceilingplane.ZAtPoint(at) - 3);
			p.vel = (0, 0, frandom[Tear](-2.4, -1));
			p.accel = (0, 0, 0);
			p.lifetime = int((p.pos.z - s.floorplane.ZAtPoint(at)) / -p.vel.z);
			p.size = frandom[Tear](2, 4.5);
			Level.SpawnParticle(p);
		}
		// it pours out of the hole in waves
		if (hopTear && t % 44 == 20 && CheckSight(hopTear)) GleanArcade.Show("ArcadeWave", (hopTear.pos.xy, hopTear.floorz + 1), 2.2);
	}
}

// the hole itself
class GleanTear : Actor
{
	double tall, wide, up;			// half its height, half its width, its middle above the floor
	double openUp, openWide, close, seen;		// seen: how much of its light gets to where you are
	int age;
	Array<Sector> dark;
	Array<int> were;
	Array<int> hues;				// their own colour
	int shuts;						// tics since it began to, 0 = it doesn't

	Default
	{
		Radius 8;
		Height 32;
		RenderStyle "None";
		+NOGRAVITY
		+NOINTERACTION
		+DONTSPLASH
		+NOTONAUTOMAP
	}

	// where it opens in this level
	static clearscope bool, Vector2, double Place(String map)
	{
		if (map ~== "E1M1") return true, (3008, -4222), 270;
		return false, (0, 0), 0;
	}

	static GleanTear Open(DoomPlayer who)
	{
		bool ok;
		Vector2 at;
		double way;
		[ok, at, way] = Place(who.Level.MapName);
		if (!ok) return null;
		let s = who.Level.PointInSector(at);
		double low = s.floorplane.ZAtPoint(at), high = s.ceilingplane.ZAtPoint(at);
		let t = GleanTear(Spawn("GleanTear", (at, low), NO_REPLACE));
		if (!t) return null;
		t.angle = way;
		t.tall = clamp((high - low) * 0.5 - 7, 26, 58);
		t.wide = t.tall * 0.58;
		t.up = low + t.tall + 6;
		t.SetOrigin((at, t.up), false);
		t.A_StartSound("glean/tearhum", CHAN_BODY, CHANF_LOOPING, 0.34, 0.6);
		t.Lamps();
		return t;
	}

	// the lamps around it lose their power
	private void Lamps()
	{
		let it = ThinkerIterator.Create("Lighting");
		Lighting l;
		Array<Lighting> blink;
		while (l = Lighting(it.Next())) if ((l.GetSector().centerspot - pos.xy).Length() < 900) blink.Push(l);
		for (int i = 0; i < blink.Size(); i++) blink[i].Destroy();
		for (int i = 0; i < Level.sectors.Size(); i++)
		{
			let s = Level.sectors[i];
			if ((s.centerspot - pos.xy).Length() > 900) continue;
			dark.Push(s);
			were.Push(s.lightlevel);
			hues.Push(int(s.ColorMap.LightColor));
		}
		A_StartSound("glean/brown", CHAN_7, CHANF_DEFAULT, 1, 0.2);
	}

	private void LampsThink()
	{
		// they fight it for a moment, then stay low and never quite still
		static const double fight[] = { 0.3, 0.3, 1.1, 0.2, 0.2, 0.9, 0.9, 0.25, 0.8, 0.15, 0.15, 0.15, 0.6, 0.7, 0.2, 0.2, 0.55, 0.3, 0.12, 0.12, 0.12, 0.5, 0.7 };
		if (age > 60 && age % 3) return;
		int at = age / 2;
		double k = at < fight.Size() ? fight[at] : 0.72;
		if (at >= fight.Size() && random[Tear](0, 60) == 0) k = frandom[Tear](0.3, 0.55);
		else if (at >= fight.Size()) k += frandom[Tear](-0.02, 0.02);
		// ... and the hole throws its own on whatever is near, one colour into the next
		Color a = GleanArcade.Hue(age / 40), b = GleanArcade.Hue(age / 40 + 1);
		double mix = clamp((age % 40 - 14) / 26., 0, 1), lit = min(1.2, openWide) * frandom[Tear](0.93, 1);
		if (age < 21) lit = 0;
		for (int i = 0; i < dark.Size(); i++)
		{
			double d = (dark[i].centerspot - pos.xy).Length(), near = exp(-d / 210) * lit;
			dark[i].SetLightLevel(int(min(were[i] * k + 150 * near, 250)));
			double w = 0.62 * near;
			dark[i].SetColor(Color(int(255 + (a.r + (b.r - a.r) * mix - 255) * w), int(255 + (a.g + (b.g - a.g) * mix - 255) * w), int(255 + (a.b + (b.b - a.b) * mix - 255) * w)));
		}
	}

	override void OnDestroy()
	{
		for (int i = 0; i < dark.Size(); i++) if (dark[i])
		{
			dark[i].SetLightLevel(were[i]);
			dark[i].SetColor(Color(hues[i]));
		}
		Super.OnDestroy();
	}

	override void Tick()
	{
		if (isFrozen()) return;
		Super.Tick();
		age++;
		let mo = DoomPlayer(players[consoleplayer].mo);
		// a scratch in the air, that runs up and down; then it is pulled open, too far, and settles
		openUp = clamp((age - 1) / 17., 0, 1) ** 0.7;
		double w = (age - 21) / 11.;
		openWide = age < 21 ? 0.03 + 0.02 * (age % 2) : w < 1 ? 1.32 * sin(90 * clamp(w, 0, 1)) : 1 + 0.32 * exp(-(w - 1) * 1.5) * cos((w - 1) * 160);
		if (shuts > 0)
		{
			// it fights that, and then it is a line, and then it isn't
			shuts++;
			double s = shuts / 88.;
			openWide = max(0.02, (1 - s) * (1 + 0.35 * sin(shuts * 31) * s));
			openUp = s < 0.8 ? 1 : max(0.02, 1 - (s - 0.8) * 5);
		}
		LampsThink();
		if (age == 21)
		{
			Burst();
		}
		if (age < 21) return;
		if (random[Tear](0, 34) == 0) A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_DEFAULT, frandom[Tear](0.35, 0.8), 1.2, frandom[Tear](0.8, 1.2));
		Crumbs(random[Tear](0, 2) == 0 ? 2 : 1);
		if (!mo) return;
		seen = clamp(seen + (mo.BlastOpen() ? 0.12 : -0.12), 0, 1);
		double d = Distance2D(mo);
		close = clamp(1 - (d - 50) / 370, 0, 1);
		if ((mo.hopScene == DoomPlayer.SCENE_Torn || mo.hopScene == DoomPlayer.SCENE_Second && mo.hopHole == 1) && age > 40 && d < 54 && mo.health > 0) Take(mo);
	}

	// you touch it
	private void Take(DoomPlayer mo)
	{
		mo.hopDream = DoomPlayer.DREAM_None;
		mo.SceneSet(DoomPlayer.SCENE_Through);
		mo.A_StartSound("glean/tearin", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE);
	}

	// it comes apart at the edges: pieces of it rise and go out
	private void Crumbs(int count)
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		Vector2 side = AngleToVector(AngleTo(mo) + 90);
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		for (int i = 0; i < count; i++)
		{
			double h = frandom[Tear](-0.95, 0.95), s = random[Tear](0, 1) ? 1 : -1;
			double out_ = wide * openWide * sqrt(max(0.05, 1 - abs(h))) + 2;
			int hue = random[Tear](0, 5);
			p.texture = TexMan.CheckForTexture(String.Format(random[Tear](0, 2) ? "GNB%dA0" : "GNB%dB0", hue), TexMan.Type_Any);
			p.pos = (pos.xy + side * s * out_, pos.z + h * tall);
			p.vel = (side * s * frandom[Tear](0.1, 0.9), frandom[Tear](0.2, 1.3));
			p.accel = (-side * s * 0.02, 0.02);
			p.lifetime = random[Tear](18, 48);
			p.size = frandom[Tear](1.5, 4.5);
			p.sizestep = -p.size / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	private void Burst()
	{
		for (int i = 0; i < 18; i++) Crumbs(2);
	}
}

class GleanEye : Actor { Default { Radius 1; Height 1; +NOGRAVITY +NOINTERACTION +NOBLOCKMAP +NOTONAUTOMAP } States { Spawn: TNT1 A -1; Stop; } }

class GleanTearHandler : StaticEventHandler
{
	// the way through the first level, while the game begins anew
	Array<double> wayX, wayY, wayZ, wayA;
	ui int reelHas, reelNext, reelTic, reelHot, reelDead, reelDue, reelLooked;		// the film of it (gyrolean_reel.zs)
	ui int reelAt[480];
	int wayTics;
	Vector2 keg[3];
	int kegs;
	bool kegsSeen;
	Vector2 blastAt;				// and where you stood when it went off. That stays on the wall, whatever time does

	override void WorldLoaded(WorldEvent e)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		if (e.IsSaveGame)
		{
			mo.HallBack();
			return;
		}
		mo.SceneClear();
		if (Level.MapName ~== "GLWH")
		{
			// (nobody plays: it is being rebuilt)
			int what = glean_tutorial;
			let cv = CVar.FindCVar('glean_tutorial');
			if (cv && what == 4) cv.SetInt(0);
			if (what == 4) GleanBuilder.Get().Begin(mo);
			else if (what == 5)
			{
				if (cv) cv.SetInt(0);
				mo.BackStart();
			}
			else if (what == 8)
			{
				if (cv) cv.SetInt(0);
				mo.SecondFight();
			}
			else mo.HallStart();
			return;
		}
		bool ok;
		Vector2 at;
		double way;
		[ok, at, way] = GleanTear.Place(Level.MapName);
		int which = glean_tutorial;
		let cv = CVar.FindCVar('glean_tutorial');
		if (cv) cv.SetInt(0);			// only this once
		if (!ok || which <= 0 || e.IsReopen) return;
		if (which == 3 && wayX.Size() > 1) mo.RewindOut(self);
		else if (which == 6)
		{
			// (from the menu: with what he would have brought along)
			if (!mo.hopOwnSword) mo.AfterArms();
			mo.AfterStart();
		}
		else if (which == 7) mo.LateStart();
		else if (which >= 2) mo.SecondStart();
		else mo.SceneSet(DoomPlayer.SCENE_Plain);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		// died on the way: the same way again
		let cv = CVar.FindCVar('glean_tutorial');
		if (cv && mo.health <= 0 && mo.hopScene != DoomPlayer.SCENE_None && !mo.InHall()) cv.SetInt(mo.hopScene != DoomPlayer.SCENE_Second ? 1 : mo.hopHole > 0 ? 7 : 2);		// (at the hole you begin at the hole)
		mo.SceneClear();
	}

	override void WorldLinePreActivated(WorldEvent e)
	{
		let mo = DoomPlayer(e.Thing);
		if (!mo || !e.ActivatedLine) return;
		if (mo.hopScene == DoomPlayer.SCENE_Second && mo.hopDoorStep < 2 && e.ActivationType == SPAC_Use && Level.MapName ~== "E1M1" && abs(e.ActivatedLine.v1.p.x - DoomPlayer.DOOR_X) < 1)
		{
			// your hand isn't enough for this one
			e.ShouldActivate = false;
			mo.A_StartSound("glean/doorthud", CHAN_AUTO, CHANF_DEFAULT, 0.9);
			mo.A_QuakeEx(1, 1, 1, 5, 0, 64, "", QF_SCALEDOWN);
			return;
		}
		if (e.ActivatedLine.special != Exit_Normal && e.ActivatedLine.special != Exit_Secret) return;
		if (mo.SceneExit(e.ActivatedLine)) e.ShouldActivate = false;
	}

	override void RenderUnderlay(RenderEvent e)
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		if (mo) DoomPlayer.SwordDraw(mo, e.FracTic);
		DoomPlayer.FireSet(mo, e.FracTic);
		if (mo && mo.hopScene == DoomPlayer.SCENE_Draco) {
			DoomPlayer.DrawHeld(mo, e.FracTic);
			DoomPlayer.DrawDrop(mo, e.FracTic);
		}
	}

	override void RenderOverlay(RenderEvent e)
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		if (mo && mo.hopScene == DoomPlayer.SCENE_Second) GleanGift.Draw(mo, e.FracTic);
		if (mo && mo.hopScene == DoomPlayer.SCENE_Rewind) DoomPlayer.DrawRide(mo, e.FracTic);
		if (mo && mo.hopScene == DoomPlayer.SCENE_Rewind) DoomPlayer.Clock(mo, e.FracTic);
		if (mo && mo.hopThreadMuch > 0 && mo.hopThreadTic >= Level.maptime - 1 && Level.maptime > 3) GleanDreamer.ThreadOut(mo, e.FracTic);
		if (mo && mo.hopDream) GleanDreamer.Draw(mo, e.FracTic);
		if (mo && mo.hopBackFall > 0) DoomPlayer.DrawFall(mo, e.FracTic);
		if (mo && (mo.hopSaying || mo.hopSaid)) DoomPlayer.SayDraw(mo, e.FracTic);
	}

	override void UiTick()
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		DoomPlayer.FireSet(mo, 0);			// (the sword has just moved, and the next picture is drawn before RenderUnderlay can say so)
		double sick = mo ? mo.SceneSick() : 0;
		GleanTear t = mo ? mo.hopTear : null;
		if (mo && mo.hopScreen) mo.hopScreen.Paint();
		if (mo) GleanReel.Film(mo);
		if (mo) GleanPanes.Paint(mo);
		if (mo) GleanDreamer.Paint(mo);
		if (mo) mo.SlabPaint();
		// (the second time it is all still there: time has run back for you, not for what came out of the hole)
		bool old = mo && mo.hopScene == DoomPlayer.SCENE_Second && Level.MapName ~== "E1M1" && mo.pos.x > 2600 && mo.pos.y < -3300;
		double home = old ? mo.PaintHome() : 9999;
		if (home <= 0) old = false;			// all of it has gone back
		bool blast = mo && !automapactive && (mo.hopScene == DoomPlayer.SCENE_Torn || mo.hopScene == DoomPlayer.SCENE_Through && mo.hopHole == 0 || old);
		PPShader.SetEnabled("gleanblast", blast);
		if (blast)
		{
			// (packed: see blast.fp)
			let n = Level.PointInSector((DoomPlayer.BLAST_X, -4024));
			// the door behind it: what is on it goes up with it
			double raised = n.ceilingplane.ZAtPoint((DoomPlayer.BLAST_X, -4024)) - n.floorplane.ZAtPoint((DoomPlayer.BLAST_X, -4024));
			PPShader.SetUniform4f("gleanblast", "packA", (GleanArcade.Clock(Level.maptime) % 35000, max(raised, 0) + floor(glean_arcade_far / 10) * 1000, home, !old && (mo.hopDoor > 0 || mo.pos.y > DoomPlayer.BLAST_DOOR) ? 1 : 99999));
			static const double wasX[] = { 2944, 3184, 2832 };
			static const double wasY[] = { -4320, -4224, -4240 };
			double k[3];
			for (int i = 0; i < 3; i++)
			{
				Vector2 at = kegsSeen ? keg[i] : (wasX[i], wasY[i]);
				k[i] = !kegsSeen || i < kegs ? int(at.x - DoomPlayer.BLAST_X + 330.5) * 1024 + int(at.y - DoomPlayer.BLAST_FACE + 0.5) : -1;
			}
			PPShader.SetUniform4f("gleanblast", "packB", (old ? max(0.01, DoomPlayer.SPLASH * clamp((home - 380) / 160, 0, 1)) : max(0.01, mo.Splashed()), old ? 0 : mo.hopDoor == 3 || mo.pos.y > DoomPlayer.BLAST_DOOR ? 1 : mo.hopDoorUp, k[0], k[1]));
			Vector2 stood = old ? (blastAt.x != 0 ? blastAt : (2968., -4760.)) : mo.hopBlastAt;
			PPShader.SetUniform4f("gleanblast", "packC", (stood.x - DoomPlayer.BLAST_X, DoomPlayer.BLAST_FACE - stood.y, mo.hopScene == DoomPlayer.SCENE_Torn ? mo.hopSceneTic : 999, k[2]));
		}
		double back = mo ? mo.BackForce(0) : 0, glare = mo ? mo.BackLight(0) : 0;
		PPShader.SetEnabled("gleanback", back > 0.005 || glare > 0.002);
		if (back > 0.005 || glare > 0.002)
		{
			PPShader.SetUniform1f("gleanback", "force", back);
			PPShader.SetUniform1f("gleanback", "light", glare);
			PPShader.SetUniform1f("gleanback", "tick", mo.hopSceneTic % 35000);
		}
		PPShader.SetEnabled("gleansick", sick > 0 && !automapactive && !menuactive);
		if (sick > 0)
		{
			PPShader.SetUniform1f("gleansick", "sick", sick);
			PPShader.SetUniform1f("gleansick", "tick", Level.maptime % 35000);
		}
		bool on = !automapactive && t;
		PPShader.SetEnabled("gleantear", on);
		if (!on) return;
		PPShader.SetUniform4f("gleantear", "open", (t.openUp, t.openWide, t.close, t.seen));
		PPShader.SetUniform1f("gleantear", "tick", Level.maptime % 35000);
		PPShader.SetUniform1f("gleantear", "time", (Level.maptime % 35000) / 35.);
		PPShader.SetUniform3f("gleantear", "tearAt", t.pos);
		PPShader.SetUniform4f("gleantear", "tearSize", (t.wide, t.tall, t.tall + 6, t.angle * (3.14159265 / 180)));
	}
}
