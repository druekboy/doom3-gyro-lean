// What a run is made of. You carry it with you from floor to floor, and lose it when you die.
class HellPlayer : DoomPlayer
{
	Default
	{
		Player.DisplayName "Descent";
		Player.StartItem "HellRun";
		Player.ForwardMove 0.78, 0.78;
		Player.SideMove 0.78, 0.78;
	}

	// the gun looks like what it has become
	override void PlayerThink()
	{
		Super.PlayerThink();
		if (!player || !player.ReadyWeapon) return;
		let r = HellRun.Of(self);
		int g = player.ReadyWeapon is "HellShotgun";
		if (!r || r.Stage(g) < 1) return;
		static const int layers[] = { PSP_WEAPON, 30 };
		SpriteID a = GetSpriteIndex(g ? 'SHTG' : 'PISG'), b = GetSpriteIndex(r.Skin(g, "X"));
		for (int i = 0; i < 2; i++)
		{
			let p = player.FindPSprite(layers[i]);
			if (p && p.Sprite == a) p.Sprite = b;
		}
		static const int lights[] = { PSP_FLASH, 31 };
		a = GetSpriteIndex(g ? 'SHTF' : 'PISF');
		b = GetSpriteIndex(String.Format("%s%sFL", g ? "S" : "P", HellRun.WayLetter(r.way[g])));
		for (int i = 0; i < 2; i++)
		{
			let p = player.FindPSprite(lights[i]);
			if (p && p.Sprite == a) p.Sprite = b;
		}
	}
}

