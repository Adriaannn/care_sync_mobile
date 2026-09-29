# Mobile and web backend alignment — 2026-09-29

The Flutter app uses the backend from [SIA_CareSync](https://github.com/EmlanoCC-Dev/SIA_CareSync) as the source of truth for patients, doctors, slots, and appointments. The backend connects to MongoDB; the Flutter app calls its HTTP API and has no direct database connection. This note records the mobile changes made against web repository revision `bf8659e9`.

## Changes in the mobile app

| Area | Updated behavior |
| --- | --- |
| API address | `API_BASE_URL` can be passed with `--dart-define`; the previous remote URL remains the default. |
| Registration | Saves the JWT returned in `data.token` and opens the patient home screen, matching the web registration flow. |
| Login and startup | Patient login saves the JWT; later launches validate it through `GET /api/users/me` before opening the home screen. Non-patient accounts are kept out of the patient-only mobile UI. |
| Doctor list | Shows the doctor's email instead of a fabricated consultation duration. The backend's `GET /api/users/doctors` response does not include `consultationDuration`. |
| Booking | Uses `GET /api/system/time` for the date picker when available and sends the selected slot as `startTime - endTime`, along with the slot ID. The backend remains responsible for validating the slot and booking. |
| Network and errors | Android has INTERNET permission; debug builds allow local HTTP. Invalid non-JSON server responses show a readable error. |
| Tests | Replaced the starter counter test with a login-to-registration navigation test. |

## Start the local system

1. Start MongoDB locally or configure a MongoDB Atlas cluster. In the **web repository**, copy `backend/.env.example` to `backend/.env`. Set `MONGO_URI` to the database you want both clients to use and set a strong `JWT_SECRET`. Do not commit `backend/.env`.
2. In the root of `SIA_CareSync`, install and run its backend:

   ```powershell
   npm run install:backend
   npm run dev:backend
   ```

3. Check that `http://localhost:5000/health` returns JSON with `status: "ok"`. Start the web frontend separately with `npm run install:frontend` and `npm run dev:frontend` only if you want to use the browser UI. The mobile app does not require the web frontend to run.
4. In this Flutter repository, run `flutter pub get`, then select the API address for your target:

   ```powershell
   flutter run -d windows --dart-define=API_BASE_URL=http://localhost:5000/api
   flutter run -d DEVICE_ID --dart-define=API_BASE_URL=http://10.0.2.2:5000/api
   ```

   The second command is for an Android emulator. Replace `DEVICE_ID` with an ID from `flutter devices`. For a physical phone, use your computer's reachable LAN IP instead of `localhost` or `10.0.2.2`; allow the backend port through the firewall. Use HTTPS for deployed or release clients.

5. Create a doctor account through the web system's admin features. The backend generates that doctor's slots on demand. Register or log in as a patient on mobile, book an available slot, then check the appointment in the web app. A patient-created appointment starts as `Pending` until staff approve it.

The web backend and Flutter client use the same `/api/users`, `/api/slots`, and `/api/appointments` routes and the same response wrapper with a top-level `data` field. The MongoDB URI and JWT signing secret belong only in the backend configuration.

## Verification and remaining check

`flutter analyze` reported no issues, and `flutter test` passed the login-to-registration widget test. A live booking across Flutter, the backend, MongoDB, and the web UI has not been run in this workspace. That end-to-end check requires a running backend, database, doctor account, and reachable client device.
