# Mobile source and assets

See [setup and builds](../README.md) and [verification](../VERIFICATION.md).

- lib/main.dart handles cold start, HTTP, authentication, preferences and shared navigation state.
- lib/school.dart contains the bilingual labels, dashboard, profile, settings and motion.
- lib/features.dart contains messages, publications, grades and attendance.
- lib/forms.dart contains administrative forms, downloads, credential cards and timetable editing.
- Android MainActivity uses SoundPool with sonification attributes and skips playback in silent, vibrate, communication or active music states. iOS AppDelegate uses AVAudioPlayer in an ambient session. No effect requests exclusive focus or changes system volume.

## Branding

The supplied school MP4 is already bundled unchanged in assets/intro.mp4. Its SHA-256 is BD0211285C3515494A3D3020A196E5A481A4F4860CCAA72A2B8435971AE92874. The video is square, 1080 × 1080 at 60 fps, approximately 2.02 seconds. The 540 px fallback and launcher icons were extracted from the stable logo near the end. The dominant frame colors are #033599 and #F5E413. Theme constants live in lib/main.dart. Rights to the school branding remain with its owner. The screenshots served as layout references only.

To reimport the original, from mobile in PowerShell with FFmpeg available run the following.

```powershell
Copy-Item -LiteralPath "$HOME/Downloads/baghdadia school logo animation.mp4" -Destination assets/intro.mp4
ffmpeg -y -sseof -0.3 -i assets/intro.mp4 -frames:v 1 -vf scale=540:-1 assets/logo.png
flutter pub get
```

Use the supplied square source. If branding changes, also export the selected frame at each existing Android mipmap and iOS AppIcon PNG dimension. Keep the startup video and fallback in assets, declared in pubspec.yaml. Rebuild after asset changes.

## Sound assets

All ten WAV cues are original, synthesized for this project by tones.py with no third-party samples. They may be used, modified and redistributed with the application without attribution. Run `python tones.py` to regenerate the mono 44.1 kHz assets. Effects and haptics default off. The sound volume defaults to 35 percent. System accessibility reduction overrides exaggerated motion.
