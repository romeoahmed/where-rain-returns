# Where Rain Returns

_A short film about GPT-6.3 Astra, written in twelve drops of rain._

![Astra in ivory type beside copper and blue filaments circling a star](film/cover.png)

> Could you set the rain to music?

At 14.40 seconds, a drop hits the water. Another follows three tenths of a second later.
Slow the rain to a quarter of its speed and the space between those two notes opens up to 1.20 seconds.

Twelve drops become twelve brass pins. The cylinder turns once, and it rains again.
Listen for the first three notes as the title appears.

**74.4 seconds** · 31 bars at 100 BPM · [Bilingual subtitles](film/where-rain-returns.ass) · [Build](#build) · [Credits](#credits)

## Build

On a Mac with a Metal 4 GPU and Xcode, run these commands from the repository root.

```sh
brew install meson ninja ffmpeg
meson setup build
meson test -C build
meson compile -C build preview
```

Play `build/preview.mp4`. Load [the ASS file](film/where-rain-returns.ass) in a player with libass support for Simplified Chinese and English. The subtitles use Songti SC and Baskerville and follow the lettering from shot to shot.

To render both editions, run `meson compile -C build publish`. This local target verifies both movies by decoding them, then copies the movies and a fresh cover to `film/`. The movies stay out of Git.

| Edition | Local file                   | Picture                               |
| ------- | ---------------------------- | ------------------------------------- |
| HDR     | `where-rain-returns-hdr.mp4` | 3840 × 1920 · 10-bit AV1 · BT.2020 PQ |
| SDR     | `where-rain-returns.mp4`     | 1920 × 960 · H.264 · BT.709           |

Both run at 30 fps and share the same 48 kHz stereo AAC track. The standard Homebrew FFmpeg build provides all the encoders.

## Change one note

One phrase drives the C++23 score and the Metal animation. In [Cues.h](src/Cues.h), change the first MIDI key in `phrase` from 62 to 64 and rebuild the preview.
Listen for a higher note, look for a smaller ripple, then watch the first brass pin move two teeth along the comb.

- [The score](src/Score.cpp) synthesizes the rain. The waveform and slow replay draw on the same samples before the strings and reverb come in.
- [The mechanism](src/Frame.h) turns once every 4.8 seconds. Each pin reaches a [steel tooth](src/shaders/25_Box.metal) at the instant it sounds.
- [The Objective-C++ renderer](src/Render.mm) combines up to four exposures per frame. [Core Text](src/Titles.mm) adds the lettering. The [HDR grade](src/shaders/35_Color.metal) keeps the paper at or below 203 cd/m² and lets the stars approach 1,000.

## Credits

An independent film by [Romeo Ahmed](https://github.com/romeoahmed), made with Codex.
[OpenAI’s introduction to Astra](https://openai.com/index/introducing-gpt-6-3-astra/) inspired the replay, and [persistent reasoning](https://developers.openai.com/api/docs/guides/persistent-reasoning) inspired the music box. The rain and its timing are scripted. Rendering runs locally without API calls.

The code is available under the [MIT License](LICENSE).

The film, original score, cover and subtitles are © 2026 Romeo Ahmed, licensed under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Credit Romeo Ahmed, link to the work and license, and indicate any changes. Commercial use of these works requires separate permission.
