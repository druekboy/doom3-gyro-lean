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
	int carveBlood;		// 0 - 31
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
			if (ArcadeShown(TicFrac) > 0) DrawArcade(TicFrac);
			else if (glean_slimbar && screenblocks == 10 && !(automapactive && !viewactive)) DrawCarvedBar();
			else DrawMainBar (TicFrac);
		}
		else if (state == HUD_Fullscreen)
		{
			BeginHUD();
			DrawFullScreenStuff ();
		}
		if (!automapactive || viewactive)
		{
			DrawHopArrows(TicFrac);
			DrawSlide();
			DrawArcadeCalls(TicFrac);
		}
	}

	// Gyro Lean: an arrow for every perfect slide hop in a row, cut from the stone of the bar
	const HOP_MOST = 6;
	const HOP_STEP = 14;
	const HOP_TOP = 4;
	double hopFrac;

	override void Tick()
	{
		Super.Tick();
		// the carving bleeds from 80 health down and is covered at 14; it gets there bit by bit
		if (CPlayer)
		{
			int blood = CPlayer.health > 80 ? 0 : min(6 + (80 - CPlayer.health) * 25 / 66, 31);
			carveBlood += clamp(blood - carveBlood, -1, 1);
		}
		let mo = CPlayer ? DoomPlayer(CPlayer.mo) : null;
		int chain = mo ? min(max(mo.hopHeld, mo.hopChain), HOP_MOST) : 0;		// the empty ones count
		hopShown = chain;
		if (mo) SwayTick(mo);
		hornFire = clamp(hornFire + (chain == HOP_MOST && mo.hopFadeOf <= 0 ? 1 : -1), 0, 10);
	}

	// wide, tall: squashed and stretched from its middle. fill: what is left of it
	private void DrawHopArrow(double x, double y, double hue, double lit = 0, double seen = 1, bool ghost = false, double wide = 1, double tall = 1, double fill = 1)
	{
		double w = wide, h = tall;
		x += 7 * (1 - wide);
		y += 7.5 * (1 - tall);
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		DoomPlayer.DrawBlade(x, y, w, h, hue, clamp(lit, -1, 1), seen, ghost, Level.maptime + hopFrac, fill);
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
		// the blow of a new one, two tics after it began to fall
		if (Level.maptime - mo.hopTic == 2 && mo.hopTic > 0 && hopKnock != mo.hopTic)
		{
			hopKnock = mo.hopTic;
			int at = min(mo.hopChain, HOP_MOST) - 1;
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

	// the arrows go down into the gun
	private void DrawWind(DoomPlayer me, double x0, double now, double frac)
	{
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
				DrawHopArrow(x + (153 - x) * p, y - 3 + 138 * p, i + k * 0.5, k == 0 ? 0.8 : 0.2, k == 0 ? 1 : 0.5 - 0.1 * k, false, size * (1 - 0.3 * p), size * (1 + 0.6 * p));
			}
		}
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
			bool loose = me.hopGrace > 0 && me.ChainLoose();
			double x = 160 - hopShown * HOP_STEP / 2. + clamp(1 - (now - me.hopGrewTic) / 5, 0, 1) * (full ? 0 : HOP_STEP / 2);
			bool fading = me.hopFadeOf > 0 && !(me.hopUlt > 0 && me.hopChain >= me.hopHeld);
			if (fading)
			{
				full = false;
				x = 160 - me.hopFadeFrom * HOP_STEP / 2.;		// the others stay where they are
			}
			if (full && me.hopPopTic > 0 && now >= me.hopPopTic && now - me.hopPopTic < 16)
			{
				DrawHopSparks(160 + 2.5 * HOP_STEP + 5, 11, now - me.hopPopTic, 26, 1.3);
				DrawHopSparks(160, 11, now - me.hopPopTic - 3, 30, 2.4, 3);
			}
			// all six snap together
			double close = full ? clamp((now - me.hopPopTic - 3) / 4, 0, 1) : 0;
			if (full && me.hopPopTic <= 0) close = 1;
			int going = me.hopWind > 0 ? me.hopWindOf : 0;
			for (int i = 0; i < hopShown; i++)
			{
				bool last = i == (fading ? hopShown : filled) - 1;
				double ax = x + i * HOP_STEP - (i - 2.5) * close, y = HOP_TOP, hue = i, lit = 0, here = 1, wide = 1, tall = 1;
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
				if (last && !fading && age < 14)
				{
					if (age < 2)
					{
						// it comes down like a fist
						double t = age / 2;
						y -= 30 * (1 - t * t);
						tall = 1.45 - 0.3 * t;
						wide = 0.75;
					}
					else
					{
						double t = age - 2, ring = exp(-t * 0.34) * cos(t * 62);
						tall = 1 - 0.42 * ring;
						wide = 1 + 0.34 * ring;
						y += 3 * ring;
						DrawHopSparks(ax + 7, HOP_TOP + 14, t + 2, 10, 0.55, i * 4);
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
				if (!fading && age >= 1.5 && age < 5) lit = max(lit, last ? 1 : 1 - abs(i - filled + 1) * 0.15 - (age - 2) * 0.25);
				if (me.hopUlt > 0 && i == filled - 1)
				{
					// this one burns down right now
					double left = ((me.hopUlt - 1) % DoomPlayer.ULT_ARROW + 1 - frac) / DoomPlayer.ULT_ARROW;
					DrawHopArrow(ax, y, hue, max(lit, Level.maptime % 4 < 2 ? 0.35 : 0.1), here, false, wide, tall, left);
					double at = y + 15 * (1 - left);
					for (int k = 0; k < 3; k++) Fill(ArcadeColor(i + k), int(ax + 3 + (Level.maptime * 5 + k * 4) % 9), int(at - (Level.maptime * 2 + k * 3) % 6), 1, 1);
				}
				else DrawHopArrow(ax, y, hue, lit, here, i >= filled, wide, tall);
			}
			if (going > 0) DrawWind(me, x, now, frac);
		}
		double gone = now - me.hopFallTic;
		if (me.hopFallTic > 0 && gone >= 0 && gone < 14)
		{
			// this one just went out for good: it tips over and breaks
			BeginStatusBar(true);
			double x = 160 - me.hopFadeFrom * HOP_STEP / 2. + me.hopFallAt * HOP_STEP;
			DrawHopArrow(x + gone * 0.7, HOP_TOP + 2 - 0.8 * gone + gone * gone * 0.36, me.hopFallAt, gone < 1.5 ? 1 : -0.5, 1 - max(0, gone - 6) / 8, false, abs(cos(gone * 17)) * 0.7 + 0.3, 1);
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
				DrawHopArrow(x + side * gone * 0.75, HOP_TOP - (1.4 + (i * 5) % 3 * 0.4) * gone + 0.2 * gone * gone, i, gone < 2.5 ? 1 : -0.3, 1 - max(0, gone - 6) / 14, false, abs(cos(gone * (14 + i * 3))) * 0.7 + 0.3, 1);
				DrawHopRubble(x + 5, gone, 10, i * 3);
			}
		}
	}

	// --- the bar of the arcade, as long as the world is one
	private double ArcadeShown(double frac)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || mo.hopArcadeTic <= 0) return 0;
		double t = (Level.maptime + frac - mo.hopArcadeTic) / 6;
		return clamp(mo.hopArcade ? t - 0.5 : 0.8 - t, 0, 1);
	}

	private void ArcadeFrame(double x, double y, double w, double h)
	{
		Fill(Color(235, 10, 6, 26), x, y, w, h);
		// lights run around it
		int run = Level.maptime / 2;
		for (int i = 0; i < w; i += 4)
		{
			int most = GleanArcade.Power();
			Fill(ArcadeColor((i / 4 + 60 - run % 60) % most), x + i, y - 2, min(4, w - i), 2);
			Fill(ArcadeColor((i / 4 + run) % most), x + i, y + h, min(4, w - i), 2);
		}
		for (int i = 0; i < h; i += 4)
		{
			int most = GleanArcade.Power();
			Fill(ArcadeColor((i / 4 + run) % most), x - 2, y + i, 2, min(4, h - i));
			Fill(ArcadeColor((i / 4 + 60 - run % 60) % most), x + w, y + i, 2, min(4, h - i));
		}
	}

	private void ArcadeRow(double x, double y, int amount, int most, int hue)
	{
		int on = clamp((amount * 10 + most - 1) / most, 0, 20);
		for (int i = 0; i < 10; i++)
		{
			bool lit = i < on, over = i + 10 < on;
			Color c = GleanArcade.Hue(over ? hue + 1 : hue);
			Fill(lit ? Color(255, c.r, c.g, c.b) : Color(255, 44, 34, 74), x + i * 6, y, 5, 6);
			if (lit) Fill(Color(150, 255, 255, 255), x + i * 6, y, 5, 2);
		}
	}

	private void ArcadeText(String text, double x, double y, int color, int flags = 0, double size = 1, double seen = 1)
	{
		DrawString(mArcadeFont, text, (x, y), flags, color, seen, scale: (size, size));
	}

	private void DrawArcade(double frac)
	{
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		double edge = rx * 320 / unit, left = -edge, right = 320 + edge, down = (1 - ArcadeShown(frac)) * 50;
		let mo = DoomPlayer(CPlayer.mo);
		int hp = max(CPlayer.health, 0);
		double y = 165 + down;
		ArcadeFrame(left + 5, y, 104, 30);
		ArcadeText("HP", left + 9, y + 4, hp > 35 || Level.maptime % 8 < 4 ? Font.CR_WHITE : Font.CR_RED);
		ArcadeRow(left + 25, y + 5, hp, 100, 0);
		ArcadeText(String.Format("%d", hp), left + 107, y + 4, Font.CR_WHITE, DI_TEXT_ALIGN_RIGHT);
		ArcadeText("AR", left + 9, y + 17, Font.CR_WHITE);
		ArcadeRow(left + 25, y + 18, GetArmorAmount(), 100, 3);
		ArcadeText(String.Format("%d", GetArmorAmount()), left + 107, y + 17, Font.CR_WHITE, DI_TEXT_ALIGN_RIGHT);

		ArcadeFrame(right - 77, y, 72, 30);
		let ammo = GetCurrentAmmo();
		ArcadeText("AMMO", right - 73, y + 4, Font.CR_WHITE);
		if (mo && mo.hopUlt > 0 && CPlayer.ReadyWeapon == mo.hopUltGun) ArcadeText("FREE", right - 8, y + 12, Level.maptime % 6 < 3 ? Font.CR_YELLOW : Font.CR_GREEN, DI_TEXT_ALIGN_RIGHT, 2);
		else if (ammo) ArcadeText(String.Format("%d", ammo.Amount), right - 8, y + 12, Font.CR_YELLOW, DI_TEXT_ALIGN_RIGHT, 2);
		// keys are still keys
		static const int order[] = { 2, 3, 1 };
		static const int hue[] = { 4, 2, 0 };
		for (int i = 0; i < 3; i++) if (CPlayer.mo.CheckKeys(order[i], false, true) || CPlayer.mo.CheckKeys(order[i] + 3, false, true)) Fill(ArcadeColor(hue[i]), right - 28 + i * 7, y + 3, 5, 6);
	}

	// score, combo, and what kind of blow that was
	private void DrawArcadeCalls(double frac)
	{
		let mo = DoomPlayer(CPlayer.mo);
		if (!mo || !glean_arcade_world) return;
		double now = Level.maptime + frac, t = now - mo.hopSpentTic;
		BeginStatusBar(true);
		if (mo.hopSpentTic > 0 && t >= 0 && t < 24)
		{
			// slams in from close, stands, falls away
			double big = 1.2 + 0.16 * clamp(mo.hopSpent, 1, 6), size = t < 3 ? big * (2.5 - t * 0.5) : big, y = 54 + (t > 17 ? (t - 17) ** 2 * 0.5 : 0) + (t >= 3 && t < 6 ? (Level.maptime & 1) * 2 : 0);
			static const String say[] = { "POP!", "DOUBLE!", "TRIPLE!", "SUPER!", "MEGA!", "ULTRA!" };
			static const int cr[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
			int n = clamp(mo.hopSpent, 1, 6);
			ArcadeText(say[n - 1], 160, y, cr[(Level.maptime / 2 + n) % 6], DI_TEXT_ALIGN_CENTER, size, t > 19 ? (24 - t) / 5 : 1);
		}
		double since = now - mo.hopScoreTic;
		if (mo.hopScoreTic <= 0 || mo.hopCombo < 1 || since < 0 || since > 60) return;
		double pop = since < 4 ? 1 + 0.25 * (4 - since) : 1, seen = since > 45 ? (60 - since) / 15 : 1;
		static const int cr[] = { Font.CR_RED, Font.CR_ORANGE, Font.CR_YELLOW, Font.CR_GREEN, Font.CR_CYAN, Font.CR_PURPLE };
		if (mo.hopCombo > 1) ArcadeText(String.Format("COMBO x%d", mo.hopCombo), 160, 26, cr[(mo.hopCombo - 1) % 6], DI_TEXT_ALIGN_CENTER, pop, seen);
		ArcadeText(String.Format("%06d", mo.hopScore), 160, mo.hopCombo > 1 ? 39 : 26, Font.CR_WHITE, DI_TEXT_ALIGN_CENTER, 1, seen);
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
		for (int i = 0; i < 3; i++)
		{
			double y = 171 + 10 * i;
			Fill(Color(255, 12, 14, 8), left + 4, y, 10, 8);
			bool card = CPlayer.mo.CheckKeys(order[i], false, true), skull = CPlayer.mo.CheckKeys(order[i] + 3, false, true);
			if (card || skull) DrawImage(String.Format("STKEYS%d", (card && skull ? 6 : skull ? 3 : 0) + i), (left + 5, y), DI_ITEM_OFFSETS);
		}

		// face in the jaws, health and armor between the ribs
		Fill(Color(255, 20, 9, 6), left + 21, 171, 37, 29);
		DrawTexture(GetMugShot(5), (left + 23, 170), DI_ITEM_OFFSETS);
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
			DrawString(mIndexFont, FormatNumber(amount, 3), (right - 23, y), DI_TEXT_ALIGN_RIGHT);
			DrawString(mIndexFont, FormatNumber(most, 3), (right - 3, y), DI_TEXT_ALIGN_RIGHT);
		}
		DrawImage("GLNTABLE", (right - 57, 173), DI_ITEM_OFFSETS);

		let mo = DoomPlayer(CPlayer.mo);
		int grip = (carveBlood / 2 * 5 + 8) / 15;
		if (hornFire > 0)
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
				Screen.DrawTexture(tex, false, fx, fy, DTA_DestWidthF, fw, DTA_DestHeightF, fh, DTA_LeftOffset, 0, DTA_TopOffset, 0, DTA_TranslationIndex, Translate.GetID(String.Format("GleanHue%d", (Level.maptime / 5 + i * 3) % 6)));
				Screen.ClearClipRect();
			}
		}

		// the stone goes over it
		DrawImage("GLNCL" .. carveBlood / 2, (left, 150), DI_ITEM_OFFSETS);
		if (mo && mo.hopFed > 0)		// it feeds on your kills
		{
			double flare = 1 - (Level.maptime - mo.hopFed) / 16.;
			if (flare > 0 && flare <= 1) DrawImage("GLNCE" .. grip, (left, 150), DI_ITEM_OFFSETS, min(1, flare * 1.5));
		}
		DrawImage("GLNCR" .. carveBlood / 2, (right - 128, 150), DI_ITEM_OFFSETS);

		// but the claws never hide the number
		if (current != null)
		{
			String count = FormatNumber(current.Amount, 1);
			DrawString(mHUDFont, count, (right - 86.5 + 7 * count.Length(), 175), DI_TEXT_ALIGN_RIGHT);
			DrawImage("GLNAMMO", (right - 102, 192), DI_ITEM_OFFSETS);
		}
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
