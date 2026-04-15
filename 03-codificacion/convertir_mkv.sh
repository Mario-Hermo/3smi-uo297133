#!/bin/bash
for file in *.mp4
do
        echo $file
        ffmpeg -i "$file" -benchmark "${file%.*}_convertido".mkv
done
