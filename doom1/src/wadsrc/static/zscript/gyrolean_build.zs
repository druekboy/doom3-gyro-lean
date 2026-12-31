// Gyro Lean: the room editor. You fly through the warehouse and rearrange it. All that can be moved stands in a list, one line for each thing,
// in "Warehouse.txt" next to the game; the hall is built from it whenever there is one. The file is looked at once a second while you are in
// here: if somebody else has written into it, you see it happen
//
//   kind  x  y  z  angle  size  [front | gate]  [dark]
//
// front: you can walk up to it, play it, shoot it, and somebody can climb out of it. gate: one of the two that block the way behind the rows

class GleanLayout play
{
	static clearscope String Called(int k)
	{
		static const String all[] = { "tomb_taxi", "moon_janitor", "volt_alley", "grub_hotel", "last_exit", "salt_comet", "star_mule", "mr_teeth", "cobweb", "dust" };
		return all[clamp(k, 0, 9)];
	}
	const MACHINES = 8;
	const ALL = 10;

	static clearscope int KindOf(Actor a)
	{
		if (a is "WhCab") return a.frame % MACHINES;
		return a is "WhWeb" ? 8 : a is "WhDust" ? 9 : -1;
	}

	static bool Mine(Actor a) { return KindOf(a) >= 0; }

	static clearscope String Line_(Actor a)
	{
		int k = KindOf(a);
		let c = WhCab(a);
		String s = String.Format("%s %.1f %.1f %.2f %.0f %.2f", Called(k), a.pos.x, a.pos.y, a.pos.z, (a.angle % 360 + 360) % 360, a.scale.x);
		if (c && c.front) s = s .. " front";
		if (c && c.isGate) s = s .. " gate";
		if (c && c.wasDark) s = s .. " dark";
		if (a is "WhDust") s = s .. String.Format(" %d %.2f", a.frame, a.alpha);
		return s;
	}

	static void All_(out Array<Actor> to)
	{
		static const class<Actor> which[] = { "WhCab", "WhWeb", "WhDust" };
		for (int i = 0; i < 3; i++)
		{
			let it = ThinkerIterator.Create(which[i]);
			Actor a;
			while (a = Actor(it.Next())) if (!a.bDestroyed && !(a is "WhCab" && WhCab(a).isPlug)) to.Push(a);
		}
	}

	static String Write()
	{
		Array<Actor> all;
		All_(all);
		String s = "Doom Zoom warehouse 1\n# kind  x  y  z  angle  size  [front] [gate] [dark]\n";
		for (int i = 0; i < all.Size(); i++) s = s .. Line_(all[i]) .. "\n";
		return s;
	}

	// one line of it, in the world. null: that is no thing
	static Actor Stand(GleanHall h, String line)
	{
		Array<String> w;
		line.Split(w, " ", TOK_SKIPEMPTY);
		if (w.Size() < 5 || w[0].Left(1) == "#") return null;
		int k = 0;
		while (k < ALL && !(Called(k) ~== w[0])) k++;
		if (k == ALL) return null;
		Vector3 at = (w[1].ToDouble(), w[2].ToDouble(), w[3].ToDouble());
		double way = w[4].ToDouble(), size = w.Size() > 5 ? clamp(w[5].ToDouble(), 0.2, 4) : 1;
		if (abs(at.x) > 6000 || abs(at.y) > 2000) return null;
		bool front, gate, dark;
		for (int i = 6; i < w.Size(); i++)
		{
			if (w[i] ~== "front") front = true;
			if (w[i] ~== "gate") gate = true;
			if (w[i] ~== "dark") dark = true;
		}
		return Make(h, k, at, way, size, front, gate, dark, w.Size() > 7 && k == 9 ? w[6].ToInt() : -1, w.Size() > 7 && k == 9 ? w[7].ToDouble() : 0.6);
	}

	static Actor Make(GleanHall h, int k, Vector3 at, double way, double size, bool front, bool gate, bool dark, int look = -1, double seen = 0.6)
	{
		if (k < MACHINES)
		{
			let c = h.Machine(k, at, way, size, front, gate, dark);
			return c;
		}
		class<Actor> what = k == 8 ? "WhWeb" : "WhDust";
		let a = Actor.Spawn(what, at, NO_REPLACE);
		a.angle = way;
		if (k == 9)
		{
			a.frame = look >= 0 ? look % 3 : random[Hall](0, 2);
			a.alpha = seen;
		}
		else a.scale = (size, size);
		return a;
	}
}

