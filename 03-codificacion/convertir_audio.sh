#!/bin/bash
ffmpeg -i "$1" -benchmark "audio_convertido".mp3
ffmpeg -i "$1" -benchmark "audio_convertido".aac
ffmpeg -i "$1" -benchmark "audio_convertido".ogg
ffmpeg -i "$1" -benchmark "audio_convertido".wma
echo "audio convertido".mp3
echo "audio convertido".aac
echo "audio convertido".ogg
echo "audio convertido".wma