class HellRun : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		Inventory.InterHubAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
		+INVENTORY.UNCLEARABLE
	}

	enum EWho { WHO_Nobody, WHO_Marine, WHO_Convict, WHO_Possessed }
	const GUNS = 2;
	const KINDS = 7;
	const SLOTS = 4;
	int who, layer, floor, kills, seconds;
	int aug[14];				// gun * KINDS + kind
	double soul[2];				// kills of a whole floor make 1
	int lastGun;				// what is doing the killing right now
	int offered;				// gun + 1 that lies on the altar
	int marrow;					// Shotgun: pellets from demons killed since you were last hurt
	int still;					// tics you have been standing
	bool seen;					// Possessed: they know what you are
	String prompt, prompt2;		// what you are looking at
	int promptTic;
	String used;
	int way[2];					// what it is turning into: 1 Flesh, 2 Forge, 3 Soul

	clearscope static String WayLetter(int w) { return w == 1 ? "F" : w == 2 ? "I" : "S"; }
	clearscope static String WayName(int w) { return w == 1 ? "Flesh" : w == 2 ? "Forge" : "Soul"; }
	clearscope static int WayColor(int w) { return w == 1 ? Font.CR_RED : w == 2 ? Font.CR_ORANGE : Font.CR_LIGHTBLUE; }
	clearscope static int WayOf(int k)
	{
		static const int w[] = { 3, 2, 2, 1, 2, 3, 1,  2, 3, 1, 2, 1, 1, 3 };
		return w[k];
	}
	clearscope int Stage(int g) { return way[g] ? min(Count(g), 4) : 0; }
	// X in your hands, Y on an altar
	clearscope String Skin(int g, String what)
	{
		int n = Stage(g);
		if (n < 1) return g ? "SHOT" : "PB0Y";
		return String.Format("%s%s%d%s", g ? "S" : "P", WayLetter(way[g]), n, what);
	}
	clearscope String Title(int g)
	{
		if (Count(g) < SLOTS || !way[g]) return GunName(g);
		static const String n[] = { "The Suckling", "The Brand", "The Last Breath", "The Maw", "The Furnace Door", "The Choir" };
		return n[g * 3 + way[g] - 1];
	}

	static HellRun Of(Actor a) { return a ? HellRun(a.FindInventory("HellRun")) : null; }

	clearscope static String GunName(int g) { return g ? "Shotgun" : "Pistol"; }
	clearscope static class<Weapon> GunClass(int g) { return g ? (class<Weapon>)("HellShotgun") : (class<Weapon>)("HellPistol"); }
	clearscope static String WhoName(int w)
	{
		static const String n[] = { "Nobody", "The Marine", "The Convict", "The Possessed" };
		return n[w];
	}
	clearscope static String WhoText(int w)
	{
		static const String n[] = { "",
			"Finds more shells and medicine.\nHis second gun starts with a gift.",
			"The closer to death, the harder he hits.\nMedicine only heals him to half.",
			"Lesser demons leave him alone until he attacks.\nKills heal him. Medicine hardly does." };
		return n[w];
	}
	clearscope static String AugName(int k)
	{
		static const String n[] = {
			"Marked", "Ricochet", "Last round", "Hollow", "Twin", "Dead calm", "Leech",
			"Dragon's breath", "Bone shot", "Glutton", "Nailed", "Second mouth", "Marrow", "Long throat" };
		return n[k];
	}
	clearscope static String AugText(int k)
	{
		static const String n[] = {
			"Every third hit on the same demon does triple damage",
			"A kill sends the bullet on to the next demon",
			"The last round of a magazine is a cannon and goes through everyone",
			"Whatever you kill bursts and hurts what stands beside it",
			"One in each hand: faster, and twice the rounds",
			"Stand still for a second: double damage until you move",
			"Every kill gives you some of its life",
			"Pellets set demons on fire, and fire spreads",
			"Pellets bounce off walls and look for flesh",
			"A kill up close loads the next shell at once, for free",
			"Demons are thrown back; a wall makes them take the hit again",
			"Every shot fires twice",
			"Each kill adds a pellet, up to ten, until something hurts you",
			"Pellets stay together and reach across the hall" };
		return n[k];
	}

	clearscope bool Has(int g, int k) { return aug[g * KINDS + k] > 0; }
	clearscope int Count(int g)
	{
		int n = 0;
		for (int k = 0; k < KINDS; k++) if (Has(g, k)) n++;
		return n;
	}
	clearscope double Power(int g) { return (1. + 0.12 * soul[g]) * (Count(g) >= SLOTS ? 1.25 : 1.) * (way[g] == 2 && !TooHot(g) ? 1. + 0.006 * juice[g] : 1.) * (Gorging(g) ? 1.5 : 1.); }

	// one that this gun doesn't have, and not the other one that is on offer
	int Roll(int g, int but = -1)
	{
		Array<int> open;
		// two different ways, if there are
		for (int k = 0; k < KINDS; k++) if (!Has(g, k) && k != but && (but < 0 || WayOf(g * KINDS + k) != WayOf(g * KINDS + but))) open.Push(k);
		if (!open.Size()) for (int k = 0; k < KINDS; k++) if (!Has(g, k) && k != but) open.Push(k);
		return open.Size() ? open[random[Hell](0, open.Size() - 1)] : -1;
	}

	void Give(int g, int k)
	{
		if (k < 0) return;
		aug[g * KINDS + k] = 1;
		// the side you feed most wins, the last one if it is even
		int n[4], w = WayOf(g * KINDS + k), was = way[g];
		for (int i = 0; i < KINDS; i++) if (Has(g, i)) n[WayOf(g * KINDS + i)]++;
		way[g] = w;
		for (int i = 1; i < 4; i++) if (n[i] > n[way[g]]) way[g] = i;
		if (way[g] != was) { juice[g] = 0; if (frenzyGun == g) frenzy = 0; if (lockedGun == g) locked = 0; }
		if (g == 0 && k == 4)
		{
			let r = owner.FindInventory("HellRounds");
			if (r) { r.MaxAmount = 24; r.Amount = 24; }
		}
	}

	void Reset()
	{
		who = layer = floor = kills = seconds = lastGun = offered = marrow = still = 0;
		for (int i = 0; i < 14; i++) aug[i] = 0;
		for (int i = 0; i < 2; i++) { soul[i] = 0; way[i] = 0; }
		seen = false;
		juice[0] = juice[1] = 0;
		locked = frenzy = 0;
		used = prompt = shown = "";
		owner.A_TakeInventory("HellPistol");
		owner.A_TakeInventory("HellShotgun");
		owner.A_TakeInventory("HellShells");
		let h = owner.FindInventory("HellRounds");
		if (h) h.Destroy();
	}

	void Arm(int g)
	{
		owner.GiveInventory(GunClass(g), 1);
		owner.A_SelectWeapon(GunClass(g));
	}

	int glow;					// a soul just went in

	// What a changed gun lives on. Flesh hungers, the forge heats up, a soul keeps echoes.
	double juice[2];
	int calm[2];				// tics since it was fed
	int locked;					// Forge: too hot to fire
	int frenzy;					// Flesh: it gorges
	int frenzyGun, lockedGun;
	clearscope bool Gorging(int g) { return frenzy > 0 && frenzyGun == g && way[g] == 1; }
	clearscope bool TooHot(int g) { return locked > 0 && lockedGun == g && way[g] == 2; }
	int deny;					// for the gauge: that was not enough
	Actor lastHit;
	const GORGE_LONG = 210;

	clearscope double Most(int g) { return way[g] == 3 ? 6 : 100; }
	clearscope static String JuiceName(int w) { return w == 1 ? "Hunger" : w == 2 ? "Heat" : "Echoes"; }
	clearscope static String JuiceText(int w)
	{
		return w == 1 ? "It hungers. Feed it, up close.\nAlt fire bites. When it is full, it gorges."
			: w == 2 ? "It burns. Hotter hits harder, too hot and it shuts down.\nAlt fire lets it all out."
			: "It remembers. New targets and kills leave echoes, a miss loses one.\nAlt fire sends them out.";
	}

	void Feed(int g, double n)
	{
		if (!way[g] || TooHot(g)) return;
		if (n > 0) calm[g] = 0;
		juice[g] = clamp(juice[g] + n, 0, Most(g));
	}

	// one demon was hit
	void Landed(int g, Actor m, double dmg, bool dead, double away)
	{
		if (!way[g] || !m || !m.bIsMonster) return;
		if (way[g] == 1)
		{
			if (Gorging(g))
			{
				Heal(dead ? 3 : 1);
				if (dead) frenzy = min(frenzy + 30, GORGE_LONG);
			}
			else Feed(g, (min(dmg, 80) * 0.09 + (dead ? 9 : 0)) * (away < 260 ? 1.6 : 0.8));
		}
		else if (way[g] == 3 && (dead || m != lastHit)) Feed(g, 1);
		lastHit = m;
	}

	// the trigger was pulled
	void Fired(int g, bool hit)
	{
		if (way[g] == 3 && !hit) Feed(g, -1);
		if (way[g] != 2) return;
		Feed(g, g ? 21 : Has(0, 4) ? 6.5 : 8.5);
		if (juice[g] < 100) return;
		locked = 90;
		lockedGun = g;
		owner.A_StartSound("hell/cannon", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, 0.6);
		owner.A_StartSound("hell/hiss", CHAN_AUTO);
		owner.DamageMobj(null, null, 6, 'Fire', DMG_NO_ARMOR);
		owner.A_SetBlend(0xff7010, 0.5, 20);
	}

	void Heal(int n) { owner.GiveBody(min(n, max(0, (who == WHO_Convict ? 50 : 100) - owner.health)), who == WHO_Convict ? 50 : 100); }

	void Juices()
	{
		if (deny > 0) deny--;
		if (frenzy > 0)
		{
			frenzy--;
			for (int g = 0; g < 2; g++) if (Gorging(g)) juice[g] = 100. * frenzy / GORGE_LONG;
			if (frenzy % 26 == 0) owner.A_StartSound("hell/heart", 5610, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.5);
		}
		if (locked > 0)
		{
			locked--;
			juice[lockedGun] = 100. * locked / 90;
			if (locked == 0) owner.A_StartSound("hell/click", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.8);
		}
		for (int g = 0; g < 2; g++)
		{
			calm[g]++;
			if (way[g] == 1 && !Gorging(g) && calm[g] > (juice[g] >= 96 ? 350 : 140)) juice[g] = max(0, juice[g] - 0.09);
			if (way[g] == 2 && !TooHot(g) && calm[g] > 30) juice[g] = max(0, juice[g] - 0.32);
		}
	}
	String shown, shown2;
	int revealTic, revealColor;
	int revealLong;
	void Reveal(String a, String b, int c, bool longer = false)
	{
		revealLong = longer ? 380 : 175;
		shown = a;
		shown2 = b;
		revealColor = c;
		revealTic = Level.maptime;
	}

	void Say(String a, String b = "")
	{
		prompt = a;
		prompt2 = b;
		promptTic = Level.maptime;
	}

	// 1 = a small one
	static int Healing(Actor a, int amount)
	{
		let r = Of(a);
		if (!r) return amount;
		if (r.who == WHO_Possessed) return max(1, amount / 4);
		return amount;
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags, double angle)
	{
		if (damage <= 0) return;
		if (passive)
		{
			if (source && source != owner) marrow = 0;
			return;
		}
		double d = damage * Power(lastGun);
		if (who == WHO_Convict) d *= 1. + 1.25 * clamp(1. - owner.health / 100., 0., 1.);
		newdamage = max(1, int(d + 0.5));
	}

	override void DoEffect()
	{
		Super.DoEffect();
		if (!owner) return;
		if (owner.vel.xy.Length() > 1.5) still = 0;
		else if (++still == 35 && Has(0, 5) && owner.player && owner.player.ReadyWeapon is "HellPistol") owner.A_StartSound("hell/click", CHAN_AUTO, CHANF_DEFAULT, 1., ATTN_NORM, 0.6);
		if (glow > 0) glow--;
		Juices();
		if (Level.time % 35 == 0) seconds++;
	}
}