// what has been done, so that it can be undone
class GleanDeed
{
	Actor who;			// null = it was thrown away
	String was;			// its line before. "" = it wasn't there
}

class GleanBuilder : StaticEventHandler
{
	bool isOn, isSnapped, isDirty, walks;
	Actor held, aimed;
	String heldWas;
	bool heldNew;
	double heldFar, heldTurn;
	int kind, noteTic, lookTic, changes;
	String note;
	Array<GleanDeed> deeds;
	Array<Actor> fresh;			// what somebody else has just changed
	int freshTic;

	static clearscope bool IsBuilding()
	{
		let b = Get();
		return b && b.isOn;
	}
	static clearscope GleanBuilder Get() { return GleanBuilder(StaticEventHandler.Find("GleanBuilder")); }

	private void Note_(String s)
	{
		note = s;
		noteTic = Level.maptime;
	}

	void Begin(DoomPlayer mo)
	{
		isOn = isSnapped = true;
		walks = false;
		mo.HallForBuilding();
		Fly(mo, true);
		// nothing in your hands but the room
		mo.player.ReadyWeapon = null;
		mo.player.PendingWeapon = WP_NOCHANGE;
		mo.player.SetPsprite(PSP_WEAPON, null);
		DoomPlayer.LookFree(true);
		Note_("Look around freely, up and down too. Space twice: fly or fall. H hides this list.");
	}

	private void Fly(DoomPlayer mo, bool flies)
	{
		walks = !flies;
		mo.bNoGravity = flies;
		mo.bNoClip = flies;
		mo.player.cheats = flies ? mo.player.cheats | CF_FLY | CF_NOCLIP : mo.player.cheats & ~(CF_FLY | CF_NOCLIP);
		mo.vel.z = 0;
	}

	// Space twice: off the ground, and once more: you fall. In the air space takes you up, for as long as you hold it, and control down.
	// On the ground it is a jump
	int upTic;
	bool upWas;
	void Moves(DoomPlayer mo)
	{
		bool up = !!(mo.player.cmd.buttons & BT_JUMP), down = !!(mo.player.cmd.buttons & BT_CROUCH), fresh = up && !upWas;
		upWas = up;
		mo.player.cmd.buttons &= BT_SPEED;
		mo.player.cmd.upmove = 0;
		if (fresh)
		{
			if (upTic > 0 && Level.maptime - upTic < 12)
			{
				Fly(mo, walks);
				upTic = 0;
				Note_(walks ? "You have your weight back. Space twice: fly" : "You fly: space goes up, control goes down. Space twice: fall");
				mo.A_StartSound(walks ? "glean/cabstick" : "glean/cabbutton", CHAN_AUTO, CHANF_UI, 0.7);
			}
			else
			{
				upTic = Level.maptime;
				if (walks && mo.pos.z <= mo.floorz + 0.5) mo.vel.z = 8;
			}
		}
		if (!walks)
		{
			double want = up == down ? 0 : up ? 9 : -9;
			mo.vel.z += (want - mo.vel.z) * 0.35;
			if (abs(mo.vel.z) < 0.05) mo.vel.z = 0;
			if (want < 0 && mo.pos.z < mo.floorz + 1) mo.vel.z = 0;
			return;
		}
		// you have come down in the middle of a machine: it lets you out
		bool stuck = !mo.TestMobjLocation();
		mo.bNoClip = stuck;
		mo.player.cheats = stuck ? mo.player.cheats | CF_NOCLIP : mo.player.cheats & ~CF_NOCLIP;
	}

	private void Deed(Actor who, String was)
	{
		let d = new("GleanDeed");
		d.who = who;
		d.was = was;
		deeds.Push(d);
		if (deeds.Size() > 300) deeds.Delete(0);
		isDirty = true;
		changes++;
	}

