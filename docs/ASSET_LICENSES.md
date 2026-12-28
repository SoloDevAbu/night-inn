# Asset licenses

Every image, sound, font and AI model in the app is listed here before it is
merged.

| Asset | Source | License |
| --- | --- | --- |
| App icon, `android/app/src/main/res/drawable/` | Made for this project | Original |
| Title scene and lettering, `lib/features/title/` | Drawn in code for this project | Original |
| Jersey 10 font, `assets/fonts/Jersey10-Regular.ttf` | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/jersey10), The Soft Type Project Authors | SIL Open Font License 1.1, `assets/fonts/OFL-Jersey10.txt` |
| VT323 font, `assets/fonts/VT323-Regular.ttf` | [Google Fonts](https://github.com/google/fonts/tree/main/ofl/vt323), The VT323 Project Authors | SIL Open Font License 1.1, `assets/fonts/OFL-VT323.txt` |
| Interface icons and controls, `lib/design/` | Drawn in code for this project | Original |
| YAMNet sound detector, `assets/models/yamnet/yamnet.tflite` | [MediaPipe models](https://storage.googleapis.com/mediapipe-models/audio_classifier/yamnet/float32/1/yamnet.tflite) by Google, from [TensorFlow Models](https://github.com/tensorflow/models/tree/master/research/audioset/yamnet), unchanged | Apache License 2.0, `assets/models/yamnet/LICENSE.txt` |
| LiteRT 2.5.0, which runs YAMNet | [Google Maven](https://maven.google.com/web/index.html#com.google.ai.edge.litert:litert:2.5.0) | Apache License 2.0. Its license and `THIRD_PARTY_NOTICE.txt` are joined and compressed in `assets/models/yamnet/LITERT_NOTICES.txt.gz`. Replace that when updating LiteRT |
| Snoring and talking for tests, `packages/ni_night/android/src/androidTest/assets/sounds/` | Made for this project with `packages/ni_night/tool/make_test_sounds.py`. Not in the app | Original |
| Guests, monsters, rooms, furniture and the outside of the inn, `assets/sprites/` | Drawn in code for this project, `tool/art/` | Original |
