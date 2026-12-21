#version 440

layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;

    vec4 u_col0;
    vec4 u_col1;
    vec4 u_col2;

    // x: styleMode (0=aurora/hybrid, 1=wave)
    // y: posMode (0=bottom, 1=top, 2=center, 3=full)
    // z: layers (2..5)
    // w: heightRatio
    vec4 u_params0;

    // x: intensity
    // y: reactivity
    // z: phase
    // w: ambient (0 or 1)
    vec4 u_params1;

    // x: previewSilentBoost
    // y: blurFactor (0.18..1.0)
    // z: mirror (0 or 1)
    // w: unused
    vec4 u_params2;

    // safeLeft, safeRight, safeTop, safeBottom (0..1)
    vec4 u_safe;

    // 16 smoothed spectrum bins packed into 4 vec4s
    vec4 u_bands0;
    vec4 u_bands1;
    vec4 u_bands2;
    vec4 u_bands3;
};

float getBin(int idx) {
    if (idx < 4) {
        if (idx == 0) return u_bands0.x;
        if (idx == 1) return u_bands0.y;
        if (idx == 2) return u_bands0.z;
        return u_bands0.w;
    } else if (idx < 8) {
        if (idx == 4) return u_bands1.x;
        if (idx == 5) return u_bands1.y;
        if (idx == 6) return u_bands1.z;
        return u_bands1.w;
    } else if (idx < 12) {
        if (idx == 8) return u_bands2.x;
        if (idx == 9) return u_bands2.y;
        if (idx == 10) return u_bands2.z;
        return u_bands2.w;
    } else {
        if (idx == 12) return u_bands3.x;
        if (idx == 13) return u_bands3.y;
        if (idx == 14) return u_bands3.z;
        return u_bands3.w;
    }
}

float sampleBand(float pos) {
    // Triangle/ping-pong reflection across 0..15 for seamless multi-layer offsets
    float period = 30.0;
    float m = mod(max(0.0, pos), period);
    float folded = m <= 15.0 ? m : (period - m);
    int lo = clamp(int(floor(folded)), 0, 15);
    int hi = min(15, lo + 1);
    float f = folded - float(lo);
    return mix(getBin(lo), getBin(hi), f);
}

vec3 layerColor(int l, int count) {
    int m = l - (l / 3) * 3;
    if (m == 0) return u_col0.rgb;
    if (m == 1) return u_col1.rgb;
    return u_col2.rgb;
}

