# Functions for scripts that read the log of the connected device. Source it.

# Clearing the log sometimes fails for a moment. It has to work, because an old
# line in the log could let a broken app pass.
clear_log() {
  local attempt
  for attempt in 1 2 3 4 5; do
    adb logcat -b all -c && return
    ((attempt < 5)) || return 1
    sleep 1
  done
}

# Android lists crashes here for every process of the app $1, Kotlin and native.
has_crashed() {
  adb logcat -b crash -d | grep -F "$1" > /dev/null
}
