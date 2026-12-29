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

### Keystore Fingerprints (Google Play App Signing)
* **SHA-1**: `41:9E:AA:A6:30:F4:3A:56:19:F7:58:FD:D3:7D:EF:13:20:0C:5F:62`
* **SHA-256**: `92:60:7D:A7:45:3F:98:2A:78:F6:61:19:4C:CB:08:84:E0:16:35:C2:EB:65:EC:31:59:80:BB:4A:48:FE:EF:BE`

---

## 📦 4. Production App Bundle (.aab) - BUILT & READY!

The production signed Android App Bundle has been compiled and is ready on your Desktop:
* **Play Store Bundle**: `~/Desktop/RidePulse.aab` (55 MB)
* **Direct Test APK**: `~/Desktop/RidePulse.apk` (57 MB)

---

## 📋 5. Google Play Console Submission Steps (Click-by-Click)

1. **Go to Google Play Console**:
   * Open [play.google.com/console](https://play.google.com/console) and sign in.
2. **Create New App**:
   * Click **Create app** (top right).
   * App Name: `RidePulse: Group Navigation`
   * Default language: `English (United States)`
   * App or game: `App`
   * Free or paid: `Free`
   * Accept Declarations and click **Create app**.
3. **Set Up Store Listing**:
   * Go to **Grow ➔ Store presence ➔ Main store listing**.
   * Copy the **Title**, **Short Description**, and **Full Description** from Section 2 above.
   * Upload App Icon: `~/Desktop/RidePulse_Icon_512.jpg`
   * Upload Feature Graphic: `~/Desktop/RidePulse_Feature_Graphic_1024.jpg`
   * Upload 2–4 phone screenshots.
4. **Complete App Content Questionnaire**:
   * Privacy Policy URL: (Host your policy or use Render backend URL).
   * App access: All functionality is available without special access.
   * Ads: Choose "No, my app does not contain ads".
   * Content rating: Complete the questionnaire (Ratings will be PEGI 3 / Everyone).
   * Target audience: 18 and over / General.
   * News app: No.
   * COVID-19 tracing: No.
   * Data Safety:
     * Location: Ephemeral, shared with ride room members only during active ride sessions. Not shared with 3rd parties.
5. **Create Closed Testing / Production Release**:
   * Go to **Release ➔ Production** (or **Closed testing** for new developer accounts).
   * Click **Create new release**.
   * Drag and drop **`~/Desktop/RidePulse.aab`** into the upload box.
   * Release name: `1.0.0 (1)`
   * Release notes: `Initial release of RidePulse - Real-time group navigation and live GPS radar.`
   * Click **Next** ➔ **Save and Publish**!