// Medicine and shells
class HellMedicine : Inventory
{
	int heals;
	property Heals : heals;
	Default
	{
		HellMedicine.Heals 10;
		Inventory.PickupSound "misc/health_pkup";
		Inventory.PickupMessage "";
		+INVENTORY.ALWAYSPICKUP
		+FLOATBOB
		FloatBobStrength 0.1;
	}
	override bool TryPickup(in out Actor toucher)
	{
		let r = HellRun.Of(toucher);
		int most = r && r.who == HellRun.WHO_Convict ? 50 : 100;
		if (toucher.health >= most) return false;
		toucher.GiveBody(min(HellRun.Healing(toucher, heals), most - toucher.health), most);
		GoAwayAndDie();
		return true;
	}
	States { Spawn: STIM A -1; Stop; }
}
class HellMedikit : HellMedicine
{
	Default { HellMedicine.Heals 30; }
	States { Spawn: MEDI A -1; Stop; }
}
class HellShells : Ammo
{
	Default
	{
		Inventory.Amount 4;
		Inventory.MaxAmount 60;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 60;
		Inventory.Icon "SHELA0";
		Inventory.PickupMessage "";
	}
	States { Spawn: SHEL A -1; Stop; }
}
class HellShellBox : HellShells
{
	Default { Inventory.Amount 14; }
	States { Spawn: SBOX A -1; Stop; }
}
class HellRounds : Ammo
{
	Default
	{
		Inventory.Amount 12;
		Inventory.MaxAmount 12;
		Ammo.BackpackAmount 0;
		Ammo.BackpackMaxAmount 12;
		Inventory.Icon "CLIPA0";
	}
	States { Spawn: CLIP A -1; Stop; }
}
class HellSoul : Inventory		// makes the gun in your hand stronger
{
	Default
	{
		Inventory.PickupSound "misc/p_pkup";
		Inventory.PickupMessage "";
		+NOGRAVITY +FLOATBOB +BRIGHT
		RenderStyle "Add";
		Scale 0.7;
	}
	override bool TryPickup(in out Actor toucher)
	{
		let r = HellRun.Of(toucher);
		if (!r || !toucher.player || !toucher.player.ReadyWeapon) return false;
		int g = toucher.player.ReadyWeapon is "HellShotgun";
		r.soul[g] += 0.75;
		r.Say("A trapped soul", String.Format("Your %s grows stronger", HellRun.GunName(g).MakeLower()));
		GoAwayAndDie();
		return true;
	}
	States { Spawn: SOUL ABCDCB 6 Bright; Loop; }
}
class HellNothing : Actor { States { Spawn: TNT1 A 1; Stop; } }

