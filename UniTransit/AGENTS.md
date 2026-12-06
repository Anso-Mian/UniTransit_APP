# UniTransit — Project Architecture & Build Rules

## 1. Project Overview
UniTransit is a university transit prototype (FAST-NUCES Faisalabad) built with:
- **Backend (`backend/`)**: Node.js, Express, Mongoose (MongoDB), Socket.IO, bcryptjs, jsonwebtoken.
- **Frontend (`mobile_app/`)**: Flutter (Material 3), `provider` or `riverpod`, `http`, `socket_io_client`, `flutter_map`, `latlong2`, `geolocator`, `image_picker`, `path_provider`, `shared_preferences`.
- **UI Reference (`design_reference/screens/`)**: 157 exported Hi-Fi Figma screens (360x800 mobile layout). Always inspect the matching PNGs in `design_reference/screens/` before coding a screen to match its colors, typography, spacing, and card hierarchy.

## 2. Two-Panel Role Architecture (Single Flutter App)
- **Login Screen (`L-01` to `L-04`)**: Authenticates via `POST /api/auth/login` using `uniId` and `password`. Include a quick-fill demo toggle on `L-01` for "Student Demo (`24F-0779`)" and "Admin/Driver Demo (`ADMIN-01`)" so evaluators can test both panels easily.
- **Role = `student` -> Student App**:
  - Bottom Navigation Bar (4 tabs): `Find a Route` (`R-01`), `My Uni Bus` (`UB-01`), `Travel Alerts` (`TA-01`), `My Account` (`MA-01`), plus top `Home` (`H-01`) and `EN | UR` toggle (`LS-01`/`LS-03` RTL support).
  - **Find a Route (`R-01` -> `D-01` -> `RR-01` / `NR-01` / `CJ-01`)**: Dropdown/searchable `From` and `To` stops (e.g., Campus Main Gate, Allied Mor, GTS Bus Station, Nashatabad, Clock Tower). Returns matching university route, boarding/drop-off stop, next bus time, and Metro/Green Bus prototype transfer card (`CJ-01`, `M-01`, `G-01`). Unmatched queries show `NR-01` with nearest alternative stops.
  - **Travel Alerts (`H-01` banner + `TA-01` -> `DN-01` / `CN-01` -> `AR-01`)**: Real-time delay and cancellation alerts fetched from MongoDB and updated live via Socket.IO.
  - **Live Bus Tracking (`UB-01` -> `RD-01` -> `LT-01`..`LT-04`)**: Uses `flutter_map` (OpenStreetMap) to show a live moving bus marker when the Admin/Driver starts GPS sharing. Shows `LT-04` ("Bus not running") when no stream is active.
  - **Offline Bus Schedule Pictures (`MA-01` -> `OS-01`..`OS-04`)**: Allows students to pick/save route schedule images from gallery/camera or download route images into local app storage (`path_provider` + `shared_preferences`) and view them offline with pinch-to-zoom (`InteractiveViewer`).
- **Role = `admin` -> Admin & Driver Panel**:
  - **Tab 1 — Live GPS Broadcast**: Select a bus route (e.g., Route 3 or Route 5) and tap **"Start Live Location Sharing"**. Uses `geolocator` position stream to emit `{ routeId, lat, lng, speed, timestamp }` via Socket.IO `driver:locationUpdate` every 5 seconds until **"Stop Sharing"** is tapped.
  - **Tab 2 — Push Travel Alerts**: Form to publish a **Delay** (`routeId`, `delayMinutes`, `reason`, `newTime`) or **Cancellation** (`routeId`, `tripTime`, `reason`, `nextBus`) alert to MongoDB and broadcast immediately via Socket.IO `alerts:new`.
  - **Tab 3 — Manage Routes & Schedules**: Add or edit bus routes, stops, departure times, and Metro/Green Bus transfer notes in MongoDB.

## 3. Pre-Seeded Database Requirements (`backend/seed.js`)
Auto-seed MongoDB on startup if empty with:
- Users: `24F-0779` / `123456` (role: `student`, name: `Alia`), `24F-6061` / `123456` (role: `student`, name: `Faizan`), `ADMIN-01` / `admin123` (role: `admin`, name: `Transport Office`).
- Routes:
  - **Route 3**: Campus Main Gate -> Canal Road -> Allied Mor (Timings: 8:15 AM, 1:30 PM, 4:30 PM; Transfer: Green Electric Bus Route 1 at Allied Mor Stop to Clock Tower).
  - **Route 5**: Campus Main Gate -> Kohinoor -> GTS Bus Station (Timings: 8:40 AM, 2:00 PM, 5:00 PM; Transfer: Orange Line Metro Station prototype).
  - **Route 7**: Campus Back Gate -> Sargodha Road -> Nashatabad (Timings: 8:45 AM, 3:15 PM).
- Initial Alerts: Route 3 delayed by 10 minutes (Traffic near Clock Tower); Route 5 8:40 AM trip cancelled (Bus out of service).