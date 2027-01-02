#!/bin/bash
set -e
cd "$(dirname "$0")/example"

echo "Getting Flutter packages..."
flutter pub get

echo "Running Flutter example app..."
flutter run
