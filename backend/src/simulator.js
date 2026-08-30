/**
 * Multi-Rider Telemetry Simulation Engine
 */

const roomManager = require("./roomManager");

class TelemetrySimulator {
  constructor() {
    this.intervals = new Map();
  }

  startSimulation(io, rideCode) {
    const room = roomManager.getRoom(rideCode);
    if (!room) return false;

    if (this.intervals.has(rideCode)) {
      return true; // Already running
    }

    room.simulationActive = true;
    const startLoc = room.route && room.route.length > 0 ? room.route[0] : { lat: 32.2396, lng: 77.1887 };

    // Seed realistic demo riders if none exist
    const demoRiders = [
      { id: `sim-rahul-${rideCode}`, name: "Rahul", avatar: "🏍️", color: "#10b981", speed: 45, battery: 89 },
      { id: `sim-aman-${rideCode}`, name: "Aman", avatar: "🚴", color: "#f59e0b", speed: 42, battery: 78 },
      { id: `sim-rohit-${rideCode}`, name: "Rohit", avatar: "🏎️", color: "#a855f7", speed: 48, battery: 94 }
    ];

    demoRiders.forEach((d, idx) => {
      if (!room.riders.has(d.id)) {
        room.riders.set(d.id, {
          ...d,
          role: "MEMBER",
          lat: startLoc.lat + (idx * 0.0015),
          lng: startLoc.lng + (idx * 0.0015),
          heading: 45,
          accuracy: 5,
          status: "ONLINE",
          isSharingLocation: true,
          sos: false,
          progress: idx * 0.04, // fractional progress along route
          lastUpdated: new Date().toISOString()
        });
      }
    });

    // Broadcast room update immediately
    io.to(rideCode).emit("room:state", roomManager.getRoomState(rideCode));

    // Simulation loop running every 1000ms
    const interval = setInterval(() => {
      const currentRoom = roomManager.getRoom(rideCode);
      if (!currentRoom || !currentRoom.simulationActive) {
        this.stopSimulation(io, rideCode);
        return;
      }

      const route = currentRoom.route;
      if (!route || route.length < 2) return;

      currentRoom.riders.forEach((rider) => {
        if (!rider.id.startsWith("sim-")) return;

        // Advance progress smoothly
        rider.progress = (rider.progress || 0) + 0.006;
        if (rider.progress >= 1.0) rider.progress = 0; // Loop route

        // Calculate current position along polylines
        const segmentCount = route.length - 1;
        const scaledProgress = rider.progress * segmentCount;
        const segIdx = Math.min(Math.floor(scaledProgress), segmentCount - 1);
        const segFrac = scaledProgress - segIdx;

        const p1 = route[segIdx];
        const p2 = route[segIdx + 1];

        // Linear interpolation
        const currentLat = p1.lat + (p2.lat - p1.lat) * segFrac;
        const currentLng = p1.lng + (p2.lng - p1.lng) * segFrac;

        // Dynamic fluctuations in speed
        const speedVar = (Math.random() - 0.5) * 6;
        rider.speed = Math.max(20, Math.min(65, Math.round((rider.speed || 40) + speedVar)));
        rider.lat = Number(currentLat.toFixed(6));
        rider.lng = Number(currentLng.toFixed(6));
        rider.heading = Math.round((Math.atan2(p2.lng - p1.lng, p2.lat - p1.lat) * 180 / Math.PI + 360) % 360);
        rider.lastUpdated = new Date().toISOString();
        rider.status = "ONLINE";
      });

      // Broadcast updated telemetry to room
      io.to(rideCode).emit("room:state", roomManager.getRoomState(rideCode));
    }, 1000);

    this.intervals.set(rideCode, interval);
    return true;
  }

  stopSimulation(io, rideCode) {
    const room = roomManager.getRoom(rideCode);
    if (room) {
      room.simulationActive = false;
    }

    if (this.intervals.has(rideCode)) {
      clearInterval(this.intervals.get(rideCode));
      this.intervals.delete(rideCode);
    }

    if (io && room) {
      io.to(rideCode).emit("room:state", roomManager.getRoomState(rideCode));
    }
  }
}

module.exports = new TelemetrySimulator();
