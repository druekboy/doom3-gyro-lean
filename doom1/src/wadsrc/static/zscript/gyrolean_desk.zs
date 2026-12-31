// Gyro Lean: the old computer in the middle of the hall. Doom runs on it and nobody plays: the title, and then a demo. And
// then it isn't Doom any more, it is this hall, now, and you from behind. Until the one on the glass turns round, and you
// haven't.

// A small Doom of our own that plays itself: four walls to a cell, and everything you see in it is out of the game's own file
class GleanDemo ui
{
	const WIDE = 12;
	const HIGH = 9;
	const TITLE = 105;
	const TURN = 20;
	const SHOOT = 40;
	const PACE = 0.052;
	const HIT = 26;

	static bool Wall(int x, int y)
	{
		static const String rows[] = { "############", "#....#.....#", "#..........#", "#....#.....#", "###.####.###", "#....#.....#", "#.#......#.#", "#....#.....#", "############" };
		return x < 0 || y < 0 || x >= WIDE || y >= HIGH || rows[y].ByteAt(x) == 35;
	}

	private static TextureID Tex(String called) { return TexMan.CheckForTexture(called, TexMan.Type_Any); }

	// around the block: where it stands, where it looks; which leg of the way, and how long it has been on it
	static double, double, double, int, double Where(double t)
	{
		static const double px[] = { 2.5, 8.5, 8.5, 3.5, 2.5 };
		static const double py[] = { 2.5, 2.5, 6.5, 6.5, 2.5 };
		static const double look[] = { 0, 90, 180, 270 };
		double all = 0;
		for (int i = 0; i < 4; i++) all += TURN + SHOOT + Far(i) / PACE;
		t -= floor(t / all) * all;
		for (int i = 0; i < 4; i++)
		{
			double far = Far(i), life = TURN + SHOOT + far / PACE;
			if (t >= life) { t -= life; continue; }
			double k = clamp(t / TURN, 0, 1), way = look[i] - 90 * (1 - k * k * (3 - 2 * k)), went = clamp((t - TURN - SHOOT) * PACE / far, 0, 1);
			double x = i == 3 ? 3.5 : px[i], y = py[i], tx = px[(i + 1) % 4], ty = py[(i + 1) % 4];
			if (i == 3) { tx = 3.5; ty = 2.5; }
			if (i == 0) x = 3.5;
			return x + (tx - x) * went, y + (ty - y) * went, way, i, t;
		}
		return 3.5, 2.5, 0, 0, 0;
	}
	private static double Far(int leg) { return leg == 0 || leg == 2 ? 5. : 4.; }

