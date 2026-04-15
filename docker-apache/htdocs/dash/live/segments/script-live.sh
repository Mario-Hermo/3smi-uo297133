#!/bin/bash

if [ $# -ne 2 ]; then
    echo "Usage: $0 <url> <destination_dir>"
    exit 1
fi

ffmpeg -analyzeduration 100k -probesize 100k \
  -flags +low_delay \
  -i $1 \
  -map 0:v -map 0:v -map 0:v -map 0:a \
  -c:v libx264 -preset ultrafast -tune zerolatency \
  -r 24 -g 24 -keyint_min 24 -sc_threshold 0 \
  -b:v:0 1000k -b:v:1 500k -b:v:2 250k \
  -c:a aac -b:a 96k \
  -f dash \
  -min_seg_duration 2000000 \
  -use_template 1 \
  -use_timeline 1 \
  -window_size 5 -extra_window_size 10 \
  -remove_at_exit 1 \
  -init_seg_name 'segments/init-stream$RepresentationID$.m4s' \
  -media_seg_name 'segments/chunk-stream$RepresentationID$-$Number%05d$.m4s' \
  -adaptation_sets "id=0,streams=v id=1,streams=a" \
  $2/live.mpd