	// The nearest thing under the crosshair, by its box: they don't all stand in the way of anything
	private Actor, Vector3 Look(DoomPlayer mo)
	{
		Vector3 eye = (mo.pos.xy, mo.player.viewz), way = (Actor.AngleToVector(mo.angle, cos(mo.pitch)), -sin(mo.pitch));
		Array<Actor> all;
		GleanLayout.All_(all);
		Actor best;
		double least = 1400;
		// where it goes into the floor
		if (way.z < -0.01) least = min(least, (eye.z - mo.floorz) / -way.z);
		for (int i = 0; i < all.Size(); i++)
		{
			let a = all[i];
			if (a == held) continue;
			let c = WhCab(a);
			double wide = c ? 15 * a.scale.x : a is "WhWeb" ? 14 : 20, tall = c ? GleanHall.Tall(c) : a is "WhWeb" ? 30 : 2, low = a is "WhWeb" ? -26 : 0;
			Vector3 o = eye - a.pos;
			// turned into its own directions
			double cs = cos(a.angle), sn = sin(a.angle), deep = c ? 17 * a.scale.x : a is "WhWeb" ? 4 : 20;
			Vector3 p = (o.x * cs + o.y * sn, -o.x * sn + o.y * cs, o.z), d = (way.x * cs + way.y * sn, -way.x * sn + way.y * cs, way.z);
			double t0 = 0, t1 = least;
			bool misses;
			for (int k = 0; k < 3 && !misses; k++)
			{
				double lo = k == 0 ? -deep : k == 1 ? -wide : low, hi = k == 0 ? deep : k == 1 ? wide : tall, u = k == 0 ? p.x : k == 1 ? p.y : p.z, v = k == 0 ? d.x : k == 1 ? d.y : d.z;
				if (abs(v) < 0.00001)
				{
					misses = u < lo || u > hi;
					continue;
				}
				double a0 = (lo - u) / v, a1 = (hi - u) / v;
				t0 = max(t0, min(a0, a1));
				t1 = min(t1, max(a0, a1));
				misses = t0 > t1;
			}
			if (misses || t0 <= 1) continue;
			least = t0;
			best = a;
		}
		return best, eye + way * least;
	}

	private void Carry(DoomPlayer mo)
	{
		Vector3 hit;
		Actor below;
		[below, hit] = Look(mo);
		double way = held.angle;
		Vector3 to = hit;
		if (isSnapped)
		{
			let c = WhCab(below), me = WhCab(held);
			if (c && me)
			{
				// square on top of the one you look at
				to = (c.pos.xy, c.pos.z + GleanHall.Tall(c));
				way = c.angle + heldTurn;
			}
			else
			{
				to.xy = (int(to.x / 4 + (to.x > 0 ? 0.5 : -0.5)) * 4, int(to.y / 4 + (to.y > 0 ? 0.5 : -0.5)) * 4);
				to.z = held is "WhWeb" ? 84 : 0;
				if (me) [to, way] = Shoulder(me, to, way);
			}
		}
		else if (held is "WhCab") to.z = max(0, to.z);
		held.SetOrigin(to, true);
		held.angle = way;
	}

	// ... or shoulder to shoulder with the one beside it
	private Vector3, double Shoulder(WhCab me, Vector3 to, double way)
	{
		Array<Actor> all;
		GleanLayout.All_(all);
		double least = 34;
		Vector3 from = to;
		for (int i = 0; i < all.Size(); i++)
		{
			let c = WhCab(all[i]);
			if (!c || c == me || c.pos.z > 2) continue;
			for (int side = -1; side <= 1; side += 2)
			{
				Vector2 there = c.pos.xy + Actor.AngleToVector(c.angle + 90 * side, 16.5 * (c.scale.x + me.scale.x) + 3.8);
				double d = (from.xy - there).Length();
				if (d >= least) continue;
				least = d;
				to.xy = there;
				way = c.angle + heldTurn;
			}
		}
		return to, way;
	}

	private void Grab(DoomPlayer mo, Actor a, bool isNew)
	{
		held = a;
		heldNew = isNew;
		heldTurn = 0;
		if (!isNew) heldWas = GleanLayout.Line_(a);
		if (a is "WhCab") a.bSolid = false;
		mo.A_StartSound("glean/cabbutton", CHAN_AUTO, CHANF_UI, 0.7);
	}

	private void PutDown(DoomPlayer mo)
	{
		Deed(held, heldNew ? "" : heldWas);
		let c = WhCab(held);
		if (c)
		{
			c.home = c.pos;
			c.bSolid = c.pos.z < 1;
			mo.A_StartSound("glean/boxfoot", CHAN_AUTO, CHANF_UI, 0.6);
		}
		else mo.A_StartSound("glean/cabbutton", CHAN_AUTO, CHANF_UI, 0.6, ATTN_NORM, 0.8);
		held = null;
	}

