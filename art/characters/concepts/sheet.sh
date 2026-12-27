#!/bin/sh
# sheet.sh <hero|turn> : draft renders side by side, for looking at them together
cd "$(dirname "$0")/renders/draft" && ffmpeg -v error -y $(for l in A B C D E F; do echo -i ${l}_$1.png; done) -filter_complex "xstack=inputs=6:layout=0_0|w0_0|w0+w1_0|0_h0|w0_h0|w0+w1_h0,scale=2000:-1" sheet_$1.png
