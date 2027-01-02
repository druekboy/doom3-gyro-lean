// Gyro Lean: the swarm. More of them than a marine with half his speed can take (they come out of the machines, see
// gyrolean_hall.zs). It is not meant to be won: the last one who steps out is there so that you have seen him.

extend class DoomPlayer
{
	const SWARM_MOST = 26;
	Actor hopBig;
	int hopBigTic;					// when you have seen him
	bool hopDoomed;					// from here on you may die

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

	// ---- The second time he is sure of himself. They have hardly begun to come, and he takes everything out of your pockets: it flies into his
	// machines. All you have left are your hands. From here on nobody in here drops anything either, until you are out again
	const STRIP_AT = 100;			// so long after the first of them
	const STRIP_LONG = 34;
	int hopStrip;					// tics into it, 0: not yet
	int hopStripOf[4];
	static clearscope class<Ammo> StripKind(int i)
	{
		static const class<Ammo> kind[] = { "Clip", "Shell", "RocketAmmo", "Cell" };
		return kind[i];
	}
	// (who dies in here leaves nothing behind: GleanGame asks for everything that falls)
	bool NothingFalls() const { return hopScene == SCENE_Again && hopTries > 1 || InHall() && hopStrip > 0; }
	private void StripThink()
	{
		int t = ++hopStrip;
		if (t > STRIP_LONG + 2) return;
		int all;
		if (t == 1) for (int i = 0; i < 4; i++) hopStripOf[i] = CountInv(StripKind(i));
		for (int i = 0; i < 4; i++) all += hopStripOf[i];
		if (t == 1 && all > 0)
		{
			A_StartSound("glean/ammotaken", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE);
			A_QuakeEx(1.5, 1.5, 1.5, STRIP_LONG, 0, 64, "", 0);
		}
		// you see it run out
		for (int i = 0; i < 4; i++)
		{
			let a = FindInventory(StripKind(i));
			if (a) a.Amount = min(a.Amount, int(hopStripOf[i] * clamp(1 - t / double(STRIP_LONG), 0, 1)));
		}
		if (all > 0 && t < STRIP_LONG - 4)
		{
			for (int k = 0; k < 2; k++)
			{
				int i = (t + k) % 4;
				for (int n = 0; n < 4 && hopStripOf[i] == 0; n++) i = (i + 1) % 4;
				GleanTaken.Goes(self, HallDoor(true), i);
			}
		}
		if (t < STRIP_LONG) return;
		// (and whatever else there is)
		for (let it = Inv; it; it = it.Inv) if (it is "Ammo" && !(it is "GleanCoinShot")) it.Amount = 0;
		let gun = player.ReadyWeapon;
		if (t == STRIP_LONG && !(gun is "Fist") && !(gun is "GleanCoinHand")) player.PendingWeapon = Weapon(FindInventory("Fist"));
		if (t == STRIP_LONG + 2) Laugh("glean/taunt", 52, 0.8, 1.05);
	}

	// ---- Draco breaks through, in the middle of it
	const SAVE_AT = 24;				// so little is left of you, then she comes
	const SAVE_LATEST = STRIP_AT + 350;	// ... or so many tics after it has begun: ten seconds with nothing but your fists
	const SAVE_HEALTH = 60;			// what you have afterwards, at least
	void HelpStart()
	{
		if (hopHall.heave > 0) return;
		hopHall.HeaveStart();
		hopHall.isSaving = true;
		// his screens don't stand that: they go out, and there is only her
		Pane(PANE_Off);
		A_StartSound("glean/screensoff", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NONE, 1.2);
		hopFightNext = max(hopFightNext, hopFight + 90);
		A_StartSound("glean/starlight", CHAN_AUTO, CHANF_UI, 0.7, ATTN_NONE, 0.6);
	}

	// ---- From the menu: right into the second fight, a few seconds before she comes
	bool hopSkipTo;
	const SKIP_AHEAD = 210;
	void SecondFight()
	{
		Remember(1, 0, false);			// you have died in here once
		Arms();
		HallStart();
		hopSkipTo = true;
	}
	private void SecondFightNow()
	{
		hopSkipTo = false;
		SetOrigin((2560, 0, floorz), false);
		SetZ(floorz);
		ClearInterpolation();
		angle = VectorAngle(GleanHall.GAP_X - pos.x, GleanHall.GAP_Y - pos.y);
		hopStepAt = pos;
		hopPlaying = false;
		hopBeat = 7;
		hopBeatWait = 0;
		hopFightNext = 1;
		HallFight();
		for (int i = 0; i < 5; i++) HallCrawl(i % 2 ? "DoomImp" : "Zombieman", i < 3);
		// he has taken everything already
		hopStrip = STRIP_LONG + 3;
		for (let it = Inv; it; it = it.Inv) if (it is "Ammo" && !(it is "GleanCoinShot")) it.Amount = 0;
		player.PendingWeapon = Weapon(FindInventory("Fist"));
		hopFight = SAVE_LATEST - SKIP_AHEAD;
		hopFightNext = hopFight + 50;
	}

	// each blow goes through the whole hall. The first: they look round. The second throws them back. The third is the end of all who are near
	void HelpBlow(int n)
	{
		let it = ThinkerIterator.Create("GleanSwarmed", STAT_INVENTORY);
		Inventory i;
		Array<Actor> all;
		while (i = Inventory(it.Next())) if (i.owner && i.owner.health > 0) all.Push(i.owner);
		Vector2 from = (GleanHall.GAP_X + 40, GleanHall.GAP_Y);
		for (int k = 0; k < all.Size(); k++)
		{
			let m = all[k];
			Vector2 off = m.pos.xy - from;
			double d = max(1, off.Length()), me = Distance2D(m);
			m.angle = VectorAngle(-off.x, -off.y);
			m.bFrightened = true;
			if (n == 2 && (d < 560 || me < 260))
			{
				m.DamageMobj(self, self, m.health + 200, 'Draco');
				continue;
			}
			double hard = (4 + 6 * n) * clamp(1.3 - d / 1300, 0.25, 1);
			m.vel.xy += off / d * hard;
			if (n) m.vel.z += 3 + n;
			let hurts = m.FindState("Pain");
			if (hurts) m.SetState(hurts);
			if (k < 4) m.A_StartSound(m.PainSound, CHAN_VOICE, CHANF_DEFAULT, 0.7, ATTN_NORM, 1.15);
		}
		A_QuakeEx(2 + 2 * n, 2 + 2 * n, 2 + 2 * n, 18, 0, 64, "", QF_SCALEDOWN);
		A_StartSound("glean/thoughtgone", CHAN_AUTO, CHANF_UI, 0.6 + 0.2 * n, ATTN_NONE, 0.7 + 0.15 * n);
		hopFightNext = max(hopFightNext, hopFight + 90);
		if (n < 2) return;
		// what is in the air just goes out
		let ti = ThinkerIterator.Create("Actor", STAT_DEFAULT);
		Actor a;
		while (a = Actor(ti.Next())) if (a.bMissile && a.target && a.target != self)
		{
			a.vel = (0, 0, 0);
			a.bMissile = false;
			let bursts = a.FindState("Death");
			if (bursts) a.SetState(bursts);
			else a.Destroy();
		}
		if (health < SAVE_HEALTH) player.health = health = SAVE_HEALTH;
		A_SetBlend(0xffc040, 0.45, 34);
		A_StartSound("glean/thoughtyes", CHAN_AUTO, CHANF_UI, 0.9, ATTN_NONE);
		A_StartSound("glean/blast", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NONE, 0.8);
		hopFightNext = hopFight + 190;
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

	int SwarmHurt(Actor source, int damage)
	{
		if (damage >= TELEFRAG_DAMAGE) return damage;
		if (hopScene == SCENE_Back) return BackHurt(damage);
		if (hopScene == SCENE_Still) return hopStillPart == STILL_Fight && (hopStillTic > 90 || hopRoad > 0) ? clamp(int(damage * 0.6), 1, 65) : 0;		// (one rocket isn't the end. Two are)
		// the second time somebody is watching. As soon as it is about to be over she begins, and until she is through you hold on by a thread
		if (hopScene == SCENE_Again && hopTries == 2 && hopHall && hopHall.heave < GleanHall.HEAVED)
		{
			if (damage >= health - SAVE_AT) HelpStart();
			if (hopHall.heave > 0) return min(damage, max(0, health - 7));
		}
		// (whoever dies before the last one has come out hasn't seen him, then)
		if (!hopDoomed) return hopScene == SCENE_Draco ? 0 : damage;
		if (source && source == hopBig || hopScene == SCENE_Draco) return max(damage, health + 20);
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

// one of the things he takes: out of your pockets, round in the air, and into the glass
class GleanTaken : Actor
{
	WhCab to;
	Vector3 from;
	int t, lasts;
	double aside, high;
	Default { Radius 1; Height 1; +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +NOTONAUTOMAP +DONTSPLASH +BRIGHT }
	States
	{
	Spawn: CLIP A -1; Stop;
	Looks: SHEL A 0; ROCK A 0; CELL A 0; AMMO A 0; SBOX A 0; Stop;
	}
	static void Goes(DoomPlayer mo, WhCab c, int kind)
	{
		static const Name small[] = { 'CLIP', 'SHEL', 'ROCK', 'CELL' };
		static const Name boxed[] = { 'AMMO', 'SBOX', 'ROCK', 'CELL' };
		Vector2 look = Actor.AngleToVector(mo.angle), side = (look.y, -look.x);
		let a = GleanTaken(Spawn("GleanTaken", (mo.pos.xy + look * 46 + side * frandom[Hall](-20, 20), mo.pos.z + frandom[Hall](12, 28)), NO_REPLACE));
		if (!a) return;
		a.sprite = GetSpriteIndex(random[Hall](0, 4) ? small[kind] : boxed[kind]);
		a.to = c;
		a.from = a.pos;
		a.lasts = random[Hall](20, 30);
		a.aside = frandom[Hall](-90, 90);
		a.high = frandom[Hall](20, 60);
	}
	override void Tick()
	{
		if (Level.isFrozen()) return;
		t++;
		Vector3 goal = to ? (to.pos.xy + AngleToVector(to.angle, 20), to.pos.z + 46) : from + (0, 0, 200);
		double k = min(1, t / double(lasts)), e = k * (0.3 + 0.7 * k), bow = sin(k * 180);
		Vector2 go = goal.xy - from.xy, side = go.Length() > 1 ? (go.y, -go.x).Unit() : (0, 0);
		SetOrigin(from + (goal - from) * e + (side * aside * bow, high * bow), true);
		A_SetScale((0.45 + 0.35 * min(1, k * 3)) * (1 - 0.75 * max(0, k - 0.75) * 4));
		if (t % 2 == 0) GleanArcade.Bits(pos, 1, 1, 1, 2, 12, 3, t / 2 % 2 ? 5 : 3);
		if (k < 1) return;
		GleanArcade.Bits(goal, 4, 4, 4, 4, 14, 4, 3);
		if (to) to.pressed = max(to.pressed, 8);
		Destroy();
	}
}
