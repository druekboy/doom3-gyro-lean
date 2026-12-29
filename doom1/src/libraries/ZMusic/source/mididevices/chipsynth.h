#pragma once
// Gyro Lean: an arcade machine's sound chip that listens in on the level's music. It hears every note the real synth
// gets, so the two can be faded into each other in the middle of a bar.
#include <atomic>
#include <cmath>
#include <cstdint>
#include <algorithm>
#include <vector>

class ChipSynth
{
	enum EKind { Pulse12, Pulse25, Pulse50, Fat, Triangle, Soft, Kick, Snare, Hat, Crash, Tom, Tick };

	struct Voice
	{
		bool on = false, held = false;
		int ch = 0, note = 0;
		EKind kind = Pulse25;
		double phase = 0, phase2 = 0, freq = 440, level = 0, env = 0, fall = 1, age = 0;
		float left = 1, right = 1;
		uint32_t noise = 1;
		float grain = 0;
		double grainAt = 0;
	};
	struct Channel
	{
		int program = 0, volume = 100, expression = 127, pan = 64;
		double bend = 0, bendRange = 2;
		bool pedal = false;
		int rpn = 0x3fff;
	};

	Voice voices[48];
	Channel channels[16];
	std::vector<float> echo;
	size_t echoAt = 0;
	double lowL = 0, lowR = 0, loudOwn = 0, loudSynth = 0;

	static double Blep(double t, double dt)		// takes the worst edge off a step
	{
		if (t < dt) { t /= dt; return t + t - t * t - 1; }
		if (t > 1 - dt) { t = (t - 1) / dt; return t * t + t + t + 1; }
		return 0;
	}
	static double Square(double t, double dt, double duty)
	{
		double v = t < duty ? 1 : -1;
		v += Blep(t, dt);
		v -= Blep(std::fmod(t + 1 - duty, 1.), dt);
		return v - (2 * duty - 1);
	}

	static EKind KindOf(int program, double& fall, double& level)
	{
		// fall: seconds until it is nearly gone while the key is held, 0 = it stays
		fall = 0; level = 1;
		if (program < 8) { fall = 1.4; return Pulse25; }						// pianos
		if (program < 16) { fall = 0.7; return Pulse12; }						// bells
		if (program < 24) { level = 0.8; return Pulse50; }						// organs
		if (program < 29) { fall = 0.9; level = 0.95; return Pulse25; }			// guitars
		if (program < 32) { fall = 3.5; level = 1.05; return Fat; }				// the loud ones
		if (program < 40) { level = 1.5; return Triangle; }						// basses
		if (program < 56) { level = 0.62; return Soft; }						// strings, choirs
		if (program < 64) { level = 0.9; return Pulse25; }						// brass
		if (program < 80) { level = 0.9; return Pulse50; }						// reeds, pipes
		if (program < 88) { level = 0.9; return program & 1 ? Fat : Pulse25; }	// leads
		if (program < 104) { level = 0.6; return Soft; }						// pads
		fall = program >= 112 ? 0.3 : 0.8;
		return Pulse12;
	}

