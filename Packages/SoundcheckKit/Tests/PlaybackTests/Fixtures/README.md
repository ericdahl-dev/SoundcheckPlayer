Test Stems for `StemFormatTests`: half a second of a 1 kHz sine at amplitude 0.5, mono. They're made with ffmpeg because
Apple's frameworks can't write MP3, and their FLAC writing isn't relied on. The test writes every other format itself.

    for r in 44100 48000 88200 96000; do
      ffmpeg -f lavfi -i "aevalsrc=0.5*sin(2*PI*1000*t):s=$r:d=0.5" -c:a flac -sample_fmt s32 -bits_per_raw_sample 24 sine-$r.flac
    done
    for r in 44100 48000; do   # MP3 stops at 48 kHz
      ffmpeg -f lavfi -i "aevalsrc=0.5*sin(2*PI*1000*t):s=$r:d=0.5" -c:a libmp3lame -b:a 192k sine-$r.mp3
    done