	private void New_(DoomPlayer mo, bool copies)
	{
		let h = mo.hopHall;
		Vector3 hit;
		Actor below;
		[below, hit] = Look(mo);
		Actor like = copies ? below : null;
		if (copies && !like) return;
		if (held) PutDown(mo);
		let c = WhCab(like);
		if (like) kind = GleanLayout.KindOf(like);
		let a = GleanLayout.Make(h, kind, hit, like ? like.angle : mo.angle + 180, like ? like.scale.x : 1, c ? c.front : false, false, c ? c.wasDark : false);
		Grab(mo, a, true);
	}

	private void Undo(DoomPlayer mo)
	{
		if (held)
		{
			// put it back where it came from
			if (heldNew) held.Destroy();
			else Back(mo, held, heldWas);
			held = null;
			return;
		}
		if (deeds.Size() == 0)
		{
			Note_("There is nothing left to undo");
			return;
		}
		let d = deeds[deeds.Size() - 1];
		if (d.was == "") { if (d.who) mo.hopHall.Gone(d.who); }
		else if (d.who) Back(mo, d.who, d.was);
		else
		{
			// (it was thrown away. It is another one now, and whatever was done to it before is meant for this one)
			let a = GleanLayout.Stand(mo.hopHall, d.was);
			for (int i = deeds.Size() - 2; i >= 0; i--) if (!deeds[i].who && a)
			{
				deeds[i].who = null;
				break;
			}
		}
		deeds.Pop();
		isDirty = true;
		mo.A_StartSound("glean/cabstick", CHAN_AUTO, CHANF_UI, 0.8);
	}

	private void Back(DoomPlayer mo, Actor a, String was)
	{
		Array<String> w;
		was.Split(w, " ", TOK_SKIPEMPTY);
		a.SetOrigin((w[1].ToDouble(), w[2].ToDouble(), w[3].ToDouble()), false);
		a.ClearInterpolation();
		a.angle = w[4].ToDouble();
		double size = w[5].ToDouble();
		if (!(a is "WhDust")) a.scale = (size, size);
		let c = WhCab(a);
		if (!c) return;
		c.front = was.IndexOf(" front") >= 0;
		c.wasDark = was.IndexOf(" dark") >= 0;
		c.home = c.pos;
		c.bSolid = c.pos.z < 1;
		c.Show(c.wasDark ? WhCab.GLASS_Dark : WhCab.GLASS_Play);
	}

	private void Save(DoomPlayer mo)
	{
		if (held) PutDown(mo);
		bool ok = DoomPlayer.LayoutWrite(GleanLayout.Write());
		if (ok) isDirty = false;
		Note_(ok ? "Saved. The warehouse looks like this from now on" : "It could not be written!");
		mo.A_StartSound(ok ? "glean/coinin" : "glean/gnope", CHAN_AUTO, CHANF_UI, 0.5);
	}

	// somebody has written into the file while you are in here
	private void Watch(DoomPlayer mo)
	{
		if (Level.maptime % 35 || held) return;
		String s = DoomPlayer.LayoutRead(false);
		if (s == "") return;
		if (isDirty)
		{
			Note_("The file has been changed from outside, but you have changes that aren't saved. F5 keeps yours, L takes the file's");
			return;
		}
		Take(mo, s);
	}

	private void Take(DoomPlayer mo, String s)
	{
		// what is in it as it is here stays. The rest goes, and what is new comes
		Array<Actor> all;
		GleanLayout.All_(all);
		Array<String> lines, here;
		s.Replace("\r", "");
		s.Split(lines, "\n", TOK_SKIPEMPTY);
		if (lines.Size() < 2 || lines[0].Left(9) != "Doom Zoom")
		{
			Note_("Warehouse.txt has no beginning: it is left alone");
			return;
		}
		Map<String, int> count;
		for (int i = 1; i < lines.Size(); i++) if (lines[i].Left(1) != "#") count.Insert(lines[i], count.Get(lines[i]) + 1);
		int went = 0, came = 0;
		for (int i = 0; i < all.Size(); i++)
		{
			String l = GleanLayout.Line_(all[i]);
			int n = count.Get(l);
			if (n > 0) count.Insert(l, n - 1);
			else
			{
				mo.hopHall.Gone(all[i]);
				went++;
			}
		}
		fresh.Clear();
		for (int i = 1; i < lines.Size(); i++)
		{
			if (lines[i].Left(1) == "#") continue;
			int n = count.Get(lines[i]);
			if (n <= 0) continue;
			count.Insert(lines[i], n - 1);
			let a = GleanLayout.Stand(mo.hopHall, lines[i]);
			if (!a) continue;
			came++;
			fresh.Push(a);
			GleanArcade.Bits(a.pos + (0, 0, 30), 5, 2, 3, 14, 30, 4);
		}
		freshTic = Level.maptime;
		isDirty = false;
		deeds.Clear();
		if (went == 0 && came == 0) return;
		Note_(String.Format("From outside: %d gone or moved, %d placed. They glow for a moment", went, came));
		mo.A_StartSound("glean/tubeon", CHAN_AUTO, CHANF_UI, 0.7);
	}

