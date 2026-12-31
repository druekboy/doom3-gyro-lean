// Gyro Lean: level one again, and this time it shows you what you can do. A see-through marine does it in front of you,
// and a screen shows the same moment through his eyes, with a pad below it whose buttons light up. Nobody says a word.
// He repeats a run that was really played (gleanruns/*.txt: x y z angle eyes flags arrows, one line a tic).

class GleanRun
{
	enum ERun { RUN_Ground = 1, RUN_Slide = 2, RUN_Jump = 4, RUN_Crouch = 8, RUN_Fire = 16, RUN_Alt = 32, RUN_Ult = 64, RUN_Kick = 128, RUN_Hop = 256, RUN_Walk = 512 }
	Array<double> x, y, z, way, eyes;
	Array<int> does, arrows;

	static GleanRun Load(String called)
	{
		int lump = Wads.CheckNumForFullName("gleanruns/"..called..".txt");
		if (lump < 0) return null;
		let r = new("GleanRun");
		Array<String> lines, w;
		Wads.ReadLump(lump).Split(lines, "\n", TOK_SKIPEMPTY);
		int rise = 0, had = 0;
		for (int i = 0; i < lines.Size(); i++)
		{
			w.Clear();
			lines[i].Split(w, " ", TOK_SKIPEMPTY);
			if (w.Size() < 7) continue;
			int f = w[5].ToInt() & ~(RUN_Jump | RUN_Hop), n = r.x.Size(), got = w[6].ToInt();
			double px = w[0].ToDouble(), py = w[1].ToDouble(), pz = w[2].ToDouble();
			if (n > 0)
			{
				if ((r.x[n - 1], r.y[n - 1]) != (px, py)) f |= RUN_Walk;
				if (pz > r.z[n - 1] + 4 && !(f & RUN_Ground) && (r.does[n - 1] & RUN_Ground || r.z[n - 1] < pz - 9)) rise = 6;		// he took off
			}
			if (rise-- > 0) f |= RUN_Jump;
			if (got > had) f |= RUN_Hop;
			had = got;
			r.x.Push(px);
			r.y.Push(py);
			r.z.Push(pz);
			r.way.Push(w[3].ToDouble());
			r.eyes.Push(w[4].ToDouble());
			r.does.Push(f);
			r.arrows.Push(got);
		}
		return r.x.Size() ? r : null;
	}
}

class GleanGhost : Actor
{
	const BEFORE = 24;				// he stands there and is looked at
	const AFTER = 34;
	GleanRun run;
	int at, does, arrows, hopped;
	bool isLast;					// he has shown it
	double fade;

	Default
	{
		Radius 16;
		Height 56;
		RenderStyle "Add";
		Alpha 0.75;
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
	}

	States
	{
	Spawn:
		PLAY A -1;
		Stop;
	}

	static GleanGhost Begin(String called)
	{
		let r = GleanRun.Load(called);
		if (!r) return null;
		let g = GleanGhost(Spawn("GleanGhost", (r.x[0], r.y[0], r.z[0]), NO_REPLACE));
		g.run = r;
		g.at = -BEFORE;
		g.angle = r.way[0];
		return g;
	}

	// Light flies round him, behind his shoulders and down before his knees, the way silk flies round those who have learned to walk on clouds.
	// When he runs it streams behind him; when he hops it flies up
	Vector3 wasAt;
	private Vector3 Needle(int i, double t, double up)
	{
		double turn = t * (14 + 1.7 * i) + 72 * i, wide = 19 + 2.2 * i + 9 * up;
		// (not before his eyes: you look out of them)
		double high = 30 + 4 * (i - 2) - 21 * cos(turn) + 5 * sin(t * 7 + i * 100) + 12 * up;
		return (AngleToVector(angle + turn, wide), high);
	}
	private void Threads()
	{
		double up = hopped == 0 ? 0 : clamp(1 - (Level.maptime - hopped) / 16., 0, 1);
		Vector3 from = wasAt, step = pos - wasAt;
		wasAt = pos;
		if (at <= -BEFORE + 1 || step.Length() > 90) return;
		for (int i = 0; i < 5; i++)
		{
			double t = Level.maptime, n = (Needle(i, t, up) - Needle(i, t - 1, up) + step).Length();
			int many = clamp(int(n / 0.42), 4, 60);
			for (int k = 0; k < many; k++)
			{
				double q = (k + 1) / double(many);
				Vector3 here = from + step * q + Needle(i, t - 1 + q, up);
				GleanRay.Photon(Level, here, 1.5, 17 + 2 * i, fade * (1 - 0.10 * i));
				if (k % 9 == 0) GleanRay.Photon(Level, here, 6.5, 12, fade * 0.13);			// what it shines on
			}
			// where it is now, it is brightest; and sometimes one gets away
			Vector3 tip = pos + Needle(i, t, up);
			GleanRay.Photon(Level, tip, 5, 2, fade);
			if (random[Dream](0, 5) == 0) GleanRay.Photon(Level, tip, 2.6, 30, fade, (frandom[Dream](-0.5, 0.5), frandom[Dream](-0.5, 0.5), frandom[Dream](0.2, 0.8)), (0, 0, 0.01), true);
		}
	}

