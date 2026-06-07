#!/usr/bin/env bash
set -e

# Install Flutter SDK if not present
FLUTTER_ROOT="$HOME/flutter"
if [ ! -d "$FLUTTER_ROOT" ]; then
  echo "Installing Flutter SDK..."
  git clone --depth 1 -b stable https://github.com/flutter/flutter.git "$FLUTTER_ROOT"
else
  echo "Flutter SDK already installed at $FLUTTER_ROOT"
fi

export PATH="$FLUTTER_ROOT/bin:$PATH"
flutter --version
flutter doctor -v

# Ensure web support is enabled
flutter config --enable-web

# Install dependencies and build
flutter pub get
flutter build web --release --dart-define=SUPABASE_URL=$SUPABASE_URL --dart-define=SUPABASE_ANON_KEY=$SUPABASE_ANON_KEY --dart-define=GEMINI_API_KEY=$GEMINI_API_KEY
