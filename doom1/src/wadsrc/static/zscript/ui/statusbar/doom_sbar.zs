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
	int hopShown, hopLost, hopLostTic;


	override void Init()
	{
		Super.Init();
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
			BeginStatusBar();
			if (glean_slimbar && screenblocks == 10 && !(automapactive && !viewactive)) DrawSlimBar();
			else DrawMainBar (TicFrac);
		}
		else if (state == HUD_Fullscreen)
		{
			BeginHUD();
			DrawFullScreenStuff ();
		}
		if (!automapactive || viewactive) DrawHopArrows(TicFrac);
	}

	// Gyro Lean: an arrow for every perfect slide hop in a row, cut from the stone of the bar
	const HOP_MOST = 6;
	const HOP_STEP = 8;

	override void Tick()
	{
		Super.Tick();
		let mo = CPlayer ? DoomPlayer(CPlayer.mo) : null;
		int chain = mo ? min(mo.hopChain, HOP_MOST) : 0;
		if (chain < hopShown)
		{
			hopLost = hopShown;
			hopLostTic = Level.maptime;
		}
		hopShown = chain;
	}

	private void DrawHopArrow(double x, double y, Name stain, double seen = 1)
	{
		if (seen <= 0) return;
		for (int i = 0; i < 6; i++) Fill(Color(int(200 * seen), 0, 0, 0), x + i + 1, y + i + 1, 1, 11 - 2 * i);
		int body = int(Translate.GetID(stain)), lit = int(Translate.GetID("GleanShine"));
		for (int i = 0; i < 6; i++)
		{
			DrawBarPart(x + i, y + i, 1, 11 - 2 * i, 97 + i, 6 + i, body, seen);
			DrawBarPart(x + i, y + i, 1, 1, 97 + i, 6 + i, lit, seen * 0.5);
		}
	}

	private void DrawHopArrows(double frac)
	{
		static const Name heat[] = { "GleanRed", "GleanRedBonus", "GleanOrange", "GleanOrange", "GleanGold", "GleanGold" };
		double now = Level.maptime + frac;
		if (hopShown > 0)
		{
			BeginStatusBar(true);
			double age = now - DoomPlayer(CPlayer.mo).hopTic;
			double drop = clamp(1 - age / 5, 0, 1);		// the new one drops in, the others make room
			bool full = hopShown == HOP_MOST;
			double x = 160 - hopShown * HOP_STEP / 2. + (full ? 0 : drop * HOP_STEP / 2);
			for (int i = 0; i < hopShown; i++)
			{
				bool last = i == hopShown - 1;
				double y = 6 - (last ? drop * drop * 14 : 0);
				Name stain = heat[i];
				double ahead = 0;
				if (full)
				{
					// all of them: a wave of light runs through, over and over
					double wave = (now * 0.45 - i) % HOP_MOST;
					if (wave < 0) wave += HOP_MOST;
					if (wave < 1.2) { stain = "GleanShine"; ahead = 2; y -= 1; }
					else stain = wave < 2.4 ? "GleanGold" : wave < 4 ? "GleanOrange" : "GleanRedBonus";
				}
				// every hop flashes the whole row
				if (age < 3 || (last && age < 7)) stain = "GleanShine";
				DrawHopArrow(x + i * HOP_STEP + ahead, y, stain);
			}
		}
		else if (hopLost > 0 && now >= hopLostTic && now - hopLostTic < 14)
		{
			// the row falls apart
			BeginStatusBar(true);
			double t = now - hopLostTic;
			for (int i = 0; i < hopLost; i++)
			{
				double late = max(0, t - (hopLost - 1 - i) * 0.7);
				DrawHopArrow(160 - hopLost * HOP_STEP / 2. + i * HOP_STEP, 6 + late * late * 0.25, "GleanRed", 1 - t / 14);
			}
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

	// Gyro Lean: the bar without its middle, cut from the original picture. The full one is still on the automap.

	static const int AMMOLABEL[] = { 10, 23, 3, 1, 16, 23, 1, 5, 20, 23, 1, 5, 24, 23, 1, 5, 28, 23, 1, 5, 32, 23, 1, 5, 34, 23, 3, 1, 9, 24, 2, 2, 12, 24, 2, 4, 15, 24, 1, 4, 17, 24, 1, 2, 19, 24, 1, 2, 21, 24, 1, 4, 23, 24, 1, 4, 25, 24, 1, 2, 27, 24, 1, 2, 29, 24, 1, 4, 31, 24, 1, 3, 36, 24, 2, 3, 8, 25, 1, 3, 11, 25, 1, 1, 18, 25, 1, 2, 26, 25, 1, 2, 9, 26, 1, 2, 33, 27, 4, 1 };	// the letters in STBAR: x, y, w, h

	private void DrawBarPart(double x, double y, double w, double h, double from, double top = 0, int trans = 0, double alpha = 1)
	{
		SetClipRect(x, y, w, h);
		DrawImage("STBAR", (x - from, y - top), DI_ITEM_OFFSETS, alpha, translation: trans);
		Screen.ClearClipRect();
	}

	// 100 fills it, what is above fills it again in the brighter colour
	private void DrawMeter(double x, int amount, String stain)
	{
		// a narrower face box
		DrawBarPart(x, 168, 9, 32, 143);
		DrawBarPart(x + 9, 168, 8, 32, 171);
		FillMeter(x + 1, amount, stain);
		if (amount > 100) FillMeter(x + 1, amount - 100, stain .. "Bonus");
	}

	// the stone of the bar, stained (see TRNSLATE)
	private void FillMeter(double x, int amount, Name stain)
	{
		if (amount <= 0) return;
		double top = 200 - 30 * min(amount, 100) / 100.;
		int trans = int(Translate.GetID(stain));
		// strips of STBAR without letters on them
		DrawBarPart(x, top, 8, 200 - top, 96, top - 168, trans);
		DrawBarPart(x + 8, top, 1, 200 - top, 99, top - 168, trans);
		DrawBarPart(x + 9, top, 6, 200 - top, 40, top - 168, trans);
		DrawBarPart(x, top, 15, min(1, 200 - top), 143, 0, trans);	// lit edge
	}

	protected void DrawSlimBar()
	{
		double rx, ry, unit, uh;
		[rx, ry, unit, uh] = StatusbarToRealCoords(0, 0, 320, 200);
		unit /= 320;
		double edge = rx / unit;	// from the 4:3 picture to the edge of the screen
		double left = -edge + min(edge, 17), right = 320 + edge - min(edge, 17);

		DrawBarPart(left, 168, 37, 32, 142);
		DrawTexture(GetMugShot(5), (left + 1, 168), DI_ITEM_OFFSETS);
		DrawMeter(left + 37, CPlayer.health, "GleanRed");
		let armor = BasicArmor(CPlayer.mo.FindInventory("BasicArmor", true));
		if (armor && armor.SavePercent >= 0.5) DrawMeter(left + 54, armor.Amount, "GleanBlue");
		else DrawMeter(left + 54, GetArmorAmount(), "GleanGreen");
		DrawBarPart(left + 70, 168, 1, 32, 319);	// ends like the ammo table

		DrawBarPart(right - 71, 168, 71, 32, 249);
		static const class<Ammo> types[] = { "Clip", "Shell", "RocketAmmo", "Cell" };
		for (int i = 0; i < 4; i++)
		{
			int amount, most;
			[amount, most] = GetAmount(types[i]);
			DrawString(mIndexFont, FormatNumber(amount, 3), (right - 32, 173 + 6 * i), DI_TEXT_ALIGN_RIGHT);
			DrawString(mIndexFont, FormatNumber(most, 3), (right - 6, 173 + 6 * i), DI_TEXT_ALIGN_RIGHT);
		}

		Inventory a1 = GetCurrentAmmo();
		if (a1 != null)
		{
			double x = right - 71 - 46;
			DrawString(mHUDFont, FormatNumber(a1.Amount, 3), (x + 44, 171), DI_TEXT_ALIGN_RIGHT);
			for (int i = 0; i < AMMOLABEL.Size(); i += 4)
			{
				Fill(Color(255, 0, 0, 0), x + AMMOLABEL[i] + 1, 169 + AMMOLABEL[i + 1], AMMOLABEL[i + 2], AMMOLABEL[i + 3]);
			}
			for (int i = 0; i < AMMOLABEL.Size(); i += 4)
			{
				DrawBarPart(x + AMMOLABEL[i], 168 + AMMOLABEL[i + 1], AMMOLABEL[i + 2], AMMOLABEL[i + 3], AMMOLABEL[i], AMMOLABEL[i + 1]);
			}
		}

		// keys only once you have them, in a row above the ammo
		static const int order[] = { 2, 3, 1 };	// blue, yellow, red
		double x = right - 9;
		for (int i = 2; i >= 0; i--)
		{
			bool card = CPlayer.mo.CheckKeys(order[i], false, true), skull = CPlayer.mo.CheckKeys(order[i] + 3, false, true);
			if (!card && !skull) continue;
			DrawImage(String.Format("STKEYS%d", (card && skull ? 6 : skull ? 3 : 0) + i), (x, 158), DI_ITEM_OFFSETS);
			x -= 10;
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

		[amt1, maxamt] = GetAmount("Cell");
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
