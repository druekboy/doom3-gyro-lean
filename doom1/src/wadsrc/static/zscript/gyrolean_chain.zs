// Gyro Lean: tells the player's chain about kills, about what flies past and what that hits.
class GleanChainHandler : StaticEventHandler
{
	transient Array<Actor> shots;		// in the air right now
	transient Array<Actor> dodged;		// those that you leaned away from
	transient Array<Actor> spilled;		// whom the saw emptied
	transient Array<Actor> baited, shooters;	// who was hit by one, and whose it was

	override void WorldLoaded(WorldEvent e)
	{
		shots.Clear();
		dodged.Clear();
		baited.Clear();
		shooters.Clear();
		spilled.Clear();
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
		if (mo && mo.health > 0 && !automapactive && most > 11) want = clamp((mo.vel.xy.Length() - 9) / (most * 0.88 - 9), 0, 1) ** 0.7 * glean_speed_lines;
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
		if (mo.UltOn() && mo.player.ReadyWeapon is "Chainsaw" && !(m is "LostSoul") && spilled.Find(m) == spilled.Size())
		{
			spilled.Push(m);		// once: not again after an arch-vile
			mo.SawSpill(m);
		}
	}
}

// The burning chainsaw is where ammo comes from when the level has none left: every kill spills some, for the guns that
// need it most. If you are hurt there is health too.
extend class DoomPlayer
{
	void SawSpill(Actor m)
	{
		static const class<Ammo> kind[] = { "Clip", "Shell", "RocketAmmo", "Cell" };
		static const int part[] = { 10, 3, 1, 8 };		// one helping
		static const int usual[] = { 200, 50, 50, 300 };
		double have[4];
		for (int i = 0; i < 4; i++)
		{
			let a = FindInventory(kind[i]);
			have[i] = OwnsGunFor(kind[i]) && !(a && a.Amount >= a.MaxAmount) ? (a ? a.Amount : 0) / double(usual[i]) : 99;
		}
		int tough = m.SpawnHealth(), parts = tough <= 60 ? 1 : tough <= 200 ? 2 : tough <= 400 ? 3 : tough <= 700 ? 4 : tough <= 1000 ? 6 : 10;
		for (int n = 0; n < parts; n++)
		{
			int best = 0;
			for (int i = 1; i < 4; i++) if (have[i] < have[best]) best = i;
			if (have[best] >= 99) break;
			let a = Ammo(Spill(m, kind[best]));
			if (a) a.Amount = part[best];
			have[best] += part[best] / double(usual[best]);
		}
		int missing = 100 - health;
		if (missing <= 0) return;
		int bottles = min(missing / 2 + 1, (2 + parts) * (missing > 50 ? 2 : 1));
		for (int n = 0; n < bottles; n++) Spill(m, "GleanBottle");
	}

	bool OwnsGunFor(class<Ammo> kind)
	{
		for (let i = inv; i; i = i.inv)
		{
			let w = Weapon(i);
			if (w && w.AmmoType1 == kind) return true;
		}
		return false;
	}

	Actor Spill(Actor m, class<Actor> what)
	{
		let b = Spawn(what, m.pos + (0, 0, m.default.height * 0.5), NO_REPLACE);
		if (!b) return null;
		b.ClearCounters();
		b.bDropped = true;
		b.vel = (frandom[glean](-5, 5), frandom[glean](-5, 5), frandom[glean](4, 8));
		let f = GleanFetch(new("GleanFetch"));
		f.what = b;
		f.who = self;
		return b;
	}
}

class GleanBottle : HealthBonus
{
	Default
	{
		Inventory.Amount 2;
		Inventory.MaxAmount 100;
		-INVENTORY.ALWAYSPICKUP
		-COUNTITEM
	}
}

// what the saw spills comes to you, if you stay close
class GleanFetch : Thinker
{
	Actor what, who;
	int age;

	override void Tick()
	{
		if (!what || !who || who.health <= 0 || ++age > 35 * 6 || (Inventory(what) && Inventory(what).Owner))
		{
			Destroy();
			return;
		}
		if (age < 14) return;
		Vector3 way = what.Vec3To(who) + (0, 0, 6);
		double d = way.Length();
		if (d < 90)
		{
			what.Touch(who);		// before it is in your face
			if (!what || Inventory(what).Owner) return;
		}
		if (d > 360 || d < 1 || !what.CheckSight(who)) return;
		what.vel = way / d * min(10 + age * 0.5, 30);
	}
}
