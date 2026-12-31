// Doom Zoom: on Draco's back. She comes up under you while time stands still, turns round, and carries you back the whole way that you came: out
// through the warehouse, straight through whoever stands there, out of the hole, and through the level to where it all began. What you see
// of her is sculpt/ride.py: eight beats of her body, for each of the three ways she leans

extend class DoomPlayer
{
	const RIDE_UP = 20;				// she comes up under you, so many tics after it has burst out
	const RIDE_TAKES = 30.;			// ... and it takes that long
	const RIDE_WIDE = 34.;			// so many degrees more you see at full speed: everything at the edges flies
	const RIDE_HIGH = 13.;			// so much higher than on your own feet
	const RIDE_AHEAD = 90.;			// so far ahead of you is what she looks at
	double hopRideLift, hopRideLean, hopRideTurn, hopRideWide;

	// how far she is under you, 0 to 1
	clearscope double Rides(double frac) const
	{
		if (hopScene != SCENE_Rewind) return 0;
		if (hopBackOut) return 1;
		double k = clamp((hopSceneTic + frac - RIDE_UP) / RIDE_TAKES, 0, 1);
		return 1 - (1 - k) ** 3;
	}

	// back along the way, from where you are on it: the direction she flies in
	private double, bool RideWay(double at)
	{
		int last = hopWayX.Size() - 1;
		Vector2 here = (hopWayX[clamp(int(at), 0, last)], hopWayY[clamp(int(at), 0, last)]), mid = (0, 0);
		double far = 0;
		Vector2 was = here;
		for (int k = int(at) - 1; k >= 0 && far < RIDE_AHEAD * 2; k--)
		{
			Vector2 p = (hopWayX[k], hopWayY[k]);
			far += (p - was).Length();
			was = p;
			if (far > RIDE_AHEAD * 0.5) mid += p - here;
		}
		if (mid.Length() < 8) return angle, false;
		return VectorAngle(mid.x, mid.y), far > RIDE_AHEAD;
	}

	private void RideTurn_(double want, double most)
	{
		double turn = clamp(deltaangle(angle, want) * 0.2, -most, most);
		hopRideTurn += (turn - hopRideTurn) * 0.35;
		A_SetAngle(angle + hopRideTurn, SPF_INTERPOLATE);
		double lean = clamp(-hopRideTurn / 7, -1, 1);
		hopRideLean += (lean - hopRideLean) * 0.25;
		A_SetRoll(hopRideLean * 15, SPF_INTERPOLATE);
	}
	private void RideHeight()
	{
		// under every door
		double room = ceilingz - pos.z - 9, beat = 2.2 * sin(Level.maptime * 14);
		player.viewheight = min(player.mo.ViewHeight + RIDE_HIGH * hopRideLift + beat * hopRideLift, max(24, room));
		player.deltaviewheight = 0;
		player.viewz = pos.z + player.viewheight;
		player.bob = 0;
		double want = RIDE_WIDE * hopRideLift * (0.35 + 0.65 * min(1, BackForce(0) * 1.2));
		hopRideWide += (want - hopRideWide) * 0.14;
		player.FOV = min(player.DesiredFOV + hopRideWide, 145);
	}

	private void RideStarts(int t)
	{
		if (t == RIDE_UP)
		{
			A_StartSound("glean/ladyfreed", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE, 0.9);
			A_StartSound("glean/ride", CHAN_6, CHANF_UI | CHANF_LOOPING, 0.8, ATTN_NONE);
			A_QuakeEx(4, 4, 4, 20, 0, 64, "", QF_SCALEDOWN);
			hopRideLean = hopRideTurn = 0;
		}
		hopRideLift = Rides(0);
		if (t > RIDE_UP)
		{
			double way;
			bool ok;
			[way, ok] = RideWay(hopWayX.Size() - 1);
			if (ok) RideTurn_(way, 13);
		}
		RideHeight();
	}

	private void RideOn(double at, double now)
	{
		double way;
		bool ok;
		[way, ok] = RideWay(at);
		// at the very end she swings round, and puts you down as you stood
		if (hopBackOut && (now > 0.965 || !ok)) RideTurn_(hopWayA[0], 26);
		else if (ok) RideTurn_(way, 13);
		hopRideLift = hopBackOut ? clamp((1 - now) * 26, 0, 1) : 1;
		if (now >= 1)
		{
			A_SetAngle(angle + deltaangle(angle, hopWayA[0]) * 0.5, SPF_INTERPOLATE);
			A_SetRoll(roll * 0.6, SPF_INTERPOLATE);
		}
		RideHeight();
		// whoever stands in the way
		if (hopBig && Distance2D(hopBig) < 150)
		{
			let m = hopBig;
			hopBig = null;
			for (int i = 0; i < 4; i++) GleanArcade.Blast(m.pos + (frandom[Hall](-30, 30), frandom[Hall](-30, 30), 24 + 26 * i), 2.6 - 0.3 * i, 60, i);
			for (int i = 0; i < 6; i++) GleanArcade.Flare(m.pos + (0, 0, 60), i, 260 + 60 * i, 18);
			GleanArcade.Bits(m.pos + (0, 0, 60), 70, 12, 11, 60, 40, 9);
			A_StartSound("glean/blast", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE, 1.05);
			A_StartSound("glean/burst3", CHAN_AUTO, CHANF_UI, 1, ATTN_NONE, 0.6);
			A_QuakeEx(9, 9, 9, 24, 0, 64, "", QF_SCALEDOWN);
			A_SetBlend(0xfff0c0, 0.7, 14);
			m.ClearCounters();
			m.Destroy();
		}
	}

	void RideEnds()
	{
		hopRideLift = hopRideLean = hopRideTurn = hopRideWide = 0;
		A_SetRoll(0);
		A_StopSound(CHAN_6);
	}

	ui static void DrawRide(DoomPlayer mo, double frac)
	{
		double up = mo.Rides(frac);
		if (up <= 0) return;
		double t = Level.maptime + frac, fast = mo.BackForce(frac), lean = mo.hopRideLean;
		// (each picture is as wide as the screen, in dots of 427 to a line)
		int beat = int(t * (0.26 + 0.12 * fast)) % 8;
		let tex = TexMan.CheckForTexture(String.Format("graphics/glean/GNRID%c%d.png", lean > 0.30 ? 82 : lean < -0.30 ? 76 : 77, beat), TexMan.Type_Any);
		if (!tex.IsValid()) return;
		double W = Screen.GetWidth(), H = Screen.GetHeight(), k = max(W / 427, H / 240) * (1.02 + 0.02 * sin(t * 13)), w_ = 427 * k, h_ = 240 * k;
		double x = (W - w_) / 2 + lean * 16 * k + 2 * k * sin(t * 9), y = H - h_ + (1 - up) * 150 * k + (4 + 2.5 * sin(t * 14)) * k;
		Vector2 size = TexMan.GetScaledSize(tex);
		double top = (240 - size.y) * k;
		// the light that comes off her, in all colours, streams back
		for (int i = 4; i > 0; i--)
		{
			Color c = GleanArcade.Hue(int(t / 3) + i);
			Screen.DrawTexture(tex, false, x - (0.8 * i) * k * sin(t * 21 + i * 80), y + top - i * (0.8 + 1.4 * fast) * k, DTA_TopLeft, true, DTA_DestWidthF, w_, DTA_DestHeightF, size.y * k, DTA_FillColor, c.r << 16 | c.g << 8 | c.b, DTA_Alpha, (0.34 - 0.06 * i) * up, DTA_LegacyRenderStyle, STYLE_AddStencil);
		}
		Screen.DrawTexture(tex, false, x, y + top, DTA_TopLeft, true, DTA_DestWidthF, w_, DTA_DestHeightF, size.y * k);
		// gold dust out of her mane, past your ears
		for (int i = 0; i < 40; i++)
		{
			double life = 9 + 10 * GleanPage.Dice(i, 161), a = (t * (0.7 + fast) + i * 7) % life, q = a / life, way = 360 * GleanPage.Dice(i + int((t * (0.7 + fast) + i * 7) / life) * 40, 162), r = (12 + 190 * q * q) * k, s = max(1, (0.7 + 2.4 * q) * k);
			double px = W / 2 + lean * 14 * k + cos(way) * r * 1.3, py = H * 0.72 + sin(way) * r * 0.8;
			Color c = i % 3 ? Color(255, 255, 200, 70) : Color(255, 255, 244, 200);
			Screen.Dim(c, 0.8 * up * min(1, a / 3), int(px), int(py), int(s), int(s));
		}
	}
}
