// Earthrise sky for Ghostty:
//   * faint twinkling background stars
//   * real constellations (Orion, Big Dipper, Cassiopeia), stars only
//   * rare shooting stars
// All of it only on the black space of earthrise.jpg - never on the Earth
// (including its dark side), the moon, or text.
//
// Ghostty doesn't give shaders the background image in a usable form, so each
// pixel is mapped into image space with the same placement as the config
// (background-image-fit = cover, position = bottom-center) and tested against
// the Earth's disc and the lunar horizon measured from the 1920x1280 image.
// If you change the image or its fit/position, the sky won't line up.

const vec2  IMG     = vec2(1920.0, 1280.0);
const vec2  EARTH_C = vec2(886.0, 870.0);   // earth centre, image px (fit to lit limb)
const float EARTH_R = 328.0;                // earth radius, image px
// lunar horizon: y = a x^2 + b x + c  (image px, y down)
const float HOR_A = 1.440807858e-04;
const float HOR_B = -4.017166060e-01;
const float HOR_C = 1060.5837;

// ---- tuning ----------------------------------------------------------------
const float FIELD_BRIGHTNESS  = 0.55;  // random background stars
const float CONST_BRIGHTNESS  = 0.5;   // constellation stars
const float CONST_LINE_ALPHA  = 0.0;   // constellation lines (e.g. 0.07 to show them)
const float METEOR_BRIGHTNESS = 0.45;
// Time is split into 2s slots; each has a 12% chance of a shooting star,
// i.e. ~1 in 1000 frames at 60fps (about one every 15-20s on average).
// METEOR_SLOT must stay >= METEOR_LIFE or meteors get cut off.
const float METEOR_SLOT   = 2.0;
const float METEOR_CHANCE = 0.12;
const float METEOR_LIFE   = 1.4;       // seconds visible
// -----------------------------------------------------------------------------

const int N_CSTARS = 20;
const vec3 CSTARS[20] = vec3[20](  // image px x, y, magnitude
    vec3(214.1, 309.3, 0.5)  /* Betelgeuse */,
    vec3(394.1, 334.7, 1.6)  /* Bellatrix */,
    vec3(334.3, 248.8, 3.4)  /* Meissa */,
    vec3(300.5, 533.7, 1.8)  /* Alnitak */,
    vec3(327.8, 515.9, 1.7)  /* Alnilam */,
    vec3(353.0, 494.3, 2.2)  /* Mintaka */,
    vec3(258.4, 719.2, 2.1)  /* Saiph */,
    vec3(457.8, 683.9, 0.1)  /* Rigel */,
    vec3(1754.1, 233.9, 1.8)  /* Dubhe */,
    vec3(1758.9, 330.6, 2.4)  /* Merak */,
    vec3(1626.7, 379.0, 2.4)  /* Phecda */,
    vec3(1571.8, 318.9, 3.3)  /* Megrez */,
    vec3(1473.6, 338.1, 1.8)  /* Alioth */,
    vec3(1397.5, 356.7, 2.2)  /* Mizar */,
    vec3(1337.5, 457.8, 1.9)  /* Alkaid */,
    vec3(1030.1, 353.3, 2.3)  /* Caph */,
    vec3(951.9, 405.5, 2.2)  /* Schedar */,
    vec3(911.5, 321.9, 2.5)  /* Navi */,
    vec3(838.9, 331.5, 2.7)  /* Ruchbah */,
    vec3(767.6, 262.9, 3.4)  /* Segin */
);
const int N_CLINES = 19;
const ivec2 CLINES[19] = ivec2[19](
    ivec2(2, 0),
    ivec2(2, 1),
    ivec2(0, 3),
    ivec2(1, 5),
    ivec2(3, 4),
    ivec2(4, 5),
    ivec2(3, 6),
    ivec2(5, 7),
    ivec2(8, 9),
    ivec2(9, 10),
    ivec2(10, 11),
    ivec2(11, 8),
    ivec2(11, 12),
    ivec2(12, 13),
    ivec2(13, 14),
    ivec2(15, 16),
    ivec2(16, 17),
    ivec2(17, 18),
    ivec2(18, 19)
);

