// Gyro Lean: you have touched it. The hall is an arcade, small holes open all around, and what comes out is more than
// a marine with half his speed can take. It is not meant to be won: the last one who steps out is there so that you have
// seen him.

extend class DoomPlayer
{
	const SWARM_FIRST = 70;			// tics: the first one
	const SWARM_SIDES = 165;		// a few, from two sides
	const SWARM_ALL = 290;			// and then all of them
	const SWARM_HUSH = 600;			// the music stops, and something heavy walks
	const SWARM_BIG = 695;
	const SWARM_MOST = 26;
	Actor hopBig;
	int hopBigTic;					// when you have seen him
	bool hopDoomed;					// from here on you may die

	private void SwarmStart()
	{
		if (hopTear) hopTear.Destroy();
		hopTear = null;
		TapeClear();
		SceneSet(SCENE_Swarm);
		hopHeavy = 1;
		hopBig = null;
		hopBigTic = 0;
		hopDoomed = false;
		A_SetHealth(max(health, 100));
		player.health = health;
		hopPower = 6;
		hopArcadeLeft = 1 << 20;
		hopLeak = hopLeakGo = 0;
		SongAgain();
		A_SetBlend(0xffffff, 1, 26);
		A_StartSound("glean/ult6", CHAN_AUTO, CHANF_DEFAULT, 0.8);
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 2.6);
		GleanArcade.Bits(pos + (AngleToVector(angle, 60), 36), 40, 9, 9, 40, 34, 7);
	}

	// The roof goes up: all the rooms that are open to where you are, not further than this
	Array<Sector> hopRoof;
	private void RoofFind()
	{
		hopRoof.Clear();
		hopRoof.Push(CurSector);
		for (int i = 0; i < hopRoof.Size(); i++)
		{
			let s = hopRoof[i];
			for (int k = 0; k < s.lines.Size(); k++)
			{
				let l = s.lines[k];
				if (!l.backsector || !l.frontsector) continue;
				let o = l.frontsector == s ? l.backsector : l.frontsector;
				if (hopRoof.Find(o) != hopRoof.Size() || (o.centerspot - pos.xy).Length() > 620) continue;
				Vector2 mid = l.v1.p + l.delta * 0.5;
				if (o.ceilingplane.ZAtPoint(mid) - o.floorplane.ZAtPoint(mid) < 40) continue;		// a door
				hopRoof.Push(o);
			}
		}
		hopRoofWas.Clear();
		for (int i = 0; i < hopRoof.Size(); i++) hopRoofWas.Push(hopRoof[i].ceilingplane.ZAtPoint(hopRoof[i].centerspot));
		// walls that nobody was ever meant to see
		for (int i = 0; i < hopRoof.Size(); i++) for (int k = 0; k < hopRoof[i].lines.Size(); k++)
		{
			let l = hopRoof[i].lines[k];
			for (int n = 0; n < 2; n++)
			{
				let d = l.sidedef[n], o = l.sidedef[1 - n];
				if (!d || !o || d.GetTexture(Side.top).IsValid()) continue;
				TextureID t = d.GetTexture(Side.mid);
				if (!t.IsValid()) t = o.GetTexture(Side.top);
				if (!t.IsValid()) t = d.GetTexture(Side.bottom);
				if (!t.IsValid()) t = o.GetTexture(Side.bottom);
				if (!t.IsValid()) t = TexMan.CheckForTexture("BROWN1", TexMan.Type_Any);
				if (!t.IsValid()) t = TexMan.CheckForTexture("BROWN96", TexMan.Type_Any);
				if (t.IsValid()) d.SetTexture(Side.top, t);
			}
		}
	}

	private void RoofLift(double speed)
	{
		double top = floorz + 230;
		for (int i = 0; i < hopRoof.Size(); i++)
		{
			let s = hopRoof[i];
			if (s.ceilingplane.ZAtPoint(s.centerspot) < top) s.MoveCeiling(speed, s.ceilingplane.PointToDist(s.centerspot, top), -1, 1, false);
		}
	}

	// how many of them are up
	private int SwarmCount()
	{
		int n = 0;
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory i;
		while (i = Inventory(it.Next())) if (i.owner && i.owner.health > 0) n++;
		return n;
	}

	// even they get out of his way: whoever stands where you look goes
	private void SwarmFear(bool on)
	{
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory i;
		Array<Actor> all;
		while (i = Inventory(it.Next())) if (i.owner && i.owner.health > 0 && i.owner != hopBig) all.Push(i.owner);
		for (int k = 0; k < all.Size(); k++)
		{
			let m = all[k];
			m.bFrightened = on;
			if (!on) continue;
			double off = deltaangle(angle, AngleTo(m)), d = Distance2D(m);
			if (abs(off) > 40 || d > 450) continue;
			m.vel.xy += AngleToVector(AngleTo(m) + (off < 0 ? -70 : 70), 9);
			m.A_StartSound(m.PainSound, CHAN_VOICE, CHANF_DEFAULT, 0.8, ATTN_NORM, 1.2);
		}
	}

	// He makes his own room: whoever stands between him and you is only in the way, and so are the lamps
	static void SwarmClear(Actor door, double wide)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		double way = mo.AngleTo(door), far = mo.Distance2D(door);
		let it = BlockThingsIterator.Create(mo, far + 300);
		Array<Actor> all;
		while (it.Next())
		{
			let a = it.thing;
			if (!a || a == mo || a == door || !a.bSolid || a.player) continue;
			bool near = a.Distance2D(door) < wide + a.radius + 24, between = a.bIsMonster && mo.Distance2D(a) < far + 60 && abs(deltaangle(way, mo.AngleTo(a))) < 34;
			if ((near || between) && all.Find(a) == all.Size()) all.Push(a);
		}
		for (int i = 0; i < all.Size(); i++) if (all[i])
		{
			let a = all[i];
			GleanArcade.Blast(a.pos + (0, 0, a.height * 0.5), clamp(a.height / 70, 0.5, 1), 10, i);
			a.A_StartSound(String.Format("glean/burst%d", 1 + i % 8), CHAN_AUTO, CHANF_DEFAULT, i < 3 ? 0.6 : 0.2, 0.6);
			a.ClearCounters();
			a.Destroy();
		}
	}

	private void SwarmThink()
	{
		int t = hopSceneTic;
		vel.xy *= t < 6 ? 0 : 1;
		if (t == SWARM_FIRST) GleanDoor.At(self, "Zombieman", 0, 25, 150, 230);
		if (t == SWARM_SIDES) GleanDoor.At(self, "Zombieman", 75, 25, 140, 260);
		if (t == SWARM_SIDES + 9) GleanDoor.At(self, "ShotgunGuy", -75, 25, 140, 260);
		if (t == SWARM_SIDES + 30) GleanDoor.At(self, "DoomImp", 40, 30, 180, 320);
		if (t == SWARM_SIDES + 39) GleanDoor.At(self, "DoomImp", -40, 30, 180, 320);
		if (t >= SWARM_ALL && (t < SWARM_HUSH || t > SWARM_BIG + 90) && (t - SWARM_ALL) % (t < SWARM_ALL + 120 ? 13 : 8) == 0 && SwarmCount() < SWARM_MOST)
		{
			static const class<Actor> who[] = { "Zombieman", "DoomImp", "Demon", "ShotgunGuy", "DoomImp", "Demon", "LostSoul", "Zombieman", "Demon", "DoomImp" };
			int most = t < SWARM_ALL + 70 ? 6 : 10;
			GleanDoor.At(self, who[random[Swarm](0, most - 1)], frandom[Swarm](-180, 180), 30, 120, 340);
		}
		// everything holds its breath, and the floor shakes
		if (t >= SWARM_HUSH && t < SWARM_BIG + 40)
		{
			if (t == SWARM_HUSH) A_StartSound("glean/unplug", CHAN_AUTO, CHANF_DEFAULT, 0.8);
			hopTaped = true;
			hopTapeRate = t < SWARM_BIG + 30 ? 0 : 1;
			hopTapeGain = 0.9999;
			hopTapeChips = true;
			hopTapeSpeed = 1.55;
			hopTapeUp = 0;
			int step = t - SWARM_HUSH;
			if (step == 0 || step == 40) SwarmFear(true);
			if (step == 14)
			{
				RoofFind();
				A_StartSound("plats/pt1_strt", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
				A_StartSound("plats/pt1_mid", CHAN_6, CHANF_LOOPING, 1, ATTN_NONE, 0.6);
				A_QuakeEx(1.5, 1.5, 1.5, 62, 0, 64, "", 0);
			}
			if (step > 14 && step < 78) RoofLift(3);
			if (step == 78)
			{
				A_StopSound(CHAN_6);
				A_StartSound("plats/pt1_stop", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
			}
			if (step == 30 || step == 52 || step == 74)
			{
				double k = 0.5 + 0.17 * ((step - 30) / 22);
				A_StartSound("cyber/hoof", CHAN_AUTO, CHANF_DEFAULT, 0.6 + k * 0.6, ATTN_NONE, 0.75);
				A_QuakeEx(2 + 2 * k, 2 + 2 * k, 2 + 2 * k, 10, 0, 64, "", QF_SCALEDOWN);
			}
		}
		if (t == SWARM_BIG + 80) SwarmFear(false);
		if (t == SWARM_BIG && !GleanDoor.At(self, "Cyberdemon", 0, 14, 190, 420, true)) hopDoomed = true;
		if (hopBig)
		{
			if (hopBigTic == 0 && CheckSight(hopBig) && abs(deltaangle(angle, AngleTo(hopBig))) < 55) hopBigTic = t;
			// once you have had a good look at him, or have been looking away for long enough
			// and it has said what it had to say
			bool told = hopSayQueue == 0 && (!hopSaying || hopSaying.Over());
			if (hopBigTic > 0 && t - hopBigTic > 55 && told || t > SWARM_BIG + 250) hopDoomed = true;
		}
		else if (t > SWARM_BIG + 100) hopDoomed = true;		// there was no room for him
	}

	// they can hurt you, but until he is there they can't have you. He can
	int SwarmHurt(Actor source, int damage)
	{
		if (hopScene != SCENE_Swarm || damage >= TELEFRAG_DAMAGE) return damage;
		if (!hopDoomed) return min(damage, max(0, (health - 12 + 1) / 2));
		if (source && source == hopBig || hopSceneTic > SWARM_BIG + 330) return max(damage, health + 20);
		return damage * 2;
	}
}

// marks who came with it
class GleanSwarmed : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

// a hole for one: it opens, somebody steps out, and it is gone
class GleanDoor : Actor
{
	class<Actor> brings;
	double big;
	int age;

	Default
	{
		Radius 4;
		Height 8;
		+NOGRAVITY
		+NOINTERACTION
		+FORCEYBILLBOARD
		+NOTONAUTOMAP
		XScale 1;
		YScale 1;
	}

	// somewhere around you, that way (degrees from where you look, give or take), at this distance
	static GleanDoor At(DoomPlayer who, class<Actor> what, double way, double off, double from, double to, bool force = false)
	{
		let d = GetDefaultByType(what);
		for (int i = 0; i < (force ? 260 : 60); i++)
		{
			// where you look, then more and more to the sides, then wherever there is room
			double wild = i < 20 ? off : i < 40 ? off * 2.5 : force && i < 120 ? 70 : 180;
			Vector2 at = who.Level.Vec2Offset(who.pos.xy, AngleToVector(who.angle + way + frandom[Swarm](-wild, wild), frandom[Swarm](i > 180 ? 120 : from, i > 120 && force ? to + 150 : to)));
			if (!who.Level.IsPointInLevel((at, who.pos.z))) continue;
			let s = who.Level.PointInSector(at);
			double low = s.floorplane.ZAtPoint(at);
			if (abs(low - who.floorz) > 28 || s.ceilingplane.ZAtPoint(at) - low < d.height || s.damageamount > 0) continue;
			// would he fit?
			let m = Spawn(what, (at, low), NO_REPLACE);
			if (!m) return null;
			m.ClearCounters();
			if (force) m.bThruActors = true;		// people don't count
			bool ok = m.TestMobjLocation() && who.CheckSight(m);
			m.FindFloorCeiling();
			if (m.ceilingz - m.floorz < m.height) ok = false;
			m.Destroy();
			if (!ok) continue;
			let p = GleanDoor(Spawn("GleanDoor", (at, low), NO_REPLACE));
			if (!p) return null;
			p.brings = what;
			p.big = max(d.height / 56., 0.85) * (what is "Demon" ? 1.15 : 1);
			p.A_SetScale(0.05, p.big * 1.15);
			p.A_StartSound("glean/door", CHAN_BODY, CHANF_DEFAULT, p.big > 1.5 ? 1. : 0.4, p.big > 1.5 ? 0.3 : 1.4, p.big > 1.5 ? 0.45 : frandom[Swarm](0.75, 1.05));
			GleanArcade.Bits((at, low + 30), 5, 5, 6, 10, 18, 5);
			return p;
		}
		return null;
	}

	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || bDestroyed) return;
		age++;
		int open = big > 1.5 ? 16 : 7, stay = open + (big > 1.5 ? 34 : 12);
		if (big > 1.5 && age % 3 == 0) GleanArcade.Bits(pos + (0, 0, 60), 6, 8, 9, 30, 22, 7);
		double w = age < open ? sin(110 * age / double(open)) * 1.06 : age < stay ? 1 + 0.04 * sin(age * 40) : max(0, 1 - (age - stay) / 6.);
		A_SetScale(big * max(0.05, w), big * 1.15 * (age < stay ? 1 : 0.4 + 0.6 * w));
		if (age == 5 && big > 1.5) DoomPlayer.SwarmClear(self, GetDefaultByType(brings).radius);
		if (age == open + 2) Bring();
		if (age > stay + 6) Destroy();
	}

	private void Bring()
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
				let m = Spawn(brings, pos, NO_REPLACE);
		if (!m) return;
		m.ClearCounters();
		if (big > 1.5 && !m.TestMobjLocation()) m.bThruActors = true;		// nobody keeps him out
		if (!m.TestMobjLocation() || !mo)
		{
			m.Destroy();
			return;
		}
		m.GiveInventory("GleanSwarmed", 1);
		m.bDropOff = true;
		m.angle = m.AngleTo(mo);
		m.target = mo;
		m.bNoInfighting = true;
		if (m.SeeState) m.SetState(m.SeeState);
		// a crowd is a murmur with a few voices in it
		bool speaks = big > 1.5 || mo.hopSceneTic < DoomPlayer.SWARM_ALL || random[Swarm](0, 4) == 0;
		if (!speaks) m.ActiveSound = m.PainSound = "";
		if (m.SeeSound && speaks) m.A_StartSound(m.SeeSound, CHAN_VOICE, CHANF_DEFAULT, big > 1.5 ? 1. : 0.7, big > 1.5 ? 0.1 : ATTN_NORM, big > 1.5 ? 0.8 : 1);
		if (brings is "Cyberdemon")
		{
			mo.hopBig = m;
			mo.A_QuakeEx(5, 5, 5, 30, 0, 64, "", QF_SCALEDOWN);
			mo.A_StartSound("glean/roar", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NONE, 0.7);
			GleanArcade.Blast(pos + (0, 0, 60), 2.2, 50, 3);
			mo.LeakPush(30);
		}
		else GleanArcade.Bits(pos + (0, 0, 30), 6, 6, 6, 12, 18, 5);
	}

	States
	{
	Spawn:
		GNPT ABCDEFGH 2 Bright;
		Loop;
	}
}
