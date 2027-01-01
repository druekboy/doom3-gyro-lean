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

	// ---- Draco breaks through, in the middle of it
	const SAVE_AT = 24;				// so little is left of you, then she comes
	const SAVE_LATEST = 800;		// ... or so many tics after it has begun, if you are that good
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

	// the first time you are to see all of it: until he is there they can hurt you, but they can't have you. He can
	int SwarmHurt(Actor source, int damage)
	{
		if (damage >= TELEFRAG_DAMAGE) return damage;
		if (hopScene == SCENE_Back) return BackHurt(damage);
		if (hopScene == SCENE_Still) return hopStillPart == STILL_Fight ? clamp(int(damage * 0.6), 1, 65) : 0;		// (one rocket isn't the end. Two are)
		// the second time somebody is watching. As soon as it is about to be over she begins, and until she is through you hold on by a thread
		if (hopScene == SCENE_Again && hopTries == 2 && hopHall && hopHall.heave < GleanHall.HEAVED)
		{
			if (damage >= health - SAVE_AT) HelpStart();
			if (hopHall.heave > 0) return min(damage, max(0, health - 7));
		}
		if (!hopDoomed) return hopScene == SCENE_Draco ? 0 : hopTries > 1 ? damage : min(damage, max(0, (health - 12 + 1) / 2));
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
