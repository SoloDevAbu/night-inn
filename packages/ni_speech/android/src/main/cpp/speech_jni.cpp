// Connects SpeechLibrary.kt to the transcriber.
#include <android/asset_manager_jni.h>
#include <jni.h>

#include <atomic>
#include <exception>
#include <string>
#include <vector>

#include "transcriber.h"

namespace {

// Jobs up to this number are cancelled. Kotlin counts them upwards.
std::atomic<jlong> cancelled_through{0};

ni_speech::Transcriber* From(jlong handle) {
  return reinterpret_cast<ni_speech::Transcriber*>(handle);
}

std::string ToString(JNIEnv* env, jstring text) {
  if (text == nullptr) return "";
  const char* chars = env->GetStringUTFChars(text, nullptr);
  if (chars == nullptr) return "";
  std::string result(chars);
  env->ReleaseStringUTFChars(text, chars);
  return result;
}

}  // namespace

extern "C" {

JNIEXPORT jlong JNICALL Java_com_solodevabu_ni_1speech_SpeechLibrary_load(
    JNIEnv* env, jobject, jobject assets, jstring path) {
  AAsset* model = AAssetManager_open(AAssetManager_fromJava(env, assets),
                                     ToString(env, path).c_str(),
                                     AASSET_MODE_STREAMING);
  if (model == nullptr) return 0;
  ni_speech::Transcriber* transcriber =
      ni_speech::Transcriber::Load([model](void* to, size_t size) {
        // One call may bring only a part.
        size_t count = 0;
        while (count < size) {
          const int read = AAsset_read(model, static_cast<char*>(to) + count,
                                       size - count);
          if (read <= 0) break;
          count += read;
        }
        return count;
      });
  AAsset_close(model);
  return reinterpret_cast<jlong>(transcriber);
}

// Returns the outcome as one byte, followed by the text in UTF-8. Null if there
// is too little memory.
JNIEXPORT jbyteArray JNICALL
Java_com_solodevabu_ni_1speech_SpeechLibrary_transcribe(
    JNIEnv* env, jobject, jlong handle, jlong job, jshortArray samples,
    jstring language, jstring fallback, jint threads) {
  ni_speech::Result result{ni_speech::Outcome::kFailed};
  try {
    std::vector<int16_t> audio(env->GetArrayLength(samples));
    env->GetShortArrayRegion(samples, 0, audio.size(), audio.data());
    result = From(handle)->Transcribe(
        audio, ToString(env, language), ToString(env, fallback), threads,
        [job] { return job <= cancelled_through.load(); });
  } catch (const std::exception&) {
    result = {ni_speech::Outcome::kFailed};
  }
  const bool has_words = result.outcome == ni_speech::Outcome::kWords;
  const jsize length = has_words ? result.text.size() : 0;
  jbyteArray answer = env->NewByteArray(1 + length);
  if (answer == nullptr) return nullptr;
  const jbyte outcome = static_cast<jbyte>(result.outcome);
  env->SetByteArrayRegion(answer, 0, 1, &outcome);
  env->SetByteArrayRegion(answer, 1, length,
                          reinterpret_cast<const jbyte*>(result.text.data()));
  return answer;
}

JNIEXPORT void JNICALL Java_com_solodevabu_ni_1speech_SpeechLibrary_cancel(
    JNIEnv*, jobject, jlong last_job) {
  cancelled_through = last_job;
}

JNIEXPORT void JNICALL Java_com_solodevabu_ni_1speech_SpeechLibrary_release(
    JNIEnv*, jobject, jlong handle) {
  delete From(handle);
}

}  // extern "C"
