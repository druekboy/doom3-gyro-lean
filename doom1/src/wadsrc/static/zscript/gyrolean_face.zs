// Doom Zoom: what it does to you when it takes your strength, and where you see it: in your own face. It goes out of you from the forehead down,
// and up into the thing that sits round your face. What is left is grey, hangs, and can hardly keep its eyes open. When you push against it for
// long you see that, too: teeth, trembling, sweat.

extend class DoomStatusBar
{
	const DRAIN_FROM = 12.;			// first it hits you
	const DRAIN_LONG = 74.;			// then it takes that long
	const FACE_WIDE = 35;
	const FACE_HIGH = 31;

	private TextureID FaceOf(String what)
	{
		int bad = clamp((100 - min(100, CPlayer.health)) / 20, 0, 4);
		return TexMan.CheckForTexture(String.Format("STF%s%d", what, bad), TexMan.Type_Any);
	}

	// one stretch of a face, from row a to row b, as grey as it is empty
	private void FacePart(TextureID tex, double x, double y, double from, double to, double at, double tall, double gone, double dark, double shift = 0)
	{
		if (to <= from) return;
		Vector2 size = TexMan.GetScaledSize(tex), off = TexMan.GetScaledOffset(tex);
		double w = size.x, h = tall, px = x - off.x + shift, py = y - off.y + at;
		[px, py, w, h] = StatusbarToRealCoords(px, py, w, h);
		int g = int(255 * dark);
		for (int i = 0; i < 2; i++)
		{
			// (the grey one over the one that was there: that way it can be anywhere between them)
			double seen = i ? gone : 1;
			if (seen <= 0) continue;
			Screen.DrawTexture(tex, false, px, py, DTA_TopLeft, true, DTA_SrcX, 0., DTA_SrcY, from, DTA_SrcWidth, size.x, DTA_SrcHeight, to - from, DTA_DestWidthF, w, DTA_DestHeightF, h + 0.6, DTA_Alpha, seen,
				DTA_Desaturate, i ? 205 : 0, DTA_Color, i ? Color(255, int(g * 0.72), int(g * 0.86), int(g * 0.74)) : Color(255, g, g, g));
		}
	}

	private void FaceDrained(DoomPlayer mo, TextureID face, double x, double y)
	{
		int tic = Level.maptime;
		double t = mo.hopSlowTic >= 0 ? tic + hopFrac - mo.hopSlowTic : 999, push = tic + hopFrac - mo.hopSlowOne, h = clamp(mo.hopHeavy, 0, 1);
		if (mo.hopSlowTic == -1) t = 0;
		double done = clamp((t - DRAIN_FROM) / DRAIN_LONG, 0, 1), hang = done * done * (3 - 2 * done) * h;
		bool strains = push >= 0 && push < 96, hit = t < DRAIN_FROM + DRAIN_LONG * 0.55;
		TextureID now = face;
		if (hit) now = FaceOf("OUCH");
		else if (strains && push > 6 && push < 84) now = FaceOf("KILL");
		if (!now.IsValid()) now = face;
		if (!now.IsValid()) return;
		Vector2 z = TexMan.GetScaledSize(now);
		double high = z.y, jx = 0, jy = 0;
		if (t < DRAIN_FROM + 6) { jx = (tic & 1 ? 1.5 : -1.5) * (1 - t / 20); jy = -1; }
		else if (hit) jx = tic / 2 & 1 ? 0.7 : -0.7;
		else if (strains) jx = tic & 1 ? 0.5 : -0.5;
		// it hangs: lower, and it breathes hard
		double breath = hang * sin((tic + hopFrac) * (strains ? 11 : 5.4)), down = 2.2 * hang + 0.9 * breath, edge_ = high * clamp((t - DRAIN_FROM) / DRAIN_LONG, 0, 1), dark = 1 - 0.22 * hang - (strains ? 0.08 * sin(180 * clamp(push / 96, 0, 1)) : 0);
		double rx = x + jx, ry = y + jy + down;

		double cx, cy, cw, ch;
		[cx, cy, cw, ch] = StatusbarToRealCoords(x - 2, 171, 37, 29);
		Screen.SetClipRect(int(cx), int(cy), int(cw), int(ch));
		if (edge_ < high && t < 200)
		{
			FacePart(now, rx, ry, 0, edge_, 0, edge_, 0.80 * h, dark);
			FacePart(now, rx, ry, edge_, high, edge_, high - edge_, 0, 1);
			// where it is right now it burns
			if (t > DRAIN_FROM) FaceLine(rx + 4, ry + edge_ + 1);
		}
		else if (hit || strains) FacePart(now, rx, ry, 0, high, 0, high, 0.80 * h, dark);
		else
		{
			// its lids: the row above the eyes comes down over them, and with a jerk up again. And below, everything is a little longer
			double nod = (tic + hopFrac) % 118, shut = nod < 70 ? 1.2 + 0.9 * nod / 70 : nod < 78 ? 2.1 : 0.5;
			FacePart(now, rx, ry, 0, 12, 0, 12, 0.80 * h, dark);
			FacePart(now, rx, ry, 12, high, 12, high - 12 + 1.4 * hang, 0.80 * h, dark);
			FacePart(now, rx, ry, 11, 13, 12.4, 1.6 + shut, 0.80 * h, dark * 0.92);
			// shadows under them
			for (int i = 0; i < 2; i++) FaceDot(rx + (i ? 20 : 11), ry + 17.6, 5, 1.6, 0x0c1408, 0.30 * hang);
		}
		Screen.ClearClipRect();
		// what it takes: it goes up, faster and faster, and in between the horns
		if (t > DRAIN_FROM && t < DRAIN_FROM + DRAIN_LONG + 30) for (int i = 0; i < 46; i++)
		{
			double born = DRAIN_FROM + DRAIN_LONG * (i + GleanPage.Dice(i, 151)) / 46, age = t - born;
			if (age < 0 || age > 24) continue;
			double k = age / 24, px = x + 6 + 23 * GleanPage.Dice(i, 152), py = y + 3 + high * (born - DRAIN_FROM) / DRAIN_LONG;
			double ex = x + 17, ey = 151;
			px += (ex - px) * k * k + 3 * sin(age * 30 + i * 70) * (1 - k);
			py += (ey - py) * k * k;
			double s = 1.9 - 0.9 * k;
			FaceDot(px, py, s, s, i % 3 == 0 ? 0xf0ffd8 : i % 3 == 1 ? 0xffb070 : 0x88ff90, 1 - k * k * k);
		}
		// and sweat
		if (strains) for (int i = 0; i < 3; i++)
		{
			double age = push - 10 - i * 22;
			if (age < 0 || age > 26) continue;
			FaceDot(x + (i == 1 ? 8 : 27 - i), ry + 6 + age * age * 0.03, 1.2, 2, 0xd8f0ff, 0.9 * (1 - age / 26));
		}
	}

	private void FaceLine(double x, double y)
	{
		for (int i = 0; i < 27; i++)
		{
			double up = GleanPage.Dice(i, Level.maptime);
			FaceDot(x + i, y - 1 - 2.4 * up, 1.1, 1.6 + 2.4 * up, up > 0.55 ? 0xf4ffe0 : 0x7cff88, 0.55 + 0.45 * up);
		}
	}
	private void FaceDot(double x, double y, double w, double h, int hue, double seen)
	{
		if (seen <= 0) return;
		[x, y, w, h] = StatusbarToRealCoords(x, y, w, h);
		Screen.Dim(hue, seen, int(x + 0.5), int(y + 0.5), max(1, int(w + 0.5)), max(1, int(h + 0.5)));
	}
}