	override void Tick()
	{
		if (isFrozen() || !run) return;
		Super.Tick();
		at++;
		int n = run.x.Size(), k = clamp(at, 0, n - 1);
		if (at == n)
		{
			// into pieces, and again from the beginning
			for (int i = 0; i < 150; i++) GleanRay.Lets(Level, pos + (AngleToVector(frandom[Dream](0, 360), frandom[Dream](2, 13)), frandom[Dream](0, 54)), (0, 0, 1.6), 1.1);
			A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.4, 1.5);
		}
		if (at >= n + AFTER || isLast && at >= n)
		{
			if (isLast)
			{
				Destroy();
				return;
			}
			at = -BEFORE;
			k = 0;
		}
		SetOrigin((run.x[k], run.y[k], run.z[k]), at > 0);
		if (at <= 0) ClearInterpolation();
		angle = run.way[k];
		CameraHeight = run.eyes[k];
		does = at < 0 || at >= n ? 0 : run.does[k];
		arrows = run.arrows[k];
		fade = at < 0 ? clamp((at + BEFORE) / 12., 0, 1) : at >= n ? 0 : 1;
		if (does & GleanRun.RUN_Hop)
		{
			hopped = Level.maptime;
			GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 0.7);
			GleanArcade.Bits(pos + (0, 0, 4), 9, 4, 2, 10, 18, 4, arrows);
			static const Sound step[] = { "glean/step1", "glean/step2", "glean/step3", "glean/step4", "glean/step5" };
			A_StartSound(step[clamp(arrows, 1, 5) - 1], CHAN_AUTO, CHANF_DEFAULT, 0.4, 1.2);
		}
		if (fade > 0) Threads();
		// what he looks like: walking, in the air, low
		bool low = run.eyes[k] < 32;
		sprite = GetSpriteIndex(low ? 'PLYC' : 'PLAY');
		frame = does & GleanRun.RUN_Ground && does & GleanRun.RUN_Walk && !low ? (at / 3) & 3 : 0;
		A_SetRenderStyle(fade * (0.72 + 0.13 * ((Level.maptime / 2) & 1)), STYLE_AddShaded);
		SetShade(0xffc048);
		// he is made of their colours, not of his
		if (Level.maptime % 3 == 0 && fade > 0.5 && does & GleanRun.RUN_Walk)
		{
			let m = GleanGhostTrail(Spawn("GleanGhostTrail", pos - (AngleToVector(angle, 12), 0), NO_REPLACE));
			if (m)
			{
				m.sprite = sprite;
				m.frame = frame;
				m.angle = angle;
				m.SetShade(Level.maptime % 2 ? 0xffb030 : 0xffe090);		// (hers are all golden)
			}
		}
	}
}

class GleanGhostTrail : Actor
{
	Default
	{
		RenderStyle "AddStencil";
		Alpha 0.30;
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
	}

	States
	{
	Spawn:
		#### # -1;
		Stop;
	}

	override void Tick()
	{
		if (isFrozen()) return;
		alpha -= 0.022;
		if (alpha <= 0) Destroy();
	}
}

// the screen he is on
class GleanScreen : Actor
{
	GleanGhost who;
	String shows[2];				// what the lit buttons are for
	int age;