	void NoteOn(int ch, int note, int vel)
	{
		if (ch == 9 && note == 0) return;
		Voice* v = nullptr;
		for (Voice& one : voices) if (one.on && one.ch == ch && one.note == note) { v = &one; break; }
		if (!v) for (Voice& one : voices) if (!one.on) { v = &one; break; }
		if (!v) v = &*std::min_element(std::begin(voices), std::end(voices), [](const Voice& a, const Voice& b) { return a.env * a.level < b.env * b.level; });
		const Channel& c = channels[ch];
		*v = Voice();
		v->on = v->held = true;
		v->ch = ch;
		v->note = note;
		v->noise = 0x5a5a + note * 77 + ch;
		v->env = 1;
		double fall = 0, level = 1;
		if (ch == 9)
		{
			switch (note)
			{
			case 35: case 36: v->kind = Kick; fall = 0.16; level = 2.6; break;
			case 37: case 39: case 38: case 40: v->kind = Snare; fall = 0.17; level = 1.5; break;
			case 42: case 44: case 69: case 70: case 82: v->kind = Hat; fall = 0.045; level = 0.6; break;
			case 46: v->kind = Hat; fall = 0.22; level = 0.6; break;
			case 49: case 51: case 52: case 53: case 55: case 57: case 59: v->kind = Crash; fall = note == 51 || note == 59 || note == 53 ? 0.25 : 0.8; level = note == 51 || note == 59 ? 0.5 : 0.85; break;
			case 41: case 43: case 45: case 47: case 48: case 50: v->kind = Tom; v->freq = 70 + (note - 41) * 14; fall = 0.22; level = 1.9; break;
			default: v->kind = Tick; v->freq = 500 + (note % 12) * 110; fall = 0.05; level = 0.7; break;
			}
		}
		else v->kind = KindOf(c.program, fall, level);
		v->fall = fall;
		v->level = level * vel * vel / (127. * 127.) * 0.6 + level * vel / 127. * 0.4;
		const double pan = ch == 9 ? 0 : (c.pan - 64) / 64. * 0.6;
		v->left = float((std::min)(1., 1 - pan));
		v->right = float((std::min)(1., 1 + pan));
	}

public:
	void Event(int status, int a, int b)
	{
		const int ch = status & 15;
		Channel& c = channels[ch];
		switch (status & 0xf0)
		{
		case 0x90:
			if (b > 0) { NoteOn(ch, a, b); break; }
			// falls through
		case 0x80:
			for (Voice& v : voices) if (v.on && v.held && v.ch == ch && v.note == a && ch != 9 && !c.pedal) v.held = false;
			if (c.pedal) for (Voice& v : voices) if (v.on && v.ch == ch && v.note == a) v.note |= 256;		// goes with the pedal
			break;
		case 0xb0:
			if (a == 7) c.volume = b;
			else if (a == 11) c.expression = b;
			else if (a == 10) c.pan = b;
			else if (a == 101) c.rpn = (c.rpn & 0x7f) | (b << 7);
			else if (a == 100) c.rpn = (c.rpn & 0x3f80) | b;
			else if (a == 6 && c.rpn == 0) c.bendRange = b;
			else if (a == 64)
			{
				c.pedal = b >= 64;
				if (!c.pedal) for (Voice& v : voices) if (v.on && v.ch == ch && (v.note & 256)) v.held = false;
			}
			else if (a == 120 || a == 123) for (Voice& v : voices) { if (v.ch == ch) v.held = false; }
			else if (a == 121) { c.expression = 127; c.bend = 0; c.pedal = false; }
			break;
		case 0xc0: c.program = a; break;
		case 0xe0: c.bend = ((b << 7 | a) - 8192) / 8192.; break;
		}
	}

	void Reset()
	{
		for (Voice& v : voices) v.on = false;
		for (Channel& c : channels) c = Channel();
	}