	static void Draw(Canvas c, int x0, int y0, int w, int h, double t)
	{
		if (t < TITLE)
		{
			let title = Tex("TITLEPIC");
			if (title.IsValid()) c.DrawTexture(title, false, x0, y0, DTA_TopLeft, true, DTA_DestWidth, w, DTA_DestHeight, h);
			return;
		}
		t -= TITLE;
		double x, y, way, life;
		int leg;
		[x, y, way, leg, life] = Where(t);
		int bar = h * 32 / 200, high = h - bar, mid = y0 + high / 2;
		bool walks = life > TURN + SHOOT;
		double dx = cos(way), dy = sin(way);
		// roof and floor get darker the further away they are
		for (int i = 0; i < high / 2; i++)
		{
			int k = 26 + 190 * i / high;
			c.Clear(x0, mid - i - 1, x0 + w, mid - i, Color(255, k * 5 / 12, k * 5 / 12, k * 6 / 12));
			c.Clear(x0, mid + i, x0 + w, mid + i + 1, Color(255, k * 8 / 12, k * 6 / 12, k * 4 / 12));
		}
		Array<double> deep;
		TextureID skin[3];
		skin[0] = Tex("STARTAN3");
		skin[1] = Tex("BROWN1");
		skin[2] = Tex("COMPTALL");
		for (int i = 0; i < w; i++)
		{
			double u = (i + 0.5) / w * 2 - 1, rx = dx - dy * u, ry = dy + dx * u;
			int cx = int(x), cy = int(y), sx = rx < 0 ? -1 : 1, sy = ry < 0 ? -1 : 1;
			double ex = abs(rx) < 0.00001 ? 99999 : abs(1 / rx), ey = abs(ry) < 0.00001 ? 99999 : abs(1 / ry);
			double nx = (rx < 0 ? x - cx : cx + 1 - x) * ex, ny = (ry < 0 ? y - cy : cy + 1 - y) * ey;
			bool flat = false;
			for (int n = 0; n < 24 && !Wall(cx, cy); n++)
			{
				flat = ny < nx;
				if (flat) { ny += ey; cy += sy; }
				else { nx += ex; cx += sx; }
			}
			double far = max(0.08, flat ? ny - ey : nx - ex), at = flat ? x + rx * far : y + ry * far;
			deep.Push(far);
			let s = skin[(cx * 7 + cy * 3) % 5 == 0 ? 2 : (cx + cy * 5) % 3 == 0 ? 1 : 0];
			if (!s.IsValid()) continue;
			Vector2 z = TexMan.GetScaledSize(s);
			double tall = high * 0.86 / far;
			int lit = clamp(int(255 * (flat ? 0.8 : 1) / (0.75 + far * 0.24)), 20, 255);
			c.DrawTexture(s, false, x0 + i, mid - tall / 2, DTA_TopLeft, true, DTA_SrcX, (at - floor(at)) * min(z.x, 128.), DTA_SrcY, 0., DTA_SrcWidth, 1., DTA_SrcHeight, z.y, DTA_DestWidthF, 1., DTA_DestHeightF, tall, DTA_Color, Color(255, lit, lit, lit),
				DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x0 + w, DTA_ClipBottom, y0 + high);
		}
		// one at the end of every leg
		static const double zx[] = { 5.8, 8.86, 6.2, 3.86 };
		static const double zy[] = { 2.9, 4.8, 6.14, 4.1 };
		double fell = life - TURN - HIT;
		if (fell < 130)
		{
			double ox = zx[leg] - x, oy = zy[leg] - y, far = ox * dx + oy * dy, side = -ox * dy + oy * dx;
			let s = Tex(fell < 0 ? int(life) / 6 % 2 ? "POSSE1" : "POSSA1" : String.Format("POSS%c0", 72 + min(4, int(fell / 5))));
			if (far > 0.3 && s.IsValid())
			{
				Vector2 z = TexMan.GetScaledSize(s);
				double k = high * 0.86 / far / 118, left = x0 + w * 0.5 * (1 + side / far) - z.x * k / 2, foot = mid + high * 0.43 / far;
				int lit = clamp(int(480 / (0.75 + far * 0.24)), 20, 255);
				for (int i = max(0, int(left) - x0); i < min(w, int(left + z.x * k) + 1 - x0); i++) if (deep[i] > far)
					c.DrawTexture(s, false, left, foot - z.y * k, DTA_TopLeft, true, DTA_DestWidthF, z.x * k, DTA_DestHeightF, z.y * k, DTA_Color, Color(255, lit, lit, lit), DTA_ClipLeft, x0 + i, DTA_ClipTop, y0, DTA_ClipRight, x0 + i + 1, DTA_ClipBottom, y0 + high);
			}
		}
		// what it holds
		double shot = life - TURN - HIT + 6;
		bool fires = shot >= 0 && shot < 7;
		double k = w / 320., bx = walks ? cos(t * 9) * 14 : 0, by = walks ? abs(sin(t * 9)) * 9 : 0;
		if (fires) c.Dim(0xffe0a0, 0.10, x0, y0, w, high);
		Gun(c, fires ? "PISFA0" : "", x0 + (160 + bx) * k, y0 + high + by * k, k, 48, x0, y0, w, high);
		Gun(c, fires ? "PISGB0" : shot >= 7 && shot < 12 ? "PISGC0" : "PISGA0", x0 + (160 + bx) * k, y0 + high + by * k, k, 0, x0, y0, w, high);
		let st = Tex("STBAR");
		if (st.IsValid()) c.DrawTexture(st, false, x0, y0 + high, DTA_TopLeft, true, DTA_DestWidth, w, DTA_DestHeight, bar);
		let face = Tex(int(t / 40) % 3 == 0 ? "STFST01" : int(t / 40) % 3 == 1 ? "STFST00" : "STFST02");
		Vector2 fz;
		if (face.IsValid()) fz = TexMan.GetScaledSize(face);
		if (face.IsValid()) c.DrawTexture(face, false, x0 + 148 * k, y0 + high + 1 * k, DTA_TopLeft, true, DTA_DestWidthF, fz.x * k, DTA_DestHeightF, fz.y * k);
		// what it says there: he has all he needs
		Num(c, 50, x0, y0 + high, k, 44);
		Num(c, 100, x0, y0 + high, k, 90, true);
		Num(c, 0, x0, y0 + high, k, 221, true);
	}
	private static void Num(Canvas c, int n, int x0, double y, double k, double right, bool cent = false)
	{
		String s = String.Format("%d", n);
		double x = right;
		for (int i = s.Length() - 1; i >= 0; i--)
		{
			let t = Tex(String.Format("STTNUM%c", s.ByteAt(i)));
			if (!t.IsValid()) return;
			Vector2 z = TexMan.GetScaledSize(t);
			x -= z.x;
			c.DrawTexture(t, false, x0 + x * k, y + 3 * k, DTA_TopLeft, true, DTA_DestWidthF, z.x * k, DTA_DestHeightF, z.y * k);
		}
		let t = Tex("STTPRCNT");
		if (!cent || !t.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(t);
		c.DrawTexture(t, false, x0 + right * k, y + 3 * k, DTA_TopLeft, true, DTA_DestWidthF, z.x * k, DTA_DestHeightF, z.y * k);
	}

	private static void Gun(Canvas c, String called, double x, double y, double k, double up, int x0, int y0, int w, int high)
	{
		if (called == "") return;
		let s = Tex(called);
		if (!s.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(s);
		c.DrawTexture(s, false, x - z.x * k / 2, y - (z.y + up) * k, DTA_TopLeft, true, DTA_DestWidthF, z.x * k, DTA_DestHeightF, z.y * k, DTA_ClipLeft, x0, DTA_ClipTop, y0, DTA_ClipRight, x0 + w, DTA_ClipBottom, y0 + high);
	}
}

extend class DoomPlayer
{
	enum EDesk { DESK_Off, DESK_Demo, DESK_Live, DESK_Turns, DESK_Breaks }
	const DESK_FACE = 40;			// turned round, and then he comes closer
	const DESK_NEAR = 60;
	GleanEye hopEye;

	void DeskSet(int what)
	{
		hopDesk = what;
		hopDeskTic = Level.maptime;
		if (what == DESK_Live)
		{
			// somebody stands behind you. If you turn round there is nobody
			if (!hopEye) hopEye = GleanEye(Spawn("GleanEye", pos, NO_REPLACE));
			DeskEye(true);
			TexMan.SetCameraToTexture(hopEye, "GNROOM", 74);
		}
		else if (what == DESK_Off || what == DESK_Demo)
		{
			SpriteRotation = 0;
			if (hopEye) hopEye.Destroy();
			hopEye = null;
		}
	}

	// between you and the way that you came, and not through a wall
	private void DeskEye(bool now = false)
	{
		if (!hopEye || !hopHall) return;
		int t = hopDesk == DESK_Live ? 0 : hopDesk == DESK_Turns ? Level.maptime - hopDeskTic : 9999;
		double k = clamp((t - DESK_FACE) / double(DESK_NEAR), 0, 1), near = k * k * (3 - 2 * k), way = hopHall.desk.AngleTo(self), far = 104 - 73 * near;
		FLineTraceData d;
		if (LineTrace(way, far + 12, 0, TRF_THRUACTORS, 44, 0, 0, d)) far = max(24, d.Distance - 12);
		Vector3 to = (pos.xy + AngleToVector(way, far), floorz + 64 - 13 * near);
		if (now) hopEye.SetOrigin(to, false);
		else hopEye.SetOrigin(hopEye.pos + (to - hopEye.pos) * 0.22, true);
		Vector3 at = pos + (0, 0, 36 + 7 * near) - hopEye.pos;
		hopEye.A_SetAngle(VectorAngle(at.x, at.y), now ? 0 : SPF_INTERPOLATE);
		hopEye.A_SetPitch(-VectorAngle(at.xy.Length(), at.z), now ? 0 : SPF_INTERPOLATE);
		if (now) hopEye.ClearInterpolation();
	}

	private void DeskThink()
	{
		if (hopDesk < DESK_Live) return;
		if (!InHall())
		{
			DeskSet(DESK_Off);
			return;
		}
		DeskEye();
		// you stand still. He doesn't
		int t = Level.maptime - hopDeskTic;
		SpriteRotation = hopDesk == DESK_Live ? 0 : hopDesk == DESK_Turns ? 180 * clamp((t - 6) / 26., 0, 1) : 180;
	}
}
