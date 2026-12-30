// Gyro Lean: more monsters, on every level and every difficulty, because the marine has so much more to throw at them.
// They stand next to those that the level already has. A level with few gets many, a level that is full already gets few.

// marks the ones that were added
class GleanMore : Inventory
{
	Default
	{
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

class GleanMoreHandler : EventHandler
{
	const MOST = 45;

	static bool On()
	{
		let cv = CVar.FindCVar('glean_more_monsters');
		return cv && cv.GetBool() && !deathmatch;
	}

	override void WorldLoaded(WorldEvent e)
	{
		let who = DoomPlayer(players[consoleplayer].mo);
		if (who && who.hopScene != DoomPlayer.SCENE_None) return;		// the first level as everybody remembers it
		if (e.IsSaveGame || e.IsReopen || !On() || gamestate != GS_LEVEL) return;

		Array<Actor> hosts;
		Array<Actor> keep;		// what must stay free: where things arrive
		int all = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor mo;
		while (mo = Actor(it.Next()))
		{
			if (mo is "TeleportDest") keep.Push(mo);
			if (!mo.bIsMonster || mo.health <= 0 || mo.bFriendly || mo.bCorpse) continue;
			all++;
			if (Kind(mo, 0)) hosts.Push(mo);
		}
		int skill = clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4);
		static const double share[] = { 0.35, 0.45, 0.6, 0.75, 0.6 };
		int want = min(int(ceil(all * share[skill] * clamp(1 - (all - 50) / 200., 0.15, 1))), MOST), made = 0;
		if (hosts.Size() == 0) return;
		if (all >= 4) want = max(want, 2 + skill);

		// everyone gets a chance before anyone gets a second one
		for (int i = hosts.Size() - 1; i > 0; i--)
		{
			int j = random[GleanMore](0, i);
			let swap = hosts[i];
			hosts[i] = hosts[j];
			hosts[j] = swap;
		}
		for (int round = 0; round < 3 && made < want; round++)
			for (int i = 0; i < hosts.Size() && made < want; i++)
				if (Place(hosts[i], Kind(hosts[i], skill), keep)) made++;
		Console.DebugPrintf(DMSG_NOTIFY, "GLMORE %s skill %d had %d wanted %d got %d", Level.MapName, skill, all, want, made);
	}

	// Who comes along: nobody bigger, and for the big ones something small. So no boss gets a twin, and there is more that pops
	static class<Actor> Kind(Actor mo, int skill)
	{
		if (mo.bBoss || mo.bBossDeath) return mo is "Fatso" || mo is "Arachnotron" || mo is "BaronOfHell" ? Small(mo) : null;
		Name n = mo.GetClassName();
		bool same = skill >= 3 && random[GleanMore](0, 99) < 35;
		switch (n)
		{
		case 'ShotgunGuy':		return random[GleanMore](0, 1) ? 'ShotgunGuy' : 'ZombieMan';
		case 'ChaingunGuy':		return same ? 'ChaingunGuy' : 'ShotgunGuy';
		case 'Cacodemon':		return same ? 'Cacodemon' : 'LostSoul';
		case 'PainElemental':	return 'LostSoul';
		case 'HellKnight':		return same ? 'HellKnight' : 'Demon';
		case 'Revenant':		return same ? 'Revenant' : 'DoomImp';
		case 'BaronOfHell':
		case 'Fatso':
		case 'Arachnotron':		return Small(mo);
		case 'Archvile':
		case 'CommanderKeen':	return null;
		}
		return mo.SpawnHealth() <= 200 ? mo.GetClass() : null;
	}

	static class<Actor> Small(Actor mo)
	{
		return mo is "Arachnotron" || random[GleanMore](0, 1) ? 'DoomImp' : 'Demon';
	}

	static bool Place(Actor host, class<Actor> type, Array<Actor> keep)
	{
		if (!type) return false;
		double first = random[GleanMore](0, 7) * 45, reach = host.radius + GetDefaultByType(type).radius;
		for (int i = 0; i < 24; i++)
		{
			double away = reach + 6 + (i / 8) * 28, angle = first + i * 45 + (i / 8) * 20;
			Vector2 to = Level.Vec2Offset(host.pos.xy, (cos(angle), sin(angle)) * away);
			if (!Level.IsPointInLevel((to, host.pos.z))) continue;
			let sec = Level.PointInSector(to);
			if (sec.damageamount > 0 && sec != host.CurSector) continue;
			let mo = Actor.Spawn(type, (to, host.bNoGravity ? host.pos.z : sec.floorplane.ZAtPoint(to)), ALLOW_REPLACE);
			if (!mo) return false;
			if (Fits(mo, host, keep))
			{
				mo.angle = host.angle;
				mo.bAmbush = host.bAmbush;
				mo.bDormant = host.bDormant;
				mo.GiveInventory("GleanMore", 1);
				return true;
			}
			mo.ClearCounters();
			mo.Destroy();
		}
		return false;
	}

	static bool Fits(Actor mo, Actor host, Array<Actor> keep)
	{
		if (!mo.TestMobjLocation()) return false;
		// on the same ground, not over an edge, and nothing between the two
		mo.FindFloorCeiling();
		if (!host.bNoGravity && (abs(mo.floorz - host.floorz) > 24 || mo.floorz - mo.dropoffz > 24)) return false;
		if (mo.ceilingz - mo.floorz < mo.height || !host.CheckSight(mo)) return false;
		Vector2 half = Level.Vec2Offset(host.pos.xy, Level.Vec2Diff(host.pos.xy, mo.pos.xy) * 0.5);
		if (!host.bNoGravity && abs(Level.PointInSector(half).floorplane.ZAtPoint(half) - host.floorz) > 24) return false;
		for (int i = 0; i < keep.Size(); i++) if (mo.Distance2D(keep[i]) < 72) return false;
		// never closer to where the marine begins than the one that it came with
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			double far = mo.Distance2D(players[i].mo);
			if (far < 400 && far < host.Distance2D(players[i].mo)) return false;
		}
		return true;
	}

	// they cost ammunition too: some leave a little behind
	override void WorldThingDied(WorldEvent e)
	{
		let mo = e.Thing;
		if (!mo || !mo.FindInventory("GleanMore") || mo is "ZombieMan" || mo is "ShotgunGuy" || mo is "ChaingunGuy" || mo is "WolfensteinSS") return;
		if (random[GleanMore](0, 99) >= 40) return;
		let p = players[consoleplayer].mo;
		bool shells = p && (p.FindInventory("Shotgun") || p.FindInventory("SuperShotgun")) && random[GleanMore](0, 1);
		mo.A_DropItem(shells ? "Shell" : "Clip", shells ? 2 : 5, 256);
	}
}
