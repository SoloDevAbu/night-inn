#pragma once

#include <cstddef>
#include <cstdint>
#include <functional>
#include <string>
#include <vector>

struct whisper_context;

namespace ni_speech {

enum class Outcome { kWords, kNoWords, kCancelled, kFailed };

struct Result {
  Outcome outcome;
  // UTF-8. Private, so never write it to a log.
  std::string text;
  // For tuning on a computer.
  std::string language;
  float confidence = 0;
};

// Reads up to `size` bytes of the model and returns how many it got.
using ModelReader = std::function<size_t(void* to, size_t size)>;

// Turns speech into text. For one thread at a time.
class Transcriber {
 public:
  // Returns null if the model cannot be read or does not fit into memory.
  static Transcriber* Load(const ModelReader& read);

  ~Transcriber();
  Transcriber(const Transcriber&) = delete;
  Transcriber& operator=(const Transcriber&) = delete;

  // `samples` are 16 kHz mono. `language` is a code such as "en", or empty to
  // detect it. `fallback` is used if it is not clear which one it is. Asks
  // `is_cancelled` often, from several threads, and ends when it is. Only while
  // the language is being detected does it not ask, which takes a few seconds
  // on a slow phone.
  Result Transcribe(const std::vector<int16_t>& samples,
                    const std::string& language, const std::string& fallback,
                    int threads, const std::function<bool()>& is_cancelled);

 private:
  explicit Transcriber(whisper_context* context) : context_(context) {}

  whisper_context* context_;
};

}  // namespace ni_speech
