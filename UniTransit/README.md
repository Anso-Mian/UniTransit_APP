# UniTransit

University transit prototype (FAST-NUCES Faisalabad) built with **Node.js + Express + MongoDB + Socket.IO** (`backend/`) and **Flutter** (`mobile_app/`).

---

## Project Structure

```text
UniTransit/
├── AGENTS.md                        # Standing project architecture & build rules
├── README.md                        # Setup, API, and 2-device run guide
├── design_reference/
│   ├── screens/                     # Exported Hi-Fi Figma screens
│   └── Phase3_Wireframes.pdf        # Optional wireframe reference
├── backend/                         # Node.js + Express + Mongoose + Socket.IO
│   ├── models/                      # User, Route, Alert schemas
│   ├── middleware/                  # JWT auth & admin role guard
│   ├── routes/                      # /api/auth, /api/routes, /api/alerts
│   ├── seed.js                      # Auto-seeds users, routes, and alerts
│   └── server.js                    # Express + Socket.IO server (port 5000)
└── mobile_app/                      # Flutter Material 3 app (Student + Admin/Driver)
    └── lib/
        ├── l10n/                    # EN / UR (RTL) strings
        ├── models/                  # UserModel, RouteModel, AlertModel
        ├── providers/               # AppState (Provider)
        ├── screens/                 # Login, Home, Route Finder, My Uni Bus, Alerts, Account, Admin
        ├── services/                # ApiService & SocketService
        ├── theme/                   # AppColors & AppTheme
        └── widgets/                 # UniTransitLogo & UniTransitTopBar
```

---

## Demo Credentials (Pre-Seeded)

| Role | Uni ID | Password | Name |
| :--- | :--- | :--- | :--- |
| Student | `24F-0779` | `123456` | Alia |
| Student | `24F-6061` | `123456` | Faizan |
| Admin / Driver | `ADMIN-01` | `admin123` | Transport Office |

---

## Features

### Student Panel (`role == 'student'`)
- **Login & Bilingual Support (`EN | اردو`)**: Uni ID + password login with error validation, one-tap demo fill buttons, and full Urdu RTL layout switching.
- **Home (`H-01`, `H-02`, `H-04`)**: Quick route search card, Bus Schedule & Live Tracking shortcuts, live alert banner, saved routes, and offline status banner.
- **Find a Route (`R-01` → `D-01` → `RR-01` / `CJ-01` / `NR-01`)**: `From` / `To` stop pickers, popular destinations, stop timeline, Save Route toggle, Combined Journey Metro/Green Bus transfer cards, and No Route Found fallback with nearest stops.
- **My Uni Bus & Live GPS Tracking (`UB-01` → `RD-01` → `LT-01` / `LT-04`)**: OpenStreetMap (`flutter_map`) live bus marker updated via Socket.IO `bus:location`, route polylines, stop markers, and `LT-04` *"isn't running right now"* empty state.
- **Travel Alerts (`TA-01` → `DN-01` / `CN-01` → `AR-01`)**: Real-time delay and cancellation alerts synced via Socket.IO with detail views and alternative routes.
- **My Account & Offline Schedule Image Vault (`MA-01` → `OS-01..OS-04`)**: Pick/capture route timetable images (`image_picker`), label and save them locally (`path_provider` + `shared_preferences`), and view offline with pinch-to-zoom (`InteractiveViewer`).

### Admin & Driver Panel (`role == 'admin'`)
- **Live GPS Share**: Pick a route (`Route 3`, `Route 5`, `Route 7`, etc.), toggle **Simulate Bus Movement** (for indoor desk testing) or use real device GPS (`geolocator`), and stream coordinates every 5 seconds via Socket.IO.
- **Push Alert**: Publish Delay or Cancellation alerts to MongoDB and broadcast immediately to all connected students, or delete resolved alerts.
- **Manage Schedules**: Add new routes, stops, and departure timings to MongoDB.

---

## Backend Setup (`backend/`)

1. **Install MongoDB Community Server** (running as a Windows service on `127.0.0.1:27017`).
   *(If local MongoDB is not reachable and no custom URI is set, `server.js` falls back to `mongodb-memory-server`.)*
2. **Configure `backend/.env`**:
   ```env
   MONGO_URI=mongodb://127.0.0.1:27017/unitransit
   PORT=5000
   JWT_SECRET=unitransit_secret_key
   ```
3. **Install dependencies, seed, and start**:
   ```powershell
   cd backend
   npm install
   node seed.js
   node server.js
   ```

### REST Endpoints & Socket.IO Events
- **Auth**: `POST /api/auth/login`, `POST /api/auth/register`
- **Routes**: `GET /api/routes`, `GET /api/routes/search?from=&to=`, `POST /api/routes` (admin)
- **Alerts**: `GET /api/alerts`, `POST /api/alerts` (admin), `DELETE /api/alerts/:id` (admin)
- **Health**: `GET /api/health`
- **Socket.IO**: `driver:startTrip`, `driver:locationUpdate` (emits `bus:location`), `driver:endTrip` (emits `bus:offline`), and `alerts:updated`.

---

## Mobile App Setup (`mobile_app/`)

1. **Install Flutter packages**:
   ```powershell
   cd mobile_app
   flutter pub get
   ```
2. **Check connected devices**:
   ```powershell
   flutter devices
   ```
3. **Run on two Android devices simultaneously** (in two separate terminals):
   ```powershell
   # Device 1 (Student)
   flutter run -d <student-device-id>

   # Device 2 (Admin / Driver)
   flutter run -d <admin-device-id>
   ```
4. **Set the Backend Server URL** (gear icon on the Login screen):
   - **Android Emulator**: `http://10.0.2.2:5000` (default)
   - **Physical Android Phone (same Wi-Fi)**: `http://<your-pc-ipv4>:5000` (check your PC's IPv4 via `ipconfig`)
