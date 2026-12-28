// Gyro Lean: tells the player's chain about kills, about what flies past and what that hits.
class GleanChainHandler : StaticEventHandler
{
	transient Array<Actor> shots;		// in the air right now
	transient Array<Actor> dodged;		// those that you leaned away from
	transient Array<Actor> baited, shooters;	// who was hit by one, and whose it was

	override void WorldLoaded(WorldEvent e)
	{
		shots.Clear();
		dodged.Clear();
		baited.Clear();
		shooters.Clear();
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (dodged.Size() == 0 || !e.Thing || !e.Thing.bIsMonster || !e.Inflictor || e.Damage <= 0) return;
		int i = dodged.Find(e.Inflictor);
		if (i == dodged.Size()) return;
		dodged.Delete(i);
		if (!e.Inflictor.target || e.Inflictor.target == e.Thing) return;
		baited.Push(e.Thing);			// whether it takes offence shows a moment later
		shooters.Push(e.Inflictor.target);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		if (e.Thing && e.Thing.bMissile && !(e.Thing is "GleanXmasDeco")) shots.Push(e.Thing);
	}

	override void WorldTick()
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		for (int i = 0; i < baited.Size(); i++)
		{
			let m = baited[i];
			if (mo && m && shooters[i] && (m.health <= 0 || m.target == shooters[i])) mo.ChainBait();
		}
		baited.Clear();
		shooters.Clear();
		if (shots.Size() == 0) return;
		if (mo) mo.CheckDodge(shots, dodged);
		for (int i = shots.Size() - 1; i >= 0; i--)
		{
			if (!shots[i] || !shots[i].bMissile) shots.Delete(i);
		}
		for (int i = dodged.Size() - 1; i >= 0; i--)
		{
			if (!dodged[i]) dodged.Delete(i);		// an exploding one still counts
		}
	}

	// the picture stretches at speed
	transient ui double rush;

	override void UiTick()
	{
		let mo = gamestate == GS_LEVEL ? DoomPlayer(players[consoleplayer].mo) : null;
		double most = DoomPlayer.HOP_NOW * glean_move_six, want = 0;
		if (mo && mo.health > 0 && !automapactive && most > 11) want = clamp((mo.vel.xy.Length() - 10) / (most - 10), 0, 1) * glean_speed_lines;
		rush += clamp(want - rush, -0.06, 0.05);
		PPShader.SetEnabled("gleanspeed", rush > 0.02);
		if (rush <= 0.02) return;
		PPShader.SetUniform1f("gleanspeed", "strength", rush);
		PPShader.SetUniform1f("gleanspeed", "time", (Level.maptime % 35000) / 35.);
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || m.player) return;
		// what killed it: you, your rocket or your barrel
		let mo = DoomPlayer(m.target);
		if (!mo || !mo.player) return;
		mo.ChainKill();
		if (mo.UltOn() && mo.player.ReadyWeapon is "Fist") mo.UltFeed();
		if (mo.UltOn() && mo.player.ReadyWeapon is "Chainsaw")		// a charged saw spills health
		{
			for (int i = 0; i < 4; i++)
			{
				let b = Actor.Spawn("HealthBonus", m.pos + (0, 0, 24), ALLOW_REPLACE);
				if (!b) continue;
				b.ClearCounters();
				b.vel = (frandom[glean](-4, 4), frandom[glean](-4, 4), frandom[glean](3, 7));
			}
		}
	}
}