	// buffer: what the real synth made, stereo. from, to: how much of this chip goes in at its start and end.
	// up: half tones higher. beat: samples in a sixteenth
	void Mix(float* buffer, int count, int rate, double from, double to, double up, double beat)
	{
		const double dt0 = 1. / rate;
		if (echo.size() != size_t(rate) * 2) { echo.assign(size_t(rate) * 2, 0.f); echoAt = 0; }
		const size_t behind = size_t(std::clamp(beat * 3, 1000., rate * 0.9));
		double freq[48], gain[48];
		for (int i = 0; i < 48; i++)
		{
			const Voice& v = voices[i];
			if (!v.on) continue;
			const Channel& c = channels[v.ch];
			const double vol = c.volume / 127. * c.expression / 127.;
			gain[i] = v.level * (0.35 * vol + 0.65 * vol * vol);
			freq[i] = v.ch == 9 ? v.freq : 440 * std::pow(2., ((v.note & 127) - 69 + up + c.bend * c.bendRange) / 12);
		}
		for (int s = 0; s < count; s++)
		{
			double l = 0, r = 0, send = 0;
			for (int i = 0; i < 48; i++)
			{
				Voice& v = voices[i];
				if (!v.on) continue;
				v.age += dt0;
				// the volume goes in sixteen steps, like theirs did
				if (v.fall > 0) v.env -= v.env * dt0 * 3.5 / v.fall;
				if (!v.held) v.env -= dt0 * (v.kind == Soft ? 5 : 14);
				if (v.env < 0.03) { v.on = false; continue; }
				double loud = std::ceil((std::min)(1., v.env) * 15) / 15 * gain[i], f = freq[i], x = 0;
				if (v.kind == Soft) loud *= (std::min)(1., v.age / 0.07);
				if (v.ch != 9)
				{
					// a coin's worth of an octave at the start, a wobble when it stays
					if (v.kind != Triangle && v.kind != Soft && v.age < 0.022) f *= 2;
					// what the strings would hold runs up and down an octave instead, in sixteenths
					const int step = int(v.age * rate / beat);
					if (v.kind == Soft && (step & 1)) f *= 2;
					else if (v.kind == Fat && v.age > 0.3 && step % 4 == 2) f *= 2;
					if (v.age > 0.22 && v.kind != Triangle) f *= 1 + 0.005 * std::sin(v.age * 38) * (std::min)(1., (v.age - 0.22) * 4);
				}
				auto sweep = [&](double a, double b, double t) { return b + (a - b) * std::exp(-v.age / t); };
				if (v.kind == Kick) f = sweep(260, 46, 0.028);
				else if (v.kind == Tom) f = sweep(v.freq * 2.4, v.freq, 0.05);
				else if (v.kind == Snare) f = sweep(420, 180, 0.02);
				const double dt = (std::min)(0.45, f * dt0);
				v.phase += dt;
				if (v.phase >= 1) v.phase -= 1;
				if (v.kind >= Snare && v.kind <= Crash)
				{
					// a shift register, as fast as the drum is bright
					v.grainAt += dt0 * (v.kind == Snare ? sweep(14000, 6000, 0.05) : v.kind == Hat ? 19000 : 11000);
					while (v.grainAt >= 1)
					{
						v.grainAt -= 1;
						v.noise = (v.noise >> 1) ^ ((v.noise & 1) ? 0xb400u : 0);
						v.grain = (v.noise & 1) ? 1.f : -1.f;
					}
				}
				switch (v.kind)
				{
				case Pulse12: x = Square(v.phase, dt, 0.125) * 0.9; break;
				case Pulse25: x = Square(v.phase, dt, 0.25) * 0.75; break;
				case Pulse50: x = Square(v.phase, dt, 0.5) * 0.6; break;
				case Soft: x = Square(v.phase, dt, 0.5 + 0.18 * std::sin(v.age * 4)) * 0.55; break;
				case Fat:
					v.phase2 += dt * 1.0065;
					if (v.phase2 >= 1) v.phase2 -= 1;
					x = (Square(v.phase, dt, 0.25) + Square(v.phase2, dt, 0.125)) * 0.5;
					break;
				case Triangle: case Kick: case Tom:
					x = std::floor((4 * std::fabs(v.phase - 0.5) - 1) * 7.5 + 0.5) / 7.5 * 0.75;
					break;
				case Snare: x = v.grain * 0.7 + (v.phase < 0.5 ? 0.35 : -0.35) * (v.age < 0.05 ? 1 : 0); break;
				case Hat: case Crash: x = v.grain * 0.6; break;
				case Tick: x = Square(v.phase, dt, 0.25) * 0.6; break;
				}
				x *= loud;
				l += x * v.left;
				r += x * v.right;
				if (v.ch != 9 && v.kind != Triangle) send += x;
			}
			// one echo, three sixteenths later
			const float back = echo[(echoAt + echo.size() - behind) % echo.size()];
			echo[echoAt] = float(send * 0.30 + back * 0.32);
			echoAt = (echoAt + 1) % echo.size();
			l += back * 0.8;
			r += back * 0.8;
			lowL += (l - lowL) * 0.8;
			lowR += (r - lowR) * 0.8;

			float* at = buffer + s * 2;
			// louder than the band it stands in for
			loudOwn += ((lowL * lowL + lowR * lowR) * 0.5 - loudOwn) * dt0 * 1.5;
			loudSynth += ((double(at[0]) * at[0] + double(at[1]) * at[1]) * 0.5 - loudSynth) * dt0 * 1.5;
			const double even = std::clamp(std::sqrt(loudSynth / (std::max)(loudOwn, 1e-5)) * 1.7, 0.02, 0.8);
			const double mix = from + (to - from) * s / count;
			at[0] = float(at[0] * (1 - mix) + std::tanh(lowL * even) * mix);
			at[1] = float(at[1] * (1 - mix) + std::tanh(lowR * even) * mix);
		}
	}

	// nobody listens: notes only end
	void Skip(int count, int rate)
	{
		const double t = double(count) / rate;
		for (Voice& v : voices)
		{
			if (!v.on) continue;
			v.age += t;
			if (v.fall > 0) v.env *= std::exp(-t * 3.5 / v.fall);
			if (!v.held) v.env -= t * 14;
			if (v.env < 0.03) v.on = false;
		}
	}
};
