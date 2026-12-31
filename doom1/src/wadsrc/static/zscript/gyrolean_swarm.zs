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
