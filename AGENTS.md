# Where Rain Returns

Use Xcode, Meson, Ninja and the standard Homebrew FFmpeg. Run `meson setup build` once from the repository root. Rendering needs a Metal 4 GPU.

- Edit timing and notes in `src/Cues.h`. Keep the CPU and GPU layout in `src/Frame.h` identical.
- Keep the English intertitles in `src/Titles.mm` and the bilingual cues in `film/where-rain-returns.ass` in sync. Check placement against moving footage.
- Keep the score reproducible. The waveform and replay come from the same dry take.
- List new shaders in `meson.build` in dependency order. Keep HDR grading in `35_Color.metal` and encoding in `tools/encode.sh`.
- Format changed native files and shaders with `xcrun clang-format -i`. Use `meson format -i meson.build` for the build file.

Run `meson test -C build` for timing and `meson compile -C build preview` for the edit. Check the replay, the comb strikes and the final fade. Use `meson compile -C build publish` to refresh both movies and the cover. Keep intermediate files in `build/`.
