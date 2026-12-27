// Gyro Lean: tells the player's chain about kills and about what flies past.
class GleanChainHandler : StaticEventHandler
{
	transient Array<Actor> shots;		// in the air right now

	override void WorldLoaded(WorldEvent e)
	{
		shots.Clear();
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (e.Thing && e.Thing.bMissile && !(e.Thing is "GleanXmasDeco")) shots.Push(e.Thing);
	}

	override void WorldTick()
	{
		if (shots.Size() == 0) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (mo) mo.CheckDodge(shots);
		for (int i = shots.Size() - 1; i >= 0; i--)
		{
			if (!shots[i] || !shots[i].bMissile) shots.Delete(i);
		}
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || m.player) return;
		// what killed it: you, your rocket or your barrel
		let mo = DoomPlayer(m.target);
		if (!mo || !mo.player) return;
		mo.ChainKill();
		if (mo.hopBurst > 0 && mo.player.ReadyWeapon is "Chainsaw")		// a charged saw spills health
		{
			for (int i = 0; i < 2 + mo.hopSpent; i++)
			{
				let b = Actor.Spawn("HealthBonus", m.pos + (0, 0, 24), ALLOW_REPLACE);
				if (!b) continue;
				b.ClearCounters();
				b.vel = (frandom[glean](-4, 4), frandom[glean](-4, 4), frandom[glean](3, 7));
			}
		}
	}
}
