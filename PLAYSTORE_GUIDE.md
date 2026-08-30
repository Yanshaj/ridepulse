# 🚀 Google Play Store Publishing Guide - RidePulse

This guide contains everything you need to package, sign, and publish **RidePulse** to the **Google Play Store**.

---

## 🎨 1. Store Graphics & Branding Assets

The store assets have been generated and placed in [`assets/branding/`](file:///Users/yanshajkamboj/.gemini/antigravity-ide/scratch/group_ride_flutter/assets/branding):

* **App Icon (512 x 512 PNG/JPG)**: [`assets/branding/app_icon_512.jpg`](file:///Users/yanshajkamboj/.gemini/antigravity-ide/scratch/group_ride_flutter/assets/branding/app_icon_512.jpg)
* **Feature Graphic (1024 x 500 PNG/JPG)**: [`assets/branding/feature_graphic_1024.jpg`](file:///Users/yanshajkamboj/.gemini/antigravity-ide/scratch/group_ride_flutter/assets/branding/feature_graphic_1024.jpg)

---

## 📝 2. Google Play Store Listing Copy

### App Title (30 characters max)
```
RidePulse: Group Navigation
```

### Short Description (80 characters max)
```
Real-time group ride navigation, live GPS radar & turn-by-turn route tracking.
```

### Full Description (Up to 4,000 characters)
```text
RidePulse is the ultimate real-time group navigation app built for motorcycle riders, cyclists, and road-trippers traveling together.

Never lose a fellow rider again! RidePulse combines authentic turn-by-turn navigation with live group radar, displaying all group members directly on your navigation route.

🌟 KEY FEATURES:

🟢 REAL-TIME GROUP RADAR
See the live location, vehicle heading, and speed of every group member on a shared map in real time.

🛣️ TURN-BY-TURN GOOGLE MAPS NAVIGATION
Ride with familiar turn-by-turn directions, lane guidance, street announcements, and glowing route corridors.

⏱️ GROUP SEPARATION & DISTANCE MATRIX
Instantly know who is ahead and who is falling behind. Receive separation alerts if any member drops back by more than 2 km.

🎯 "NAVIGATE TO RIDER" REROUTING
Did someone make a wrong turn or stop at a fuel station? Tap their avatar to instantly recalculate your navigation route directly to their live position.

🚨 EMERGENCY SOS DISTRESS BEACON
Trigger an instant SOS alert with one tap. All group members receive high-priority strobe alerts and direct GPS coordinates.

🔋 BATTERY OPTIMIZED FOR ALL-DAY TOURING
Engineered for multi-hour touring with intelligent background GPS polling and high-contrast cockpit dark mode.

🔒 PRIVACY FIRST & ROOM CODES
No tracking when your ride ends. Rooms are secured with unique 6-digit codes and location broadcasting automatically terminates when you leave the room.
```

---

## 🔑 3. Generating Your Release Keystore

Run the following command in your terminal to create your upload keystore:

```bash
keytool -genkey -v -keystore /Users/yanshajkamboj/.gemini/antigravity-ide/scratch/group_ride_flutter/android/app/upload-keystore.jks \
        -keyalg RSA -keysize 2048 -validity 10000 \
        -alias upload -storetype JKS
```

Create a file named `android/key.properties`:
```properties
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=upload
storeFile=upload-keystore.jks
```

---

## 📦 4. Building the Production App Bundle (.aab)

To generate the final `.aab` file for Google Play Console upload:

```bash
cd /Users/yanshajkamboj/.gemini/antigravity-ide/scratch/group_ride_flutter
flutter build appbundle --release
```

The output file will be located at:
`build/app/outputs/bundle/release/app-release.aab`

---

## 📋 5. Google Play Console Submission Checklist

1. **Create App in Google Play Console**: Select **App**, **Free**, and Category **Navigation & Maps**.
2. **Upload Graphics**:
   * App icon (`app_icon_512.jpg`)
   * Feature graphic (`feature_graphic_1024.jpg`)
   * Phone screenshots (capture from emulator/device).
3. **Data Safety Declaration**:
   * Location data: Collected strictly during active ride sessions for live group navigation.
4. **14-Day Closed Beta Test**:
   * Invite 20 friends or beta testers to join the closed testing track.
   * After 14 days, click **Apply for Production Access**!