void main() {
    float spanX = max(0.001, 1.0 - u_safe.x - u_safe.y);
    float spanY = max(0.001, 1.0 - u_safe.z - u_safe.w);
    float u = (qt_TexCoord0.x - u_safe.x) / spanX;
    float v = (qt_TexCoord0.y - u_safe.z) / spanY;

    // Softly mask outside safe border bounds so blur/glow never bleeds into outer bezel
    float blurF = clamp(u_params2.y, 0.12, 1.0);
    float maskX = smoothstep(-0.01, 0.03, u) * smoothstep(1.01, 0.97, u);
    float maskY = smoothstep(-0.005, 0.025, v) * smoothstep(1.005, 0.975, v);
    float boundMask = maskX * maskY;
    if (boundMask <= 0.001) {
        fragColor = vec4(0.0);
        return;
    }

    float styleMode = u_params0.x;
    float posMode = u_params0.y;
    int layers = clamp(int(u_params0.z + 0.5), 2, 5);
    float heightRatio = u_params0.w;

    float baseAlpha = clamp(u_params1.x, 0.08, 0.95);
    float react = u_params1.y;
    float phase = u_params1.z;
    float ambient = u_params1.w;
    float previewBoost = u_params2.x;
    float mirror = u_params2.z;

    float bandH = (posMode > 2.5) ? 1.0 : heightRatio;
    float uBand = (mirror > 0.5) ? abs(u * 2.0 - 1.0) : u;
    float sEdge = sin(clamp(u, 0.0, 1.0) * 3.14159265);
    float env = (posMode > 2.5) ? (0.45 + 0.55 * sEdge) : (0.12 + 0.88 * sEdge);

    vec3 accum = vec3(0.0);
    float accumAlpha = 0.0;

    for (int l = 0; l < 5; ++l) {
        if (l >= layers) break;
        float fl = float(l);
        float lt = fl / max(1.0, float(layers - 1));

        vec3 col = layerColor(l, layers);
        vec3 colNext = layerColor(l + 1, layers);

        float anchorY = 1.0;
        float dir = -1.0;
        if (posMode > 0.5 && posMode < 1.5) {
            anchorY = 0.0;
            dir = 1.0;
        } else if (posMode >= 1.5 && posMode < 2.5) {
            anchorY = 0.56;
            dir = (mod(fl, 2.0) < 0.5) ? -1.0 : 1.0;
        } else if (posMode >= 2.5) {
            anchorY = 0.35 + lt * 0.52;
            dir = -1.0;
        }

        float reach = bandH * (0.42 + lt * 0.45);
        float bandSample = sampleBand(uBand * 15.0 + fl * 1.4);
        float demoWave = previewBoost * (0.5 + 0.5 * sin(u * 9.0 + phase * 1.4 + fl * 1.3));
        float audioVal = min(1.4, (bandSample + demoWave) * react);

        float sway1 = sin(u * 5.2 + phase * (0.7 + fl * 0.14) + fl * 1.7);
        float sway2 = cos(u * 9.4 - phase * (0.48 + fl * 0.11) + fl * 2.5);
        float sway = (ambient > 0.5) ? (sway1 * 0.14 + sway2 * 0.08) : 0.0;

        float amp = clamp(0.18 + audioVal * 0.78 + sway, (ambient > 0.5) ? 0.14 : 0.02, 1.25);
        float crestH = max(0.015, reach * env * amp);
        float sd = (v - anchorY) * dir;

        if (styleMode > 0.5) {
            // Wave style: translucent fill + soft glowing crest stroke
            float fillMask = smoothstep(-0.01, 0.04, sd) * (1.0 - smoothstep(crestH - 0.018 * blurF, crestH + 0.012 * blurF, sd));
            float tFill = clamp(sd / crestH, 0.0, 1.0);
            vec3 fillCol = mix(colNext, col, tFill);
            float fillA = baseAlpha * (0.10 + 0.44 * tFill) * (1.0 - lt * 0.25) * fillMask;

            float lineHalf = mix(0.004, 0.014, blurF);
            float lineMask = exp(-pow((sd - crestH) / lineHalf, 2.0));
            float lineA = baseAlpha * (0.82 - lt * 0.12) * lineMask;

            vec3 layerRgb = fillCol * fillA + col * lineA;
            float layerA = fillA + lineA;
            accum += layerRgb;
            accumAlpha += layerA;
        } else {
            // Aurora / Hybrid style: velvety northern lights curtain + luminous crest halo
            float gradT = clamp(sd / crestH, 0.0, 1.0);
            float curtainBody = smoothstep(-0.01, 0.05, sd) * (1.0 - smoothstep(crestH * 0.88, crestH + reach * (0.16 + 0.22 * blurF), sd));
            float curtainShade = pow(gradT, 0.85) * curtainBody;
            float shimmer = 0.88 + 0.12 * sin(u * 24.0 + phase * 0.9 + fl * 2.1);

            float haloW = max(0.02, reach * (0.16 + 0.24 * blurF));
            float halo = exp(-pow((sd - crestH) / haloW, 2.0)) * smoothstep(-0.02, 0.04, sd);
            float coreW = max(0.007, reach * (0.045 + 0.06 * blurF));
            float core = exp(-pow((sd - crestH) / coreW, 2.0)) * smoothstep(-0.01, 0.03, sd);

            vec3 hCol = mix(col, colNext, smoothstep(0.15, 0.85, u));
            float aBody = baseAlpha * (0.42 - lt * 0.06) * curtainShade * shimmer;
            float aHalo = baseAlpha * (0.44 - lt * 0.06) * halo;
            float aCore = baseAlpha * (0.52 - lt * 0.10) * core;

            accum += hCol * (aBody + aHalo) + col * aCore;
            accumAlpha += aBody + aHalo + aCore;
        }
    }

    // Preserve hue saturation across overlapping additive aurora curtains
    float peak = max(accum.r, max(accum.g, accum.b));
    vec3 outRgb = peak > 0.0001 ? accum / (1.0 + 0.85 * peak) : vec3(0.0);
    float outA = clamp(accumAlpha / (1.0 + 0.55 * accumAlpha), 0.0, 1.0) * boundMask * qt_Opacity;
    fragColor = vec4(outRgb * boundMask * qt_Opacity, outA);
}
