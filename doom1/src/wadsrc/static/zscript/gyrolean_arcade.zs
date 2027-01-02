// Gyro Lean: the arrows are power from an arcade. It lights them, the gun they go into, whatever the gun does with
// them and, while an ult runs, the whole world. Everything here is for the eye and the ear; what hits and how hard is
// decided elsewhere.

class GleanArcade play
{
	clearscope static Color Hue(int i)
	{
		static const int c[] = { 0xff2438, 0xff8400, 0xffe81c, 0x28ec48, 0x1c96ff, 0xc440ff };
		return Color(c[((i % 6) + 6) % 6]);
	}

	// how many arrows are behind what happens right now, 1 to 6: that many colours it has, and that big it is
	clearscope static int Power()
	{
		let mo = DoomPlayer(players[consoleplayer].mo);
		return mo ? (mo.Theirs() ? 6 : clamp(mo.hopPower, 1, 6)) : 1;
	}

	// its picture in as many colours as there are arrows
	static void Tint(Actor a, String kind)
	{
		a.sprite = Actor.GetSpriteIndex(String.Format("GT%s%d", kind, Power()));
	}

	// Options: how lively. What flies about follows it, and its colors much later: they drift, they don't flicker
	clearscope static double Lively() { let c = CVar.FindCVar('glean_arcade_life'); return c ? clamp(c.GetFloat(), 0, 1) : 0.5; }
	clearscope static double Clock(double t) { double l = Lively(); return t * (0.05 + 0.95 * l * l * l); }
	clearscope static bool Loud()
	{
		return glean_arcade != 0;
	}

