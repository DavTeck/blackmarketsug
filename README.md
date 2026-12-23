# BLACKMARKET — Nationwide E-Commerce Platform

A full-stack e-commerce marketplace built exclusively with **Flutter** (frontend) and **Django + Django REST Framework** (backend). Buyers can browse and filter products, choose a nationwide delivery zone, manage a synced cart, place orders, and track/cancel pending deliveries. Sellers can publish and manage their own nationwide listings.

## Project Structure

```text
BLACKMARKET/
├── backend/   # Django + Django REST Framework API & Admin
└── frontend/  # Flutter multi-platform app (Android, iOS, Web, Windows)
```

## Demo Accounts (Seeded)

| Role | Username | Password |
| :--- | :--- | :--- |
| Demo Shopper / Seller | `demo` | `demo1234` |
| Django Admin | `admin` | `admin123` |

## 1. Run the Django Backend

From Windows PowerShell:

```powershell
cd backend
.\.venv\Scripts\python.exe manage.py migrate
.\.venv\Scripts\python.exe manage.py seed_store
.\.venv\Scripts\python.exe manage.py runserver 0.0.0.0:8000
```

- API Health Check: `http://127.0.0.1:8000/api/health/`
- Django Admin: `http://127.0.0.1:8000/admin/`

### Key API Endpoints

- `GET /api/health/`
- `POST /api/auth/register/`, `POST /api/auth/login/`, `POST /api/auth/logout/`, `GET /api/auth/me/`
- `GET /api/zones/` — 6 nationwide delivery zones with fees and ETAs
- `GET /api/categories/`
- `GET /api/products/` (supports `category`, `search`, `zone`, `featured=true`, `mine=true`, `sort`)
- `POST /api/products/`, `GET|PATCH|DELETE /api/products/<id>/`
- `GET /api/cart/`, `POST /api/cart/items/`, `PATCH|DELETE /api/cart/items/<id>/`, `DELETE /api/cart/clear/`
- `GET /api/orders/`, `POST /api/orders/checkout/`, `GET /api/orders/<id>/`, `POST /api/orders/<id>/cancel/`

## 2. Run the Flutter Frontend

```powershell
cd frontend
flutter pub get
flutter run -d chrome
```

Or target another platform:

- **Android Emulator**: `flutter run` (automatically uses `http://10.0.2.2:8000/api`)
- **Physical Phone**: Open the app's **Profile → Backend Server URL** and set `http://<YOUR-PC-LAN-IP>:8000/api`
- **Windows Desktop**: Enable Windows Developer Mode (`start ms-settings:developers`) so Flutter plugins (`shared_preferences`) can create symlinks, then run `flutter run -d windows`

## 3. Running Tests

```powershell
# Django tests
backend\.venv\Scripts\python.exe backend\manage.py test store -v 2

# Flutter analyze & tests
cd frontend
flutter analyze
flutter test
```