float hash(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

float twinkle(float seed, float minSpeed, float maxSpeed) {
    float speed = mix(minSpeed, maxSpeed, hash(vec2(seed, 3.1)));
    return 0.55 + 0.45 * sin(iTime * speed + seed * 40.0);
}

// screen -> background image pixel coords; also returns image px per screen px
vec2 toImage(vec2 fragCoord, out float scale) {
    scale = max(iResolution.x / IMG.x, iResolution.y / IMG.y);              // cover
    vec2 off = vec2((iResolution.x - IMG.x * scale) * 0.5,
                    iResolution.y - IMG.y * scale);                          // bottom-center
    vec2 topDown = vec2(fragCoord.x, iResolution.y - fragCoord.y);
    return (topDown - off) / scale;
}

// 1.0 in open space, 0.0 on earth / moon
float spaceMask(vec2 p) {
    float feather = 12.0;
    float earth = smoothstep(EARTH_R + 14.0, EARTH_R + 14.0 + feather, length(p - EARTH_C));
    float horizon = HOR_A * p.x * p.x + HOR_B * p.x + HOR_C;
    float moon = smoothstep(horizon - 6.0, horizon - 6.0 - feather, p.y);
    return earth * moon;
}

float starLayer(vec2 px, float cell, float density, float seed) {
    vec2 id = floor(px / cell);
    float h = hash(id + seed);
    if (h > density) return 0.0;
    vec2 pos = (id + 0.15 + 0.7 * vec2(hash(id + seed + 1.7), hash(id + seed + 9.3))) * cell;
    float core = smoothstep(1.4, 0.0, length(px - pos));
    float brightness = 0.35 + 0.65 * hash(id + seed + 5.5);
    return core * twinkle(h * 97.0 + seed, 0.45, 1.05) * brightness;   // ~6-14s period
}

float segDist(vec2 p, vec2 a, vec2 b) {
    vec2 pa = p - a, ba = b - a;
    float t = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
    return length(pa - ba * t);
}

float constellations(vec2 p, float scale) {
    float v = 0.0;
    for (int i = 0; i < N_CSTARS; i++) {
        vec3 s = CSTARS[i];
        float d = length(p - s.xy) * scale;                 // screen px
        float mag = clamp(1.0 - s.z / 4.0, 0.15, 1.0);      // brighter stars = bigger
        float core = smoothstep(1.2 + 0.6 * mag, 0.0, d);
        float halo = smoothstep(2.5 + 1.5 * mag, 0.0, d) * 0.06 * mag;
        v += (core * (0.45 + 0.55 * mag) + halo) * twinkle(float(i) + 0.37, 0.45, 1.05);
    }
    float line = 0.0;
    if (CONST_LINE_ALPHA > 0.0)
    for (int i = 0; i < N_CLINES; i++) {
        vec2 a = CSTARS[CLINES[i].x].xy, b = CSTARS[CLINES[i].y].xy;
        // stop the line short of each star so stars read as points
        vec2 dir = normalize(b - a);
        float gap = 7.0 / scale;
        float d = segDist(p, a + dir * gap, b - dir * gap) * scale;
        line = max(line, smoothstep(0.9, 0.0, d));
    }
    return v * CONST_BRIGHTNESS + line * CONST_LINE_ALPHA;
}

float shootingStar(vec2 fragCoord) {
    float slot = floor(iTime / METEOR_SLOT);
    if (hash(vec2(slot, 7.13)) > METEOR_CHANCE) return 0.0;
    float t = (iTime - slot * METEOR_SLOT) / METEOR_LIFE;   // 0..1 over its life
    if (t > 1.0) return 0.0;

    vec2 res = iResolution.xy;
    vec2 start = vec2(mix(0.1, 0.9, hash(vec2(slot, 1.1))) * res.x,
                      mix(0.72, 0.98, hash(vec2(slot, 2.2))) * res.y);   // y up
    float side = hash(vec2(slot, 3.3)) < 0.5 ? -1.0 : 1.0;
    float ang = mix(0.35, 0.75, hash(vec2(slot, 4.4)));                 // radians below horizontal
    vec2 dir = normalize(vec2(side * cos(ang), -sin(ang)));
    float travel = mix(0.05, 0.08, hash(vec2(slot, 5.5))) * res.x;   // short, slow glide
    float tail = travel * 0.35;

    vec2 head = start + dir * travel * t;
    vec2 rel = fragCoord - head;
    float along = -dot(rel, dir);                 // >0 behind the head
    float across = abs(dot(rel, vec2(-dir.y, dir.x)));
    if (along < -2.0 || along > tail) return 0.0;

    float streak = 1.0 - clamp(along / tail, 0.0, 1.0);
    streak *= streak;
    float width = smoothstep(0.7, 0.0, across);
    float headGlow = smoothstep(1.2, 0.0, length(rel)) * 0.6;
    float life = smoothstep(0.0, 0.25, t) * smoothstep(1.0, 0.55, t);
    return (streak * width + headGlow) * life;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 term = texture(iChannel0, uv);

    float scale;
    vec2 p = toImage(fragCoord, scale);
    float space = spaceMask(p);

    // keep everything off text / coloured cells
    float lum = dot(term.rgb, vec3(0.299, 0.587, 0.114));
    float notText = 1.0 - smoothstep(0.06, 0.12, lum);

    float k = notText * space;
    if (k <= 0.0) { fragColor = term; return; }

    float field = starLayer(fragCoord, 64.0, 0.10, 0.0)
                + starLayer(fragCoord, 140.0, 0.12, 17.0) * 1.4;

    float a = field * FIELD_BRIGHTNESS
            + constellations(p, scale)
            + shootingStar(fragCoord) * METEOR_BRIGHTNESS;
    a = clamp(a * k, 0.0, 1.0);

    vec3 starColor = vec3(0.80, 0.85, 1.0);
    fragColor = vec4(term.rgb + starColor * a, max(term.a, a));
}
