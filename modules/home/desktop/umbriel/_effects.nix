{
  inputs,
  pkgs,
  ...
}: let
  effectsDir = "${inputs.umbriel.packages.${pkgs.stdenv.hostPlatform.system}.default}/share/umbriel/effects";
  audioBorderShader = pkgs.writeText "umbriel-audio-border.glsl" ''
    vec3 hueShift(vec3 col, float angleRad) {
      const vec3 k = vec3(0.577350269);
      float c = cos(angleRad);
      float s = sin(angleRad);
      return col * c + cross(k, col) * s + k * dot(k, col) * (1.0 - c);
    }

    vec3 boostSat(vec3 col, float sat, float gain) {
      float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
      return clamp(mix(vec3(luma), col, sat) * gain, 0.0, 1.0);
    }

    vec4 border(vec2 uv) {
      vec4 native = umbriel_sample(uv);
      if (umbriel_audio_available() < 0.5) {
        return native;
      }

      vec2 p = uv - vec2(0.5);
      float angle = atan(abs(p.x), p.y) / 3.14159265;

      float bass = umbriel_audio_spectrum(0.03);
      float mid  = umbriel_audio_spectrum(0.28);
      float high = umbriel_audio_spectrum(0.60);

      float s0 = umbriel_audio_spectrum(clamp(angle * 0.65 - 0.03, 0.0, 1.0));
      float s1 = umbriel_audio_spectrum(clamp(angle * 0.65,        0.0, 1.0));
      float s2 = umbriel_audio_spectrum(clamp(angle * 0.65 + 0.03, 0.0, 1.0));
      float band = (s0 + 2.0 * s1 + s2) * 0.25;

      float energy = clamp(band * 2.6, 0.0, 1.0);
      float kick   = clamp(bass * 2.2, 0.0, 1.0);
      float pulse  = clamp(max(energy, kick * 0.75), 0.0, 1.0);

      vec3 src0 = umbriel_palette_count > 0 ? umbriel_palette_at(0.0).rgb  : native.rgb;
      vec3 src1 = umbriel_palette_count > 0 ? umbriel_palette_at(0.50).rgb : src0;
      vec3 cA   = boostSat(src0, 1.95, 1.0);
      vec3 cB   = boostSat(hueShift(cA, 0.78), 1.65, 1.05); // +45 deg stays in wallpaper's color family
      vec3 cC   = boostSat(src1, 1.70, 1.08);

      vec3 grad = mix(cA, cB, smoothstep(0.05, 0.60, angle));
      grad = mix(grad, cC, smoothstep(0.35, 0.95, energy + 0.30 * high));
      grad = mix(grad, vec3(1.0), 0.25 * kick * kick);

      float wave = 0.80 + 0.20 * sin(angle * 20.0 - (bass + mid) * 8.0);
      float active = smoothstep(0.01, 0.14, pulse);

      float d = max(umbriel_border_distance(uv), 0.0);
      float thickness = 1.0 + 2.0 * pulse;
      float ringAlpha = 1.0 - smoothstep(thickness - 0.6, thickness + 0.3, d);
      vec4 audioRing = vec4(clamp(grad * wave, 0.0, 1.0), 1.0) * ringAlpha;

      return mix(native, audioRing, active);
    }
  '';
in {
  programs.umbriel.settings = {
    include.files = [
      "${effectsDir}/screen/vignette/effect.toml"
      "${effectsDir}/window/scanlines/effect.toml"
    ];

    effects = {
      border = "audio";
      screen_cast = "vignette";
      max_fps = 60;

      preset.audio = {
        kind = "border";
        shader = "${audioBorderShader}";
        palette = true;
        padding = 2;
        animated = false;
      };
    };
  };
}
