project(
    'where-rain-returns',
    'cpp',
    'objcpp',
    meson_version: '>=1.8',
    default_options: ['cpp_std=c++23', 'buildtype=release', 'warning_level=3'],
)

ffmpeg = find_program('ffmpeg')
apple = dependency(
    'appleframeworks',
    modules: ['Foundation', 'Metal', 'CoreGraphics', 'CoreText'],
)
render = executable(
    'render',
    'src/Render.mm',
    'src/Titles.mm',
    dependencies: apple,
    objcpp_args: ['-fobjc-arc'],
)
compose = executable('compose', 'src/Score.cpp', 'src/Synth.cpp')

# One performance supplies both the waveform and the soundtrack.
score = custom_target(
    'score',
    output: ['mix.f32', 'rain.bin'],
    command: [compose, '@OUTPUT@'],
    build_by_default: true,
)
pcm = ['-f', 'f32le', '-ar', '48000', '-ac', '2', '-i', '@INPUT@']
aac = ['-c:a', 'aac', '-b:a', '320k']
audio = custom_target(
    'audio',
    input: score[0],
    output: 'score.m4a',
    command: [ffmpeg, '-v', 'error', '-y', pcm, aac, '@OUTPUT@'],
)

# Runtime compilation needs a single translation unit, in dependency order.
shaders = custom_target(
    'shaders',
    input: files(
        'src/Cues.h',
        'src/Frame.h',
        'src/shaders/00_Common.metal',
        'src/shaders/10_Water.metal',
        'src/shaders/15_Listen.metal',
        'src/shaders/20_Score.metal',
        'src/shaders/25_Box.metal',
        'src/shaders/30_Garden.metal',
        'src/shaders/35_Color.metal',
        'src/shaders/40_Film.metal',
    ),
    output: 'film.metal',
    command: [find_program('cat'), '@INPUT@'],
    capture: true,
    build_by_default: true,
)

timing = executable('timing', 'tests/Timing.cpp', include_directories: 'src')
test('synchronization', timing, args: [score[1]])

encode = [find_program('tools/encode.sh'), ffmpeg, render, shaders, score[1]]
outputs = {}
foreach name, filename : {
    'master': 'where-rain-returns-hdr.mp4',
    'share': 'where-rain-returns.mp4',
    'cover': 'cover.png',
    'preview': 'preview.mp4',
}
    soundtrack = name == 'cover' ? [] : [audio]
    media = custom_target(
        name,
        output: filename,
        command: [encode, name, '@OUTPUT@', soundtrack],
        console: true,
    )
    outputs += {name: media}
endforeach

run_target(
    'publish',
    command: [
        find_program('tools/publish.sh'),
        outputs['master'],
        outputs['share'],
        outputs['cover'],
        meson.project_source_root() / 'film',
    ],
)
