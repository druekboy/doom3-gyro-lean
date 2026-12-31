// Gyro Lean: the machine that runs all this can't keep up: the picture loses its place in strips and blocks, the bar at
// the bottom with it. sick: 0 to 1. face: where your face is (left, top, right, bottom). That stays where it is.
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

void main()
{
	vec2 res = vec2(textureSize(InputTexture, 0)), uv = TexCoord;
	float beat = floor(tick / 2.0), cell = max(1.0, floor(res.y / 240.0 + 0.5));
	vec2 at = floor(uv * res / cell);
	float band = floor(at.y / 26.0 + hash(vec2(beat, 2.0)) * 3.0), row = floor(at.y / 4.0);
	// strips slide away, and come round again on the other side
	float gone = step(1.0 - sick * 0.75, hash(vec2(band, beat))) * (hash(vec2(band, beat + 9.0)) - 0.5) * 0.5 + step(1.0 - sick * 0.3, hash(vec2(row, beat + 3.0))) * (hash(vec2(row, beat + 5.0)) - 0.5) * 0.22;
	uv.x = fract(uv.x + gone * sick);
	// whole blocks show what belongs somewhere else, eight by eight like everything in there
	vec2 block = floor(at / vec2(16.0, 8.0));
	float wrong = step(1.0 - sick * sick * 0.16, hash(block + beat * 1.7));
	if (wrong > 0.5) uv = fract((floor(hash(block + 3.0) * vec2(20.0, 28.0)) * vec2(16.0, 8.0) + mod(at, vec2(16.0, 8.0)) + 0.5) * cell / res);
	float apart = 0.007 * sick * step(0.35, hash(vec2(band, beat + 1.0)));
	vec4 c = vec4(texture(InputTexture, uv + vec2(apart, 0.0)).r, texture(InputTexture, uv).g, texture(InputTexture, uv - vec2(apart, 0.0)).b, 1.0);
	// colours fall over: the first drops of the other world
	float drop = hash(block * 1.3 + beat);
	if (drop > 1.0 - 0.05 * sick * sick) c.rgb = drop > 1.0 - 0.012 * sick * sick ? vec3(1.0, 0.18, 0.66) : c.brg * 1.5;
	c.rgb *= 1.0 - 0.18 * sick * step(0.5, fract(at.y / 2.0));
	vec2 me = vec2(TexCoord.x, 1.0 - TexCoord.y);
	vec2 him = vec2(uv.x, 1.0 - uv.y);		// (and it doesn't turn up anywhere else either)
	if (me.x > face.x && me.x < face.z && me.y > face.y && me.y < face.w || him.x > face.x && him.x < face.z && him.y > face.y && him.y < face.w) c = texture(InputTexture, TexCoord);
	FragColor = c;
}