	Default
	{
		Radius 1;
		Height 1;
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+WALLSPRITE
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
		XScale 0.44;
		YScale 0.44;
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	// where: its upper left corner, and the way it faces
	static GleanScreen Hang(GleanGhost who, Vector3 where, double way, double size)
	{
		let s = GleanScreen(Spawn("GleanScreen", where, NO_REPLACE));
		s.who = who;
		s.angle = way;
		s.scale = (size, size);
		s.bYFLIP = true;			// such pictures are stored upside down
		s.picnum = TexMan.CheckForTexture("GNSCR", TexMan.Type_Any);
		TexMan.SetCameraToTexture(who, "GNCAM", 90);
		return s;
	}

	override void Tick()
	{
		if (!isFrozen()) age++;
	}

	private ui static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	private ui static void Lamp(Canvas c, String part, double x, double y, int hue, double lit)
	{
		if (lit <= 0) return;
		Color h = GleanArcade.Hue(hue);
		c.DrawTexture(Tex("GNPAD"..part), false, x, y, DTA_TopLeft, true, DTA_Color, h | 0xff000000, DTA_Alpha, lit);
	}

	// the pad's part, or a key's called
	ui static String, String Where(String command, bool pad)
	{
		static const String keys[] = { "Pad_A", "A", "Pad_B", "B", "Pad_X", "X", "Pad_Y", "Y", "LShoulder", "LB", "RShoulder", "RB", "LTrigger", "LT", "RTrigger", "RT", "LThumb", "LS", "RThumb", "RS", "DPadUp", "DU", "DPadDown", "DD", "DPadLeft", "DL", "DPadRight", "DR" };
		Array<int> all;
		Bindings.GetAllKeysForCommand(all, command);
		String called = "";
		for (int i = 0; i < all.Size(); i++)
		{
			String n = KeyBindings.NameKeys(all[i], 0, false);
			int k = 0;
			while (k < keys.Size() && !(n ~== keys[k])) k += 2;
			if (k < keys.Size())
			{
				if (pad) return keys[k + 1], n;
				continue;
			}
			if (called == "") called = n;
		}
		return "", called;
	}

	private ui static void Key(Canvas c, String called, double x, double y, int hue, bool on)
	{
		if (called == "") return;
		called = called.MakeUpper();
		double w = max(26, SmallFont.StringWidth(called) + 12);
		Color h = GleanArcade.Hue(hue);
		if (on) c.DrawTexture(Tex("GNKEYL"), false, x - w / 2, y + 2, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, 26., DTA_Color, h | 0xff000000);
		else c.DrawTexture(Tex("GNKEY"), false, x - w / 2, y, DTA_TopLeft, true, DTA_DestWidthF, w, DTA_DestHeightF, 26.);
		c.DrawText(SmallFont, on ? Font.CR_WHITE : Font.CR_GRAY, x - SmallFont.StringWidth(called) / 2, y + (on ? 9 : 7), called);
	}

	ui void Paint()
	{
		let c = TexMan.GetCanvas("GNSCR");
		if (!c || !who) return;
		int f = who.does;
		c.Clear(0, 0, 192, 184, 0xff000000);
		// what he sees
		double shown = who.fade;
		if (shown > 0)
		{
			c.DrawTexture(Tex("GNCAM"), false, 12, 10, DTA_TopLeft, true, DTA_DestWidthF, 168., DTA_DestHeightF, 98., DTA_Alpha, shown);
			c.DrawTexture(Tex("GNCAM"), false, 12, 10, DTA_TopLeft, true, DTA_DestWidthF, 168., DTA_DestHeightF, 98., DTA_Alpha, shown * 0.55, DTA_LegacyRenderStyle, STYLE_Add);		// a tube is brighter than a hall
			bool goes = f & GleanRun.RUN_Walk && f & GleanRun.RUN_Ground;
			double sway = goes ? sin(who.at * 24) * 4 : 0, sink = goes ? abs(cos(who.at * 24)) * 3 : f & GleanRun.RUN_Ground ? 0 : 5;
			c.SetClipRect(12, 10, 168, 98);
			c.DrawTexture(Tex("PISGA0"), false, 96 + sway - 14, 74 + sink, DTA_TopLeft, true, DTA_DestWidthF, 30., DTA_DestHeightF, 36.);
			c.ClearClipRect();
		}
		// snow while there is nothing on
		if (shown < 1) for (int i = 0; i < 260; i++)
		{
			int g = random[LessonUi](40, 200);
			int sx = 12 + random[LessonUi](0, 160), sy = 10 + random[LessonUi](0, 96);
			c.Clear(sx, sy, min(sx + random[LessonUi](2, 14), 180), sy + 1, Color(255, g, g, g));
		}
		for (int y = 10; y < 108; y += 2) c.Dim(0, 0.22, 12, y, 168, 1);
		int roll = who.at * 2 % 140;
		if (roll < 92 && roll >= 0) c.Dim(0xffffff, 0.05, 12, 10 + roll, 168, 6);
		c.DrawTexture(Tex("GNSCRF"), false, 0, 0, DTA_TopLeft, true);
		// and what he presses
		String part[2], called[2];
		bool pad = DoomPlayer.PadUsed();
		for (int i = 0; i < 2; i++) if (shows[i] != "") [part[i], called[i]] = Where(shows[i], pad);
		bool lit[2];
		for (int i = 0; i < 2; i++) lit[i] = f & Means(shows[i]) ? true : false;
		if (pad && (part[0] != "" || part[1] != ""))
		{
			c.DrawTexture(Tex("GNPAD"), false, 36, 119, DTA_TopLeft, true);
			if (f & GleanRun.RUN_Walk) Lamp(c, "LS", 36, 116, 4, 0.75);
			for (int i = 0; i < 2; i++)
			{
				if (shows[i] == "") continue;
				// the ones you need glimmer, so that you know where to look
				if (part[i] != "") Lamp(c, part[i], 36, lit[i] ? 120 : 119, i ? 1 : 3, lit[i] ? 1 : 0.30 + 0.12 * sin(age * 12));
				else Key(c, called[i], i ? 170 : 22, 138, i ? 1 : 3, lit[i]);
			}
		}
		else
		{
			String p, w;
			[p, w] = Where("+forward", false);
			Key(c, w, 34, 134, 4, f & GleanRun.RUN_Walk);
			for (int i = 0; i < 2; i++) if (shows[i] != "") Key(c, called[i], i ? 144 : 84, 134, i ? 1 : 3, lit[i]);
		}
	}

	static clearscope int Means(String command)
	{
		if (command == "+jump") return GleanRun.RUN_Jump;
		if (command == "+crouch") return GleanRun.RUN_Crouch;
		if (command == "+user1") return GleanRun.RUN_Ult;
		if (command == "+user2") return GleanRun.RUN_Kick;
		if (command == "+altattack") return GleanRun.RUN_Alt;
		return GleanRun.RUN_Fire;
	}
}

// As you come down a ring closes on another one: the moment they meet is the moment to press. Only in the first room
class GleanRing : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		RenderStyle "Add";
		+NOGRAVITY
		+NOINTERACTION
		+NOBLOCKMAP
		+FLATSPRITE
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	static GleanRing Make(Vector3 where, bool thin)
	{
		let r = GleanRing(Spawn("GleanRing", where, NO_REPLACE));
		r.picnum = TexMan.CheckForTexture(thin ? "GNRINGB" : "GNRING", TexMan.Type_Any);
		return r;
	}

