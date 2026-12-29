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
	HUDFont mAmountFont;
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
		diparms = InventoryBarState.Create();
	}

	override void Draw (int state, double TicFrac)
	{
		Super.Draw (state, TicFrac);

		if (state == HUD_StatusBar)
		{
			if (!automapactive || viewactive) DrawMount();
			BeginStatusBar();
			if (glean_slimbar && screenblocks == 10 && !(automapactive && !viewactive)) DrawCarvedBar();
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
		hornFire = clamp(hornFire + (chain == HOP_MOST && mo.hopFadeOf <= 0 ? 1 : -1), 0, 10);
	}

	private void DrawHopArrow(double x, double y, int index, double lit = 0, double seen = 1, bool ghost = false)
	{
		double w = 1, h = 1;
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		DoomPlayer.DrawBlade(x, y, w, h, index, clamp(lit, 0, 1), seen, ghost, Level.maptime + hopFrac);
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
				if (lit > 0) Fill(flash ? Color(255, 255, 255, 220) : i == 2 ? Color(255, 255, 214, 60) : i == 1 ? Color(255, 244, 120, 20) : Color(255, 200, 30, 10), x + 5 - k, 23 + k, 2 * k + 1, 1);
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

	// the last arrow bursts
	private void DrawHopSparks(double x, double y, double age)
	{
		double t = age / 14, open = 1 - (1 - t) ** 3;
		for (int i = 0; i < 18; i++)
		{
			double way = i * 20 + (i * 7) % 11, far = (16 + (i * 13) % 17) * open, big = t < 0.5 ? 2 : 1;
			Color c = t < 0.25 ? Color(255, 255, 255, 235) : t < 0.6 ? Color(255, 255, 200, 60) : Color(int(255 * (1 - t) / 0.4), 230, 90, 20);
			Fill(c, int(x + cos(way) * far * 1.4), int(y + sin(way) * far + 10 * t * t), big, big);
		}
	}

	private void DrawHopArrows(double frac)
	{
		hopFrac = frac;
		double now = Level.maptime + frac;
		let me = DoomPlayer(CPlayer.mo);
		if (me && me.hopUlt <= 0 && me.hopSpentTic > 0 && now >= me.hopSpentTic && now - me.hopSpentTic < 16)
		{
			// they go down into the gun, one after the other
			BeginStatusBar(true);
			for (int i = 0; i < me.hopSpent; i++)
			{
				double t = (now - me.hopSpentTic - i * 0.8) / 7;
				if (t >= 1) continue;
				t = max(t, 0) ** 2;
				double x = 160 - max(me.hopHeld, me.hopSpent) * HOP_STEP / 2. + i * HOP_STEP;
				DrawHopArrow(x + (153 - x) * t, HOP_TOP + 136 * t, i, 1);
			}
		}
		if (hopShown > 0)
		{
			BeginStatusBar(true);
			double age = now - DoomPlayer(CPlayer.mo).hopTic;
			if (age < 0) age = 99;
			double drop = clamp(1 - age / 5, 0, 1);		// the new one drops in, the others make room
			bool full = hopShown == HOP_MOST;
			int filled = min(DoomPlayer(CPlayer.mo).hopChain, hopShown);
			// the rhythm is gone: they tremble, harder and harder, before the first one goes
			let mo = DoomPlayer(CPlayer.mo);
			bool loose = mo.hopGrace > 0 && mo.ChainLoose();
			double seen = loose && mo.hopGrace < 14 && Level.maptime % 4 < 2 ? 0.5 : 1;
			double x = 160 - hopShown * HOP_STEP / 2. + clamp(1 - (now - mo.hopGrewTic) / 5, 0, 1) * (full ? 0 : HOP_STEP / 2);
			bool fading = mo.hopFadeOf > 0 && !(mo.hopUlt > 0 && mo.hopChain >= mo.hopHeld);
			if (fading)
			{
				full = false;
				x = 160 - mo.hopFadeFrom * HOP_STEP / 2.;		// the others stay where they are
				seen = 1;
			}
			if (full && mo.hopPopTic > 0 && now >= mo.hopPopTic && now - mo.hopPopTic < 14) DrawHopSparks(160 + 2.5 * HOP_STEP + 5, 11, now - mo.hopPopTic);
			for (int i = 0; i < hopShown; i++)
			{
				bool last = i == (fading ? hopShown : filled) - 1;
				double y = HOP_TOP - (last ? drop * drop * 14 : 0);
				double lit = 0, ahead = 0, here = seen;
				if (loose && (Level.maptime / (mo.hopGrace < 26 ? 1 : 2) + i) % 2) y += 1;
				if (fading)
				{
					if (last)
					{
						// it cools and works itself loose; when it breaks off is one moment, see below
						double t = clamp(1 - (mo.hopFade - (mo.ChainLoose() ? frac : 0)) / mo.hopFadeOf, 0, 1);
						here = 1 - 0.45 * t;
						y = HOP_TOP + 2 * t * t + (mo.ChainLoose() && (Level.maptime & 1) ? 1 : 0);
					}
				}
				if (full)
				{
					// all of them: a wave of light runs through, over and over
					double wave = (now * 0.3 - i) % HOP_MOST;
					if (wave < 0) wave += HOP_MOST;
					lit = max(0, 1 - wave / 1.4);
					if (lit > 0.4) { ahead = 1; y -= 1; }
				}
				// every hop flashes the whole row
				if (!fading && (age < 3 || (last && age < 7))) lit = 1;
				if (mo.hopUlt > 0 && i == filled - 1)
				{
					// this one burns right now, and leaves its ghost
					double left = ((mo.hopUlt - 1) % DoomPlayer.ULT_ARROW + 1 - frac) / DoomPlayer.ULT_ARROW;
					DrawHopArrow(x + i * HOP_STEP, y, i, 0, here, true);
					DrawHopArrow(x + i * HOP_STEP + ahead, y, i, max(lit, 0.75 - left * 0.5 + (Level.maptime % 4 < 2 ? 0.2 : 0)), here * clamp(left * 1.6, 0, 1));
				}
				else DrawHopArrow(x + i * HOP_STEP + ahead, y, i, lit, here, i >= filled);
			}
		}
		if (!me) return;
		double gone = now - me.hopFallTic;
		if (me.hopFallTic > 0 && gone >= 0 && gone < 11)
		{
			// this one just broke off: a flash with the crack, then it drops
			BeginStatusBar(true);
			double x = 160 - me.hopFadeFrom * HOP_STEP / 2. + me.hopFallAt * HOP_STEP;
			DrawHopArrow(x + gone * 0.5, HOP_TOP + 2 + gone * gone * 0.34, me.hopFallAt, gone < 2 ? 1 : 0, 1 - max(0, gone - 3) / 8);
			DrawHopRubble(x + 5, gone, 7, me.hopFallAt);
		}
		gone = now - me.hopDropTic;
		if (me.hopDropTic > 0 && gone >= 0 && gone < 20)
		{
			// all of them burst at once
			BeginStatusBar(true);
			for (int i = 0; i < me.hopDropOf; i++)
			{
				double side = i - (me.hopDropOf - 1) * 0.5, x = 160 + side * HOP_STEP - HOP_STEP / 2.;
				DrawHopArrow(x + side * gone * 0.55, HOP_TOP - (0.9 + (i * 5) % 3 * 0.3) * gone + 0.17 * gone * gone, i, gone < 2.5 ? 1 : 0, 1 - max(0, gone - 5) / 15);
				DrawHopRubble(x + 5, gone, 9, i * 3);
			}
		}
	}

	private void DrawHopRubble(double x, double age, int parts, int seed)
	{
		double seen = 1 - age / 20;
		for (int i = 0; i < parts; i++)
		{
			double way = (i * 137 + seed * 53) % 360, far = 0.5 + (i * 7 + seed) % 5 * 0.25;
			Color c = age < 2.5 ? Color(255, 255, 235, 170) : i % 3 == 0 ? Color(int(255 * seen), 214, 80, 20) : Color(int(255 * seen), 120, 108, 84);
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
				DrawImage(flame[f], (left + 11 + 41 * i, base + 27 - tall[f]), DI_ITEM_LEFT_TOP);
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