	override void WorldUnloaded(WorldEvent e)
	{
		if (isOn) DoomPlayer.LookFree(false);
		upTic = 0;
		upWas = false;
		isOn = isDirty = false;
		held = aimed = null;
		deeds.Clear();
		fresh.Clear();
		freshTic = 0;
	}

	override void WorldTick()
	{
		if (!isOn) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo || !mo.hopHall) return;
		mo.player.cmd.buttons = mo.player.cmd.buttons & BT_SPEED;
		mo.health = mo.player.health = 100;
		aimed = null;
		if (held) Carry(mo);
		else
		{
			aimed = Look(mo);
			Watch(mo);
		}
	}

	enum EDo { DO_Grab, DO_Turn, DO_New, DO_Copy, DO_Away, DO_Undo, DO_Save, DO_Snap, DO_Walk, DO_Kind, DO_Dark, DO_Front, DO_Load, DO_Size, DO_Lift }

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!isOn || !(e.Name ~== "gleanbuild")) return;
		let mo = DoomPlayer(players[consoleplayer].mo);
		if (!mo || !mo.hopHall) return;
		int by = e.Args[1];
		Actor it_ = held ? held : aimed;
		let c = WhCab(it_);
		switch (e.Args[0])
		{
		case DO_Grab:
			if (held) PutDown(mo);
			else if (aimed) Grab(mo, aimed, false);
			break;
		case DO_Turn:
			if (!it_) break;
			if (!held) Deed(it_, GleanLayout.Line_(it_));
			else heldTurn += by;
			it_.A_SetAngle(it_.angle + by, SPF_INTERPOLATE);
			break;
		case DO_Size:
			if (!it_) break;
			if (!held) Deed(it_, GleanLayout.Line_(it_));
			it_.scale.x = it_.scale.y = clamp(it_.scale.x + by * 0.02, 0.4, 3);
			break;
		case DO_Lift:
			if (!it_ || held) break;
			Deed(it_, GleanLayout.Line_(it_));
			it_.SetOrigin(it_.pos + (0, 0, by), true);
			it_.bSolid = c && it_.pos.z < 1;
			break;
		case DO_New: New_(mo, false); break;
		case DO_Copy: New_(mo, true); break;
		case DO_Away:
			if (held && heldNew) held.Destroy();
			else if (it_)
			{
				Deed(null, held ? heldWas : GleanLayout.Line_(it_));
				mo.hopHall.Gone(it_);
			}
			held = null;
			mo.A_StartSound("glean/tink", CHAN_AUTO, CHANF_UI, 0.7, ATTN_NORM, 0.7);
			break;
		case DO_Undo: Undo(mo); break;
		case DO_Save: Save(mo); break;
		case DO_Snap: isSnapped = !isSnapped; Note_(isSnapped ? "Things fall into place by themselves" : "Things stay exactly where you put them"); break;
		case DO_Walk: Fly(mo, walks); Note_(walks ? "You walk, and what stands in your way stands in your way" : "You fly"); break;
		case DO_Kind: kind = (kind + by + GleanLayout.ALL) % GleanLayout.ALL; break;
		case DO_Dark:
			if (!c) break;
			Deed(c, GleanLayout.Line_(c));
			c.wasDark = !c.wasDark;
			c.Show(c.wasDark ? WhCab.GLASS_Dark : WhCab.GLASS_Play);
			break;
		case DO_Front:
			if (!c) break;
			Deed(c, GleanLayout.Line_(c));
			c.front = !c.front;
			mo.hopHall.Sort(c);
			break;
		case DO_Load:
			if (held) break;
			{
				String s = DoomPlayer.LayoutRead(true);
				if (s == "") Note_("There is no Warehouse.txt yet: F5 writes one");
				else Take(mo, s);
			}
			break;
		}
	}

	ui bool hidesHelp;
	override bool InputProcess(InputEvent e)
	{
		if (!isOn || gamestate != GS_LEVEL || menuactive || e.Type != InputEvent.Type_KeyDown) return false;
		int what = -1, by = 0;
		switch (e.KeyScan)
		{
		case InputEvent.Key_Mouse1: case InputEvent.Key_PAD_RTRIGGER: what = DO_Grab; break;
		case InputEvent.Key_MWheelUp: case InputEvent.Key_PAD_RSHOULDER: what = DO_Turn; by = 15; break;
		case InputEvent.Key_MWheelDown: case InputEvent.Key_PAD_LSHOULDER: what = DO_Turn; by = -15; break;
		case InputEvent.Key_Mouse2: case InputEvent.Key_PAD_Y: what = DO_New; break;
		case InputEvent.Key_Mouse3: case 0x2E: case InputEvent.Key_PAD_X: what = DO_Copy; break;			// C
		case 0x2D: case InputEvent.Key_Del: case InputEvent.Key_PAD_B: what = DO_Away; break;		// X
		case 0x2C: case InputEvent.Key_PAD_DPAD_LEFT: what = DO_Undo; break;						// Z
		case 0x3F: case InputEvent.Key_PAD_START: what = DO_Save; break;							// F5
		case 0x22: what = DO_Snap; break;							// G
		case 0x21: case InputEvent.Key_PAD_LTHUMB: what = DO_Walk; break;								// F
		case 0x10: case InputEvent.Key_PAD_DPAD_UP: what = DO_Kind; by = -1; break;					// Q
		case 0x12: case InputEvent.Key_PAD_DPAD_DOWN: what = DO_Kind; by = 1; break;					// E
		case 0x14: what = DO_Dark; break;							// T
		case 0x13: what = DO_Front; break;							// R
		case 0x26: what = DO_Load; break;							// L
		case 0x0D: what = DO_Size; by = 1; break;					// =
		case 0x0C: what = DO_Size; by = -1; break;					// -
		case InputEvent.Key_PgUp: what = DO_Lift; by = 4; break;
		case InputEvent.Key_PgDn: what = DO_Lift; by = -4; break;
		case 0x23: hidesHelp = !hidesHelp; return true;				// H
		}
		if (what < 0) return false;
		EventHandler.SendNetworkEvent("gleanbuild", what, by);
		return true;
	}

	private ui void Say_(double x, double y, String s, int ink)
	{
		double k = max(1, Screen.GetHeight() / 640.);
		Screen.DrawText(NewSmallFont, Font.CR_BLACK, x * k + k, y * k + k, s, DTA_ScaleX, k, DTA_ScaleY, k, DTA_Alpha, 0.8);
		Screen.DrawText(NewSmallFont, ink, x * k, y * k, s, DTA_ScaleX, k, DTA_ScaleY, k);
	}

	// twelve edges round a thing
	private ui void Frame_(RenderEvent e, Actor a, Color c)
	{
		if (!a) return;
		let cab = WhCab(a);
		double wide = cab ? 15 * a.scale.x : 14, deep = cab ? 17 * a.scale.x : 14, tall = cab ? GleanHall.Tall(cab) : a is "WhWeb" ? 30 : 3, low = a is "WhWeb" ? -26 : 0;
		Vector2 at[8];
		bool ok[8];
		for (int i = 0; i < 8; i++)
		{
			Vector3 p = a.pos + (Actor.AngleToVector(a.angle, i & 1 ? deep : -deep) + Actor.AngleToVector(a.angle + 90, i & 2 ? wide : -wide), i & 4 ? tall : low);
			[ok[i], at[i]] = Seen(e, p);
		}
		static const int from[] = { 0, 2, 4, 6, 0, 1, 4, 5, 0, 1, 2, 3 };
		static const int to[] = { 1, 3, 5, 7, 2, 3, 6, 7, 4, 5, 6, 7 };
		double thick = max(1.5, Screen.GetHeight() / 480.);
		for (int i = 0; i < 12; i++) if (ok[from[i]] && ok[to[i]]) Screen.DrawThickLine(int(at[from[i]].x), int(at[from[i]].y), int(at[to[i]].x), int(at[to[i]].y), thick, c, 255);
	}

	private ui bool, Vector2 Seen(RenderEvent e, Vector3 p)
	{
		Vector3 d = p - e.ViewPos;
		double cs = cos(e.ViewAngle), sn = sin(e.ViewAngle), cp = cos(e.ViewPitch), sp = sin(e.ViewPitch);
		double x = d.x * cs + d.y * sn, y = d.x * sn - d.y * cs, z = d.z * 1.2;
		// (the picture is a fifth higher than it is wide: Doom's dots)
		double ahead = x * cp - z * sp, up = x * sp + z * cp;
		if (ahead < 4) return false, (0, 0);
		double f = Screen.GetHeight() / 2. / (tan(players[consoleplayer].FOV / 2) * 0.75);
		return true, (Screen.GetWidth() / 2. + y / ahead * f, Screen.GetHeight() / 2. - up / ahead * f);
	}

	override void RenderOverlay(RenderEvent e)
	{
		if (!isOn || gamestate != GS_LEVEL || automapactive) return;
		int W = Screen.GetWidth(), H = Screen.GetHeight();
		double k = max(1, H / 640.);
		if (Level.maptime < freshTic + 105 && freshTic > 0) for (int i = 0; i < fresh.Size() && i < 60; i++) Frame_(e, fresh[i], Color(255, 80, 200, 255));
		Frame_(e, held ? held : aimed, held ? Color(255, 255, 200, 60) : Color(255, 120, 255, 120));
		if (!held) { Screen.Dim(0xffffff, 0.8, int(W / 2 - 4 * k), int(H / 2), int(8 * k), max(1, int(k))); Screen.Dim(0xffffff, 0.8, int(W / 2), int(H / 2 - 4 * k), max(1, int(k)), int(8 * k)); }
		let a = held ? held : aimed;
		if (a)
		{
			let c = WhCab(a);
			String s = GleanLayout.Called(GleanLayout.KindOf(a));
			s.Replace("_", " ");
			Say_(14, 586, String.Format("%s%s   at %.0f, %.0f, up %.0f   turned %.0f   size %.2f%s%s", held ? "In your hand: " : "", s, a.pos.x, a.pos.y, a.pos.z, (a.angle % 360 + 360) % 360, a.scale.x, c && c.front ? "   can be played" : "", c && c.wasDark ? "   dark" : ""), Font.CR_WHITE);
		}
		String next = GleanLayout.Called(kind);
		next.Replace("_", " ");
		Say_(14, 608, "Next new thing: " .. next .. "   (Q, E)", Font.CR_GRAY);
		if (Level.maptime < noteTic + 210) Say_(14, 556, note, Font.CR_GOLD);
		Say_(14, 10, isDirty ? "Room editor   * not saved" : "Room editor", isDirty ? Font.CR_ORANGE : Font.CR_GREEN);
		if (hidesHelp) return;
		static const String help[] = { "Left mouse", "grab, put down", "Right mouse", "a new one", "C or middle mouse", "a copy of this one", "Wheel", "turn it", "X or Delete", "throw it away", "Z", "undo", "+  -", "bigger, smaller", "Page up, down", "lift, lower", "T", "screen on or off", "R", "can be played or not", "Q  E", "choose the next new one", "G", "fall into place: on or off", "Space twice", "fly, or fall (F too)", "Space, control", "up, down while you fly", "F5", "save", "L", "take what is in the file", "H", "hide this" };
		Screen.Dim(0x000000, 0.62, int(6 * k), int(32 * k), int(372 * k), int(312 * k));
		for (int i = 0; i < 17; i++)
		{
			Say_(14, 36 + i * 18, help[i * 2], Font.CR_GOLD);
			Say_(168, 36 + i * 18, help[i * 2 + 1], Font.CR_WHITE);
		}
	}
}

extend class DoomPlayer
{
	native static String LayoutRead(bool again);	// what is in Warehouse.txt; "" = nothing, or nothing new since the last time
	native static bool LayoutWrite(String text);

	// no scene, no voice: the lights are on, and nobody is in
	void HallForBuilding()
	{
		SceneClear();
		if (!hopHall) hopHall = GleanHall.Build();
		hopHall.OpenUp();
		hopHall.Bright(208);
		hopPlaying = true;
	}
}
