#!/bin/bash
# DCDC 安卓版 一键构建装机脚本
# 用法：./build_install.sh [release|debug]    默认 release
set -e

MODE="${1:-release}"

# JDK：优先 brew openjdk@21，fallback ~/jdk17
if [ -d "/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home" ]; then
    export JAVA_HOME="/opt/homebrew/opt/openjdk@21/libexec/openjdk.jdk/Contents/Home"
elif [ -d "$HOME/jdk17/jdk-17.0.20.1+1/Contents/Home" ]; then
    export JAVA_HOME="$HOME/jdk17/jdk-17.0.20.1+1/Contents/Home"
else
    echo "✗ 未找到 JDK（需 openjdk@21 或 ~/jdk17）"
    echo "  brew install openjdk@21   或   从清华镜像下载 OpenJDK 17 解压到 ~/jdk17"
    exit 1
fi
export PATH="$JAVA_HOME/bin:$PATH"

# Android SDK（确保 adb / aapt2 可用）
export ANDROID_HOME="$HOME/Library/Android/sdk"
export PATH="$ANDROID_HOME/platform-tools:$ANDROID_HOME/build-tools/36.0.0:$PATH"

# 国内 pub 镜像
export PUB_HOSTED_URL="https://pub.flutter-io.cn"
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

# Flutter
export PATH="$HOME/flutter/bin:$PATH"

echo "=== 准备工作 ==="
flutter --version | head -1

echo "=== flutter pub get ==="
flutter pub get

echo "=== 构建 $MODE APK ==="
flutter build apk --$MODE

APK="build/app/outputs/flutter-apk/app-$MODE.apk"
if [ ! -f "$APK" ]; then
    echo "✗ APK 未生成：$APK"
    exit 1
fi
echo "APK: $(pwd)/$APK ($(du -h "$APK" | cut -f1))"

echo "=== 已连接设备 ==="
adb devices

echo "=== 安装到设备 ==="
adb install -r "$APK"

echo "=== 启动应用 ==="
adb shell am start -n com.keke.dcdc_designer/com.keke.dcdc_designer.MainActivity

echo "✅ 完成"