/*
** doom_sbar.zs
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

class DoomStatusBar : BaseStatusBar
{
	HUDFont mHUDFont;
	HUDFont mIndexFont;
	HUDFont mAmountFont, mArcadeFont;
	InventoryBarState diparms;
	int hopShown;
	int hornFire;		// 0 - 10, a full chain sets the horns on fire


	class<Ammo> cells;		// what the last row counts: fuel in Legacy of Rust

	override void Init()
	{
		Super.Init();
		cells = TexMan.CheckForTexture("XWILV00", TexMan.Type_Any).IsValid() ? (class<Ammo>)("ID24Fuel") : (class<Ammo>)("Cell");
		SetSize(32, 320, 200);

		// Create the font used for the fullscreen HUD
		Font fnt = "HUDFONT_DOOM";
		mHUDFont = HUDFont.Create(fnt, fnt.GetCharWidth("0"), Mono_CellLeft, 1, 1);
		fnt = "INDEXFONT_DOOM";
		mIndexFont = HUDFont.Create(fnt, fnt.GetCharWidth("0"), Mono_CellLeft);
		mAmountFont = HUDFont.Create("INDEXFONT");
		mArcadeFont = HUDFont.Create("arcadefont", 0, Mono_Off, 0, 0);
		diparms = InventoryBarState.Create();
	}

	override void Draw (int state, double TicFrac)
	{
		Super.Draw (state, TicFrac);

		if (state == HUD_StatusBar)
		{
			if (!automapactive || viewactive) DrawMount();
			BeginStatusBar();
			hopJolt = ArcadeJolt(TicFrac);
			let him = DoomPlayer(CPlayer.mo);
			double gone = GleanBuilder.IsBuilding() ? 1 : him ? him.BarAway(TicFrac) : 0;		// (it sinks while you play at a machine)
			if (gone > 0) Screen.SetOffset(0, gone * Screen.GetHeight() * 0.34);
			if (gone >= 1) {}
			else if (glean_slimbar && screenblocks == 10 && !(automapactive && !viewactive)) DrawCarvedBar();
			else DrawMainBar (TicFrac);
			if (gone > 0) Screen.SetOffset(0, 0);
		}
		else if (state == HUD_Fullscreen)
		{
			BeginHUD();
			DrawFullScreenStuff ();
		}
		if (!automapactive || viewactive)
		{
			DrawHopArrows(TicFrac);
			let he = DoomPlayer(CPlayer.mo);
			if (he && he.hopFinal > 0 && he.hopFinal < DoomPlayer.FINAL_GOES + 8) LadyFire(he, Level.maptime + TicFrac, he.hopFinal - 1 + TicFrac, 6, 1, DoomPlayer.FINAL_GOES - 4);
			else if (he && he.UltOn() && he.SwordUp() && he.hopWind <= 0) LadyFire(he, Level.maptime + TicFrac, Level.maptime + TicFrac - he.hopLitTic, he.hopUltOf, DoomPlayer.LIT_AT, DoomPlayer.LitOver(he.hopUltOf));
			DrawSlide();
			DrawArcadeCalls(TicFrac);
			let me_ = DoomPlayer(CPlayer.mo);
			if (me_ && (me_.hopScene == DoomPlayer.SCENE_Second || me_.hopScene == DoomPlayer.SCENE_Still)) { BeginStatusBar(true); LadyFlight(me_); }
		}
	}

	// Gyro Lean: an arrow for every perfect slide hop in a row, cut from the stone of the bar
	const HOP_MOST = 6;
	const HOP_STEP = 18;
	const HOP_TOP = 4;
	double hopFrac;

	override void Tick()
	{
		Super.Tick();
		let mo = CPlayer ? DoomPlayer(CPlayer.mo) : null;
		int chain = mo ? min(max(mo.hopHeld, mo.hopChain), HOP_MOST) : 0;		// the empty ones count
		hopShown = chain;
		if (mo) SwayTick(mo);
		if (mo && Lady(mo)) LadyTick(mo, chain);
		hornFire = clamp(hornFire + (chain == HOP_MOST && mo.hopFadeOf <= 0 ? 1 : -1), 0, 10);
	}

	// wide, tall: squashed and stretched from its middle. fill: what is left of it
	private void DrawHopArrow(double x, double y, double hue, double lit = 0, double seen = 1, bool ghost = false, double wide = 1, double tall = 1, double fill = 1, double wild = 0, double turn = 0)
	{
		double w = wide, h = tall;
		x += 9 * (1 - wide);
		y += 9 * (1 - tall);
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		DoomPlayer.DrawBlade(x, y, w, h, hue, clamp(lit, -1, 1), seen, ghost, Level.maptime + hopFrac, fill, wild, turn);
	}

	// They hang on springs: turning and landing sways them, a new one knocks the others aside.
	double hopAt[6], hopSpeed[6], hopWas[6];		// sideways
	double hopLift[6], hopRise[6], hopLiftWas[6];
	double hopYaw, hopFall;
	int hopKnock;

	private void SwayTick(DoomPlayer mo)
	{
		double turned = Actor.deltaangle(hopYaw, mo.angle), fell = mo.vel.z - hopFall;
		hopYaw = mo.angle;
		hopFall = mo.vel.z;
		if (abs(turned) > 60) turned = 0;		// a teleporter
		bool full = hopShown == HOP_MOST;
		for (int i = 0; i < HOP_MOST; i++)
		{
			hopWas[i] = hopAt[i];
			hopLiftWas[i] = hopLift[i];
			// the outer ones swing further; six hold on to each other
			double loose = full ? 0.35 : 0.6 + 0.12 * i;
			hopSpeed[i] += turned * 0.10 * loose - hopAt[i] * 0.24;
			hopRise[i] += clamp(fell, -8, 8) * 0.16 * loose - hopLift[i] * 0.28;
			hopSpeed[i] *= 0.78;
			hopRise[i] *= 0.76;
			hopAt[i] = clamp(hopAt[i] + hopSpeed[i], -5, 5);
			hopLift[i] = clamp(hopLift[i] + hopRise[i], -4, 5);
		}
		// the blow of a new one, when it snaps into the row
		if (mo.hopCame > 0 && mo.hopTic > 0 && Level.maptime - mo.hopTic == int(HOP_FALL) && mo.hopUlt <= 0)
		{
			// the row leans over to it
			S_StartSound(String.Format("glean/turn%d", clamp(mo.hopChain, 1, 5)), CHAN_AUTO, CHANF_UI, 0.55);
			for (int i = 0; i < mo.hopChain - mo.hopCame; i++) hopSpeed[i] += 1.6 / (1 + 0.5 * (mo.hopChain - mo.hopCame - 1 - i));
		}
		if (Level.maptime - mo.hopTic == (mo.hopCame > 0 && mo.hopUlt <= 0 ? int(HOP_LAND) : 1) && mo.hopTic > 0 && hopKnock != mo.hopTic)
		{
			hopKnock = mo.hopTic;
			int at = min(mo.hopChain, HOP_MOST) - 1;
			if (mo.hopCame > 0 && at == HOP_MOST - 1 && mo.hopPopTic == mo.hopTic) S_StartSound("glean/pop", CHAN_AUTO, CHANF_UI);
			for (int i = 0; i < HOP_MOST; i++)
			{
				if (i == at) continue;
				hopSpeed[i] += (i < at ? -1 : 1) * 2.6 / (1 + 0.5 * abs(i - at));
				hopRise[i] += 1.2 / (1 + 0.6 * abs(i - at));
			}
		}
	}

	// under the arrows while you slide: how high the jump will take you
	private void DrawSlide()
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || !mo.hopSliding || mo.hopTiming != 2 || mo.hopSlide <= DoomPlayer.SLIDE_LONG) return;
		BeginStatusBar(true);
		int level = DoomPlayer.SlideLevel(mo.hopSlide - mo.hopLetGo);
		static const int at[] = { DoomPlayer.SLIDE_LONG, DoomPlayer.SLIDE_MID, DoomPlayer.SLIDE_FULL };
		for (int i = 0; i < 3; i++)
		{
			double x = 160 - 17 + i * 12, lit = level > i ? 1 : 0;
			bool flash = level > i && mo.hopSlide - at[i] < 5;
			for (int k = 0; k < 5; k++)			// a wedge that points up
			{
				Fill(Color(150, 0, 0, 0), x + 5 - k, 24 + k, 2 * k + 1, 1);
				if (lit > 0) Fill(flash ? Color(255, 255, 255, 220) : ArcadeColor(i * 2), x + 5 - k, 23 + k, 2 * k + 1, 1);
				else Fill(Color(110, 120, 130, 150), x + 5 - k, 23 + k, 2 * k + 1, 1);
			}
		}
	}

	// The mounted minigun's shield: two plates of the game's own steel that come up beside the gun
	private void DrawMount()
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || mo.hopMount == 0) return;
		double up = mo.hopMount > 0 ? mo.hopMount / double(DoomPlayer.MOUNT_UP) : -mo.hopMount / double(DoomPlayer.MOUNT_DOWN);
		up = 1 - (1 - up) ** 2;
		BeginStatusBar(true);
		for (int side = -1; side <= 1; side += 2)
		{
			for (int i = 0; i < 58; i += 2)
			{
				// lower on the outside, with a notch for the barrels
				double top = 200 - (62 - (i > 30 ? (i - 30) * 1.1 : 0) - (i < 8 ? 8 - i : 0)) * up, x = side < 0 ? 160 - 34 - i - 2 : 160 + 34 + i;
				SetClipRect(x, top, 2, 200 - top);
				DrawImage("SUPPORT2", (side < 0 ? 160 - 34 - 64 : 160 + 34, 200 - 62 * up), DI_ITEM_LEFT_TOP);
				Screen.ClearClipRect();
				Fill(Color(70 + (i > 40 ? 3 * (i - 40) : 0), 0, 0, 0), x, top, 2, 200 - top);
				Fill(Color(150, 0, 0, 0), x, top, 2, 1);
				Fill(Color(110, 210, 205, 190), x, top + 1, 2, 1);
			}
		}
	}

	// blocks that fly off
	private void DrawHopSparks(double x, double y, double age, int parts = 22, double far = 1, int seed = 0)
	{
		double t = age / 16;
		if (t < 0 || t >= 1) return;
		double open = 1 - (1 - t) ** 3;
		for (int i = 0; i < parts; i++)
		{
			double way = i * 360. / parts + (i * 7 + seed) % 11, go = (16 + (i * 13 + seed) % 19) * open * far;
			int big = t < 0.35 ? 3 : t < 0.7 ? 2 : 1;
			Color c = t < 0.15 ? Color(255, 255, 255, 255) : ArcadeColor(i + seed);
			Fill(c, int(x + cos(way) * go * 1.4), int(y + sin(way) * go + 14 * t * t), big, big);
		}
	}

	private Color ArcadeColor(int i)
	{
		Color c = GleanArcade.Hue(i);
		return Color(255, c.r, c.g, c.b);
	}

	// They fly to the sword, each of them to its own place in it, and become a piece of it. The last one hangs over the point, and trembles, and then
	// it comes down
	private Vector2 SwordSpot(DoomPlayer me, double c, double frac)
	{
		Vector2 at;
		bool there;
		[at, there] = DoomPlayer.BladeAt(me, c, frac);
		if (!there) return (160, 120);
		double x0, y0, w = 1, h = 1;
		[x0, y0, w, h] = StatusbarToRealCoords(0, 0, w, h);
		return ((at.x - x0) / w, (at.y - y0) / h);
	}
	private void DrawReforge(DoomPlayer me, double x0, double now, double frac)
	{
		int n = me.hopWindOf;
		double t = me.hopWind - 1 + frac;
		for (int i = 0; i < n; i++)
		{
			bool last = i == n - 1 && n > 2;
			double left = DoomPlayer.LockAt(n, i, true) - t, pull = last ? 4 : 3, fly = last ? 6 : n < 3 ? 5 : 7, down = last ? 2.6 : 0, hang = last ? 6 : 0;
			Vector2 to = SwordSpot(me, i + 0.5, frac), from = (x0 + i * HOP_STEP, HOP_TOP);
			if (left <= 0)
			{
				DrawHopSparks(to.x, to.y, -left, (last ? 26 : 11) + 2 * i, last ? 1.9 : 0.9, i * 5);
				continue;
			}
			double wait = down + hang + fly;
			if (left > wait + pull) { DrawHopArrow(from.x, from.y, i, 0.1 + 0.1 * sin(now * 40 + i * 50)); continue; }
			if (left > wait)
			{
				double p = 1 - (left - wait) / pull;
				p = 1 - (1 - p) ** 2;
				DrawHopArrow(from.x, from.y - 3 * p, i, p * 0.6, 1, false, 1 + 0.22 * p, 1 - 0.3 * p);
				continue;
			}
			// (an arrow is eighteen wide, and here we mean its middle)
			from += (9, 6);
			Vector2 over = SwordSpot(me, 6, frac), up = over - SwordSpot(me, 4, frac);
			up = up.Length() > 1 ? up.Unit() : (0, -1);
			over += up * 15;
			if (last && left <= down + hang)
			{
				// there it is. It can't wait, and it waits
				double p = clamp(1 - left / down, 0, 1), held = clamp((down + hang - left) / hang, 0, 1);
				p = p * p;
				double shake = (Level.maptime & 1 ? 1 : -1) * held * 1.1 * (1 - p), size = 1.15 + 0.5 * held;
				for (int k = p > 0 ? 4 : 0; k >= 0; k--)
				{
					double q = clamp(p - k * 0.16, 0, 1);
					Vector2 at = over + up * 5 * held * (1 - q) + (to - over) * q;
					DrawHopArrow(at.x - 9 + shake, at.y - 9, i + k * 0.5, k == 0 ? 0.35 + 0.6 * held : 0.2, k == 0 ? 1 : 0.5 - 0.1 * k, false, size * (1 + 0.35 * q), size * (1 - 0.25 * q), 1, 0, atan2(-up.y, -up.x));
				}
				// what it draws in
				for (int k = 0; k < 10; k++)
				{
					double g = (now * 0.11 + k * 0.1) % 1., way = k * 137.5 + int(now * 0.11 + k * 0.1) * 71;
					if (p > 0) break;
					Fill(ArcadeColor(k), over.x + cos(way) * 26 * (1 - g), over.y + sin(way) * 22 * (1 - g), 1.6 - g, 1.6 - g);
				}
				continue;
			}
			// out to one side, and in
			Vector2 end = last ? over + up * 2 : to, bend = ((from.x + end.x) / 2 + (i & 1 ? 1 : -1) * (last ? 70 : 58 + 5 * i), (from.y + end.y) / 2 + 18);
			for (int k = 4; k >= 0; k--)
			{
				double p = clamp(1 - (left - down - hang + k * 0.5) / fly, 0, 1);
				p = last ? p * (2 - p) : p * (0.45 + 0.55 * p);
				if (k > 0 && p <= 0) continue;
				Vector2 a = from + (bend - from) * p, b = bend + (end - bend) * p, at = a + (b - a) * p, way = b - a;
				double size = last ? 1 + 0.15 * p : 1 - 0.3 * p;
				DrawHopArrow(at.x - 9, at.y - 9, i + k * 0.5, k == 0 ? 0.7 : 0.2, k == 0 ? 1 : 0.5 - 0.1 * k, false, size * 1.12, size * 0.92, 1, 0, atan2(way.y, way.x));
			}
		}
	}

	// Draco, over all of your screen: out of her mouth, up, and along the blade from the hilt to the point
	Vector2 ladyMouth;
	int ladyMouthTic;
	private void LadyFire(DoomPlayer me, double now, double t, int n, int begins, int over)
	{
		if (t < begins || t > over + 12) return;
		double high = Screen.GetHeight(), u = high / 200., all = max(3, over - begins - 2), much = 0.85 + 0.06 * n;
		// (no bar: then she is somewhere down there)
		Vector2 from = ladyMouthTic >= gametic - 12 ? ladyMouth : (Screen.GetWidth() * 0.06, high * 1.04);
		for (int j = 0; j < int(all * 6.5); j++)
		{
			double born = begins + j / 6.5, life = 9 + 3 * DoomPlayer.Toss(j, 1), age = t - born;
			if (age < 0 || age >= life) continue;
			double along = clamp((born - begins) / (all * 0.72), 0, 1), v = clamp(along + (DoomPlayer.Toss(j, 2) - 0.6) * 0.34, 0, 1);
			Vector2 to;
			bool there;
			[to, there] = DoomPlayer.BladeAt(me, v * n, hopFrac);
			if (!there) to = (Screen.GetWidth() * 0.52, high * 0.5);
			Vector2 go = to - from, bend = from + (go.x * 0.45, go.y * 0.15);
			double p = min(1, age / 4.6), after = max(0, age - 4.6);
			p = p * (1.45 - 0.45 * p);
			Vector2 a = from + (bend - from) * p, b = bend + (to - bend) * p, at = a + (b - a) * p;
			double wide = (2.5 + 6 * p) * u;
			at += ((DoomPlayer.Toss(j, 4) - 0.5) * wide * 2 + after * (DoomPlayer.Toss(j, 6) - 0.4) * 3 * u, (DoomPlayer.Toss(j, 5) - 0.5) * wide * 2 - after * 3.4 * u);
			// (the colours run up the jet)
			DoomPlayer.Lick(j, 0.20 + 0.16 * p + 0.64 * age / life, at, (14 + 20 * p) * (0.7 + 0.6 * DoomPlayer.Toss(j, 8)) * much, int(floor(now * 0.5 - p * 7 + DoomPlayer.Toss(j, 9) * 1.6)));
		}
	}

	// the arrows go down into the gun
	private void DrawWind(DoomPlayer me, double x0, double now, double frac)
	{
		if (me.hopWindSteel) { DrawReforge(me, x0, now, frac); return; }
		int n = me.hopWindOf;
		double t = me.hopWind - 1 + frac;
		for (int i = 0; i < n; i++)
		{
			int at = DoomPlayer.LockAt(n, i);
			bool last = i == n - 1 && n > 2;
			double pull = last ? 8 : 5, fall = last ? 2.4 : 3, x = x0 + i * HOP_STEP, y = HOP_TOP, left = at - t;
			if (left <= 0)
			{
				DrawHopSparks(160, 146, -left, 9 + 2 * i, 0.8, i * 5);		// it locks in
				continue;
			}
			if (left > pull + fall)
			{
				DrawHopArrow(x, y, i, 0.1 + 0.1 * sin(now * 40 + i * 50));
				continue;
			}
			if (left > fall)
			{
				// drawn back, trembling
				double p = 1 - (left - fall) / pull;
				p = 1 - (1 - p) ** 2;
				double shake = last ? (Level.maptime % 2 ? 1 : -1) * p : 0;
				DrawHopArrow(x + shake, y - 3 * p, i, p * 0.6, 1, false, 1 + 0.22 * p, 1 - 0.3 * p);
				continue;
			}
			// down, stretched, with what it was a moment ago behind it
			for (int k = 4; k >= 0; k--)
			{
				double p = clamp(1 - (left + k * 0.45) / fall, 0, 1);
				p = p * p;
				double size = 1 - 0.35 * p;
				if (k > 0 && p <= 0) continue;
				DrawHopArrow(x + (151 - x) * p, y - 3 + 138 * p, i + k * 0.5, k == 0 ? 0.8 : 0.2, k == 0 ? 1 : 0.5 - 0.1 * k, false, size * (1 - 0.1 * p), size * (1 + 0.25 * p), 1, 0, 90 * min(1, p * 2.2));
			}
		}
	}

	// the same number for the same a and b, 0 to 1
	private double Dice(int a, int b)
	{
		double v = sin(a * 743.31 + b * 4481.7) * 43758.5453;
		return v - floor(v);
	}

	// One is calm. With every other one they get more restless: they want to be fired. Six pull at it with one heart.
	// Returns how wild number i is, and moves it.
	private double Restless(int i, int n, double now, out double x, out double y, out double wide, out double tall, out double lit)
	{
		static const double most[] = { 0, 0, 0.12, 0.3, 0.52, 0.76, 1 };
		double wild = most[clamp(n, 0, 6)] * (glean_arcade == 1 ? 1. : 0.45);
		if (wild <= 0) return 0;
		int t = Level.maptime;
		// it trembles, in fits
		if (Dice(t / 10, i + 3) < 0.25 + 0.6 * wild)
		{
			x += (Dice(t, i + 11) - 0.5) * 2.2 * wild;
			y += (Dice(t, i + 23) - 0.5) * 1.8 * wild;
		}
		double pull = 0;
		if (n >= 6)
		{
			// two beats, then a rest
			double b = now % 34;
			pull = b < 7 ? sin(b / 7 * 180) : b < 9 ? 0 : b < 16 ? 0.65 * sin((b - 9) / 7 * 180) : 0;
			lit = max(lit, pull * 0.55);
		}
		// one after the other jumps for the gun, and is held back
		int every = 64 - 7 * n, turn = t / every;
		if (n >= 3 && int(Dice(turn, 41) * n) == i)
		{
			double b = now - turn * every, go = b < 3 ? b / 3 : b < 15 ? cos((b - 3) * 60) * (1 - (b - 3) / 12) : 0;
			pull += go * 1.3;
			if (go > 0.4) lit = max(lit, 0.6 * go);
		}
		pull *= 0.5 + wild * 0.6;
		y += 4.2 * pull;
		x += (160 - 9 - x) * 0.02 * pull;
		tall += 0.12 * pull;
		wide -= 0.09 * pull;
		return wild;
	}

	// a spark that jumps from one to the next, over or under them
	private void DrawHopArc(double ax, double ay, double bx, double by, double bow, int seed, int hue)
	{
		double px = ax, py = ay;
		for (int k = 1; k <= 6; k++)
		{
			double f = k / 6., x = ax + (bx - ax) * f, y = ay + (by - ay) * f + bow * sin(f * 180);
			if (k < 6) { x += (Dice(seed, k) - 0.5) * 2.4; y += (Dice(seed, k + 9) - 0.5) * 3; }
			int steps = max(1, int(max(abs(x - px), abs(y - py)) * 2));
			for (int j = 0; j < steps; j++)
			{
				double qx = px + (x - px) * j / steps, qy = py + (y - py) * j / steps;
				Color c = GleanArcade.Hue(hue);
				Fill(Color(130, c.r, c.g, c.b), qx - 0.5, qy - 0.5, 1.5, 1.5);
				Fill(Color(255, 255, 255, 255), qx, qy, 0.5, 0.5);
			}
			px = x;
			py = y;
		}
	}

	private double hopHereX[6], hopHereY[6];		// where they are right now
	private void DrawHopNerves(double x, int n, double now)
	{
		if (n < 3) return;
		bool loud = glean_arcade == 1;
		int t = Level.maptime;
		// arcs: from three arrows on, soon there is always one somewhere
		for (int i = 0; i + 1 < n; i++) for (int k = 0; k < 2; k++)
		{
			int slot = (t + i * 5 + k * 3) / 3;
			if (Dice(slot, i * 2 + k + 60) > (loud ? 0.05 + 0.075 * (n - 3) : 0.04)) continue;
			double low = k ? 17 : 1;
			DrawHopArc(hopHereX[i] + 4, hopHereY[i] + low, hopHereX[i + 1] + 4, hopHereY[i + 1] + low, k ? 3.5 : -3, slot * 7 + i, i + slot);
		}
		// and sparks that fall out of the sockets, towards the gun
		int many = (n - 2) * (loud ? 4 : 1);
		for (int i = 0; i < many; i++)
		{
			double life = 13 + i % 5 * 2, at = now / life + Dice(i, 7);
			int turn = int(at);
			double f = at - turn;
			int from = int(Dice(turn, i + 80) * n);
			double sx = hopHereX[clamp(from, 0, 5)] + 3 + Dice(turn, i + 90) * 8, sy = HOP_TOP + 17 + 26 * f * f + 3 * f;
			sx += ((Dice(turn, i + 100) - 0.5) * 14 + (160 - sx) * 0.12) * f;
			Color c = f < 0.2 ? Color(255, 255, 255, 255) : ArcadeColor(from + i);
			double size = i % 3 ? 0.7 : 1.1;
			Fill(Color(int(255 * (1 - f * f)), c.r, c.g, c.b), sx, sy, size, size * (1 + f));
		}
	}

	const HOP_FALL = 4.;		// tics it slides
	const HOP_LAND = 9.;		// and until it sits in the row

	// how a new arrow comes in: to the right, down, to the left or up, in degrees
	private double HopFacing(int when, int i)
	{
		int which = (int(Dice(when, 40) * 4) + i) & 3;	// two at once never the same
		return which == 3 ? -90 : which * 90;
	}

	private void DrawHopArrows(double frac)
	{
		hopFrac = frac;
		double now = Level.maptime + frac;
		let me = DoomPlayer(CPlayer.mo);
		if (!me) return;
		if (hopShown > 0)
		{
			BeginStatusBar(true);
			double age = now - me.hopTic;
			if (age < 0) age = 99;
			bool full = hopShown == HOP_MOST;
			int filled = min(me.hopChain, hopShown);
			// the rhythm is gone: they tremble, harder and harder, before the first one goes
			bool loose = me.hopGrace > 0 && me.ChainLoose() || me.StillShakes();
			double x = 160 - hopShown * HOP_STEP / 2. + clamp(1 - (now - me.hopGrewTic) / 5, 0, 1) * (full ? 0 : HOP_STEP / 2);
			bool fading = me.hopFadeOf > 0 && !(me.hopUlt > 0 && me.hopChain >= me.hopHeld);
			if (fading)
			{
				full = false;
				x = 160 - me.hopFadeFrom * HOP_STEP / 2.;		// the others stay where they are
			}
			if (full && me.hopPopTic > 0 && now >= me.hopPopTic + HOP_LAND && now - me.hopPopTic - HOP_LAND < 16)
			{
				DrawHopSparks(160 + 2.5 * HOP_STEP + 7, 13, now - me.hopPopTic - HOP_LAND, 26, 1.3);
				DrawHopSparks(160, 13, now - me.hopPopTic - HOP_LAND - 2, 30, 2.4, 3);
			}
			// all six snap together
			double close = full ? clamp((now - me.hopPopTic - HOP_LAND) / 4, 0, 1) : 0;
			if (full && me.hopPopTic <= 0) close = 1;
			int going = me.hopWind > 0 ? me.hopWindOf : 0;
			double nudge = 0;
			for (int i = 0; i < hopShown; i++)
			{
				bool last = i == (fading ? hopShown : filled) - 1;
				if (now - me.hopNoTic < 10 && me.hopNoTic > 0) nudge = (Level.maptime & 1 ? 1.5 : -1.5) * (1 - (now - me.hopNoTic) / 10);
				double ax = nudge + x + i * HOP_STEP - (i - 2.5) * close, y = HOP_TOP, hue = i, lit = 0, here = 1, wide = 1, tall = 1, turn = 0;
				ax += hopWas[i] + (hopAt[i] - hopWas[i]) * frac;
				y += hopLiftWas[i] + (hopLift[i] - hopLiftWas[i]) * frac;
				if (i < going)
				{
					DrawHopArrow(ax, y, i, 0, 1, true);		// the empty tube
					continue;
				}
				if (loose && (Level.maptime / (me.hopGrace < 26 ? 1 : 2) + i) % 2) y += 1;
				if (loose && me.hopGrace < 26 && random[ArcadeUi](0, 9) == 0) lit = -0.6;
				// each breathes by itself
				if (!full && i < filled) lit += 0.09 + 0.09 * sin(now * 7 + i * 70);
				int newest = i - (filled - max(me.hopCame, 1));		// two at once: one after the other
				if (newest >= 0 && i < filled && !fading && age < 26)
				{
					double t = age - 2 * newest;
					bool came = me.hopCame > 0 && me.hopUlt <= 0;
					if (!came) t = age + HOP_LAND;		// nothing new: the blow alone
					if (t < 0) continue;
					double from = came ? HopFacing(me.hopTic, i) : 0;
					if (t < HOP_FALL)
					{
						// it slides in from the top, whichever way it happens to point
						t /= HOP_FALL;
						for (int k = 2; k > 0; k--)
						{
							double was = max(0, t - k * 0.14);
							DrawHopArrow(ax + 7, y - 46 + 43 * was * (2 - was), i, 0.2, 0.34 - 0.12 * k, false, 1, 1, 1, 0, from);
						}
						ax += 7;
						y -= 46 - 43 * t * (2 - t);
						turn = from;
					}
					else if (t < HOP_LAND)
					{
						// the row has it: it trembles, and is torn round and in
						t = (t - HOP_FALL) / (HOP_LAND - HOP_FALL);
						double k = t * t * t;
						ax += 7 * (1 - k) + (Level.maptime & 1 ? 0.8 : -0.8) * (1 - t);
						y -= 3 * (1 - k);
						turn = from * (1 - k * (1.3 - 0.3 * k));
						lit = 0.35 + 0.5 * t;
						if (i > 0) for (int k = 0; k < 2; k++) DrawHopArc(ax - 5, y + (k ? 14 : 4), ax + 7, y + (k ? 13 : 5), k ? 3 : -3, Level.maptime * 7 + k * 3 + i, i + k);
					}
					else
					{
						// a clack, and it swings a little too far
						t -= HOP_LAND;
						double ring = exp(-t * 0.42) * cos(t * 60);
						if (came) turn = (from > 0 ? -15 : 15) * exp(-t * 0.5) * cos(t * 58);
						tall = 1 - 0.16 * ring;
						wide = 1 + 0.18 * ring;
						ax -= came ? 1.5 * ring : 0;
						y += came ? 0 : 3 * ring;
						if (came) DrawHopSparks(ax + 1, HOP_TOP + 9, t + 2, 12, 0.6, i * 4);
						else DrawHopSparks(ax + 9, HOP_TOP + 17, t + 2, 10, 0.55, i * 4);
					}
				}
				if (fading && last)
				{
					// a dying tube: it goes out, comes back, goes out
					double t = clamp(1 - (me.hopFade - (me.ChainLoose() ? frac : 0)) / me.hopFadeOf, 0, 1);
					bool off = (Level.maptime * 7 + Level.maptime * Level.maptime * 3) % 17 < 3 + 11 * t;
					lit = off ? -0.45 - 0.45 * t : 0.25 * (1 - t);
					y += 2 * t * t + (me.ChainLoose() && (Level.maptime & 1) ? 1 : 0);
				}
				if (full)
				{
					// the colours run through all of them, and a light with them
					hue = i - now * 0.16;
					double wave = (now * 0.3 - i) % HOP_MOST;
					if (wave < 0) wave += HOP_MOST;
					lit = max(lit, max(0, 1 - wave / 1.4) * 0.75);
					if (wave < 0.8) y -= 1;
				}
				// every hop flashes the whole row
				if (!fading && age >= HOP_LAND && age < HOP_LAND + 6) lit = max(lit, 1 - (last ? 0 : abs(i - filled + 1) * 0.15) - (age - HOP_LAND) * 0.2);
				if (me.hopUlt > 0 && i < filled)
				{
					// it burns faster and faster: it starts to shake
					double hot = me.UltBurn() - 1.4;
					if (hot > 0) y += sin(now * 97 + i * 130) * min(hot * 0.8, 1.8);
					// a kill fills it up
					double fed = now - me.hopFeedTic;
					if (me.hopFeedTic > 0 && fed >= 0 && fed < 8) lit = max(lit, 0.9 - 0.12 * fed);
				}
				if (me.hopUlt > 0 && i == filled - 1)
				{
					// this one burns down right now
					double left = ((me.hopUlt - 1) % DoomPlayer.ULT_ARROW + 1 - frac) / DoomPlayer.ULT_ARROW;
					DrawHopArrow(ax, y, hue, max(lit, Level.maptime % 4 < 2 ? 0.35 : 0.1), here, false, wide, tall, left, 0, turn);
					double at = y + 18 * (1 - left);
					for (int k = 0; k < 3; k++) Fill(ArcadeColor(i + k), int(ax + 4 + (Level.maptime * 5 + k * 4) % 11), int(at - (Level.maptime * 2 + k * 3) % 6), 1, 1);
				}
				else
				{
					double wild = 0;
					if (i < filled && !fading && !loose && me.hopUlt <= 0) wild = Restless(i, filled, now, ax, y, wide, tall, lit);
					if (i < 6)
					{
						hopHereX[i] = ax;
						hopHereY[i] = y;
					}
					DrawHopArrow(ax, y, hue, lit, here, i >= filled, wide, tall, 1, wild, turn);
				}
			}
			if (going > 0) DrawWind(me, x, now, frac);
			else if (!fading && !loose && me.hopUlt <= 0) DrawHopNerves(x, me.hopCame > 0 && age < HOP_LAND + 2 * me.hopCame ? filled - me.hopCame : filled, now);
			double fed = now - me.hopFeedTic;
			if (me.hopUlt > 0 && me.hopFeedTic > 0 && fed >= 0 && fed < 9 && filled > 0)
			{
				// what is left of the enemy flies into the last arrow
				double tx = x + (filled - 1) * HOP_STEP + 7, ty = HOP_TOP + 9;
				for (int k = 0; k < 9; k++)
				{
					double p = clamp((fed - k * 0.35) / 6, 0, 1), side = sin(k * 137) * 46;
					if (p <= 0 || p >= 1) continue;
					p = p * p;
					Fill(ArcadeColor(k), 160 + side + (tx - 160 - side) * p, 92 + (ty - 92) * p, k % 3 ? 1 : 2, k % 3 ? 1 : 2);
				}
			}
			double leak = now - me.hopAltTic;
			if (me.hopAltTic > 0 && leak >= 0 && leak < 14)
			{
				double fx = x + me.hopAltOf * HOP_STEP;
				if (leak < 3) for (int k = 3; k >= 0; k--)
				{
					double p = clamp((leak - k * 0.4) / 3, 0, 1);
					p = p * p;
					DrawHopArrow(fx + (151 - fx) * p, HOP_TOP + 134 * p, me.hopAltOf, k == 0 ? 0.6 : 0.1, k == 0 ? 1 : 0.4 - 0.1 * k, false, 0.8 - 0.3 * p, 0.8 - 0.1 * p, 1, 0, 90 * min(1, p * 2.2));
				}
				else DrawHopSparks(160, 146, leak - 3, 7, 0.5, me.hopAltOf);
			}
		}
		if (hopShown < 1 && me.hopNoTic > 0 && now - me.hopNoTic < 14)
		{
			// nothing to spend: an empty tube says so
			BeginStatusBar(true);
			DrawHopArrow(151 + (Level.maptime & 1 ? 1.5 : -1.5), HOP_TOP, 0, 0, 1 - (now - me.hopNoTic) / 14, true);
		}
		if ((me.hopScene == DoomPlayer.SCENE_Second || me.hopScene == DoomPlayer.SCENE_Still && me.hopGift >= 0) && hopShown < 1)
		{
			// the places for them, burnt in one by one, and then you have to fill them
			BeginStatusBar(true);
			for (int i = 0; i < HOP_MOST; i++)
			{
				double clock = me.GiftClock() + DoomPlayer.GIFT_AT + frac, since = clock - DoomPlayer.GiftBurn(i), seen = clamp((clock < DoomPlayer.GIFT_AT ? 0 : DoomPlayer.GiftBurn(5) + 260 - clock) / 40., 0, 1);
				if (since < 0 || seen <= 0) continue;
				double x = 160 - 3 * HOP_STEP + i * HOP_STEP - (i - 2.5), hot = clamp(1 - since / 16, 0, 1), shake = since < 4 ? 2.5 - since * 0.6 : 0;
				DrawHopArrow(x, HOP_TOP, i, 0, seen, true, 1 + 0.25 * hot * hot, 1 + 0.25 * hot * hot);
				if (hot > 0) DrawHopArrow(x, HOP_TOP + shake, i, hot, hot, false, 1 + 0.25 * hot * hot, 1 + 0.25 * hot * hot);
				if (since < 16) DrawHopSparks(x + 9, HOP_TOP + 9, since, 11, 0.6, i * 3);
			}
		}
		double gone = now - me.hopFallTic;
		if (me.hopFallTic > 0 && gone >= 0 && gone < 14)
		{
			// this one just went out for good: it tips over and breaks
			BeginStatusBar(true);
			double x = 160 - me.hopFadeFrom * HOP_STEP / 2. + me.hopFallAt * HOP_STEP;
			DrawHopArrow(x + gone * 0.7, HOP_TOP + 2 - 0.8 * gone + gone * gone * 0.36, me.hopFallAt, gone < 1.5 ? 1 : -0.5, 1 - max(0, gone - 6) / 8, false, 1, 1, 1, 0, gone * gone * 1.6);
			DrawHopRubble(x + 5, gone, 9, me.hopFallAt);
		}
		gone = now - me.hopDropTic;
		if (me.hopDropTic > 0 && gone >= 0 && gone < 20)
		{
			// all of them burst at once
			BeginStatusBar(true);
			for (int i = 0; i < me.hopDropOf; i++)
			{
				double side = i - (me.hopDropOf - 1) * 0.5, x = 160 + side * HOP_STEP - HOP_STEP / 2.;
				DrawHopArrow(x + side * gone * 0.75, HOP_TOP - (1.4 + (i * 5) % 3 * 0.4) * gone + 0.2 * gone * gone, i, gone < 2.5 ? 1 : -0.3, 1 - max(0, gone - 6) / 14, false, 1, 1, 1, 0, gone * (9 + i * 3) * (i % 2 ? 1 : -1));
				DrawHopRubble(x + 5, gone, 10, i * 3);
			}
		}
	}

	// --- the bar of the arcade, as long as the world is one
	private double ArcadeShown(double frac)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || mo.hopArcadeTic <= 0 || mo.InHall() && mo.hopScene != DoomPlayer.SCENE_Back && mo.hopScene != DoomPlayer.SCENE_Still || mo.hopScene == DoomPlayer.SCENE_Rewind) return 0;		// it is stone until the power is yours
		double t = (Level.maptime + frac - mo.hopArcadeTic) / 18;
		return clamp(mo.hopArcade ? t : 1 - t, 0, 1);
	}

	// a number, or what it has been taken apart into: the machine speaks with it
	private String Taken(String n, int seed = 0)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || !mo.SayTakes()) return n;
		String s = "";
		for (int i = 0; i < int(n.Length()); i++) s = s..(n.ByteAt(i) == 32 ? " " : (Level.maptime / 3 + i * 5 + seed) * 7919 % 13 < 6 ? "1" : "0");
		return s;
	}

	private void ArcadeText(String text, double x, double y, int color, int flags = 0, double size = 1, double seen = 1)
	{
		DrawString(mArcadeFont, text, (x, y), flags, color, seen, scale: (size, size));
	}

	double hopJolt;

	// the whole bar takes the blow with you
	private double ArcadeJolt(double frac)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || mo.hopSpentTic <= 0) return 0;
		double t = Level.maptime + frac - mo.hopSpentTic;
		return t < 0 || t > 12 ? 0 : (1.5 + 0.8 * mo.hopSpent) * exp(-t * 0.3) * cos(t * 75);
	}

	private void ArcadePic(TextureID tex, double x, double y, int style, double cover, bool offsets = false)
	{
		if (!tex.IsValid()) return;
		if (offsets)
		{
			Vector2 o = TexMan.GetScaledOffset(tex);
			x -= o.x;
			y -= o.y;
		}
		y += hopJolt;
		double w = 1, h = 1;
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		DoomPlayer.DrawArcade(tex, x, y, w, h, style, cover, Level.maptime + hopFrac);
	}

	// how far a place on the bar has turned, 0 to 1 (DrawArcade has the same sum)
	private double ArcadeAt(double side, double cover)
	{
		return clamp((cover - 0.05 - side / 98 - 0.05) / 0.12, 0, 1);
	}

	private void ArcadeEndless(double x, double y, double cover, double size = 1)
	{
		double w = size, h = size;
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		DoomPlayer.DrawEndless(x, y, w, h, cover, Level.maptime + hopFrac);
	}

	// a number in Doom's big digits. right: where it ends
	private void ArcadeNumber(int number, double right, double y, double cover)
	{
		String text = String.Format("%d", number);
		for (uint i = 0; i < text.Length(); i++)
		{
			let tex = TexMan.CheckForTexture("STTNUM" .. text.Mid(i, 1), TexMan.Type_Any);
			Vector2 size = TexMan.GetScaledSize(tex);
			ArcadePic(tex, right - 14 * (text.Length() - i) + (14 - size.x) * 0.5, y, 0, cover);
		}
	}

	// health and armor as a stack of lit blocks, where the tubes were
	private void ArcadeMeter(double x, int amount, int hue, double cover)
	{
		Fill(Color(int(255 * cover), 12, 6, 34), x - 1, 170, 19, 30);
		double blocks = min(amount, 100) / 10., more = clamp(amount - 100, 0, 100) / 10.;
		bool low = amount <= 25 && Level.maptime % 10 < 5;
		for (int i = 0; i < 10; i++)
		{
			double y = 197.1 - 2.9 * i, full = clamp(blocks - i, 0, 1);
			if (cover < 1 && (i * 7 % 10) / 10. > cover) continue;
			Fill(Color(255, 34, 22, 74), x, y, 17, 2.3);
			if (full <= 0) continue;
			bool over = more > i;
			// a gleam climbs up through them
			double gleam = 1 - min(abs((Level.maptime + hopFrac) * 0.35 % 16 - i), 1.6) / 1.6;
			Color c = over ? GleanArcade.Hue((i + Level.maptime / 4) % 6) : low ? Color(255, 255, 255) : GleanArcade.Hue(hue);
			c = Color(255, int(c.r + (255 - c.r) * gleam * 0.7), int(c.g + (255 - c.g) * gleam * 0.7), int(c.b + (255 - c.b) * gleam * 0.7));
			Fill(c, x, y, 17 * full, 2.3);
			Fill(Color(150, 255, 255, 255), x, y, 17 * full, 0.8);
		}
	}

	// In the arcade the demon is a dragon. It is where the stone was, and so is everything that it holds
	private TextureID ArcadeArt(String name)
	{
		return TexMan.CheckForTexture("graphics/glean/" .. name .. ".png", TexMan.Type_Any);
	}

	// a little screen: lines across it, and a band of light that rolls down
	private void ArcadeGlass(double x, double y, double w, double h, double cover)
	{
		if (cover <= 0) return;
		for (double at = 0; at < h; at += 2) Fill(Color(int(70 * cover), 8, 0, 30), x, y + at, w, 0.8);
		double roll = (Level.maptime + hopFrac) * 0.55 % (h + 40) - 5;
		for (int i = 0; i < 3; i++)
		{
			double top = max(roll + i, 0), end = min(roll + 6 - i, h);
			if (end > top) Fill(Color(int(20 * cover), 200, 230, 255), x, y + top, w, end - top);
		}
	}

	// a key: it hops in its turn, a gleam runs over it, and its socket glows
	private void ArcadeKey(double x, double y, int i, bool card, bool skull)
	{
		if (!card && !skull) return;
		static const int glow[] = { 0x2C78FF, 0xFFD618, 0xFF2C3E };
		int t = Level.maptime + i * 11, turn = t % 45;
		Color c = glow[i];
		Fill(Color(int(70 + 50 * sin(t * 8)), c.r, c.g, c.b), x, y, 11, 7);
		ArcadePic(ArcadeArt(String.Format("GLNK%s%d%d", skull && (!card || Level.maptime / 40 % 2) ? "S" : "C", i, turn < 12 ? turn / 2 : 0)), x + 1, y - (turn >= 2 && turn < 7 ? 1 : 0), 4, 1);
	}

	private void ArcadeCarvedBar(double left, double right, int grip, double cover)
	{
		let mo = DoomPlayer(CPlayer.mo);
		double fed = mo && mo.hopComboTic > 0 ? Level.maptime - mo.hopComboTic : 999;
		if (mo && mo.hopFeastTic > 0) fed = min(fed, Level.maptime - mo.hopFeastTic);
		double face = ArcadeAt(8, cover), count = ArcadeAt(8, cover), table = ArcadeAt(56, cover);
		double hp = ArcadeAt(35, cover), ap = ArcadeAt(58, cover);

		// screens, each with what it had before in the same place
		Fill(Color(int(255 * face), 34, 14, 84), left + 21, 171, 37, 29);
		ArcadePic(GetMugShot(5), left + 23, 170, 2, cover, true);
		ArcadeGlass(left + 21, 171, 37, 29, face);
		Fill(Color(int(255 * hp), 20, 9, 50), left + 64, 171, 20, 29);
		Fill(Color(int(255 * ap), 20, 9, 50), left + 87, 171, 20, 29);
		ArcadeMeter(left + 66, CPlayer.health, 0, hp);
		ArcadeMeter(left + 89, GetArmorAmount(), 4, ap);

		Fill(Color(int(255 * count), 20, 9, 50), right - 109, 170, 45, 30);
		ArcadeGlass(right - 109, 171, 45, 29, count);
		Fill(Color(int(255 * table), 20, 9, 50), right - 59, 170, 57, 30);
		static const class<Ammo> rows[] = { "Clip", "Shell", "RocketAmmo" };
		static const String icon[] = { "GLNIBUL", "GLNISHE", "GLNIROC", "GLNICEL" };
		Inventory current = GetCurrentAmmo();
		if (table > 0.5) for (int i = 0; i < 4; i++)
		{
			class<Ammo> type = i < 3 ? rows[i] : cells;
			double y = 173 + 7 * i;
			bool now = current is type;
			if (now)
			{
				Color c = GleanArcade.Hue(Level.maptime / 5 % GleanArcade.Power());
				Fill(Color(255, c.r * 2 / 5, c.g * 2 / 5, c.b * 2 / 5), right - 59, y - 1, 57, 7);
			}
			int amount, most;
			[amount, most] = GetAmount(type);
			ArcadePic(ArcadeArt(i == 3 && cells != "Cell" ? "GLNIFUE" : icon[i]), right - 54, y, 4, 1);
			DrawString(mIndexFont, FormatNumber(amount, 3), (right - 23, y), DI_TEXT_ALIGN_RIGHT, now ? Font.CR_WHITE : amount > 0 ? Font.CR_CYAN : Font.CR_DARKGRAY);
			DrawString(mIndexFont, "/", (right - 21, y), 0, Font.CR_DARKGRAY);
			DrawString(mIndexFont, FormatNumber(most, 3), (right - 3, y), DI_TEXT_ALIGN_RIGHT, now ? Font.CR_WHITE : Font.CR_GRAY);
		}
		ArcadeGlass(right - 59, 170, 57, 30, table * 0.7);

		// its horns burn in all colours, higher with every arrow that went into this
		bool lady = Lady(mo);
		int size = clamp((mo ? mo.hopPower + 1 : 6) / 2, 1, 3) - 1;
		if (fed < 12) size = 2;
		if (lady) LadyArcade(mo, left, right, cover);
		else for (int i = 0; i < 2; i++) ArcadePic(ArcadeArt(String.Format("GLNF%d%d", size, (Level.maptime / 3 + i * 2) % 4)), left + 4 + 54 * i, 132 + grip * 4 / 5, 4, cover);

		// it blinks, its eyes flash at every kill, and jaws and claws close as you get weaker
		if (!lady) ArcadePic(ArcadeArt(String.Format("GLND%s%d", fed < 9 ? "C" : Level.maptime % 97 < 4 ? "B" : "A", grip)), left, 150, 4, cover);
		if (!lady) ArcadePic(ArcadeArt(String.Format("GLND%s%d", Level.maptime % 61 < 5 ? "Y" : "X", grip)), right - 128, 150, 4, cover);
		if (mo && mo.hopUlt > 0 && CPlayer.ReadyWeapon == mo.hopUltGun) ArcadeEndless(right - 106.5, 175.5, cover);
		else if (current) ArcadeNumber(current.Amount, right - 86.5 + 7 * String.Format("%d", current.Amount).Length(), 178, cover);

		// the keys again, in their sockets
		static const int order[] = { 2, 3, 1 };
		if (ArcadeAt(34, cover) > 0.5) for (int i = 0; i < 3; i++)
		{
			bool card = CPlayer.mo.CheckKeys(order[i], false, true), skull = CPlayer.mo.CheckKeys(order[i] + 3, false, true);
			ArcadeKey(left + 4, 171 + 10 * i, i, card, skull);
		}
		if (cover >= 1 && !lady)
		{
			// what it breathes out is of the same stuff
			for (int i = 0; i < (fed < 14 ? 12 : 4); i++)
			{
				double life = fed < 14 ? 14 : 46, t = (Level.maptime + hopFrac + i * 23) % life;
				int side = i % 2 ? 1 : -1;
				double x = left + 39.5 + side * (5 + t * (fed < 14 ? 1.1 : 0.16) + sin(t * 20 + i * 90) * 1.2), y = 166 - t * (fed < 14 ? 1.7 : 0.5);
				int size = t < life * 0.5 ? 2 : 1;
				Color c = GleanArcade.Hue((i + Level.maptime / 9) % GleanArcade.Power());
				Fill(Color(int(255 * (1 - t / life)), c.r, c.g, c.b), x, y, size, size);
			}
		}
	}

	// Doom's own bar, too
	private void ArcadeMainBar(double cover)
	{
		ArcadePic(TexMan.CheckForTexture("STBAR", TexMan.Type_Any), 0, 168, 1, cover);
		bool arms = !deathmatch && !teamplay;
		if (arms) ArcadePic(TexMan.CheckForTexture("STARMS", TexMan.Type_Any), 104, 168, 1, cover);
		let mo = DoomPlayer(CPlayer.mo);
		Inventory a1 = GetCurrentAmmo();
		if (mo && mo.hopUlt > 0 && CPlayer.ReadyWeapon == mo.hopUltGun) ArcadeEndless(3, 170, cover);
		else if (a1) ArcadeNumber(a1.Amount, 44, 171, cover);
		ArcadeNumber(CPlayer.health, 90, 171, cover);
		ArcadeNumber(GetArmorAmount(), 221, 171, cover);
		ArcadePic(GetMugShot(5), 143, 168, 2, cover, true);
		// the small numbers are back once it is past them
		if (arms && cover > 0.3) for (int i = 2; i < 8; i++)
		{
			bool has = CPlayer.HasWeaponsInSlot(i);
			let tex = TexMan.CheckForTexture(String.Format("%s%d", has ? "STYSNUM" : "STGNUM", i), TexMan.Type_Any);
			if (has) ArcadePic(tex, 111 + 12 * ((i - 2) % 3), 172 + 10 * ((i - 2) / 3), 3, cover);
			else DrawTexture(tex, (111 + 12 * ((i - 2) % 3), 172 + 10 * ((i - 2) / 3)), DI_ITEM_OFFSETS);
		}
		static const int order[] = { 2, 3, 1 };
		if (cover > 0.55) for (int i = 0; i < 3; i++) ArcadeKey(238, 171 + 10 * i, i, CPlayer.mo.CheckKeys(order[i], false, true), CPlayer.mo.CheckKeys(order[i] + 3, false, true));
		static const class<Ammo> rows[] = { "Clip", "Shell", "RocketAmmo" };
		if (cover > 0.7) for (int i = 0; i < 4; i++)
		{
			class<Ammo> type = i < 3 ? rows[i] : cells;
			int amount, most;
			[amount, most] = GetAmount(type);
			DrawString(mIndexFont, FormatNumber(amount, 3), (288, 173 + 6 * i), DI_TEXT_ALIGN_RIGHT, a1 is type ? Font.CR_WHITE : amount > 0 ? Font.CR_CYAN : Font.CR_DARKGRAY);
			DrawString(mIndexFont, FormatNumber(most, 3), (314, 173 + 6 * i), DI_TEXT_ALIGN_RIGHT, a1 is type ? Font.CR_WHITE : Font.CR_GRAY);
		}
	}

	// what you pick up in there is said in its own letters
	Array<String> hopSaid;
	Array<int> hopSaidTic;
	override bool ProcessNotify(EPrintLevel level_, String outline)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (gamestate != GS_LEVEL || !mo || !mo.hopArcade || !mArcadeFont || multiplayer || outline.Length() < 2 || level_ > PRINT_HIGH) return false;
		String text = outline.MakeUpper();
		text.Replace("\n", "");
		text.Replace("PICKED UP ", "");
		hopSaid.Push(text);
		hopSaidTic.Push(Level.maptime);
		if (hopSaid.Size() > 4)
		{
			hopSaid.Delete(0);
			hopSaidTic.Delete(0);
		}
		return true;
	}

	private void DrawArcadeSaid(double frac, double left)
	{
		for (int i = hopSaid.Size() - 1; i >= 0; i--)
		{
			double t = Level.maptime + frac - hopSaidTic[i];
			if (t < 0 || t > 90)
			{
				hopSaid.Delete(i);
				hopSaidTic.Delete(i);
				continue;
			}
			// in from the side, a white blink, out again
			double x = t < 5 ? -90 * (1 - t / 5) ** 2 : 0;
			static const int cr[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
			ArcadeText(hopSaid[i], left + 4 + x, 4 + 10 * i, t < 8 ? Font.CR_WHITE : cr[(hopSaidTic[i] / 3 + i) % 6], 0, 1, t > 78 ? (90 - t) / 12 : 1);
		}
	}

	// score, combo, and what kind of blow that was
	// A secret in the middle of an ult. Its coin comes up in a wheel of light, and a string of others goes down to the dragon
	private void DrawJackpot(DoomPlayer mo, double now)
	{
		double t = now - mo.hopJackTic;
		if (mo.hopJackTic <= 0 || t < 0 || t > DoomPlayer.JACK_LONG) return;
		GleanPage p;
		double kx = 1, ky = 1;
		[p.ox, p.oy, kx, ky] = StatusbarToRealCoords(0, 0, 1, 1);
		p.ox += 160 * (kx - ky);		// square pixels, and the middle stays the middle
		p.k = ky;
		p.time = now;
		p.wide = 320;
		double edge = p.ox / p.k, seen = clamp((DoomPlayer.JACK_LONG - t) / 14, 0, 1), up = t < 5 ? t / 5 * 1.3 : t < 9 ? 1.3 - 0.3 * (t - 5) / 4 : 1, cy = 60 - 5 * (1 - up);
		if (t < 2) Screen.Dim(0xffffff, 0.35 * (1 - t / 2), 0, 0, Screen.GetWidth(), Screen.GetHeight());
		DoomPlayer.DrawRays(p.ox + 160 * p.k, p.oy + cy * p.k, p.k, min(74, t * 9), now, seen * (0.8 + 0.2 * sin(now * 20)));
		if (seen >= 1 || int(now) % 2)
		{
			int f = int(t < 30 ? t / 1.5 : t / 3) % 8;
			p.Lit(String.Format("GNOA%s0", String.Format("%c", 65 + f)), 160 - 17 * up * 1.25, cy - 17 * up * 1.25, up * 1.25);
			p.Big("SECRET!", 160 - GleanPage.BigWidth("SECRET!") / 2, 70, 1, (t - 4) / 2.2, 1.2);
			int worth = int(DoomPlayer.JACK_WORTH * clamp((t - 20) / 26, 0, 1)) / 50 * 50;
			if (t > 20) p.Small(String.Format("+%d", worth), 160, 96, t < 46 ? Font.CR_WHITE : int(now / 3) % 2 ? Font.CR_YELLOW : Font.CR_WHITE, t > 46 && t < 50 ? 2.1 : 1.7, seen, 1);
			if (t > 50) p.Small(mo.hopUlt > 0 ? "EXTRA TIME" : "JACKPOT", 160, 112, Font.CR_CYAN, 1, seen, 1);
		}
		// in at its mouth
		for (int i = 0; i < DoomPlayer.JACK_COINS; i++)
		{
			double fly = 17, f = 1 - (DoomPlayer.CoinAt(i) - t) / fly;
			if (f <= 0 || f >= 1) continue;
			double e = f * f * (3 - 2 * f), bow = 46 + 22 * Dice(i, 5), x = 160 + (-edge + 39 - 160) * e, y = cy + (184 - cy) * f * f - bow * sin(f * 180) * 0.8;
			for (int g = 2; g > 0; g--) Fill(Color(90 - 30 * g, 255, 210, 80), x - 1 + g * 3.2 * (1 - f) + 1, y - 1 - g * 2.4 * (f - 0.35), 2, 2);
			p.Lit(String.Format("GNOB%s0", String.Format("%c", 65 + (int(now * 0.8) + i * 3) % 8)), x - 6, y - 6);
		}
	}

	private void DrawParry(DoomPlayer mo, double t)
	{
		GleanPage p;
		double kx = 1, ky = 1;
		[p.ox, p.oy, kx, ky] = StatusbarToRealCoords(0, 0, 1, 1);
		p.ox += 160 * (kx - ky);		// square pixels, and the middle stays the middle
		p.k = ky;
		p.time = Level.maptime;
		p.wide = 320;
		double cx = 160 - clamp(Actor.deltaangle(mo.angle, mo.hopParryFrom), -50, 50) * 2.2, cy = 88;
		if (t < 3) Screen.Dim(0xffffff, 0.5 * (1 - t / 3), 0, 0, Screen.GetWidth(), Screen.GetHeight());
		if (t < 12)
		{
			// two blades of light, crossed
			double grow = min(t / 2.5, 1), gone = clamp((t - 5) / 7, 0, 1);
			for (int b = 0; b < 2; b++) for (int i = -22; i <= 22; i++)
			{
				double f = abs(i) / 22., wide = (1 - f) * 7 * (1 - gone);
				if (f > grow || wide < 0.6) continue;
				double x = cx + i * 4.4, y = cy + (b ? 1 : -1) * i * 2.5;
				Color c = f < 0.35 ? Color(255, 255, 255, 255) : GleanArcade.Hue(int(f * 6 + t * 0.7 + b * 3));
				p.Box(int(x - 2.2), int(y - wide / 2), 4.6, max(1, int(wide)), c);
			}
			DoomPlayer.DrawRays(p.ox + cx * p.k, p.oy + cy * p.k, p.k, 20 + 60 * grow, Level.maptime, 0.8 * (1 - gone));
		}
		double pop = t < 4 ? 2.6 - 0.35 * t : 1.2, seen = t > 20 ? (26 - t) / 6 : 1, drop = t > 20 ? (t - 20) ** 2 * 0.4 : 0;
		p.Big("PARRY!", 160 - GleanPage.BigWidth("PARRY!", pop) / 2, 24 + drop - 10 * (pop - 1.2), pop, 99, t < 8 ? 2 : 0.6);
		if (t > 5) p.Small(mo.hopParryOf <= 3 ? "+1 ARROW" : "EXTRA TIME", 160, 55 + drop, int(t / 2) % 2 ? Font.CR_WHITE : Font.CR_CYAN, 1.2, seen, 1);
	}

	private void DrawArcadeCalls(double frac)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || !glean_arcade_world) return;
		static const int cr2[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
		double now = Level.maptime + frac, t = now - mo.hopSpentTic;
		BeginStatusBar(true);
		if (hopSaid.Size() > 0)
		{
			double rx, ry, unit, uh;
			[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
			DrawArcadeSaid(frac, -rx * 320 / unit);
		}
		DrawJackpot(mo, now);
		// the ball: how many it has had, and that it came home
		double pin = now - mo.hopPinTic, back = now - mo.hopPinBackTic;
		if (mo.hopPinBackTic > 0 && back >= 0 && back < 40)
			ArcadeText("EXTRA BALL!", 160, 40 + (back > 32 ? (back - 32) ** 2 * 0.3 : 0), int(back / 2) % 2 ? Font.CR_WHITE : cr2[int(back / 3) % 6], DI_TEXT_ALIGN_CENTER, back < 4 ? 2.4 - 0.25 * back : 1.4, back > 32 ? (40 - back) / 8 : 1);
		else if (mo.hopPinTic > 0 && pin >= 0 && pin < 28 && mo.hopPinHits > 1)
			ArcadeText(String.Format("%d HITS", mo.hopPinHits), 160, 40, cr2[mo.hopPinHits % 6], DI_TEXT_ALIGN_CENTER, pin < 4 ? 1.7 - 0.12 * pin : 1.2, pin > 20 ? (28 - pin) / 8 : 1);
		// steel on steel: a cross of light where it hit, and the word for it
		double hit = now - mo.hopParryTic;
		if (mo.hopParryTic > 0 && hit >= 0 && hit < 26) DrawParry(mo, hit);
		else if (mo.hopSpentTic > 0 && t >= 0 && t < 24)
		{
			// slams in from close, stands, falls away
			double big = 1 + 0.07 * clamp(mo.hopSpent, 1, 6), size = t < 3 ? big * (1.9 - t * 0.3) : big, y = 26 + (t > 17 ? (t - 17) ** 2 * 0.5 : 0) + (t >= 3 && t < 6 ? (Level.maptime & 1) * 2 : 0);
			static const String say[] = { "POP!", "DOUBLE!", "TRIPLE!", "SUPER!", "MEGA!", "ULTRA!" };
			static const int cr[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
			int n = clamp(mo.hopSpent, 1, 6);
			ArcadeText(say[n - 1], 160, y, cr[(Level.maptime / 2 + n) % 6], DI_TEXT_ALIGN_CENTER, size, t > 19 ? (24 - t) / 5 : 1);
		}
		// it is over: what it was worth, counted up
		double over = now - mo.hopTallyTic;
		if (mo.hopTallyTic > 0 && over >= 0 && over < 80)
		{
			double go = min(over / 22, 1), seen = over > 66 ? (80 - over) / 14 : 1, drop = over < 4 ? 1.6 - over * 0.15 : 1;
			ArcadeText(String.Format("%06d", int(mo.hopTally * go)), 160, 26, go < 1 ? Font.CR_WHITE : cr2[Level.maptime / 3 % 6], DI_TEXT_ALIGN_CENTER, 1.4 * drop, seen);
			if (over > 22) ArcadeText(String.Format("BEST COMBO x%d", mo.hopTallyCombo), 160, 41, Font.CR_CYAN, DI_TEXT_ALIGN_CENTER, 1, seen);
			if (over > 30 && mo.hopTallyBest) { if (Level.maptime % 8 < 5) ArcadeText("NEW HI-SCORE!", 160, 51, Font.CR_YELLOW, DI_TEXT_ALIGN_CENTER, 1, seen); }
			else if (over > 30) ArcadeText(String.Format("HI %06d", DoomPlayer.HiScore(0)), 160, 51, Font.CR_WHITE, DI_TEXT_ALIGN_CENTER, 1, seen);
			return;
		}
		double since = now - mo.hopScoreTic;
		if (mo.hopScoreTic <= 0 || mo.hopCombo < 1 || since < 0 || since > 60) return;
		double pop = since < 4 ? 1 + 0.25 * (4 - since) : 1, seen = since > 45 ? (60 - since) / 15 : 1;
		// one line under the arrows, the callout above it while it lasts
		double line = mo.hopSpentTic > 0 && t >= 0 && t < 24 ? 39 : 26;
		if (mo.hopCombo > 1)
		{
			ArcadeText(String.Format("x%d", mo.hopCombo), 146, line, cr2[(mo.hopCombo - 1) % 6], DI_TEXT_ALIGN_RIGHT, pop, seen);
			ArcadeText(String.Format("%06d", mo.hopScore), 150, line, Font.CR_WHITE, 0, 1, seen);
		}
		else ArcadeText(String.Format("%06d", mo.hopScore), 160, line, Font.CR_WHITE, DI_TEXT_ALIGN_CENTER, 1, seen);
	}

	private void DrawHopRubble(double x, double age, int parts, int seed)
	{
		double seen = 1 - age / 20;
		for (int i = 0; i < parts; i++)
		{
			double way = (i * 137 + seed * 53) % 360, far = 0.5 + (i * 7 + seed) % 5 * 0.25;
			Color h = GleanArcade.Hue(seed + (i % 3 == 0 ? 1 : 0)), c = age < 2.5 ? Color(255, 255, 255, 255) : i % 4 == 3 ? Color(int(255 * seen), 60, 50, 80) : Color(int(255 * seen), h.r, h.g, h.b);
			Fill(c, int(x + cos(way) * far * age), int(HOP_TOP + 7 + sin(way) * far * age * 0.7 + 0.13 * age * age), i % 4 == 0 && age < 9 ? 2 : 1, i % 4 == 0 && age < 9 ? 2 : 1);
		}
	}

	protected void DrawMainBar (double TicFrac)
	{
		DrawImage("STBAR", (0, 168), DI_ITEM_OFFSETS);
		DrawImage("STTPRCNT", (90, 171), DI_ITEM_OFFSETS);
		DrawImage("STTPRCNT", (221, 171), DI_ITEM_OFFSETS);

		Inventory a1 = GetCurrentAmmo();
		if (a1 != null) DrawString(mHUDFont, FormatNumber(a1.Amount, 3), (44, 171), DI_TEXT_ALIGN_RIGHT|DI_NOSHADOW);
		DrawString(mHUDFont, FormatNumber(CPlayer.health, 3), (90, 171), DI_TEXT_ALIGN_RIGHT|DI_NOSHADOW);
		DrawString(mHUDFont, FormatNumber(GetArmorAmount(), 3), (221, 171), DI_TEXT_ALIGN_RIGHT|DI_NOSHADOW);

		DrawBarKeys();
		DrawBarAmmo();

		if (deathmatch || teamplay)
		{
			DrawString(mHUDFont, FormatNumber(CPlayer.FragCount, 3), (138, 171), DI_TEXT_ALIGN_RIGHT);
		}
		else
		{
			DrawBarWeapons();
		}

		if (multiplayer)
		{
			DrawImage("STFBANY", (143, 168), DI_ITEM_OFFSETS|DI_TRANSLATABLE);
		}

		if (CPlayer.mo.InvSel != null && !Level.NoInventoryBar)
		{
			DrawInventoryIcon(CPlayer.mo.InvSel, (160, 198), DI_DIMDEPLETED);
			if (CPlayer.mo.InvSel.Amount > 1)
			{
				DrawString(mAmountFont, FormatNumber(CPlayer.mo.InvSel.Amount), (175, 198-mIndexFont.mFont.GetHeight()), DI_TEXT_ALIGN_RIGHT, Font.CR_GOLD);
			}
		}
		else
		{
			DrawTexture(GetMugShot(5), (143, 168), DI_ITEM_OFFSETS);
		}
		if (isInventoryBarVisible())
		{
			DrawInventoryBar(diparms, (48, 169), 7, DI_ITEM_LEFT_TOP);
		}

		double shown = ArcadeShown(TicFrac);
		if (shown > 0) ArcadeMainBar(shown);
	}

	// Gyro Lean: the bar as an old carving in the corners: a demon with your face in its jaws, and its hand on the ammo. The original one is still on the automap.

	private void DrawBarPart(double x, double y, double w, double h, double from, double top = 0, int trans = 0, double alpha = 1)
	{
		// an empty clip rectangle clips nothing: leave out what is above the screen
		if (y < 0) { h += y; top -= y; y = 0; }
		if (h <= 0.1) return;
		SetClipRect(x, y, w, h);
		DrawImage("STBAR", (x - from, y - top), DI_ITEM_OFFSETS, alpha, translation: trans);
		Screen.ClearClipRect();
	}

	// 100 fills it, what is above fills it again in the brighter colour
	// the stone crumbles away where the arcade takes over
	private void CarvedStone(String name, double x)
	{
		double shown = ArcadeShown(hopFrac);
		if (shown <= 0) DrawImage(name, (x, 150), DI_ITEM_OFFSETS);
		else if (shown < 1) ArcadePic(TexMan.CheckForTexture(name, TexMan.Type_Any), x, 150, 5, shown);
	}

	private void DrawMeter(double x, int amount, String stain)
	{
		Fill(Color(255, 13, 8, 6), x - 1, 170, 19, 30);
		FillMeter(x, amount, stain);
		if (amount > 100) FillMeter(x, amount - 100, stain .. "Bonus");
		// it sits deep in the stone
		Fill(Color(120, 0, 0, 0), x, 171, 2, 29);
		Fill(Color(110, 0, 0, 0), x, 171, 17, 2);
	}

	// the stone of the bar, stained (see TRNSLATE)
	private void FillMeter(double x, int amount, Name stain)
	{
		if (amount <= 0) return;
		double top = 200 - 29 * min(amount, 100) / 100.;
		int trans = int(Translate.GetID(stain));
		// strips of STBAR without letters on them
		DrawBarPart(x, top, 8, 200 - top, 96, top - 168, trans);
		DrawBarPart(x + 8, top, 3, 200 - top, 98, top - 168, trans);
		DrawBarPart(x + 11, top, 6, 200 - top, 40, top - 168, trans);
		DrawBarPart(x, top, 17, min(1, 200 - top), 143, 0, trans);	// lit edge
	}

	protected void DrawCarvedBar()
	{
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		double edge = rx * 320 / unit;	// from the 4:3 picture to the edge of the screen
		double left = -edge, right = 320 + edge;

		// keys
		static const int order[] = { 2, 3, 1 };	// blue, yellow, red
		Fill(Color(255, 12, 14, 8), left + 2, 170, 15, 30);		// nothing of the world between the slots and the pillar
		for (int i = 0; i < 3; i++)
		{
			double y = 171 + 10 * i;
			Fill(Color(255, 12, 14, 8), left + 4, y, 10, 8);
			bool card = CPlayer.mo.CheckKeys(order[i], false, true), skull = CPlayer.mo.CheckKeys(order[i] + 3, false, true);
			if (card || skull) DrawImage(String.Format("STKEYS%d", (card && skull ? 6 : skull ? 3 : 0) + i), (left + 5, y), DI_ITEM_OFFSETS);
		}

		// face in the jaws, health and armor between the ribs
		Fill(Color(255, 20, 9, 6), left + 21, 171, 37, 29);
		let me_ = DoomPlayer(CPlayer.mo);
		TextureID face = GetMugShot(5), grin = me_ && me_.health > 0 && me_.hopSaying && me_.hopSaying.laughs ? TexMan.CheckForTexture("STFEVL0", TexMan.Type_Any) : face;
		if (grin.IsValid()) face = grin;		// it laughs with your face
		if (me_ && me_.hopScene != DoomPlayer.SCENE_None)
		{
			// whatever the picture does, your face stays where it is
			double fx, fy, fw, fh;
			[fx, fy, fw, fh] = StatusbarToRealCoords(left + 21, 171, 37, 29);
			PPShader.SetUniform4f("gleansick", "face", (fx / Screen.GetWidth(), fy / Screen.GetHeight(), (fx + fw) / Screen.GetWidth(), (fy + fh) / Screen.GetHeight()));
		}
		if (me_ && me_.hopHeavy > 0 && me_.hopScene != DoomPlayer.SCENE_None && me_.hopScene != DoomPlayer.SCENE_Rewind) FaceDrained(me_, face, left + 23, 170);
		else DrawTexture(face, (left + 23, 170), DI_ITEM_OFFSETS);
		DrawMeter(left + 66, CPlayer.health, "GleanRed");
		let armor = BasicArmor(CPlayer.mo.FindInventory("BasicArmor", true));
		if (armor && armor.SavePercent >= 0.5) DrawMeter(left + 89, armor.Amount, "GleanBlue");
		else DrawMeter(left + 89, GetArmorAmount(), "GleanGreen");

		// ammo under its hand
		Fill(Color(255, 20, 9, 6), right - 108, 171, 43, 29);
		Inventory current = GetCurrentAmmo();

		Fill(Color(255, 15, 11, 8), right - 60, 169, 59, 31);
		static const class<Ammo> rows[] = { "Clip", "Shell", "RocketAmmo" };
		for (int i = 0; i < 4; i++)
		{
			class<Ammo> type = i < 3 ? rows[i] : cells;
			double y = 173 + 7 * i;
			if (current is type) Fill(Color(255, 104, 12, 8), right - 59, y - 1, 57, 7);
			int amount, most;
			[amount, most] = GetAmount(type);
			DrawString(mIndexFont, Taken(FormatNumber(amount, 3), i * 3 + 1), (right - 23, y), DI_TEXT_ALIGN_RIGHT);
			DrawString(mIndexFont, Taken(FormatNumber(most, 3), i * 3 + 2), (right - 3, y), DI_TEXT_ALIGN_RIGHT);
		}
		DrawImage("GLNTABLE", (right - 57, 173), DI_ITEM_OFFSETS);

		let mo = DoomPlayer(CPlayer.mo);
		int grip = 0;
		bool lady = Lady(mo);
		if (!lady && hornFire > 0 && ArcadeAt(28, ArcadeShown(hopFrac)) < 0.5)
		{
			// the flame of Doom's short red torches behind each horn, without the stake
			static const String flame[] = { "SMRTA0", "SMRTB0", "SMRTC0", "SMRTD0" };
			static const int tall[] = { 73, 68, 68, 74 };
			for (int i = 0; i < 2; i++)
			{
				int f = (Level.maptime / 4 + i * 2) % 4;
				double base = 161 + grip * 0.7 + (10 - hornFire) * 4;
				SetClipRect(left + 10 + 41 * i, 100, 19, min(base, 157 + grip * 0.7) - 100);
				let tex = TexMan.CheckForTexture(flame[f], TexMan.Type_Any);
				Vector2 size = TexMan.GetScaledSize(tex);
				double fx, fy, fw, fh;
				[fx, fy, fw, fh] = StatusbarToRealCoords(left + 11 + 41 * i, base + 27 - tall[f], size.x, size.y);
				Screen.DrawTexture(tex, false, fx, fy, DTA_DestWidthF, fw, DTA_DestHeightF, fh, DTA_LeftOffset, 0, DTA_TopOffset, 0, DTA_TranslationIndex, Translate.GetID("GleanHell"));
				Screen.ClearClipRect();
			}
		}

		// the stone goes over it
		if (lady) LadyBar(mo, left, right, ArcadeShown(hopFrac));
		else LadyPic(LadyArt("GNOLDL"), left, 128, ArcadeShown(hopFrac));		// what lay on her: its eyes are open, and that is all. It is a stone
		if (!lady) LadyPic(LadyArt("GNOLDR"), right - 128, 128, ArcadeShown(hopFrac));

		// but the claws never hide the number
		if (current != null)
		{
			String count = Taken(FormatNumber(current.Amount, 1));
			if (ArcadeShown(hopFrac) < 0.4) DrawString(mHUDFont, count, (right - 86.5 + 7 * count.Length(), 175), DI_TEXT_ALIGN_RIGHT);
			if (!lady && ArcadeShown(hopFrac) <= 0)
			{
				// ... only its fingertips lie on it, the first time you see it
				SetClipRect(right - 111, 150, 49, 36);
				LadyPic(LadyArt("GNOLDR"), right - 128, 128, 0);
				Screen.ClearClipRect();
			}
			if (ArcadeShown(hopFrac) < 0.4) DrawImage("GLNAMMO", (right - 102, 192), DI_ITEM_OFFSETS);
		}
		double shown = ArcadeShown(hopFrac);
		if (shown > 0) ArcadeCarvedBar(left, right, grip, shown);
	}

	protected virtual void DrawBarKeys()
	{
		bool locks[6];
		String image;
		for(int i = 0; i < 6; i++) locks[i] = CPlayer.mo.CheckKeys(i + 1, false, true);
		// key 1
		if (locks[1] && locks[4]) image = "STKEYS6";
		else if (locks[1]) image = "STKEYS0";
		else if (locks[4]) image = "STKEYS3";
		DrawImage(image, (239, 171), DI_ITEM_OFFSETS);
		// key 2
		if (locks[2] && locks[5]) image = "STKEYS7";
		else if (locks[2]) image = "STKEYS1";
		else if (locks[5]) image = "STKEYS4";
		else image = "";
		DrawImage(image, (239, 181), DI_ITEM_OFFSETS);
		// key 3
		if (locks[0] && locks[3]) image = "STKEYS8";
		else if (locks[0]) image = "STKEYS2";
		else if (locks[3]) image = "STKEYS5";
		else image = "";
		DrawImage(image, (239, 191), DI_ITEM_OFFSETS);
	}

	protected virtual void DrawBarAmmo()
	{
		int amt1, maxamt;
		[amt1, maxamt] = GetAmount("Clip");
		DrawString(mIndexFont, FormatNumber(amt1, 3), (288, 173), DI_TEXT_ALIGN_RIGHT);
		DrawString(mIndexFont, FormatNumber(maxamt, 3), (314, 173), DI_TEXT_ALIGN_RIGHT);

		[amt1, maxamt] = GetAmount("Shell");
		DrawString(mIndexFont, FormatNumber(amt1, 3), (288, 179), DI_TEXT_ALIGN_RIGHT);
		DrawString(mIndexFont, FormatNumber(maxamt, 3), (314, 179), DI_TEXT_ALIGN_RIGHT);

		[amt1, maxamt] = GetAmount("RocketAmmo");
		DrawString(mIndexFont, FormatNumber(amt1, 3), (288, 185), DI_TEXT_ALIGN_RIGHT);
		DrawString(mIndexFont, FormatNumber(maxamt, 3), (314, 185), DI_TEXT_ALIGN_RIGHT);

		[amt1, maxamt] = GetAmount(cells);
		DrawString(mIndexFont, FormatNumber(amt1, 3), (288, 191), DI_TEXT_ALIGN_RIGHT);
		DrawString(mIndexFont, FormatNumber(maxamt, 3), (314, 191), DI_TEXT_ALIGN_RIGHT);
	}

	protected virtual void DrawBarWeapons()
	{
		DrawImage("STARMS", (104, 168), DI_ITEM_OFFSETS);
		DrawArmsNumbers();
	}

	private void DrawArmsNumbers()
	{
		DrawImage(CPlayer.HasWeaponsInSlot(2)? "STYSNUM2" : "STGNUM2", (111, 172), DI_ITEM_OFFSETS);
		DrawImage(CPlayer.HasWeaponsInSlot(3)? "STYSNUM3" : "STGNUM3", (123, 172), DI_ITEM_OFFSETS);
		DrawImage(CPlayer.HasWeaponsInSlot(4)? "STYSNUM4" : "STGNUM4", (135, 172), DI_ITEM_OFFSETS);
		DrawImage(CPlayer.HasWeaponsInSlot(5)? "STYSNUM5" : "STGNUM5", (111, 182), DI_ITEM_OFFSETS);
		DrawImage(CPlayer.HasWeaponsInSlot(6)? "STYSNUM6" : "STGNUM6", (123, 182), DI_ITEM_OFFSETS);
		DrawImage(CPlayer.HasWeaponsInSlot(7)? "STYSNUM7" : "STGNUM7", (135, 182), DI_ITEM_OFFSETS);
	}

	protected void DrawFullScreenStuff ()
	{
		Vector2 iconbox = (40, 20);
		// Draw health
		let berserk = CPlayer.mo.FindInventory("PowerStrength");
		DrawImage(berserk? "PSTRA0" : "MEDIA0", (20, -2));
		DrawString(mHUDFont, FormatNumber(CPlayer.health, 3), (44, -20));

		let armor = CPlayer.mo.FindInventory("BasicArmor", true);
		if (armor != null && armor.Amount > 0)
		{
			DrawInventoryIcon(armor, (20, -22));
			DrawString(mHUDFont, FormatNumber(armor.Amount, 3), (44, -40));
		}
		Inventory ammotype1, ammotype2;
		[ammotype1, ammotype2] = GetCurrentAmmo();
		int invY = -20;
		if (ammotype1 != null)
		{
			DrawInventoryIcon(ammotype1, (-14, -4));
			DrawString(mHUDFont, FormatNumber(ammotype1.Amount, 3), (-30, -20), DI_TEXT_ALIGN_RIGHT);
			invY -= 20;
		}
		if (ammotype2 != null && ammotype2 != ammotype1)
		{
			DrawInventoryIcon(ammotype2, (-14, invY + 17));
			DrawString(mHUDFont, FormatNumber(ammotype2.Amount, 3), (-30, invY), DI_TEXT_ALIGN_RIGHT);
			invY -= 20;
		}
		if (!isInventoryBarVisible() && !Level.NoInventoryBar && CPlayer.mo.InvSel != null)
		{
			DrawInventoryIcon(CPlayer.mo.InvSel, (-14, invY + 17), DI_DIMDEPLETED);
			DrawString(mHUDFont, FormatNumber(CPlayer.mo.InvSel.Amount, 3), (-30, invY), DI_TEXT_ALIGN_RIGHT);
		}
		if (deathmatch)
		{
			DrawString(mHUDFont, FormatNumber(CPlayer.FragCount, 3), (-3, 1), DI_TEXT_ALIGN_RIGHT, Font.CR_GOLD);
		}
		else
		{
			DrawFullscreenKeys();
		}

		if (isInventoryBarVisible())
		{
			DrawInventoryBar(diparms, (0, 0), 7, DI_SCREEN_CENTER_BOTTOM, HX_SHADOW);
		}
	}

	protected virtual void DrawFullscreenKeys()
	{
		// Draw the keys. This does not use a special draw function like SBARINFO because the specifics will be different for each mod
		// so it's easier to copy or reimplement the following piece of code instead of trying to write a complicated all-encompassing solution.
		Vector2 keypos = (-10, 2);
		int rowc = 0;
		double roww = 0;
		for(let i = CPlayer.mo.Inv; i != null; i = i.Inv)
		{
			if (i is "Key" && i.Icon.IsValid())
			{
				DrawTexture(i.Icon, keypos, DI_SCREEN_RIGHT_TOP|DI_ITEM_LEFT_TOP);
				Vector2 size = TexMan.GetScaledSize(i.Icon);
				keypos.Y += size.Y + 2;
				roww = max(roww, size.X);
				if (++rowc == 3)
				{
					keypos.Y = 2;
					keypos.X -= roww + 2;
					roww = 0;
					rowc = 0;
				}
			}
		}
	}
}
