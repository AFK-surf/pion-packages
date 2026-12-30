#!/bin/sh
# Regenerates testdata/*.mp3 and their FFmpeg reference decodes (testdata/*.pcm).
# Needs ffmpeg with libmp3lame. Signals: tones + a chirp + periodic clicks (the clicks make
# LAME switch to short blocks). Usage: sh tools/gen_fixtures.sh
set -eu
cd "$(dirname "$0")/../testdata"
SIG2='0.35*sin(2*PI*440*t)+0.15*sin(2*PI*(200+4000*t)*t)+0.25*lt(mod(t\,0.1)\,0.0015)|0.35*sin(2*PI*660*t)+0.1*sin(2*PI*5000*t)+0.2*lt(mod(t+0.05\,0.1)\,0.0015)'
SIG1='0.4*sin(2*PI*330*t)+0.15*sin(2*PI*(100+6000*t)*t)+0.5*lt(mod(t\,0.07)\,0.001)'
enc() {
  out=$1 sr=$2 ch=$3 dur=$4
  shift 4
  if [ "$ch" = 2 ]; then s=$SIG2; else s=$SIG1; fi
  ffmpeg -v error -y -f lavfi -i "aevalsrc=$s:s=$sr:d=$dur" -c:a libmp3lame "$@" "$out"
}
enc j48_224.mp3 48000 2 0.3 -b:a 224k
enc j48_160.mp3 48000 2 0.3 -b:a 160k
enc s44_128.mp3 44100 2 0.3 -b:a 128k -joint_stereo 0
enc v44_q2.mp3 44100 2 0.4 -q:a 2
enc m44_64.mp3 44100 1 0.4 -b:a 64k
enc s32_96.mp3 32000 2 0.3 -b:a 96k
enc j24_64.mp3 24000 2 0.4 -b:a 64k
enc m22_32.mp3 22050 1 0.4 -b:a 32k
enc m16_24.mp3 16000 1 0.4 -b:a 24k
enc s11_32.mp3 11025 2 0.4 -b:a 32k
enc m8_16.mp3 8000 1 0.5 -b:a 16k
enc nox44_128.mp3 44100 2 0.3 -b:a 128k -write_xing 0
enc tag44.mp3 44100 1 0.3 -b:a 96k -id3v2_version 3 -write_id3v1 1 \
  -metadata title="Tone Test" -metadata artist="Pion"
for f in *.mp3; do
  ffmpeg -v error -y -i "$f" -f s16le "${f%.mp3}.pcm"
done
# A Layer II stream, to check that other layers are rejected.
ffmpeg -v error -y -f lavfi -i "sine=f=440:r=44100:d=0.2" -ac 2 -c:a mp2 -b:a 128k l2.mp2
