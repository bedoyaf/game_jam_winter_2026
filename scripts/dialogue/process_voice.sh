#!/usr/bin/env bash
# Clean up a phone voice recording for the game: trim, mono, EQ, de-ess, compress,
# subtle room, two-pass loudness normalisation to -18 LUFS, ogg vorbis.
# Usage: bash scripts/dialogue/process_voice.sh <in.m4a> <out.ogg>   (needs ffmpeg)
# Optional VOICE_FX = extra ffmpeg filters applied first, e.g. an older voice:
#   VOICE_FX="rubberband=pitch=0.891:tempo=0.95:formant=preserved:pitchq=quality,tremolo=f=5:d=0.08" \
#     bash scripts/dialogue/process_voice.sh in.m4a out.ogg
# (pitch 0.891 = 2 semitones down, tempo 0.95 = 5% slower, tremolo = slight shake;
#  avoid ffmpeg's vibrato filter, it produces NaN samples)
set -euo pipefail
FF="${FFMPEG:-ffmpeg}"  # set FFMPEG=/path/to/ffmpeg if it is not on PATH
in="$1"; out="$2"

trim="silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.08,areverse,silenceremove=start_periods=1:start_threshold=-45dB:start_silence=0.25,areverse"
tone="highpass=f=85,lowpass=f=13000,equalizer=f=220:t=q:w=1:g=1.5,equalizer=f=3200:t=q:w=1.2:g=2,deesser=i=0.4"
dyn="acompressor=threshold=-22dB:ratio=3:attack=6:release=90:makeup=1.5"
room="aecho=0.9:0.9:23|41:0.10|0.06"
chain="pan=mono|c0=0.5*c0+0.5*c1,${VOICE_FX:+$VOICE_FX,}$trim,$tone,$dyn,$room,afade=t=in:d=0.02"

# pass 1: measure loudness
json=$("$FF" -hide_banner -i "$in" -af "$chain,loudnorm=I=-18:TP=-1.5:LRA=7:print_format=json" -f null - 2>&1 | sed -n '/^{/,/^}/p')
get() { echo "$json" | grep "\"$1\"" | sed 's/.*: "\(.*\)".*/\1/'; }
norm="loudnorm=I=-18:TP=-1.5:LRA=7:linear=true:measured_I=$(get input_i):measured_TP=$(get input_tp):measured_LRA=$(get input_lra):measured_thresh=$(get input_thresh):offset=$(get target_offset)"

# pass 2: apply, fade out the tail
"$FF" -hide_banner -loglevel error -y -i "$in" -af "$chain,$norm,areverse,afade=t=in:d=0.12,areverse,aresample=48000" \
	-ac 1 -c:a libvorbis -q:a 6 "$out"
