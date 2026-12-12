#!/usr/bin/env bash
set -euo pipefail

ffmpeg=$1
render=("$2" "$3" "$4")
edition=$5
output=$6

case "$edition" in
    master|cover) width=3840 ;;
    share)        width=1920 ;;
    preview)      width=1280 ;;
esac

input=("$ffmpeg" -v error -y -f rawvideo -pixel_format rgb48le
       -video_size "${width}x$((width / 2))" -framerate 30 -i -)
if [[ $edition == cover ]]; then
    "${render[@]}" "$width" sdr 10 | "${input[@]}" -frames:v 1 -pix_fmt rgb24 -update 1 "$output"
    exit
fi

audio=$7
if [[ $edition == master ]]; then
    mode=hdr
    primaries=bt2020
    transfer=smpte2084
    matrix=bt2020nc
    pixels=yuv420p10le
    codec=(-c:v libsvtav1 -preset 6 -crf 20 -svtav1-params tune=0)
else
    mode=sdr
    primaries=bt709
    transfer=bt709
    matrix=bt709
    pixels=yuv420p
    codec=(-c:v libx264 -preset medium -crf 18 -maxrate 9M -bufsize 14M)
    if [[ $edition == preview ]]; then
        codec=(-c:v libx264 -preset ultrafast -crf 16)
    fi
fi

# Metal has already applied the display transform. Only resample to limited-range YUV.
filter="setparams=colorspace=gbr:color_primaries=$primaries:color_trc=$transfer"
filter+=",scale=in_range=full:out_range=tv:out_color_matrix=$matrix:out_chroma_loc=left:flags=accurate_rnd+full_chroma_int"
filter+=",format=$pixels,setsar=1"
"${render[@]}" "$width" "$mode" |
    "${input[@]}" -i "$audio" -vf "$filter" "${codec[@]}" -c:a copy \
        -metadata title="Where Rain Returns | GPT-6.3 Astra" -movflags +faststart "$output"
