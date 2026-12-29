// Runs the plugin's speech to text on a computer, to compare models and to
// tune the limits in transcriber.cpp. See README.md in this folder.
#include <chrono>
#include <cstdio>
#include <memory>

#include "transcriber.h"

int main(int argc, char** argv) {
  if (argc < 5) {
    std::fprintf(stderr, "Usage: try_speech MODEL LANGUAGE|auto FALLBACK WAV...\n");
    return 2;
  }
  std::FILE* model = std::fopen(argv[1], "rb");
  if (model == nullptr) return 1;
  std::unique_ptr<ni_speech::Transcriber> transcriber(
      ni_speech::Transcriber::Load([model](void* to, size_t size) {
        return std::fread(to, 1, size, model);
      }));
  std::fclose(model);
  if (!transcriber) return 1;

  for (int i = 4; i < argc; i++) {
    std::FILE* wav = std::fopen(argv[i], "rb");
    if (wav == nullptr) return 1;
    // The recorder's clips have a header of 44 bytes.
    std::fseek(wav, 44, SEEK_SET);
    std::vector<int16_t> samples;
    int16_t block[4096];
    while (const size_t count = std::fread(block, sizeof(int16_t), 4096, wav)) {
      samples.insert(samples.end(), block, block + count);
    }
    std::fclose(wav);
    const auto start = std::chrono::steady_clock::now();
    const std::string language = argv[2];
    const ni_speech::Result result = transcriber->Transcribe(
        samples, language == "auto" ? "" : language, argv[3], 4,
        [] { return false; });
    const std::chrono::duration<double> time =
        std::chrono::steady_clock::now() - start;
    std::printf("%s\t%s\t%s\t%.2f\t%.1fs\t%s\n", argv[i],
                result.outcome == ni_speech::Outcome::kWords ? "words" : "none",
                result.language.c_str(), result.confidence, time.count(),
                result.text.c_str());
  }
}
