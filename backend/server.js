/**
 * Main Express & Socket.IO WebSockets Server for Real-Time Group Navigation
 */

const express = require("express");
const http = require("http");
const { Server } = require("socket.io");
const cors = require("cors");
const dotenv = require("dotenv");
const path = require("path");

dotenv.config({ path: path.join(__dirname, "../.env") });

const roomManager = require("./src/roomManager");
const simulator = require("./src/simulator");

const app = express();
const server = http.createServer(app);

const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"]
  }
});

app.use(cors());
app.use(express.json());

// Healthcheck & Service Status
app.get("/api/health", (req, res) => {
  res.json({
    status: "OK",
    service: "group-navigation-backend",
    activeRides: roomManager.getAllRooms().length,
    timestamp: new Date().toISOString()
  });
});

// List all active ride rooms
app.get("/api/rides", (req, res) => {
  res.json(roomManager.getAllRooms());
});

// Preset Routes
app.get("/api/routes/presets", (req, res) => {
  res.json(roomManager.getPresetRoutes());
});

// Get specific ride details by 6-digit code
app.get("/api/rides/:code", (req, res) => {
  const state = roomManager.getRoomState(req.params.code);
  if (!state) {
    return res.status(404).json({ error: "Ride room not found. Check the 6-digit code." });
  }
  res.json(state);
});

// Create new ride room
app.post("/api/rides", (req, res) => {
  const { name, routeKey, customDestination, safetySettings } = req.body;
  const room = roomManager.createRoom({
    name,
    routeKey,
    customDestination,
    safetySettings
  });
  res.json(roomManager.getRoomState(room.code));
});

// Periodic Stale Rider Check (Runs every 5 seconds)
setInterval(() => {
  const updatedRooms = roomManager.checkStaleRiders();
  updatedRooms.forEach(roomState => {
    io.to(roomState.code).emit("room:state", roomState);
  });
}, 5000);

