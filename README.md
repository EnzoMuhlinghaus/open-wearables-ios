# HealthSync

Minimal iOS companion app that syncs Apple Health data to a self-hosted
[Open Wearables](https://github.com/the-momentum/open-wearables) platform using
the [OpenWearablesHealthSDK](https://github.com/the-momentum/open_wearables_ios_sdk).

Synced metrics: heart rate, resting heart rate, HRV (SDNN), sleep, body weight, steps.

## Setup

1. Copy `HealthSync/Secrets.example.swift` → `HealthSync/Secrets.swift` and fill in
   your platform API key and user id (developer portal → Credentials / Users).
2. `xcodegen generate`
3. Open `HealthSync.xcodeproj` in Xcode, select your iPhone, set your signing team
   (Signing & Capabilities → Team: your Apple ID).
4. Run. In the app: **1. Configure & sign in → 2. Request HealthKit access → 3. Start background sync**.

## Notes

- Free Apple ID signing expires after 7 days — reinstall to renew during testing.
- The API host lives in `HealthSync/Config.swift`.
- The project file is generated (XcodeGen); never edit `HealthSync.xcodeproj` by hand.
