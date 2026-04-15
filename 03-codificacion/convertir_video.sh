#!/bin/bash
ffmpeg $1 -c:v h264 -r 400000 video_convertido_H264.mp4
ffmpeg $1 -c:v h264 -r 400000 video_convertido_H264.mp4
ffmpeg $1 -c:v -r 400000 h264 video_convertido_H264.mp4
ffmpeg $1 -c:v -r 400000 h264 video_convertido_H264.mp4
echo "audio_convertido_H264".mp4
echo "audio convertido".aac
echo "audio convertido".ogg
echo "audio convertido".wma
