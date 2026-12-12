#!/usr/bin/env bash
set -euo pipefail

# Verify the color description after decoding the stream headers, then decode both tracks.
check() {
    local movie=$1 expected=$2 actual
    local fields=codec_name,width,height,pix_fmt,color_range,color_space,color_transfer,color_primaries,avg_frame_rate,nb_frames
    actual=$(ffprobe -v error -select_streams v:0 -show_entries "stream=$fields" -of csv=p=0 "$movie")
    if [[ $actual != "$expected,30/1,2232" ]]; then
        echo "Unexpected stream in $movie: $actual" >&2
        exit 1
    fi
    ffmpeg -v error -xerror -i "$movie" -map 0:v:0 -map 0:a:0 -f null -
}

check "$1" av1,3840,1920,yuv420p10le,tv,bt2020nc,smpte2084,bt2020
check "$2" h264,1920,960,yuv420p,tv,bt709,bt709,bt709
mkdir -p "$4"
cp "$1" "$2" "$3" "$4"
