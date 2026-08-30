# ☁️ 2-Minute Free Cloud Backend Deployment Guide

Deploy your real-time **RidePulse** WebSockets server to the cloud so riders can connect from anywhere on 4G/5G mobile networks!

---

## 🚀 Option 1: Deploy to Render.com (Free & Recommended)

1. Sign up for free at [Render.com](https://render.com).
2. Click **New +** ➔ **Web Service**.
3. Connect your GitHub account and select your backend repository (or click **Public Git Repository**).
4. Configure these fields:
   * **Name**: `ridepulse-backend`
   * **Runtime**: `Node`
   * **Build Command**: `npm install`
   * **Start Command**: `node server.js`
   * **Instance Type**: `Free`
5. Click **Create Web Service**!
6. Render will provide a free secure live URL:
   👉 `https://ridepulse-backend.onrender.com`

---

## ⚡ Option 2: Deploy to Railway.app

1. Go to [Railway.app](https://railway.app).
2. Click **New Project** ➔ **Deploy from GitHub Repo**.
3. Railway automatically detects `package.json` and launches with a single click.

---

## 🔗 Connecting Your Mobile App to the Cloud URL

Once your cloud service is live, update the URL in `lib/data/services/socket_service.dart`:

```dart
static String? customServerUrl = "https://your-backend-name.onrender.com";
```

All riders using the Android or iOS app will now connect directly through the cloud over secure WebSockets (`wss://`)!
