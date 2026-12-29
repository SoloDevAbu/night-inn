cmake_minimum_required(VERSION 3.22.1)
project(ni_speech C CXX)

set(CMAKE_C_STANDARD 11)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)
find_package(Threads REQUIRED)

set(WHISPER ${CMAKE_CURRENT_SOURCE_DIR}/../../../../third_party/whisper.cpp)
set(GGML ${WHISPER}/ggml/src)
set(CPU ${GGML}/ggml-cpu)
file(STRINGS ${WHISPER}/VERSION WHISPER_VERSION)
set(GGML_VERSION ${WHISPER_VERSION})
configure_file(${GGML}/ggml-version.h.in ${CMAKE_CURRENT_BINARY_DIR}/generated/ggml-version.h @ONLY)

set(SOURCES
    transcriber.cpp
    ${WHISPER}/src/whisper.cpp
    # Only for Apple, and empty here, but whisper.cpp does not link without it.
    ${WHISPER}/src/aneforge/whisper-aneforge.cpp
    ${GGML}/ggml.c
    ${GGML}/ggml.cpp
    ${GGML}/ggml-alloc.c
    ${GGML}/ggml-backend.cpp
    ${GGML}/ggml-backend-dl.cpp
    ${GGML}/ggml-backend-meta.cpp
    ${GGML}/ggml-backend-reg.cpp
    ${GGML}/ggml-opt.cpp
    ${GGML}/ggml-quants.c
    ${GGML}/ggml-threading.cpp
    ${GGML}/gguf.cpp
    ${CPU}/ggml-cpu.c
    ${CPU}/ggml-cpu.cpp
    ${CPU}/binary-ops.cpp
    ${CPU}/hbm.cpp
    ${CPU}/ops.cpp
    ${CPU}/quants.c
    ${CPU}/repack.cpp
    ${CPU}/traits.cpp
    ${CPU}/unary-ops.cpp
    ${CPU}/vec.cpp
    ${CPU}/amx/amx.cpp
    ${CPU}/amx/mmq.cpp
    ${CPU}/tiled/tiled.cpp
    ${CPU}/tiled/tiled-kernel.cpp
    ${CPU}/llamafile/sgemm.cpp)

if(CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64")
  list(APPEND SOURCES ${CPU}/arch/arm/quants.c ${CPU}/arch/arm/repack.cpp)
else()
  list(APPEND SOURCES ${CPU}/arch/x86/quants.c ${CPU}/arch/x86/repack.cpp)
endif()

# Everything goes into one library, which shows nothing but what Kotlin calls.
# The extra arguments are compiler flags for the kind of processor.
function(add_speech_library name type)
  add_library(${name} ${type} ${SOURCES})
  target_include_directories(${name} PRIVATE
      ${CMAKE_CURRENT_BINARY_DIR}/generated
      ${WHISPER}/include ${WHISPER}/src ${WHISPER}/ggml/include ${GGML} ${CPU})
  target_compile_definitions(${name} PRIVATE
      _GNU_SOURCE
      _XOPEN_SOURCE=600
      GGML_SCHED_MAX_COPIES=4
      GGML_USE_CPU
      GGML_USE_CPU_REPACK
      GGML_USE_LLAMAFILE
      WHISPER_VERSION="${WHISPER_VERSION}")
  # Also fast in a debug build. Without this, a clip takes minutes there.
  target_compile_options(${name} PRIVATE
      -O3 -DNDEBUG -fvisibility=hidden -ffunction-sections -fdata-sections ${ARGN})
  target_link_libraries(${name} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
endfunction()

if(ANDROID)
  list(APPEND SOURCES speech_jni.cpp)
  if(ANDROID_ABI STREQUAL "arm64-v8a")
    add_speech_library(ni_speech SHARED)
    # Phones from about 2018 on. Several times as fast.
    add_speech_library(ni_speech_fast SHARED -march=armv8.2-a+fp16+dotprod)
    set(LIBRARIES ni_speech ni_speech_fast)
  else()
    # Every 64-bit Intel phone and emulator has SSE 4.2.
    add_speech_library(ni_speech SHARED -msse4.2)
    set(LIBRARIES ni_speech)
  endif()
  foreach(library IN LISTS LIBRARIES)
    target_link_libraries(${library} PRIVATE android)
    target_link_options(${library} PRIVATE -Wl,--gc-sections -Wl,--exclude-libs,ALL)
  endforeach()
else()
  # To try clips and models on a computer. See tool/README.md.
  add_speech_library(ni_speech STATIC -mavx2 -mfma -mf16c)
  add_executable(try_speech ../../../../tool/try_speech.cpp)
  target_include_directories(try_speech PRIVATE ${CMAKE_CURRENT_SOURCE_DIR})
  target_link_libraries(try_speech PRIVATE ni_speech)
endif()
