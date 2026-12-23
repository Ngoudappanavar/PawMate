# PawMate: Smart IoT Pet Feeder & Monitoring System

PawMate is a cross-platform mobile application and IoT-integrated smart pet feeding system. Instead of blindly dispensing food whenever a sensor is tripped, PawMate uses a **user-in-the-loop** workflow: it filters proximity readings with a 3-second presence threshold, alerts the owner via a real-time notification, and dispenses food only after remote approval.![PawMate Project](prototype.jpeg)

---

## Tech Stack
- **Mobile App:** Flutter, Dart
- **Cloud / Database:** Firebase Realtime Database
- **Firmware:** Arduino/C (ESP32)
- **Local Storage & Alerts:** SharedPreferences, Local Notifications, Scheduled Timers

---

## How It Works (End-to-End Process)

1. **Proximity Detection & Filtering (Edge):**
   - The HC-SR04 ultrasonic sensor monitors the area near the feeding bowl.
   - To eliminate false positives (such as a pet briefly walking past), the ESP32 requires continuous presence for **>3 seconds** before updating Firebase.

2. **Real-Time Alert (Cloud → Mobile):**
   - Once the 3-second threshold is met, the lightweight binary flag in Firebase Realtime Database updates with **<250ms latency**.
   - The Flutter app detects the change and triggers a high-priority background notification with a custom vibration pattern.

3. **User-in-the-Loop Decision (Mobile → Cloud):**
   - The user reviews the alert on their phone and decides whether to feed the pet.
   - Tapping the dispense button sets `dispense_now` to `true` in Firebase.

4. **Safe Actuation & State Reset (Cloud → Edge):**
   - The ESP32 listens for `dispense_now == true`, rotates the servo motor to dispense food, and closes it after a brief delay.
   - Once completed, the microcontroller immediately resets `dispense_now` back to `false` to prevent infinite dispensing loops.

5. **Scheduled Feeding:**
   - Users can configure feeding schedules directly in the app using local timers and `SharedPreferences`.
   - When the scheduled time arrives, the app automatically sets `dispense_now` to `true` and sends a confirmation notification once food is dispensed.

---

## Key Features
- **False-Positive Filtering:** >3-second presence verification on the microcontroller before triggering any network call.
- **Low-Latency Control:** Bidirectional sync with Firebase RTDB (<250ms latency) using lightweight binary payloads.
- **Remote User Approval:** Actionable notifications ensure owners stay in control of feeding portions and timing.
- **State-Safe Dispensing:** Automated flag resets prevent stuck servos or repeated dispensing loops.
- **Multi-Pet Profiles & Scheduling:** Persistent local profiles and feeding schedules stored on the device.

---

## Repository Structure
- `lib/` — Flutter/Dart source code (UI, Firebase sync, scheduling, and notification logic)
- `android/` — Android platform configuration and Gradle setup
- `assets/` — App branding and UI assets

---

## Getting Started

1. **Clone the repository:**
   ```bash
   git clone [https://github.com/Ngoudappanavar/PawMate.git](https://github.com/Ngoudappanavar/PawMate.git)
   cd PawMate
