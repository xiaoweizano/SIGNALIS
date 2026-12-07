#!/usr/bin/env bash
# Source from Git Bash: source tools/env_signalis.sh
# Installs live on F:; proxy can be overridden before sourcing.

export DEV_ROOT="${DEV_ROOT:-/f/dev}"
export FLUTTER_ROOT="$DEV_ROOT/flutter"
export JAVA_HOME="$DEV_ROOT/jdk-17"
export ANDROID_HOME="$DEV_ROOT/android-sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PUB_CACHE="$DEV_ROOT/pub-cache"
export GRADLE_USER_HOME="$DEV_ROOT/gradle-home"

export HTTP_PROXY="${HTTP_PROXY:-http://192.168.1.2:7890}"
export HTTPS_PROXY="${HTTPS_PROXY:-http://192.168.1.2:7890}"
export http_proxy="$HTTP_PROXY"
export https_proxy="$HTTPS_PROXY"
export NO_PROXY="${NO_PROXY:-localhost,127.0.0.1,::1}"
export GRADLE_OPTS="${GRADLE_OPTS:-} -Dhttp.proxyHost=192.168.1.2 -Dhttp.proxyPort=7890 -Dhttps.proxyHost=192.168.1.2 -Dhttps.proxyPort=7890"

export PATH="$FLUTTER_ROOT/bin:$JAVA_HOME/bin:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools:$PATH"