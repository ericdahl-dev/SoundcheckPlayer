
    for r in 88200 96000; do   # Apple's AAC encoder stops at 48 kHz
      ffmpeg -f lavfi -i "aevalsrc=0.5*sin(2*PI*1000*t):s=$r:d=0.5" -c:a aac -b:a 256k sine-$r.m4a
    done