// places
class HellSpot : MapSpot {}
class HellBigSpot : HellSpot {}
class HellItemSpot : MapSpot {}
class HellStash : MapSpot {}

// so that the game knows these pictures
class HellPictures : Actor
{
	States
	{
	Spawn:
		PF1X ABC 0; PF1Y A 0;
		PF2X ABC 0; PF2Y A 0;
		PF3X ABC 0; PF3Y A 0;
		PF4X ABC 0; PF4Y A 0;
		PI1X ABC 0; PI1Y A 0;
		PI2X ABC 0; PI2Y A 0;
		PI3X ABC 0; PI3Y A 0;
		PI4X ABC 0; PI4Y A 0;
		PS1X ABC 0; PS1Y A 0;
		PS2X ABC 0; PS2Y A 0;
		PS3X ABC 0; PS3Y A 0;
		PS4X ABC 0; PS4Y A 0;
		SF1X ABCD 0; SF1Y A 0;
		SF2X ABCD 0; SF2Y A 0;
		SF3X ABCD 0; SF3Y A 0;
		SF4X ABCD 0; SF4Y A 0;
		SI1X ABCD 0; SI1Y A 0;
		SI2X ABCD 0; SI2Y A 0;
		SI3X ABCD 0; SI3Y A 0;
		SI4X ABCD 0; SI4Y A 0;
		SS1X ABCD 0; SS1Y A 0;
		SS2X ABCD 0; SS2Y A 0;
		SS3X ABCD 0; SS3Y A 0;
		SS4X ABCD 0; SS4Y A 0;
		PFFL A 0;
		PIFL A 0;
		PSFL A 0;
		SFFL AB 0;
		SIFL AB 0;
		SSFL AB 0;
		PB0Y A 0;
		Stop;
	}
}
