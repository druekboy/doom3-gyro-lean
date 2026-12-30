// Gyro Lean: the arcade tears its way in. The first level is plain Doom until you press the switch at its end: then the
// machine that runs all this has too much on its plate, the music dies, and in the hall behind you something rips open.
// It has taken Doom's song and half of your speed. What you see in there is made in tear.fp.

extend class DoomPlayer
{
	native static void ChugStart();
	native static clearscope int, int ChugStage();
	native static void FlipSwitch(Line which);
	native static void SongAgain();

	enum EScene
	{
		SCENE_None,
		SCENE_Plain,		// nothing but Doom
		SCENE_Chug,			// the switch has been pressed
		SCENE_Hush,			// and now nothing
		SCENE_Torn,			// it hangs there, and you walk
		SCENE_Through,
		SCENE_Swarm,		// the room is an arcade, and it is full
		SCENE_Continue,		// "CONTINUE?" (gyrolean_continue.zs)
		SCENE_Second,		// level one again, with everything you can do
		SCENE_Rewind		// and how you get there (gyrolean_rewind.zs)
	}
	int hopScene, hopSceneTic;
	Line hopSceneLine;
	GleanTear hopTear;
	double hopHeavy;			// how much of your speed it has, 0 to 1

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
		hopSceneTic = 0;
	}

	void SceneClear()
	{
		SceneSet(SCENE_None);
		hopHeavy = 0;
		hopTear = null;
		LessonClear();
		SayClear();
		hopSceneLine = null;
		WayClear();
		TapeClear();
	}

	// Doom's marine: he walks, he shoots, and he opens doors
	clearscope bool Plain() const
	{
		return hopScene >= SCENE_Plain && hopScene <= SCENE_Swarm || hopScene == SCENE_Rewind;
	}

	// all that happens now is the machine's doing, and it has every colour
	clearscope bool Theirs() const
	{
		return hopScene == SCENE_Swarm || hopScene == SCENE_Continue || hopScene == SCENE_Rewind || hopScene == SCENE_Second && hopSceneTic < 90;
	}

	// before anybody has seen the buttons
	void SceneButtons()
	{
		if (!Plain()) return;
		player.cmd.buttons &= ~(BT_JUMP | BT_CROUCH | BT_ALTATTACK | BT_USER1 | BT_USER2);
		if (hopScene == SCENE_Through || hopScene == SCENE_Rewind)
		{
			player.cmd.buttons &= ~(BT_ATTACK | BT_USE);
			if (hopScene == SCENE_Rewind) player.cmd.yaw = player.cmd.pitch = 0;
		}
		if (hopHeavy <= 0) return;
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
		if (!Plain()) return false;
		if (hopScene == SCENE_Plain)
		{
			hopSceneLine = l;
			FlipSwitch(l);
			SceneSet(SCENE_Chug);
			hopTaped = true;
			ChugStart();
			SceneEmpty();
		}
		else if (hopScene >= SCENE_Hush && player.usedown == false) A_StartSound("glean/deadsw", CHAN_AUTO, CHANF_DEFAULT, 0.8);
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
		hopSceneTic++;
		WayMark();
		if (hopScene == SCENE_Continue) ContinueThink();
		if (hopScene == SCENE_Second) SecondThink();
		SayThink();
		if (health <= 0) return;
		switch (hopScene)
		{
		case SCENE_Plain:
			hopTaped = true;			// it is already listening
			hopTapeGain = 0.9999;
			break;
		case SCENE_Chug:
			{
				int n, wait;
				[n, wait] = ChugStage();
				// the motor gives up
				static const double drag[] = { 1, 1, 1, 0.985, 1, 0.94, 0.9, 0.8, 0.5, 0.28 };
				hopTapeRate = n < 0 ? 0 : drag[clamp(n, 0, 9)];
				hopHeavy = min(1, hopHeavy + 0.05);
				if (n < 0) SceneSet(SCENE_Hush);
			}
			break;
		case SCENE_Hush:
			hopHeavy = min(1, hopHeavy + 0.05);
			hopTapeRate = 0;
			if (hopSceneTic == 44 && hopSceneLine) FlipSwitch(hopSceneLine);		// it doesn't want to be pressed
			if (hopSceneTic == 66)
			{
				hopTear = GleanTear.Open(self);
				SceneSet(hopTear ? SCENE_Torn : SCENE_None);
				if (!hopTear) SceneClear();
			}
			break;
		case SCENE_Torn:
			hopHeavy = 1;
			if (hopTear) SceneSong();
			break;
		case SCENE_Through:
			vel = (0, 0, 0);
			hopTapeGain = max(0, hopTapeGain - 0.12);
			hopTapeSpeed = min(2, hopTapeSpeed + 0.03);
			if (hopSceneTic >= 34) SwarmStart();
			break;
		case SCENE_Swarm:
			SwarmThink();
			break;
		case SCENE_Rewind:
			RewindThink();
			break;
		}
	}

	// It plays Doom's own song, on what it has, slow and out of tune. Behind the door it is only a murmur
	private void SceneSong()
	{
		if (!hopTapeChips)
		{
			if (hopSceneTic < 95) return;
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
	clearscope double SceneSick() const
	{
		if (hopScene == SCENE_Chug)
		{
			int n, wait;
			[n, wait] = ChugStage();
			static const double bad[] = { 0, 0, 0, 0, 0.25, 0.1, 0.45, 0.9, 0.3, 0.7 };
			return n >= 0 && wait < 70 ? bad[clamp(n, 0, 9)] : 0;		// the moment that stays on the screen
		}
		if (hopScene == SCENE_Torn && hopTear)
		{
			int t = hopSceneTic;
			if (t < 26) return 0.5 * (1 - t / 26.);
			double near = clamp(1 - (Distance2D(hopTear) - 30) / 330, 0, 1);
			int beat = Level.maptime / 3;
			return (beat * 7919 % 97) < 3 + 12 * near ? 0.10 + 0.35 * near : 0;
		}
		if (hopScene == SCENE_Through) return min(1, hopSceneTic / 30.);
		if (hopScene == SCENE_Swarm && hopTube <= 0) return hopSceneTic < 12 ? 0.6 * (1 - hopSceneTic / 12.) : 0;
		return 0;
	}
}

// the hole itself
class GleanTear : Actor
{
	double tall, wide, up;			// half its height, half its width, its middle above the floor
	double openUp, openWide, close;
	int age;
	Array<Sector> dark;
	Array<int> were;
	Array<int> hues;				// their own colour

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
		t.A_StartSound("glean/rip", CHAN_VOICE, CHANF_DEFAULT, 1, 0.12);
		t.A_StartSound("glean/tearhum", CHAN_BODY, CHANF_LOOPING, 0.24, 1.1);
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
		LampsThink();
		if (age == 21)
		{
			A_QuakeEx(3, 3, 3, 40, 0, 3000, "", QF_SCALEDOWN);
			Burst();
		}
		if (age < 21) return;
		if (random[Tear](0, 34) == 0) A_StartSound("glean/tearzap", CHAN_AUTO, CHANF_DEFAULT, frandom[Tear](0.35, 0.8), 1.2, frandom[Tear](0.8, 1.2));
		Crumbs(random[Tear](0, 2) == 0 ? 2 : 1);
		if (!mo) return;
		double d = Distance2D(mo);
		close = clamp(1 - (d - 50) / 370, 0, 1);
		if (mo.hopScene == DoomPlayer.SCENE_Torn && age > 40 && d < 30 && mo.health > 0) Take(mo);
	}

	// you touch it
	private void Take(DoomPlayer mo)
	{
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

class GleanTearHandler : StaticEventHandler
{
	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		mo.SceneClear();
		bool ok;
		Vector2 at;
		double way;
		[ok, at, way] = GleanTear.Place(Level.MapName);
		int which = glean_tutorial;
		let cv = CVar.FindCVar('glean_tutorial');
		if (cv) cv.SetInt(0);			// only this once
		if (!ok || which <= 0 || e.IsReopen) return;
		if (which == 2) mo.SecondStart();
		else mo.SceneSet(DoomPlayer.SCENE_Plain);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		// died on the way: the same way again
		let cv = CVar.FindCVar('glean_tutorial');
		if (cv && mo.health <= 0 && mo.hopScene != DoomPlayer.SCENE_None && mo.hopScene != DoomPlayer.SCENE_Continue) cv.SetInt(mo.hopScene == DoomPlayer.SCENE_Second ? 2 : 1);
		mo.SceneClear();
	}

	override void WorldLinePreActivated(WorldEvent e)
	{
		let mo = DoomPlayer(e.Thing);
		if (!mo || !e.ActivatedLine || e.ActivatedLine.special != Exit_Normal && e.ActivatedLine.special != Exit_Secret) return;
		if (mo.SceneExit(e.ActivatedLine)) e.ShouldActivate = false;
	}

	override void RenderOverlay(RenderEvent e)
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		if (mo && mo.hopScene == DoomPlayer.SCENE_Continue) 
		{
			DoomPlayer.ShowNote(8, 1);		// all of its colours
			GleanContinue.Draw(mo, e.FracTic);
			DoomPlayer.ShowNote(8, 0);
		}
		if (mo && mo.hopScene == DoomPlayer.SCENE_Rewind) GleanContinue.Clock(mo, e.FracTic);
		if (mo && mo.hopScene == DoomPlayer.SCENE_Second) GleanGift.Draw(mo, e.FracTic);
		if (mo && (mo.hopSaying || mo.hopSaid)) DoomPlayer.SayDraw(mo, e.FracTic);
	}

	override void UiTick()
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		double sick = mo ? mo.SceneSick() : 0;
		GleanTear t = mo ? mo.hopTear : null;
		if (mo && mo.hopScreen) mo.hopScreen.Paint();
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
		PPShader.SetUniform4f("gleantear", "open", (t.openUp, t.openWide, t.close, 0));
		PPShader.SetUniform1f("gleantear", "tick", Level.maptime % 35000);
		PPShader.SetUniform1f("gleantear", "time", (Level.maptime % 35000) / 35.);
		PPShader.SetUniform3f("gleantear", "tearAt", t.pos);
		PPShader.SetUniform4f("gleantear", "tearSize", (t.wide, t.tall, t.tall + 6, t.angle * (3.14159265 / 180)));
	}
}