	// blocks of light that fly apart and fall
	static void Bits(Vector3 where, int count, double fast, double up, double wide = 8, int life = 26, double size = 6, int hue = -1)
	{
		int most = Power();
		if (!Loud()) count = (count + 1) / 2;
		double lively = Lively(), some = count * (0.28 + 0.72 * lively);
		count = int(some) + (frandom[Arcade](0, 1) < some - int(some));
		int drift = int(Clock(players[consoleplayer].mo ? players[consoleplayer].mo.Level.maptime : 0) * 0.3), near_ = lively > 0.7 ? most : min(most, 2);		// (two neighbors at a time, not all of them at once)
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		for (int i = 0; i < count; i++)
		{
			double way = frandom[Arcade](0, 360), go = fast * frandom[Arcade](0.25, 1);
			int h = hue >= 0 ? hue % most : (drift + random[Arcade](0, near_ - 1)) % most;
			p.texture = TexMan.CheckForTexture(String.Format(random[Arcade](0, 9) == 0 ? "GNA%dA0" : random[Arcade](0, 2) ? "GNB%dA0" : "GNB%dB0", h), TexMan.Type_Any);
			p.pos = where + (frandom[Arcade](-wide, wide), frandom[Arcade](-wide, wide), frandom[Arcade](-wide, wide));
			p.vel = (cos(way) * go, sin(way) * go, up * frandom[Arcade](0.2, 1.1));
			p.accel = (0, 0, -0.55);
			p.lifetime = int(life * frandom[Arcade](0.6, 1.1));
			p.size = size * frandom[Arcade](0.6, 1.3);
			p.sizestep = -p.size * 0.5 / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	// chevrons: the arrows come out of the gun again
	static void Chevrons(Vector3 where, double ang, double pitch, int count, double fast, double spread, int life = 14, double size = 13)
	{
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		for (int i = 0; i < count; i++)
		{
			double a = ang + frandom[Arcade](-spread, spread), b = pitch + frandom[Arcade](-spread, spread) * 0.45, v = fast * frandom[Arcade](0.55, 1);
			p.texture = TexMan.CheckForTexture(String.Format("GNA%dA0", i % Power()), TexMan.Type_Any);
			p.pos = where + (cos(a) * 30, sin(a) * 30, -sin(b) * 30);
			p.vel = (cos(a) * cos(b), sin(a) * cos(b), -sin(b)) * v;
			p.accel = -p.vel / (life * 1.3);
			p.lifetime = int(life * frandom[Arcade](0.7, 1.2));
			p.size = size * frandom[Arcade](0.7, 1.2);
			p.sizestep = -p.size * 0.6 / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	// the way of one shot: a row of blocks that goes out from the gun onwards
	static void Streak(Vector3 from, Vector3 to, int hue, double size = 3.4, double gap = 20)
	{
		Vector3 way = Level.Vec3Diff(from, to);
		int most = Power();
		size *= 0.6 + 0.09 * most;
		double far = way.Length();
		if (far < 40) return;
		way /= far;
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		int n = min(int((far - 30) / gap), Loud() ? 34 : 18);
		double step = (far - 30) / max(n, 1);
		for (int i = 0; i < n; i++)
		{
			p.texture = TexMan.CheckForTexture(String.Format("GNB%d%s0", (hue + i / 4) % most, i % 3 ? "B" : "D"), TexMan.Type_Any);
			p.pos = Level.Vec3Offset(from, way * (30 + step * (i + frandom[Arcade](-0.3, 0.3))));
			p.vel = way * 1.5;
			p.lifetime = 4 + i / 4;
			p.size = size * min(1, 0.35 + i * 0.09);		// thin where it leaves the gun: it is right before your eyes
			p.sizestep = -p.size * 0.7 / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	static Actor Show(class<Actor> what, Vector3 where, double size = 1)
	{
		let a = Actor.Spawn(what, where, NO_REPLACE);
		if (a) a.A_SetScale(size * (what is "ArcadeWave" ? 1 : 0.5 + 0.5 * Lively()));
		return a;
	}

	// light that dies away
	static void Flare(Vector3 where, int hue, double far, int life)
	{
		if (!Loud()) far *= 0.6;
		let l = GleanLight(Actor.Spawn("GleanLight", where, NO_REPLACE));
		if (!l) return;
		l.far = far;
		l.life = life;
		l.hue = hue;
	}

	// a cluster: the middle, a ring, blocks
	static void Blast(Vector3 where, double size, int bits, int hue = 0)
	{
		Show("ArcadeBlast", where, size);
		Show("ArcadeRing", where, size * 1.25);
		Bits(where, bits, 5 + 4 * size, 6 + 3 * size, 10 * size, 30, 5 + 2 * size);
		Flare(where, hue, 90 + 70 * size, 14);
	}
}

// Light of our own: around someone, or a flash that dies away. The engine keeps it alive where Doom's lights are off.
class GleanLight : PointLight
{
	Actor who;
	double far, up;
	int life, age, hue;
	bool warm;				// of a real fire
	bool sparks;			// off the gun: red, green and blue of what jumps over it
	Vector3 tone;

	Default
	{
		+DYNAMICLIGHT.NOSHADOWMAP
		+DYNAMICLIGHT.ATTENUATE
		+NOINTERACTION
	}

	static GleanLight On(Actor who, double far, double up, int hue = 0, bool warm = false)
	{
		let l = GleanLight(Spawn("GleanLight", who.pos + (0, 0, up), NO_REPLACE));
		if (!l) return null;
		l.who = who;
		l.far = far;
		l.up = up;
		l.hue = hue;
		l.warm = warm;
		return l;
	}

	void Shine(double reach, Color c)
	{
		args[0] = c.r;
		args[1] = c.g;
		args[2] = c.b;
		args[3] = max(int(reach), 1);
	}

	override void Tick()
	{
		if (isFrozen()) return;
		if (life <= 0 && !who || life > 0 && age >= life)
		{
			Destroy();
			return;
		}
		if (who) SetOrigin(who.pos + (0, 0, up), true);
		double left = life > 0 ? 1. - age / double(life) : 1.;
		if (sparks) Shine(far, Color(int(tone.x), int(tone.y), int(tone.z)));
		else if (warm) Shine(far * frandom[Arcade](0.82, 1), Color(255, 118, 34));
		else Shine(far * left ** 0.7, GleanArcade.Hue((hue + int(GleanArcade.Clock(age / 3.))) % GleanArcade.Power()));
		age++;
	}
}

class ArcadeFx : Actor
{
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+FORCEXYBILLBOARD
	}
}

class ArcadeStar : ArcadeFx { override void PostBeginPlay() { Super.PostBeginPlay(); GleanArcade.Tint(self, "S"); } States { Spawn: #### ABCDEFG 2 Bright; Stop; } }
class ArcadePuff : ArcadeFx { override void PostBeginPlay() { Super.PostBeginPlay(); GleanArcade.Tint(self, "P"); } States { Spawn: #### ABCDE 2 Bright; Stop; } }
class ArcadeBlast : ArcadeFx { override void PostBeginPlay() { Super.PostBeginPlay(); GleanArcade.Tint(self, "X"); } States { Spawn: #### AB 2 Bright; #### CDEFGHI 3 Bright; Stop; } }
class ArcadeRing : ArcadeFx
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "R");
	}
	int wait;
	override void Tick()
	{
		if (wait > 0)
		{
			wait--;
			alpha = 0;
			return;
		}
		alpha = 1;
		Super.Tick();
	}
	States { Spawn: #### ABCDEFGH 2 Bright; Stop; }
}
// flat on the ground
class ArcadeWave : ArcadeFx
{
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		GleanArcade.Tint(self, "R");
	}
	Default
	{
		-FORCEXYBILLBOARD
		+FLATSPRITE
	}
	override void Tick()
	{
		Super.Tick();
		if (!bDestroyed) A_SetScale(scale.x * 1.09);
	}
	States { Spawn: #### ABCDEFGH 2 Bright; Stop; }
}

// so that the engine knows the pictures
class ArcadeLoad : Actor
{
	States
	{
	Spawn:
		GNB0 ABCD 0; GNB1 ABCD 0; GNB2 ABCD 0; GNB3 ABCD 0; GNB4 ABCD 0; GNB5 ABCD 0;
		GNS2 ABCDEFG 0; GNS3 ABCDEFG 0; GNS4 ABCDEFG 0; GNS5 ABCDEFG 0; GNS6 ABCDEFG 0;
		GTS1 ABCDEFG 0; GTS2 ABCDEFG 0; GTS3 ABCDEFG 0; GTS4 ABCDEFG 0; GTS5 ABCDEFG 0; GTS6 ABCDEFG 0;
		GTR1 ABCDEFGH 0; GTR2 ABCDEFGH 0; GTR3 ABCDEFGH 0; GTR4 ABCDEFGH 0; GTR5 ABCDEFGH 0; GTR6 ABCDEFGH 0;
		GTX1 ABCDEFGHI 0; GTX2 ABCDEFGHI 0; GTX3 ABCDEFGHI 0; GTX4 ABCDEFGHI 0; GTX5 ABCDEFGHI 0; GTX6 ABCDEFGHI 0;
		GTO1 ABCDEF 0; GTO2 ABCDEF 0; GTO3 ABCDEF 0; GTO4 ABCDEF 0; GTO5 ABCDEF 0; GTO6 ABCDEF 0;
		GTP1 ABCDE 0; GTP2 ABCDE 0; GTP3 ABCDE 0; GTP4 ABCDE 0; GTP5 ABCDE 0; GTP6 ABCDE 0;
		GNA0 A 0; GNA1 A 0; GNA2 A 0; GNA3 A 0; GNA4 A 0; GNA5 A 0;
		Stop;
	}
}

// How someone or something looks right now: as itself, as its double from the arcade, in one flat colour for a moment,
// or not at all. When all of that is over it looks like before.
class ArcadeSkin : Thinker
{
	Actor who;
	TextureID pic;
	int style;
	double seen;
	bool bright, billboard;
	String kind;			// which double, empty = none
	bool masked, gone, monster;
	bool turned, stands;	// you see its back; it doesn't walk
	int flash, hue, hitTic, age;
	int shown;				// what is set right now
	double far;				// from where the wave begins

	static clearscope String DoubleOf(class<Actor> a)
	{
		static const Class<Actor> who[] = { "ChaingunGuy", "ShotgunGuy", "WolfensteinSS", "Zombieman", "DoomImp", "Spectre", "Demon", "LostSoul", "Cacodemon", "PainElemental",
			"HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "Archvile", "Cyberdemon", "SpiderMastermind" };
		static const String as[] = { "GUN", "SHO", "NAZ", "GRU", "IMP", "GHO", "PIG", "SOU", "EYE", "PAI", "HRN", "BAR", "BON", "FAT", "SPI", "FLM", "BIG", "MAS" };
		for (int i = 0; i < 18; i++) if (a is who[i]) return as[i];
		if (a is "CommanderKeen" || a is "BossBrain" || a is "BossEye") return "";
		let d = GetDefaultByType(a);
		return d.height > 90 ? "BIG" : d.bFloat ? "EYE" : d.height > 60 ? "HRN" : "IMP";
	}

	static clearscope String Double(Actor a)
	{
		if (!a || a.player || a.bDestroyed || a is "GleanSerpent" || a is "GleanSerpentPart") return "";		// (that one is what it is)
		if (a.bCorpse && a.bIsMonster) return "FLO";
		if (a.bIsMonster) return DoubleOf(a.GetClass());
		if (a.bMissile && a.target && a.target.bIsMonster) return "ORB";
		if (a is "ExplosiveBarrel" && a.health > 0) return "BOM";
		let i = Inventory(a);
		if (!i || i.owner) return "";
		if (i is "Health") return "HRT";
		if (i is "Armor") return "SHI";
		if (i is "Ammo" || i is "BackpackItem") return "GEM";
		if (i is "PowerupGiver") return "STA";
		return "";
	}

	static ArcadeSkin Get(Actor a, bool make = true)
	{
		let h = GleanChainHandler(StaticEventHandler.Find("GleanChainHandler"));
		if (!h || !a) return null;
		for (int i = h.skins.Size() - 1; i >= 0; i--) if (h.skins[i] && h.skins[i].who == a) return h.skins[i];
		if (!make) return null;
		let s = new("ArcadeSkin");
		s.who = a;
		s.pic = a.picnum;
		s.style = a.GetRenderStyle();
		s.seen = a.alpha;
		s.bright = a.bBright;
		s.billboard = a.bForceXYBillboard;
		s.monster = a.bIsMonster;
		h.skins.Push(s);
		return s;
	}

	void Mask()
	{
		kind = Double(who);
		masked = kind.Length() > 0;
	}

	void Flat(int tics, int color)
	{
		if (!GleanArcade.Loud()) return;
		flash = max(flash, tics);
		hue = color;
	}

	private void Look(int now)
	{
		if (now == shown && now != 1 && now != 2) return;
		shown = now;
		if (now == 0)				// as it was
		{
			who.picnum = pic;
			who.A_SetRenderStyle(seen, style);
			who.bBright = bright;
			who.bForceXYBillboard = billboard;
			return;
		}
		if (now == 3)
		{
			who.A_SetRenderStyle(0, STYLE_None);
			return;
		}
		if (masked)
		{
			bool hits = monster && who.health > 0 && (who.bSkullFly || who.MissileState && who.InStateSequence(who.CurState, who.MissileState) || who.MeleeState && who.InStateSequence(who.CurState, who.MeleeState));
			int step = (age / (kind == "ORB" ? 3 : stands ? 40 : 7)) & 1;
			TextureID back;
			if (turned) back = TexMan.CheckForTexture(String.Format("GC%s%s", kind, step ? "E" : "D"), TexMan.Type_Any);
			who.picnum = turned && back.IsValid() ? back : TexMan.CheckForTexture(String.Format("GC%s%s", kind, hits ? "C" : step ? "B" : "A"), TexMan.Type_Any);
		}
		who.bBright = true;
		if (now == 2)
		{
			who.SetShade(GleanArcade.Lively() < 0.7 || flash % 2 ? 0xfff4e0 : GleanArcade.Hue((hue + flash / 2) % GleanArcade.Power()));
			who.A_SetRenderStyle(1, STYLE_Stencil);
		}
		else who.A_SetRenderStyle(1, STYLE_Normal);
	}

	override void Tick()
	{
		if (!who)
		{
			Destroy();
			return;
		}
		if (Level.isFrozen()) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo || !mo.StillHolds()) age++;
		bool world = mo && mo.hopArcade;
		// the wave has come back past it, or it has left the leak
		if ((masked || gone) && (glean_leak ? !mo || !mo.InLeak(who, 20) : !world && (!mo || Level.maptime - mo.hopArcadeTic > far / 110.)))
		{
			if (gone || kind != "FLO" && kind != "ORB" && age % 2 == 0) GleanArcade.Bits(who.pos + (0, 0, who.height * 0.5), gone ? 5 : 3, 3, 4, 6, 14, 4);
			masked = gone = false;
		}
		if (masked)
		{
			let i = Inventory(who);
			if (i && i.owner) masked = false;
			else if (kind == "BOM" && who.health <= 0)
			{
				masked = false;
				GleanArcade.Blast(who.pos + (0, 0, 20), 1.1, 24, age);
			}
			else if (kind == "ORB" && !who.bMissile)
			{
				masked = false;
				GleanArcade.Show("ArcadePuff", who.pos, 1.3);
				gone = true;
			}
		}
		if (gone && monster && who.health > 0) gone = false;		// an arch-vile was here
		if (gone) Look(3);
		else if (flash > 0) Look(2);
		else if (masked) Look(1);
		else
		{
			Look(0);
			Destroy();
			return;
		}
		if (flash > 0) flash--;
	}
}

extend class DoomPlayer
{
	// --- the arrows go into the gun: pulled back, down, locked in one after the other. The last one hangs for a moment.
	int hopPower;					// 1 to 6: what everything you see scales with
	void PowerThink()
	{
		// a timed one gets smaller as its arrows burn down
		hopPower = clamp(hopWind > 0 ? hopLocked : hopUlt > 0 ? hopChain : hopArcade || hopCharge > 0 || hopGlow > 40 ? hopSpent : hopHeld, 1, 6);
	}

	int hopWind, hopWindOf;			// tics into it, and how many arrows
	bool hopWindAir;				// the fists wait in the air
	Weapon hopWindGun;
	int hopLockTic, hopLocked;		// when the last one locked in, and how many have
	double hopDip, hopDipping;		// how far the gun is pushed down, and how fast

	// The sword takes its time: it goes up, the arrows come down to it, the last one hangs over the point and waits until you can't any more.
	// (With one or two it is as quick as any other: you parry with those.) And then, as soon as she is what she is in there, she sets fire to it
	bool hopWindSteel;
	clearscope static int LockAt(int of, int i, bool steel = false)
	{
		if (steel)
		{
			static const int slow[] = { 9, 13, 17, 21, 24 };
			static const int late[] = { 6, 12, 20, 26, 31, 37 };
			return i >= of - 1 ? late[clamp(of, 1, 6) - 1] : slow[clamp(i, 0, 4)] - (of < 3 ? 3 : 0);
		}
		static const int at[] = { 5, 9, 13, 16, 19 };
		static const int last[] = { 5, 10, 14, 18, 22, 26 };
		return i >= of - 1 ? last[clamp(of, 1, 6) - 1] : at[clamp(i, 0, 4)];
	}

	const LIT_AT = 12;				// so long after the ult has begun she is the other one
	clearscope static int LitOver(int of) { return LIT_AT + 6 + 2 * clamp(of, 1, 6); }
	int hopLitTic;					// when this ult began
	bool Ignites() { return SwordUp() && hopWind <= 0 && UltOn() && Level.maptime - hopLitTic < LitOver(hopUltOf); }
	clearscope static int WindOver(int of, bool steel = false)
	{
		if (steel)
		{
			static const int burnt[] = { 11, 18, 27, 33, 39, 46 };
			return burnt[clamp(of, 1, 6) - 1];
		}
		// what is between the last lock and this is silence
		static const int over[] = { 8, 14, 21, 27, 33, 40 };
		return over[clamp(of, 1, 6) - 1];
	}

	void WindStart(Weapon w, int n)
	{
		hopWind = 1;
		hopWindOf = n;
		hopWindTic = Level.maptime + 1;
		hopWindGun = w;
		hopWindSteel = SwordUp();
		hopLocked = 0;
		hopWindAir = w is "Fist" && pos.z > floorz + 8 && !bOnMobj && waterlevel < 2;
		player.refire = 0;
		w.bAltFire = false;
		player.extralight = 0;
		player.SetPsprite(PSP_FLASH, null);
		player.SetPsprite(PSP_WEAPON, w.GetReadyState());
		// the BFG warms up meanwhile
		if (w is "BFG9000") A_StartSound("weapons/bfgf", CHAN_WEAPON, CHANF_DEFAULT, 0.8, ATTN_NORM, clamp(30. / (WindOver(n) + 6), 0.8, 1.8));
	}

	// Nothing gets through while the arrows fly in. It breaks on you, and you hear and see that it did
	int hopWardTic;
	bool Warded(Actor inflictor, Actor source, int damage, int flags)
	{
		// (and while you still hold it up, and it catches fire)
		if (hopWind <= 0 && !(swRaised >= Level.maptime - 1 && Ignites()) || health <= 0 || damage >= TELEFRAG_DAMAGE || flags & DMG_FORCED) return false;
		if (damage <= 0 || Level.maptime - hopWardTic <= 2 && hopWind > 1) return true;
		hopWardTic = Level.maptime;
		Actor from = inflictor && inflictor != source ? inflictor : source;
		double way = from ? AngleTo(from) : self.angle;
		// (only steel does that)
		if (source && source != self && SwordUp() && hopWind > 0 && hopParryTic < hopWindTic && hopWind <= ParryWindow(hopWindOf)) Parry(inflictor, source, way);
		else
		{
			GleanArcade.Bits(pos + (AngleToVector(way, radius + 14), height * 0.7), 5, 4, 4, 3, 16, 4);
			A_StartSound("glean/tink", CHAN_AUTO, CHANF_DEFAULT, 0.6, ATTN_NORM, 1.25);
		}
		return true;
	}

	// ... and what hits you right at the start of it is parried. How long that is, in tics: by difficulty and by arrows. One
	// arrow needs nerves, six forgive a lot
	int hopWindTic, hopParryTic, hopParryOf, hopParryFrom, hopStop;
	static int ParryWindow(int arrows)
	{
		static const int tics[] = {
			8, 12, 16, 20, 24, 28,
			7, 10, 13, 16, 19, 22,
			6, 8, 10, 12, 15, 18,
			4, 6, 8, 10, 12, 15,
			4, 6, 8, 10, 12, 15 };
		return tics[clamp(G_SkillPropertyInt(SKILLP_ACSReturn), 0, 4) * 6 + clamp(arrows, 1, 6) - 1];
	}

	void Parry(Actor shot, Actor who, double way)
	{
		int n = clamp(hopWindOf, 1, 6);
		hopParryTic = Level.maptime;
		hopParryOf = n;
		hopParryFrom = int(way);
		// the harder it was, the more it is worth. Few arrows: one more, for this very ult
		if (n <= 3)
		{
			hopChain = min(max(hopChain, n) + 1, HOP_MOST);
			hopHeld = max(hopHeld, hopChain);
			hopGrewTic = Level.maptime;
		}
		// steel on steel: everything stops for a moment
		hopStop = 5;
		Level.SetFrozen(true);
		Vector3 at = pos + (AngleToVector(way, radius + 20), height * 0.72);
		GleanArcade.Show("ArcadeStar", at, 1.5);
		GleanArcade.Bits(at, 26 - 2 * n, 13, 8, 4, 24, 6);
		GleanArcade.Flare(at, n, 260, 9);
		A_QuakeEx(2.4, 2.4, 2.4, 9, 0, 64, "", QF_SCALEDOWN);
		hopDipping -= 16;
		Impact(who, 1);
		player.BonusCount = max(player.BonusCount, 10);
		A_StartSound("glean/clash", CHAN_AUTO, CHANF_DEFAULT, 1, ATTN_NORM, 1.12 - 0.04 * n);
		if (n <= 3) A_StartSound("glean/clashup", CHAN_AUTO, CHANF_DEFAULT, 0.8, ATTN_NORM, n == 1 ? 1 : n == 2 ? 1.1225 : 1.2599);
		// and back it goes
		if (shot && shot != who && shot.bMissile)
		{
			let back = SpawnMissile(who, shot.GetClass());
			if (back)
			{
				back.vel *= 1.6;
				back.target = self;
			}
		}
		else if (Distance2D(who) < who.radius + 110)
		{
			who.Thrust(clamp(1400. / max(who.mass, 100), 1, 14), way);
			State pain = who.FindState("Pain");
			if (pain && who.health > 0 && !who.bBoss) who.SetState(pain);
		}
	}

	void StopThink()
	{
		ImpactThink();
		if (hopStop > 0 && --hopStop == 0) Level.SetFrozen(false);
	}

	void WindThink()
	{
		if (hopWind <= 0) return;
		let w = player.ReadyWeapon;
		let psp = player.FindPSprite(PSP_WEAPON);
		if (health <= 0 || !w || w != hopWindGun || !psp || hopChain < 1)
		{
			hopWind = 0;
			return;
		}
		int n = hopWindOf;
		psp.tics = -1;			// the gun waits
		player.cmd.buttons &= ~BT_ATTACK;
		player.WeaponState &= ~(WF_WEAPONREADY | WF_WEAPONREADYALT);
		ChainHold();
		hopKeep = max(hopKeep, 35);
		if (hopWindAir)
		{
			// one long moment at the top of the leap
			vel.z = max(vel.z * 0.6, 0.4);
			vel.xy *= 0.95;
			hopKeep = max(hopKeep, 50);
		}
		static const Sound locks[] = { "glean/lock1", "glean/lock2", "glean/lock3", "glean/lock4", "glean/lock5", "glean/lock6" };
		for (int i = 0; i < n; i++)
		{
			int at = LockAt(n, i, hopWindSteel);
			if (hopWind == at - 4) A_StartSound(locks[i], CHAN_AUTO, CHANF_DEFAULT, 0.85);
			if (hopWindSteel && n > 2 && i == n - 1 && hopWind == at - 12) A_StartSound("glean/hang", CHAN_AUTO, CHANF_DEFAULT, 0.9, ATTN_NORM, 0.45 + 0.03 * n);
			else if (!hopWindSteel && n > 2 && i == n - 1 && hopWind == at - 7) A_StartSound("glean/hang", CHAN_AUTO, CHANF_DEFAULT, 0.7, ATTN_NORM, 0.8 + 0.07 * n);
			if (hopWind != at) continue;
			hopLocked = i + 1;
			hopLockTic = Level.maptime + 1;
			hopDipping += 5 + 1.2 * i;		// it hits
			double shake = 0.6 + 0.25 * i;
			if (hopWindSteel && i == n - 1)
			{
				// whole, as far as it goes
				hopWhole = Level.maptime;
				A_StartSound("glean/reforged", CHAN_AUTO, CHANF_UI, 0.5 + 0.08 * n, ATTN_NONE, 1.2 - 0.033 * n);
				shake *= 1.6;
				SwView(0, 26 + 8 * n, (n & 1) ? 0.8 : -0.8, 0.8);
			}
			A_QuakeEx(shake, shake, shake, 4, 0, 64, "", QF_SCALEDOWN);
			GleanArcade.Flare(pos + (AngleToVector(angle, 26), height * 0.6), i, 60 + 14 * i, 7);
		}
		if (hopWindSteel)
		{
			if (hopWind == max(2, WindOver(n, true) - 9)) A_StartSound("glean/ladyinhale", CHAN_AUTO, CHANF_UI, 0.3 + 0.06 * n, ATTN_NONE, n < 3 ? 1.5 : 1);
		}
		// a parry gets its moment before the ult goes off over it
		if (hopWind >= WindOver(n, hopWindSteel) && hopParryTic >= hopWindTic && Level.maptime - hopParryTic < 15) return;
		if (++hopWind > WindOver(n, hopWindSteel))
		{
			hopWind = 0;
			bool parried = hopParryTic >= hopWindTic;
			SpendNow(w, parried && n <= 3 ? n + 1 : n);
			// with many arrows it only burns a little longer
			if (parried && n > 3) hopUltAge = -5 * (8 - n);
		}
	}

	// the gun gives way and comes back, like something on a spring
	void DipThink()
	{
		if (hopDip == 0 && hopDipping == 0) return;
		let psp = player.FindPSprite(PSP_WEAPON);
		let w = player.ReadyWeapon;
		State down = w ? w.FindState("Deselect") : null, up = w ? w.FindState("Select") : null;
		bool moves = SwordUp() || !psp || !psp.CurState || !w || player.PendingWeapon != WP_NOCHANGE || hopKicking > 0 || health <= 0
			|| up && psp.CurState.InStateSequence(up) || down && psp.CurState.InStateSequence(down);
		hopDip += hopDipping;
		hopDipping = hopDipping * 0.62 - hopDip * 0.2;
		if (abs(hopDip) < 0.4 && abs(hopDipping) < 0.4) hopDip = hopDipping = 0;
		// these shake by themselves
		if (moves || UltOn() && (w is "Chaingun" || w is "PlasmaRifle" || w is "Pistol")) return;
		double tremble = hopWind > 0 && hopLocked > 0 ? hopLocked * 0.22 : 0;
		psp.y = WEAPONTOP + max(hopDip, -3) + frandom[Arcade](0, tremble);
		psp.x = tremble > 0 ? frandom[Arcade](-tremble, tremble) : 0;
	}

	// what the moment of any ult looks like
	void UltShow(int n)
	{
		static const Sound go[] = { "glean/ult1", "glean/ult2", "glean/ult3", "glean/ult4", "glean/ult5", "glean/ult6" };
		A_StartSound(go[clamp(n, 1, 6) - 1], CHAN_AUTO, CHANF_DEFAULT, 1.);
		hopPower = n;
		BackUlt(n);
		hopLevelUlts++;
		ShowNote(5, 1);
		hopDipping += 8 + 3 * n;
		double slope = BulletSlope();
		Vector3 eye = (pos.xy + LeanBody(self), player.viewz - 8), way = (AngleToVector(angle, cos(slope)), -sin(slope));
		// rings one behind the other, down the way it goes
		for (int i = 0; i < 1 + n / 2; i++)
		{
			let r = ArcadeRing(GleanArcade.Show("ArcadeRing", Level.Vec3Offset(eye, way * (90 + 85 * i)), 0.75 + 0.16 * i + 0.05 * n));
			if (r)
			{
				r.wait = i * 2;
				r.vel = way * 6 + vel;
			}
		}
		GleanArcade.Chevrons(eye, angle, slope, 6 * n, 24 + 4 * n, 16 + 3 * n);
		GleanArcade.Show("ArcadeWave", (pos.xy, floorz + 1), 0.8 + 0.3 * n);
		GleanArcade.Flare(pos + (AngleToVector(angle, 40), height * 0.6), 0, 130 + 28 * n, 10 + 2 * n);
	}

	// --- the arcade: the world for as long as an ult runs, and for a moment around a big shot
	bool hopArcade;
	int hopArcadeTic;				// when it came or went
	int hopArcadeLeft;				// tics that a shot keeps it
	int hopNeonTic;					// what you hit in this tic is hit by an ult
	bool hopTune;
	double hopTuneLoud;
	Array<Actor> hopTurning;			// who still turns into his double
	int hopTally, hopTallyTic, hopTallyCombo, hopTopCombo;
	bool hopTallyBest;
	int hopScore, hopCombo, hopComboTic, hopScoreTic;
	const HOP_TUNE = 5610;

	void ArcadeThink()
	{
		if (hopTube > 0)
		{
			TubeThink();
			return;
		}
		if (hopScene == SCENE_Rewind)
		{
			// it is all there is, and it runs out (gyrolean_rewind.zs)
			if (hopArcade != (hopLeak > 0)) hopArcadeTic = Level.maptime;
			hopArcade = hopLeak > 0;
			return;
		}
		if (health <= 0 && hopArcade)
		{
			TubeStart();
			return;
		}
		if (hopArcadeLeft > 0) hopArcadeLeft--;
		bool want = glean_arcade_world && health > 0 && (hopUlt > 0 || hopArcadeLeft > 0) && !(hopScene == SCENE_Still && hopStillPart >= STILL_Joy);		// (when it is won it is a hall again, and the hall is beautiful)
		if (want != hopArcade)
		{
			hopArcade = want;
			hopArcadeTic = Level.maptime;
			hopTurning.Clear();
			if (want)
			{
				hopScore = hopParryTic >= hopWindTic && hopWindTic > 0 && Level.maptime - hopParryTic < 60 ? 500 * (7 - clamp(hopParryOf, 1, 6)) : 0;
				hopTopCombo = 0;
				if (hopScore > 0) hopScoreTic = Level.maptime;
				hopTallyTic = 0;
				A_StartSound("glean/warpin", CHAN_AUTO, CHANF_DEFAULT, 0.6);
				let it = ThinkerIterator.Create("Actor", STAT_DEFAULT);
				Actor a;
				while (a = Actor(it.Next())) if (ArcadeSkin.Double(a).Length() > 0) hopTurning.Push(a);
				it = ThinkerIterator.Create("Inventory");
				while (a = Actor(it.Next())) if (ArcadeSkin.Double(a).Length() > 0 && hopTurning.Find(a) == hopTurning.Size()) hopTurning.Push(a);
			}
			else if (health > 0)
			{
				A_StartSound("glean/warpout", CHAN_AUTO, CHANF_DEFAULT, 0.6);
				HangStart(hopSpent);
				NotesOut();
				if (hopScore > 0 && hopTopCombo > 1)
				{
					hopTally = hopScore;
					hopTallyCombo = hopTopCombo;
					hopTallyBest = hopScore > HiScore(0);
					hopTallyTic = Level.maptime;
					HiScore(hopScore);
					if (hopTallyBest) A_StartSound("glean/pop", CHAN_AUTO, CHANF_DEFAULT, 0.7);
				}
			}
		}
		if (glean_leak) LeakThink();
		else if (hopArcade)
		{
			double front = (Level.maptime - hopArcadeTic) * 110;
			for (int i = hopTurning.Size() - 1; i >= 0; i--)
			{
				let a = hopTurning[i];
				double far = a ? Distance2D(a) : 0;
				if (a && far > front) continue;
				hopTurning.Delete(i);
				if (a) ArcadeTurn(a, far < 1200 && CheckSight(a));
			}
		}
		if (hopComboTic > 0 && Level.maptime - hopComboTic > 70) hopCombo = 0;

		// The arcade plays the level's own song (GyroLean_Music). Only where that is a recording it brings its own tune
		bool tune = hopArcade && hopUlt > 0 && LevelSong() == 2;
		if (tune && !hopTune)
		{
			A_StartSound("glean/theme", HOP_TUNE, CHANF_LOOPING | CHANF_NOSTOP, 0.01, ATTN_NONE);
			hopTuneLoud = 0;
		}
		if (tune || hopTuneLoud > 0)
		{
			hopTuneLoud = clamp(hopTuneLoud + (tune ? 0.1 : -0.12), 0, 1);
			A_SoundVolume(HOP_TUNE, (0.55 + 0.07 * hopPower) * hopTuneLoud);
			A_SoundPitch(HOP_TUNE, tune && hopUlt < ULT_ARROW ? 1.122 : 1.);		// a tone up: it runs out
			SetMusicVolume(Level.MusicVolume * (1 - 0.93 * hopTuneLoud));
			if (hopTuneLoud <= 0) A_StopSound(HOP_TUNE);
		}
		hopTune = tune;
	}

	// --- the arcade leaks out around you, as far as your arrows reach. It is not steady: it breathes, a kill pushes it out,
	// and it falls back as they burn down
	double hopLeak, hopLeakGo;
	bool hopLeakLoud;
	const HOP_FIRE = 5611;
	double LeakReach() const
	{
		static const double far[] = { 70, 140, 200, 270, 390, 520, 900 };
		if (!hopArcade) return 0;
		// slowly at first, and then it falls in on you
		double most = max(1, hopUltOf), n = hopUlt > 0 ? most * (clamp(hopUlt / (most * ULT_ARROW), 0, 1) ** 0.6) : clamp(hopSpent, 1, 6) * min(1, hopArcadeLeft / 12.);
		n = clamp(n, 0, 6);
		int i = min(int(n), 5);
		return far[i] + (far[i + 1] - far[i]) * (n - i);
	}

	void LeakThink()
	{
		double want = LeakReach();
		hopLeakGo = hopLeakGo * 0.74 + (want - hopLeak) * (want > hopLeak ? 0.11 : 0.07);
		hopLeak = max(0, hopLeak + hopLeakGo);
		if (want <= 0 && hopLeak < 12) hopLeak = hopLeakGo = 0;
		// you hear its fire, louder and higher the closer it comes
		if (hopLeak > 0)
		{
			if (!hopLeakLoud) A_StartSound("glean/leakin", CHAN_AUTO, CHANF_DEFAULT, 0.45 + 0.05 * hopPower);
			A_StartSound("glean/leakfire", HOP_FIRE, CHANF_LOOPING | CHANF_NOSTOP, 0.01, ATTN_NONE);
			double close = clamp(1 - (hopLeak - 60) / 500, 0, 1);
			A_SoundVolume(HOP_FIRE, 0.16 + 0.30 * close + min(abs(hopLeakGo) / 160, 0.2));
			A_SoundPitch(HOP_FIRE, 0.85 + 0.45 * close * close);
		}
		else if (hopLeakLoud)
		{
			A_StopSound(HOP_FIRE);
			A_StartSound("glean/leakout", CHAN_AUTO, CHANF_DEFAULT, 0.5);
		}
		hopLeakLoud = hopLeak > 0;
		if (hopLeak <= 0) return;
		for (int i = hopTurning.Size() - 1; i >= 0; i--)
		{
			let a = hopTurning[i];
			if (!a) hopTurning.Delete(i);
			else if (InLeak(a, 0)) ArcadeTurn(a, CheckSight(a));
		}
	}

	void LeakStop()
	{
		hopLeak = hopLeakGo = 0;
		hopLeakLoud = false;
		A_StopSound(HOP_FIRE);
	}

	void LeakPush(double by) { hopLeakGo += by * (0.35 + hopLeak / 700); }

	clearscope bool InLeak(Actor a, double more) const
	{
		if (InHall()) return a != null;			// in there everybody is made of pixels
		return a && hopLeak > 0 && Distance2D(a) - a.radius * 0.5 < hopLeak + more;
	}

	void ArcadeTurn(Actor a, bool seen)
	{
		let s = ArcadeSkin.Get(a);
		if (!s || s.masked) return;
		s.far = Distance2D(a);
		s.Mask();
		if (!s.masked) return;
		if (seen && a.bIsMonster && a.health > 0)
		{
			s.Flat(4, random[Arcade](0, 5));
			GleanArcade.Bits(a.pos + (0, 0, a.height * 0.5), 2 + hopPower, 4, 5, a.radius * 0.6, 16, 4);
		}
	}

	// --- light around you: soft, only as far as the gun would reach with a lamp in its barrel
	Actor hopShine;
	void ShineThink()
	{
		// before the arcade: nothing but what the sparks on the gun give off
		bool own = !hopArcade && hopUlt <= 0 && hopWind <= 0 && hopGlow <= 60;
		static const double most[] = { 0, 0, 0, 50, 64, 82, 108 };
		double far = 0;
		if (health > 0)
		{
			if (!own) far = most[clamp(hopChain, 0, 6)];
			if (hopUlt > 0) far = 56 + 11 * hopPower;
			else if (hopWind > 0) far = 60 + 12 * hopLocked;
			else if (hopGlow > 60) far = max(far, hopGlow * 0.4);
		}
		let l = GleanLight(hopShine);
		if (own && health > 0)
		{
			Color c;
			double k;
			[c, k] = GunSparks();
			// up at once, down more slowly, and the colour slides: no strobe
			double want = k * most[clamp(max(hopChain, 3), 0, 6)] * 1.35;
			far = l ? (want > l.far ? l.far + (want - l.far) * 0.7 : l.far * 0.8) : want * 0.7;
			if (far < 6) far = 0;
			if (far > 0)
			{
				if (!l) hopShine = l = GleanLight.On(self, far, height * 0.7);
				if (!l) return;
				Vector3 to = (c.r, c.g, c.b);
				if (k > 0) l.tone = l.sparks && l.tone.Length() > 1 ? l.tone + (to - l.tone) * 0.6 : to;
				l.sparks = true;
				l.far = far;
				return;
			}
		}
		if (l) l.sparks = false;
		if (far <= 0)
		{
			if (l) l.Destroy();
			return;
		}
		if (!l)
		{
			l = GleanLight.On(self, 1, height * 0.7);
			hopShine = l;
			if (!l) return;
		}
		l.far += (far * frandom[Arcade](0.93, 1.05) - l.far) * 0.35;
	}

	void ArcadeOff()
	{
		if (hopTube > 0) return;
		hopHang = 0;
		hopWind = 0;
		hopUlt = 0;
		hopArcadeLeft = 0;
		ArcadeThink();
		ShineThink();
	}

	bool Infused(Actor by)
	{
		return hopArcade || hopNeonTic == Level.maptime || UltOn() || by && (by is "GleanPinball" || by is "GleanRocket" || by is "GleanBFGBall" || by is "GleanWave" || by is "GleanBladeBall");
	}

	// one bullet of an ult, for the eye
	void UltTrace(double ang, double slope, int hue, double size = 3.4, bool puff = true)
	{
		Vector3 eye = (pos.xy + LeanBody(self), player.viewz - 10);
		FLineTraceData hit;
		LineTrace(ang, 2048, slope, 0, player.viewz - pos.z - 4, 0, 0, hit);
		Vector3 end = hit.HitType == TRACE_HitNone ? Level.Vec3Offset(eye, (AngleToVector(ang, cos(slope)), -sin(slope)) * 2048) : hit.HitLocation;
		GleanArcade.Streak(eye, end, hue, size);
		if (puff && hit.HitType != TRACE_HitNone && hit.HitType != TRACE_HitActor) GleanArcade.Show("ArcadePuff", end - (AngleToVector(ang, 5), 0), 0.5 + 0.09 * hopPower);
	}
}

// --- moving with arrows: a slide smears their colours over the ground, a hop splashes
class ArcadeSmear : ArcadeFx
{
	Default
	{
		-FORCEXYBILLBOARD
		+FLATSPRITE
	}

	static void Lay(DoomPlayer mo, Vector2 at, double way, int stripes)
	{
		let s = Spawn("ArcadeSmear", (at, mo.floorz + 0.4 + 0.08 * random[Arcade](0, 5)), NO_REPLACE);
		if (!s) return;
		s.angle = way;
		static const StateLabel look[] = { "Two", "Three", "Four", "Five", "Six" };
		s.SetStateLabel(look[clamp(stripes, 2, 6) - 2]);
		s.tics += 5 * stripes;			// the more there are the longer it stays
	}

	// it goes with the arcade
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo || !mo.hopArcade) Destroy();
	}

	States
	{
	Spawn:
	Two:
		GNS2 A 3 Bright; GNS2 B 14 Bright; GNS2 CDEFG 4 Bright; Stop;
	Three:
		GNS3 A 3 Bright; GNS3 B 14 Bright; GNS3 CDEFG 5 Bright; Stop;
	Four:
		GNS4 A 3 Bright; GNS4 B 14 Bright; GNS4 CDEFG 6 Bright; Stop;
	Five:
		GNS5 A 3 Bright; GNS5 B 14 Bright; GNS5 CDEFG 7 Bright; Stop;
	Six:
		GNS6 A 3 Bright; GNS6 B 14 Bright; GNS6 CDEFG 8 Bright; Stop;
	}
}

// drops that jump out of a splash and hop once on the ground
class ArcadeDrip : ArcadeFx
{
	Default
	{
		-NOINTERACTION
		-NOGRAVITY
		+MISSILE
		+THRUACTORS
		+NOTELEPORT
		Radius 2;
		Height 2;
		Gravity 0.7;
		BounceType "Doom";
		BounceFactor 0.45;
		WallBounceFactor 0.5;
		BounceCount 2;
		+CANBOUNCEWATER
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		special2 = random[Arcade](0, GleanArcade.Power() - 1);
		sprite = GetSpriteIndex("GNB" .. special2);
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || isFrozen()) return;
		if (GetAge() > 22) A_SetScale(scale.x * 0.86);
		if (GetAge() > 34) Destroy();
	}

	States
	{
	Spawn:
		#### A -1 Bright;
		Stop;
	Death:
		#### B 5 Bright;
		Stop;
	}
}

extend class DoomPlayer
{
	Vector2 hopSmearAt;
	bool hopSmearing;
	const SMEAR_LONG = 20;

	void SmearThink()
	{
		int n = clamp(max(hopHeld, hopPower), 2, HOP_MOST);
		if (!hopArcade || !hopSliding || health <= 0)
		{
			hopSmearing = false;
			return;
		}
		double speed = vel.xy.Length();
		if (speed < 4) return;
		Vector2 way = vel.xy / speed;
		double ang = VectorAngle(way.x, way.y);
		if (!hopSmearing)
		{
			hopSmearing = true;
			hopSmearAt = pos.xy - way * SMEAR_LONG;
		}
		Vector2 far = Level.Vec2Diff(hopSmearAt, pos.xy);
		double d = far.Length();
		if (d > 300) hopSmearAt = pos.xy;		// a teleporter
		else for (; d >= SMEAR_LONG; d -= SMEAR_LONG)
		{
			hopSmearAt = Level.Vec2Offset(hopSmearAt, far.Unit() * SMEAR_LONG);
			ArcadeSmear.Lay(self, hopSmearAt, VectorAngle(far.x, far.y), n);
		}
		// sparks from under the boots: out to both sides, and left behind
		int many = GleanArcade.Loud() ? 1 + n / 2 : 1;
		FSpawnParticleParams p;
		p.style = STYLE_Normal;
		p.flags = SPF_FULLBRIGHT;
		p.color1 = 0xffffff;
		p.startalpha = 1;
		Vector2 side = (-way.y, way.x);
		for (int i = 0; i < 2 * many; i++)
		{
			int s = i % 2 ? 1 : -1;
			p.texture = TexMan.CheckForTexture(String.Format(i % 3 ? "GNB%dB0" : "GNB%dD0", random[Arcade](0, n - 1)), TexMan.Type_Any);
			Vector2 at = Level.Vec2Offset(pos.xy, way * frandom[Arcade](18, 46) + side * s * frandom[Arcade](8, 14 + n));
			p.pos = (at, floorz + 2);
			p.vel = (way * speed * frandom[Arcade](0.35, 0.8) + side * s * frandom[Arcade](1.5, 3 + 0.6 * n), frandom[Arcade](1.5, 3 + 0.5 * n));
			p.accel = (0, 0, -0.5);
			p.lifetime = random[Arcade](8, 15);
			p.size = frandom[Arcade](2, 3 + 0.35 * n);
			p.sizestep = -p.size * 0.5 / p.lifetime;
			Level.SpawnParticle(p);
		}
	}

	// into the slide: a small one
	void SlideTouch()
	{
		if (!hopArcade || hopTiming != 2 || hopHeld < 1) return;
		GleanArcade.Bits((pos.xy + vel.xy * 1.5, floorz + 3), 3 + hopHeld, 3 + 0.4 * hopHeld, 3.5, 10, 14, 3.5);
	}

	// off the ground: a crown of drops and a ring that runs away over the floor. The more arrows the higher
	void HopSplash(double speed)
	{
		int n = min(hopHeld, HOP_MOST);
		if (!hopArcade || n < 1) return;
		Vector2 way = speed > 1 ? vel.xy.Unit() : AngleToVector(angle);
		// it moves along a little, or you would never see it
		Vector3 at = (Level.Vec2Offset(pos.xy, way * (14 + speed * 1.6)), floorz + 1);
		let w = GleanArcade.Show("ArcadeWave", at, 0.3 + 0.1 * n);
		if (w) w.vel.xy = way * speed * 0.55;
		if (n >= 4 && w)
		{
			w = GleanArcade.Show("ArcadeWave", at + (0, 0, 0.5), 0.16 + 0.07 * n);
			if (w) w.vel.xy = way * speed * 0.55;
		}
		int drops = GleanArcade.Loud() ? 5 + 2 * n : 3 + n;
		for (int i = 0; i < drops; i++)
		{
			let d = Spawn("ArcadeDrip", at + (0, 0, 3), NO_REPLACE);
			if (!d) continue;
			double a = i * 360. / drops + frandom[Arcade](-10, 10);
			d.vel = (way * speed * 0.6 + AngleToVector(a, 2.4 + 0.55 * n), frandom[Arcade](3.5, 5 + 0.8 * n));
			d.A_SetScale(frandom[Arcade](0.45, 0.6 + 0.07 * n));
		}
		GleanArcade.Bits(at + (0, 0, 2), 3 * n, 2 + 0.5 * n, 4 + 0.6 * n, 5, 16, 3.5);
		if (n >= 3) GleanArcade.Flare((pos.xy, floorz + 16), n - 1, 34 + 12 * n, 7);
	}
}

// --- alt fire: it takes one arrow, and a little of the arcade leaks out of the gun with it
extend class DoomPlayer
{
	int hopAltTic, hopAltOf;		// when an alt fire took an arrow, and which one that was
	int hopNoTic;					// when there was none
	int hopLeakTic;					// what you hit in this tic is hit by an alt fire
	int hopLeakGun;					// until then the minigun leaks

	bool ArrowPay()
	{
		if (UltOn() || !HopArrows()) return true;		// an ult has already paid
		if (hopChain < 1)
		{
			if (hopNoTic <= 0 || Level.maptime - hopNoTic > 8) A_StartSound("glean/nospend", CHAN_AUTO, CHANF_DEFAULT, 0.5);
			hopNoTic = Level.maptime;
			return false;
		}
		hopChain--;							// its speed stays
		hopAltOf = clamp(hopChain, 0, 5);
		hopAltTic = Level.maptime;
		ChainHold();
		AltLeak();
		return true;
	}

	// where nobody can earn arrows alt fire is free
	bool HopArrows() { return CVar.FindCVar('glean_slidehop').GetBool(); }

	void AltLeak()
	{
		static const Sound step[] = { "glean/lock1", "glean/lock2", "glean/lock3", "glean/lock4", "glean/lock5", "glean/lock6" };
		A_StartSound(step[hopAltOf], CHAN_AUTO, CHANF_DEFAULT, 0.5, ATTN_NORM, 1.25);
		double slope = BulletSlope();
		Vector3 way = (AngleToVector(angle, cos(slope)), -sin(slope)), eye = (pos.xy + LeanBody(self), player.viewz - 9);
		GleanArcade.Bits(Level.Vec3Offset(eye, way * 34), 6, 3.5, 3.5, 4, 16, 3, hopAltOf);
		let r = GleanArcade.Show("ArcadeRing", Level.Vec3Offset(eye, way * 80), 0.22);
		if (r) r.vel = way * 5 + vel;
		GleanArcade.Flare(pos + (AngleToVector(angle, 34), height * 0.6), hopAltOf, 74, 7);
		hopDipping += 3;
	}

	static bool Leaks(Actor a)
	{
		return a is "GleanPellet" || a is "GleanMine" || a is "GleanOrb" || a is "GleanStar" || a is "GleanNapalm" || a is "GleanBlade";
	}

	// an alt fire hits: a small spark of it
	void LeakHit(Actor m, int damage)
	{
		Vector3 at = m.pos + (0, 0, m.height * frandom[Arcade](0.4, 0.75)) + (m.Vec2To(self).Unit() * (m.radius + 2), 0);
		GleanArcade.Show("ArcadePuff", at, clamp(0.4 + damage / 120., 0.45, 0.9));
		GleanArcade.Bits(at, clamp(damage / 25, 1, 5), 4, 4, 2, 14, 3.5, hopAltOf);
	}
}

// What an alt fire has sent out loses a block of colour here and there, and leaves a puff of it behind
class ArcadeLeak : Thinker
{
	Actor who, lamp;
	int hue, age;
	Vector3 last;

	static void On(Actor who, int hue)
	{
		let l = new("ArcadeLeak");
		l.who = who;
		l.hue = hue;
		l.last = who.pos;
		if (!(who is "GleanPellet")) l.lamp = GleanLight.On(who, 40, 4, hue);
	}

	override void Tick()
	{
		if (who && !who.bDestroyed && !(who.bMissile == false && who.default.bMissile))
		{
			if (who.isFrozen()) return;
			last = who.pos;
			bool still = who.vel.LengthSquared() < 1;
			if (age++ % (still ? 16 : who is "GleanPellet" ? 6 : 3) == 0) GleanArcade.Bits(last + (0, 0, who.height * 0.5), still ? 2 : 1, 1.2, still ? 3 : 0.8, 3, 15, 4, hue + age / 12 % 2);
			return;
		}
		GleanArcade.Bits(last + (0, 0, 4), 9, 5, 6, 4, 20, 4.5, hue);
		GleanArcade.Show("ArcadeRing", last + (0, 0, 4), 0.55);
		GleanArcade.Flare(last + (0, 0, 8), hue, 80, 8);
		if (lamp) lamp.Destroy();
		Destroy();
	}
}
