# Speech to text

The plugin runs [whisper.cpp](https://github.com/ggml-org/whisper.cpp) on the
phone. `update_whisper.sh` copies its source into `third_party/`, unchanged.

## The model

`assets/models/whisper/ggml-base-q5_1.bin`, from
<https://huggingface.co/ggerganov/whisper.cpp>, SHA-256
`422f1ae452ade6f30a004d7e5c6a43195e4433bc370bf23fac9cc591f01a8898`.

Chosen on 2026-12-29 from the four smallest. Share of words that were wrong in
16 sentences from LibriSpeech, read clearly, and made to sound like a mumble
across the room (echo, no high tones, noise 8 dB below the voice):

| Model | Size | Clear | Across the room | Languages |
| --- | --- | --- | --- | --- |
| tiny | 32 MB | 8% | 57% | many |
| tiny.en | 32 MB | 8% | 51% | English |
| **base** | 60 MB | 8% | 40% | many |
| base.en | 60 MB | 8% | 39% | English |

The tiny ones get most words of a mumble wrong. `base` is as good as `base.en`
in English and also knows other languages, some of them poorly: it could not
follow a computer voice speaking Hindi. A text that the model is unsure of is
dropped (`kSureOfWords` in `transcriber.cpp`), so such clips have no words
instead of wrong ones. Nobody has tried it on real sleep talk yet.

## Trying clips on a computer

```sh
cmake -S android/src/main/cpp -B /tmp/speech && cmake --build /tmp/speech -j
/tmp/speech/try_speech ../../assets/models/whisper/ggml-base-q5_1.bin auto en clip.wav
```

It prints whether the text is kept, the language, how sure the model is, the
time it took and the text. Clips must have the format of `NightSound.clipPath`
in ni_night.