// Real-time WebSocket Event Handlers
io.on("connection", (socket) => {
  console.log(`[WebSocket] Client connected: ${socket.id}`);

  // Create Ride
  socket.on("ride:create", ({ code, rideName, routeKey, customDestination, riderName, avatar, safetySettings, route, steps, totalDistanceMeters, totalDurationSeconds, travelMode, routeSummary, isRealRoute, autoStart }) => {
    const room = roomManager.createRoom({
      code,
      name: rideName,
      routeKey,
      customDestination,
      creatorSocketId: socket.id,
      safetySettings,
      route,
      steps,
      totalDistanceMeters,
      totalDurationSeconds,
      travelMode,
      routeSummary,
      isRealRoute,
      status: autoStart ? "ACTIVE" : "LOBBY"
    });

    const { rider } = roomManager.addRider(room.code, socket.id, {
      name: riderName,
      avatar
    });

    socket.join(room.code);
    const roomState = roomManager.getRoomState(room.code);
    socket.emit("ride:created", { rideCode: room.code, rider, roomState });
    socket.emit("room:joined", { rideCode: room.code, rider, roomState });
    io.to(room.code).emit("room:state", roomState);
    console.log(`[WebSocket] Ride created: ${room.code} by ${rider.name}`);
  });

  // Join Ride with 6-digit code
  socket.on("ride:join", ({ rideCode, riderName, avatar, lat, lng }) => {
    const code = rideCode ? rideCode.toString().trim() : "";
    if (!code) {
      socket.emit("room:error", { error: "Please enter a valid 6-digit ride code." });
      return;
    }

    let room = roomManager.getRoom(code);

    if (!room) {
      socket.emit("room:error", { error: `Ride room ${code} not found. Ask your ride leader for the latest 6-digit code.` });
      return;
    }

    const { rider } = roomManager.addRider(code, socket.id, {
      name: riderName,
      avatar,
      lat,
      lng
    });

    socket.join(code);
    const roomState = roomManager.getRoomState(code);
    socket.emit("room:joined", { rideCode: code, rider, roomState });
    io.to(code).emit("room:state", roomState);
    console.log(`[WebSocket] Rider ${rider.name} joined room ${code}`);
  });

  // Start Ride (Host initiates navigation)
  socket.on("ride:start", ({ rideCode }) => {
    const room = roomManager.startRide(rideCode);
    if (room) {
      const roomState = roomManager.getRoomState(rideCode);
      io.to(rideCode).emit("ride:started", roomState);
      io.to(rideCode).emit("room:state", roomState);
    }
  });

  // Live Location / Telemetry Update
  socket.on("location:update", (locationData) => {
    const result = roomManager.updateRiderLocation(socket.id, locationData);
    if (result) {
      const roomState = roomManager.getRoomState(result.room.code);
      io.to(result.room.code).emit("room:state", roomState);
    }
  });

  // Backward compatibility alias for telemetry:send
  socket.on("telemetry:send", (locationData) => {
    const result = roomManager.updateRiderLocation(socket.id, locationData);
    if (result) {
      const roomState = roomManager.getRoomState(result.room.code);
      io.to(result.room.code).emit("room:state", roomState);
    }
  });

  // Change destination / Navigate to Rider (preserves full road-snapped route & steps)
  socket.on("destination:update", ({ rideCode, destination, customRoute, steps, totalDistanceMeters, totalDurationSeconds, travelMode, routeSummary, isRealRoute }) => {
    const room = roomManager.setDestination(rideCode, destination, customRoute, {
      steps,
      totalDistanceMeters,
      totalDurationSeconds,
      travelMode,
      routeSummary,
      isRealRoute
    });
    if (room) {
      const roomState = roomManager.getRoomState(rideCode);
      io.to(rideCode).emit("room:state", roomState);
    }
  });

  // Toggle Background Simulation
  socket.on("simulation:toggle", ({ rideCode, active }) => {
    if (active) {
      simulator.startSimulation(io, rideCode);
    } else {
      simulator.stopSimulation(io, rideCode);
    }
  });

  // Emergency SOS Broadcast
  socket.on("sos:toggle", ({ status }) => {
    const result = roomManager.toggleSOS(socket.id, status);
    if (result) {
      const roomState = roomManager.getRoomState(result.room.code);
      io.to(result.room.code).emit("sos:alert", {
        rideCode: result.room.code,
        riderName: result.rider.name,
        sosActive: result.room.sosActive,
        timestamp: new Date().toISOString()
      });
      io.to(result.room.code).emit("room:state", roomState);
    }
  });

  // One-tap Group Quick Ping ("Fuel stop", "Wait up", "Flat tire", etc.)
  socket.on("group:ping", ({ type, message, lat, lng }) => {
    const result = roomManager.addGroupPing(socket.id, { type, message, lat, lng });
    if (result) {
      io.to(result.room.code).emit("group:ping", result.ping);
      io.to(result.room.code).emit("room:state", roomManager.getRoomState(result.room.code));
      console.log(`[WebSocket] Group ping in ${result.room.code}: ${result.ping.riderName} -> ${result.ping.message}`);
    }
  });

  // Leave Ride
  socket.on("ride:leave", () => {
    const result = roomManager.removeRider(socket.id);
    if (result) {
      socket.leave(result.room.code);
      io.to(result.room.code).emit("room:state", roomManager.getRoomState(result.room.code));
      console.log(`[WebSocket] Rider ${result.rider.name} left room ${result.room.code}`);
    }
  });

  // Disconnect
  socket.on("disconnect", () => {
    const result = roomManager.removeRider(socket.id);
    if (result) {
      io.to(result.room.code).emit("room:state", roomManager.getRoomState(result.room.code));
      console.log(`[WebSocket] Rider ${result.rider.name} disconnected from room ${result.room.code}`);
    }
  });
});

const PORT = process.env.PORT || 4000;
server.listen(PORT, () => {
  console.log(`==================================================`);
  console.log(`Group Navigation Server running on port ${PORT}`);
  console.log(`Default Ride Code: 482731 (Manali Trip 🏔️)`);
  console.log(`==================================================`);
});
