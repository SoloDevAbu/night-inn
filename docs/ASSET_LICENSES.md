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
| Alarm melody, `packages/ni_alarm/android/src/main/res/raw/ni_alarm_melody.ogg` | Composed and generated for this project by `packages/ni_alarm/tool/melody.py` | Original |
| Alarm screens and bell icon, `packages/ni_alarm/`, `lib/features/alarm/` | Drawn in code for this project | Original |
| Guest names and stories, `assets/content/guests/` | Written for this project | Original |
| Daily quest texts, `assets/content/quests/` | Written for this project | Original |
| Morning stories for when there is no connection, `assets/content/stories/` | Written for this project | Original |
| Decoration pack names and stories, `assets/content/packs/` | Written for this project | Original |
| Festivals with their guests and decorations, names and stories, `assets/content/events/` | Written for this project | Original |
| Block screen picture, `assets/blocking/closed_inn.png` | Drawn in code for this project, in `test/features/blocking/closed_inn_test.dart` | Original |
| Rain and fireplace loops, `assets/audio/ambient/` | Made from random numbers for this project by `tool/audio/make_ambient.dart` | Original |
| Sound effects, `assets/audio/effects/` | Made from sine waves and random numbers for this project by `tool/audio/make_effects.dart` | Original |
| Sleep sounds scene and icons, `lib/features/sounds/`, `packages/ni_sounds/android/src/main/res/` | Drawn in code for this project | Original |
| Cards of the shared video and image, `lib/features/share/` | Drawn in code for this project, with the fonts and sprites of the app | Original |
| Guests, monsters, rooms, furniture and the outside of the inn, `assets/sprites/` | Drawn in code for this project, `tool/art/` | Original |
| Whisper speech model, `assets/models/whisper/ggml-base-q5_1.bin` | [whisper.cpp models](https://huggingface.co/ggerganov/whisper.cpp) made from [OpenAI Whisper](https://github.com/openai/whisper), unchanged | MIT, `packages/ni_speech/LICENSE`, which the app shows |
| whisper.cpp 1.9.6, which runs Whisper, `packages/ni_speech/third_party/` | [GitHub](https://github.com/ggml-org/whisper.cpp/tree/v1.9.6) | MIT, `packages/ni_speech/LICENSE`. Update that file too when updating whisper.cpp |
| Speech for tests, `packages/ni_speech/android/src/androidTest/assets/sounds/speech.wav` | John F. Kennedy's inaugural address, 1961, from [whisper.cpp's samples](https://github.com/ggml-org/whisper.cpp/tree/v1.9.6/samples). Not in the app | Public domain, a work of the US government |
| Snoring for tests, `packages/ni_speech/android/src/androidTest/assets/sounds/snoring.wav` | Made for this project with `packages/ni_night/tool/make_test_sounds.py`. Not in the app | Original |
