flutter emulators --launch Medium_Phone_API_36.1 2>/dev/null & until adb devices | grep -q "emulator.*device"; do sleep 3; done && adb emu geo fix -71.5376 43.2081 && echo "ready"

flutter run -d emulator-5554
adb emu geo fix 39.2083 -6.7924