	void Put(Vector3 where, double size, double seen)
	{
		SetOrigin(where, true);
		scale = (size / 56, size / 56);
		alpha = seen;
	}

	override void Tick() {}
}

extend class DoomPlayer
{
	native static clearscope bool PadUsed();		// a pad was touched last, not the keys
	const RING_HERE = 135.;				// where they meet: as near as you can still see the floor
	GleanGhost hopGhost;
	GleanScreen hopScreen;
	GleanRing hopRing, hopRingHere;
	int hopLesson, hopRingFlash;

	void LessonClear()
	{
		if (hopGhost) hopGhost.Destroy();
		if (hopScreen) hopScreen.Destroy();
		if (hopRing) hopRing.Destroy();
		if (hopRingHere) hopRingHere.Destroy();
		hopLesson = 0;
	}

	private bool FirstRoom()
	{
		return pos.x < 1360 && pos.y < -2860 && pos.y > -3700 && pos.x > 640;
	}

	void LessonThink()
	{
		if (hopSceneTic == GIFT_AT + GIFT_DONE + 24 && !hopGhost)
		{
			hopGhost = GleanGhost.Begin("hop");
			if (hopGhost)
			{
				// (what he sees is in her eye: gyrolean_thought.zs)
				TexMan.SetCameraToTexture(hopGhost, "GNCAM", 90);
			}
			hopLesson = 1;
		}
		if (hopLesson == 1) RingThink();
	}

	// how many tics until you stand on something again
	private int LandsIn()
	{
		double z = pos.z - floorz, v = vel.z, g = GetGravity();
		int n = 0;
		while (z > 0 && n < 40)
		{
			z += v;
			v -= g;
			n++;
		}
		return n;
	}

	private void RingThink()
	{
		bool on = FirstRoom() && health > 0 && pos.z > floorz + 0.1 && vel.z < 2;
		int left = on ? LandsIn() : 0;
		if (hopRingFlash > 0) hopRingFlash--;
		if (!on && hopRingFlash <= 0)
		{
			if (hopRing) hopRing.Destroy();
			if (hopRingHere) hopRingHere.Destroy();
			return;
		}
		Vector3 here = (pos.xy + vel.xy, floorz + 1.5);
		if (!hopRing) hopRing = GleanRing.Make(here, false);
		if (!hopRingHere) hopRingHere = GleanRing.Make(here, true);
		if (on) hopRingFlash = 7;
		bool met = !on;
		if (met && hopRingFlash == 6) A_StartSound("glean/tinklast", CHAN_AUTO, CHANF_DEFAULT, 0.4);
		Color c = met ? Color(255, 255, 255, 255) : GleanArcade.Hue(hopChain);
		hopRing.SetShade(c);
		hopRing.A_SetRenderStyle(hopRing.alpha, STYLE_AddStencil);
		hopRingHere.A_SetRenderStyle(hopRingHere.alpha, STYLE_AddStencil);
		hopRingHere.SetShade(c);
		hopRing.Put(here, RING_HERE + (met ? (7 - hopRingFlash) * 5 : left * 16), met ? hopRingFlash / 7. : clamp(1.1 - left / 16., 0.1, 1));
		hopRingHere.Put(here - (0, 0, 0.2), RING_HERE, met ? hopRingFlash / 7. : 0.55);
	}
}
