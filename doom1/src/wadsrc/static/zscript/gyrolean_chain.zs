// Gyro Lean: tells the player's chain about kills, about what flies past and what that hits.
class GleanChainHandler : StaticEventHandler
{
	transient Array<Actor> shots;		// in the air right now
	transient Array<Actor> dodged;		// those that you leaned away from
	transient Array<Actor> spilled;		// whom the saw emptied
	transient Array<Actor> baited, shooters;	// who was hit by one, and whose it was
	transient Array<ArcadeSkin> skins;
	transient Array<Actor> popWho;		// who goes up in colours, and when
	transient Array<int> popAt;

	override void WorldLoaded(WorldEvent e)
	{
		shots.Clear();
		dodged.Clear();
		baited.Clear();
		shooters.Clear();
		spilled.Clear();
		popWho.Clear();
		popAt.Clear();
		skins.Clear();
		SetMusicVolume(Level.MusicVolume);
		let it = ThinkerIterator.Create("ArcadeSkin");		// from a savegame
		ArcadeSkin s;
		while (s = ArcadeSkin(it.Next())) skins.Push(s);
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (mo && e.IsSaveGame) mo.NotesOut();
		else if (mo) mo.NotesNew();
	}

	override void WorldUnloaded(WorldEvent e)
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo) return;
		bool still = mo.hopArcade && mo.health > 0;
		mo.ArcadeOff();
		DoomPlayer.ShowNote(3, still);		// the end of the level is burned by the dragon
	}

	// an ult hits someone
	void UltHit(DoomPlayer mo, Actor m, int damage)
	{
		let s = ArcadeSkin.Get(m);
		if (!s) return;
		s.Flat(3, random[Arcade](0, 5));
		if (s.hitTic > 0 && Level.maptime - s.hitTic < 5) return;
		s.hitTic = Level.maptime;
		Vector3 at = m.pos + (0, 0, m.height * frandom[Arcade](0.4, 0.8)) - (m.Vec2To(mo).Unit() * -(m.radius + 2), 0) + (frandom[Arcade](-6, 6), frandom[Arcade](-6, 6), 0);
		int power = GleanArcade.Power();
		GleanArcade.Show("ArcadeStar", at, clamp(0.4 + damage / 90., 0.45, 1.6) * (0.6 + 0.08 * power));
		GleanArcade.Bits(at, clamp(damage / 12, 2, 10) * (2 + power) / 6 + 1, 6, 6, 3, 18, 5);
		m.A_StartSound("glean/zap", CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, frandom[Arcade](0.8, 1.25));
	}

	// ... and he is gone: one after the other, each a step higher
	void UltKill(DoomPlayer mo, Actor m)
	{
		let s = ArcadeSkin.Get(m);
		if (s) s.Flat(3, 0);
		int at = popAt.Size() > 0 ? max(popAt[popAt.Size() - 1] + 2, Level.maptime + 3) : Level.maptime + 3;
		if (at > Level.maptime + 40) at = Level.maptime + 40;
		popWho.Push(m);
		popAt.Push(at);
		if (s) s.Flat(at - Level.maptime + 1, random[Arcade](0, 5));
	}

	void Pops()
	{
		static const Sound note[] = { "glean/burst1", "glean/burst2", "glean/burst3", "glean/burst4", "glean/burst5", "glean/burst6", "glean/burst7", "glean/burst8" };
		let mo = DoomPlayer(players[consoleplayer].mo);
		while (popWho.Size() > 0 && popAt[0] <= Level.maptime)
		{
			let m = popWho[0];
			popWho.Delete(0);
			popAt.Delete(0);
			if (!m || !mo) continue;
			double tall = m.default.height, size = clamp(tall / 56, 0.8, 2.4);
			Vector3 at = m.pos + (0, 0, tall * 0.5);
			int n = mo.hopCombo++;
			mo.hopComboTic = Level.maptime;
			mo.hopTopCombo = max(mo.hopTopCombo, mo.hopCombo);
			mo.hopScore += 10 * min(m.SpawnHealth(), 4000) / 2 * (n + 1);
			mo.hopLevelScore += 10 * min(m.SpawnHealth(), 4000) / 2 * (n + 1);
			mo.hopScoreTic = Level.maptime;
			int power = GleanArcade.Power();
			size *= 0.62 + 0.085 * power;
			// (the sword has made two of him: he goes by himself, gyrolean_sword.zs)
			if (mo.swTwos.Find(m) != mo.swTwos.Size()) mo.swTwos.Delete(mo.swTwos.Find(m));
			else
			{
				GleanArcade.Blast(at, size, int((6 + 5 * power) * size), n);
				GleanArcade.Chevrons(at, 0, -40, 1 + power, 6 + power * 0.7, 180, 24, 8 + power * 0.7);
			}
			m.A_StartSound(note[min(n, 7)], CHAN_AUTO, CHANF_DEFAULT, 1., 0.6, n < 8 ? 1. : min(1 + 0.03 * (n - 7), 1.35));
			let s = ArcadeSkin.Get(m, false);
			mo.LeakPush(16);
			if (s && mo.hopArcade)
			{
				s.gone = true;			// what is really left of him shows when the arcade is over
				s.far = mo.Distance2D(m);
			}
		}
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let mo = DoomPlayer(e.DamageSource);
		if (mo && e.Thing && e.Thing != mo && e.Thing.bIsMonster && e.Damage > 0) mo.ChainHit();
		if (mo && e.Thing && e.Thing != mo && e.Thing.bIsMonster && e.Damage > 0 && mo.Infused(e.Inflictor)) { if (mo.swTwos.Find(e.Thing) == mo.swTwos.Size()) UltHit(mo, e.Thing, e.Damage); }		// (he is two: nothing in front of that)
		else if (mo && e.Thing && e.Thing != mo && e.Thing.bIsMonster && e.Damage > 0 && (mo.hopLeakTic == Level.maptime || e.Inflictor && mo.Leaks(e.Inflictor))) mo.LeakHit(e.Thing, e.Damage);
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
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (mo && e.Thing)
		{
			if (mo.InHall())
			{
				if (e.Thing is "Blood" || e.Thing is "BloodSplatter")
				{
					GleanArcade.Bits(e.Thing.pos, 3, 4, 4, 3, 16, 4);
					e.Thing.A_SetRenderStyle(0, STYLE_None);
				}
				else if (ArcadeSkin.Double(e.Thing).Length() > 0) mo.ArcadeTurn(e.Thing, false);
			}
			else if (mo.hopArcade)
			{
				if (glean_leak && !mo.InLeak(e.Thing, 0))
				{
					if (ArcadeSkin.Double(e.Thing).Length() > 0) mo.hopTurning.Push(e.Thing);
				}
				else if (e.Thing is "Blood" || e.Thing is "BloodSplatter")
				{
					// no blood in there
					GleanArcade.Bits(e.Thing.pos, 2, 4, 5, 2, 16, 4);
					e.Thing.A_SetRenderStyle(0, STYLE_None);
				}
				else if (ArcadeSkin.Double(e.Thing).Length() > 0)
				{
					mo.ArcadeTurn(e.Thing, false);
					if (glean_leak) mo.hopTurning.Push(e.Thing);
				}
			}
			if (e.Thing.target == mo && !mo.UltOn() && mo.hopAltTic > 0 && Level.maptime - mo.hopAltTic < 60 && mo.Leaks(e.Thing) && !(e.Thing is "GleanPellet" && random[Arcade](0, 2))) ArcadeLeak.On(e.Thing, mo.hopAltOf);
			if (e.Thing.target == mo && e.Thing is "ID24IncineratorFlame" && mo.UltOn())
			{
				e.Thing.A_SetTranslation(String.Format("GleanHue%d", (Level.maptime / 2) % 6));
				e.Thing.A_SetRenderStyle(0.85, STYLE_Translucent);
			}
		}
		if (e.Thing && e.Thing.bMissile && !(e.Thing is "GleanXmasDeco")) shots.Push(e.Thing);
		// in his hall, once he has taken everything from you, they leave nothing behind (gyrolean_swarm.zs)
		if (mo && e.Thing && e.Thing.bDropped && (e.Thing is "Ammo" || e.Thing is "Weapon") && !Inventory(e.Thing).owner && mo.NothingFalls()) e.Thing.Destroy();
	}

	override void WorldTick()
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		Pops();
		for (int i = skins.Size() - 1; i >= 0; i--) if (!skins[i]) skins.Delete(i);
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
		// the arcade rolls in and out
		double went = mo ? (Level.maptime - mo.hopArcadeTic) / 16. : 1;
		bool see = mo && (mo.health > 0 || mo.hopTube > 0) && !automapactive && (glean_leak ? mo.hopLeak > 0 : mo.hopArcade || mo.hopArcadeTic > 0 && went < 1);
		PPShader.SetEnabled("gleanarcade", see);
		if (see)
		{
			went = clamp(went, 0, 1);
			PPShader.SetUniform1f("gleanarcade", "radius", glean_leak ? mo.hopLeak * (1 + 0.02 * sin(GleanArcade.Clock(Level.maptime * 9.))) : 0);
			PPShader.SetUniform1f("gleanarcade", "tick", GleanArcade.Clock(Level.maptime) % 35000);
			double up = tan(players[consoleplayer].FOV / 2) / 1.3333333;
			PPShader.SetUniform2f("gleanarcade", "tan", (up * Screen.GetWidth() / max(Screen.GetHeight(), 1), up));
			PPShader.SetUniform2f("gleanarcade", "turn", (mo.angle * (3.14159265 / 180), mo.pitch * (3.14159265 / 180)));
			PPShader.SetUniform3f("gleanarcade", "eye", (mo.pos.x - floor(mo.pos.x / 1280) * 1280, mo.pos.y - floor(mo.pos.y / 1280) * 1280, players[consoleplayer].viewz - mo.pos.z));
			PPShader.SetUniform1f("gleanarcade", "reach", glean_leak ? 2. : mo.hopArcade ? (went >= 1 ? 2. : went) : 1 - went);
			PPShader.SetUniform1f("gleanarcade", "powers", GleanArcade.Power() + floor(glean_arcade_far / 10) * 100);		// (two in one, see there)
			PPShader.SetUniform1f("gleanarcade", "time", GleanArcade.Clock(Level.maptime) % 35000 / 35.);
			PPShader.SetUniform3f("gleanarcade", "door", (0, 0, 0));
		}
		// before it, after it, and when it is taken away from you
		double hush = mo ? mo.Hush(1) : 0, hang = mo && mo.hopHangOf > 0 ? clamp(1.7 * mo.hopHang / mo.hopHangOf, 0, 1) : 0, stage = mo ? mo.TubeStage(0) : -1;
		double dreams = mo ? mo.DreamHush() : 0;
		double still = mo ? mo.StillHush() : 0;			// (pale, but not dark: nobody is in a hurry in there)
		if (still > 0) dreams *= 0.45;
		double dim = max(0.55 * hush, 0.24 * hang, stage >= 4 ? 0.52 : 0, 0.42 * dreams, 0.16 * still), grey = max(0.9 * hush, 0.5 * hang, stage >= 4 ? 0.7 : 0, 0.6 * dreams, 0.62 * still);
		PPShader.SetEnabled("gleanhush", dim > 0.005 && !automapactive);
		if (dim > 0.005)
		{
			PPShader.SetUniform1f("gleanhush", "dim", dim);
			PPShader.SetUniform1f("gleanhush", "grey", grey);
		}
		PPShader.SetEnabled("gleantube", stage >= 0 && stage < 90 && !menuactive);
		if (stage >= 0)
		{
			PPShader.SetUniform1f("gleantube", "stage", stage);
			PPShader.SetUniform1f("gleantube", "time", (Level.maptime % 35000) / 35.);
		}
		PPShader.SetEnabled("gleanspeed", rush > 0.02);
		if (rush <= 0.02) return;
		PPShader.SetUniform1f("gleanspeed", "strength", rush);
		PPShader.SetUniform1f("gleanspeed", "arrows", mo && mo.hopArcade ? clamp(max(mo.hopHeld, mo.hopPower), 1, 6) : 0);		// only the arcade has colours
		PPShader.SetUniform1f("gleanspeed", "time", (Level.maptime % 35000) / 35.);
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || m.player) return;
		// what killed it: you, your rocket or your barrel
		let you = DoomPlayer(players[consoleplayer].mo);
		if (you && you.InHall())
		{
			you.HallKill(m);
			return;
		}
		if (you && (you.hopArcade || m.target == you && you.Infused(e.Inflictor))) UltKill(you, m);
		let mo = DoomPlayer(m.target);
		if (!mo || !mo.player) return;
		mo.ChainKill();
		if (mo.hopUlt > 0) mo.UltFeed(m);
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
