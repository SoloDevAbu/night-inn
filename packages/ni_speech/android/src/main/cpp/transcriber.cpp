#include "transcriber.h"

#include <exception>

#include "whisper.h"

namespace ni_speech {
namespace {

// Below this, the language was guessed from noise or a mumble.
constexpr float kSureOfLanguage = 0.5f;

// How sure the model must be of its words on average. It invents words for
// noise, and this drops most of them.
constexpr float kSureOfWords = 0.45f;

void Silence(ggml_log_level, const char*, void*) {}

// The model writes sounds as [MUSIC], (snoring) or *sighs*, and notes for
// singing. None of that was said.
std::string OnlyWords(const std::string& text) {
  std::string words;
  char closing = 0;
  for (size_t i = 0; i < text.size(); i++) {
    const char c = text[i];
    if (closing != 0) {
      if (c == closing) closing = 0;
    } else if (c == '[') {
      closing = ']';
    } else if (c == '(') {
      closing = ')';
    } else if (c == '*') {
      closing = '*';
    } else if (text.compare(i, 3, "\u266A") == 0 ||
               text.compare(i, 3, "\u266B") == 0) {
      i += 2;
    } else if (c == ' ' || c == '\n' || c == '\t') {
      if (!words.empty() && words.back() != ' ') words += ' ';
    } else {
      words += c;
    }
  }
  while (!words.empty() && words.back() == ' ') words.pop_back();
  return words;
}

bool HasLetter(const std::string& text) {
  for (const unsigned char c : text) {
    if (c >= 0x80 || (c >= '0' && c <= '9') || (c >= 'A' && c <= 'Z') ||
        (c >= 'a' && c <= 'z')) {
      return true;
    }
  }
  return false;
}

}  // namespace

Transcriber* Transcriber::Load(const ModelReader& read) {
  // It would write what was said to the phone's log.
  whisper_log_set(Silence, nullptr);
  struct Source {
    const ModelReader& read;
    bool ended = false;
  } source{read};
  whisper_model_loader loader{};
  loader.context = &source;
  loader.read = [](void* context, void* output, size_t size) {
    auto* source = static_cast<Source*>(context);
    const size_t count = source->read(output, size);
    if (count < size) source->ended = true;
    return count;
  };
  loader.eof = [](void* context) {
    return static_cast<Source*>(context)->ended;
  };
  loader.close = [](void*) {};
  try {
    whisper_context_params params = whisper_context_default_params();
    params.use_gpu = false;
    whisper_context* context = whisper_init_with_params(&loader, params);
    return context == nullptr ? nullptr : new Transcriber(context);
  } catch (const std::exception&) {
    return nullptr;
  }
}

Transcriber::~Transcriber() { whisper_free(context_); }

Result Transcriber::Transcribe(const std::vector<int16_t>& samples,
                               const std::string& language,
                               const std::string& fallback, int threads,
                               const std::function<bool()>& is_cancelled) try {
  if (is_cancelled()) return {Outcome::kCancelled};
  std::vector<float> audio(samples.size());
  for (size_t i = 0; i < samples.size(); i++) audio[i] = samples[i] / 32768.0f;

  whisper_full_params params =
      whisper_full_default_params(WHISPER_SAMPLING_GREEDY);
  params.n_threads = threads;
  params.print_progress = false;
  params.print_realtime = false;
  params.print_special = false;
  params.print_timestamps = false;
  params.no_context = true;
  params.no_timestamps = true;
  params.suppress_nst = true;
  // Trying again with more chance takes up to five times as long, and on
  // noise it only invents other words.
  params.temperature_inc = 0;
  params.abort_callback = [](void* is_cancelled) {
    return (*static_cast<const std::function<bool()>*>(is_cancelled))();
  };
  params.abort_callback_user_data =
      const_cast<std::function<bool()>*>(&is_cancelled);

  std::string chosen = language;
  if (whisper_lang_id(chosen.c_str()) < 0) {
    if (whisper_pcm_to_mel(context_, audio.data(), audio.size(), threads) != 0) {
      return {Outcome::kFailed};
    }
    std::vector<float> chances(whisper_lang_max_id() + 1);
    const int detected =
        whisper_lang_auto_detect(context_, 0, threads, chances.data());
    if (is_cancelled()) return {Outcome::kCancelled};
    if (detected < 0) return {Outcome::kFailed};
    const bool is_known = whisper_lang_id(fallback.c_str()) >= 0;
    chosen = chances[detected] >= kSureOfLanguage || !is_known
                 ? whisper_lang_str(detected)
                 : fallback;
  }
  params.language = chosen.c_str();

  const int status = whisper_full(context_, params, audio.data(), audio.size());
  if (is_cancelled()) return {Outcome::kCancelled};
  if (status != 0) return {Outcome::kFailed};

  std::string text;
  float sum = 0;
  int count = 0;
  for (int i = 0; i < whisper_full_n_segments(context_); i++) {
    text += whisper_full_get_segment_text(context_, i);
    for (int j = 0; j < whisper_full_n_tokens(context_, i); j++) {
      if (whisper_full_get_token_id(context_, i, j) >=
          whisper_token_eot(context_)) {
        continue;
      }
      sum += whisper_full_get_token_p(context_, i, j);
      count++;
    }
  }
  Result result{Outcome::kNoWords, OnlyWords(text), chosen,
                count == 0 ? 0 : sum / count};
  if (HasLetter(result.text) && result.confidence >= kSureOfWords) {
    result.outcome = Outcome::kWords;
  }
  return result;
} catch (const std::exception&) {
  // Such as too little memory.
  return {Outcome::kFailed};
}

}  // namespace ni_speech
