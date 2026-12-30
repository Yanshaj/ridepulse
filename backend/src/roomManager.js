/**
 * Real-Time Group Ride Room & Telemetry State Manager
 */

// Haversine distance calculator in meters
function calculateDistanceMeters(lat1, lon1, lat2, lon2) {
  if (lat1 == null || lon1 == null || lat2 == null || lon2 == null) return 0;
  const R = 6371e3; // Earth radius in meters
  const φ1 = (lat1 * Math.PI) / 180;
  const φ2 = (lat2 * Math.PI) / 180;
  const Δφ = ((lat2 - lat1) * Math.PI) / 180;
  const Δλ = ((lon2 - lon1) * Math.PI) / 180;

  const a =
    Math.sin(Δφ / 2) * Math.sin(Δφ / 2) +
    Math.cos(φ1) * Math.cos(φ2) * Math.sin(Δλ / 2) * Math.sin(Δλ / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return Math.round(R * c);
}

// Preset scenic routes for quick ride creation
const PRESET_ROUTES = {
  manali: {
    name: "Manali to Solang Valley Adventure",
    origin: { name: "Manali Mall Road", lat: 32.2396, lng: 77.1887 },
    destination: { name: "Solang Valley Ridge", lat: 32.3168, lng: 77.1585 },
    waypoints: [
      { lat: 32.2396, lng: 77.1887, name: "Manali Mall Road Start", instruction: "Head north on Leh-Manali Hwy" },
      { lat: 32.2570, lng: 77.1850, name: "Vashisht Turn", instruction: "In 1.2 km, continue straight towards Bahang" },
      { lat: 32.2820, lng: 77.1720, name: "Palchan Bridge", instruction: "Turn left towards Solang Valley Rd" },
      { lat: 32.3010, lng: 77.1630, name: "Solang Village Waypoint", instruction: "Keep right along the mountain pass" },
      { lat: 32.3168, lng: 77.1585, name: "Solang Valley Ridge", instruction: "Arrive at destination on the right" }
    ]
  },
  pch: {
    name: "Pacific Coast Highway Ride",
    origin: { name: "San Francisco Pier", lat: 37.7749, lng: -122.4194 },
    destination: { name: "Half Moon Bay Lookout", lat: 37.4636, lng: -122.4286 },
    waypoints: [
      { lat: 37.7749, lng: -122.4194, name: "San Francisco Pier", instruction: "Head south on US-101 S" },
      { lat: 37.6688, lng: -122.3920, name: "San Bruno Coastway", instruction: "Take Exit 421 for CA-1 S" },
      { lat: 37.5630, lng: -122.3255, name: "Pacifica Crest", instruction: "Continue south on Cabrillo Hwy" },
      { lat: 37.4980, lng: -122.4860, name: "Montara Lighthouse", instruction: "Follow the coastal curves for 4 km" },
      { lat: 37.4636, lng: -122.4286, name: "Half Moon Bay Lookout", instruction: "Arrive at Half Moon Bay" }
    ]
  },
  goa: {
    name: "Goa Coastal Cruise",
    origin: { name: "Panaji Waterfront", lat: 15.4989, lng: 73.8278 },
    destination: { name: "Vagator Hilltop", lat: 15.6030, lng: 73.7336 },
    waypoints: [
      { lat: 15.4989, lng: 73.8278, name: "Panaji Waterfront", instruction: "Cross Mandovi River Bridge" },
      { lat: 15.5350, lng: 73.8050, name: "Porvorim Cross", instruction: "Continue north on NH66" },
      { lat: 15.5820, lng: 73.7680, name: "Calangute-Anjuna Junction", instruction: "Turn left towards Anjuna Beach Rd" },
      { lat: 15.6030, lng: 73.7336, name: "Vagator Hilltop", instruction: "Arrived at Vagator Hilltop" }
    ]
  },
  lonavala: {
    name: "Mumbai to Lonavala Ghats 🏍️",
    origin: { name: "Navi Mumbai", lat: 19.0330, lng: 73.0297 },
    destination: { name: "Tiger Point Lonavala", lat: 18.7557, lng: 73.4091 },
    waypoints: [
      { lat: 19.0330, lng: 73.0297, name: "Navi Mumbai Start", instruction: "Head southeast on Mumbai-Pune Expressway" },
      { lat: 18.8950, lng: 73.1850, name: "Khalapur Toll Plaza", instruction: "Continue straight past toll plaza" },
      { lat: 18.7900, lng: 73.3400, name: "Khandala Ghat Curves", instruction: "Caution: Sharp hairpin curves ahead" },
      { lat: 18.7557, lng: 73.4091, name: "Tiger Point Lonavala", instruction: "Arrive at Tiger Point viewpoint" }
    ]
  },
  ladakh: {
    name: "Leh to Khardung La Pass 🏔️",
    origin: { name: "Leh Main Market", lat: 34.1526, lng: 77.5771 },
    destination: { name: "Khardung La Summit (17,982 ft)", lat: 34.2787, lng: 77.6047 },
    waypoints: [
      { lat: 34.1526, lng: 77.5771, name: "Leh Main Market", instruction: "Head north on Khardung La Rd" },
      { lat: 34.2150, lng: 77.5920, name: "South Pullu Checkpost", instruction: "Keep headlights on through switchbacks" },
      { lat: 34.2787, lng: 77.6047, name: "Khardung La Summit", instruction: "You have conquered the highest pass!" }
    ]
  }
};

class RoomManager {
  constructor() {
    this.rooms = new Map(); // rideCode -> Room object
    this.socketToRoom = new Map(); // socketId -> rideCode

    // Pre-seed a default demo room with code 482731 for instant testing
    this.createRoom({
      code: "482731",
      name: "Manali Trip 🏔️",
      routeKey: "manali"
    });
  }

  // Generate a random 6-digit numeric string (e.g. 482731)
  generateRideCode() {
    let code;
    do {
      code = Math.floor(100000 + Math.random() * 900000).toString();
    } while (this.rooms.has(code));
    return code;
  }

  createRoom({
    code = null,
    name = "Group Ride",
    routeKey = "manali",
    customDestination = null,
    creatorSocketId = null,
    safetySettings = {},
    route: clientRoute = null,
    steps: clientSteps = null,
    totalDistanceMeters = 0,
    totalDurationSeconds = 0,
    travelMode = "driving",
    routeSummary = "",
    isRealRoute = true,
    status = "LOBBY"
  }) {
    const rideCode = code || this.generateRideCode();
    const preset = PRESET_ROUTES[routeKey] || PRESET_ROUTES.manali;

    let route = preset.waypoints;
    let origin = preset.origin;
    let destination = preset.destination;
    let steps = Array.isArray(clientSteps) ? clientSteps : [];

    if (Array.isArray(clientRoute) && clientRoute.length >= 2) {
      route = clientRoute;
      origin = { name: "Start Point", lat: clientRoute[0].lat, lng: clientRoute[0].lng };
      const lastPt = clientRoute[clientRoute.length - 1];
      destination = customDestination && customDestination.lat != null
        ? { name: customDestination.name || "Destination", lat: customDestination.lat, lng: customDestination.lng }
        : { name: name || "Destination", lat: lastPt.lat, lng: lastPt.lng };
    } else if (customDestination && customDestination.lat != null && customDestination.lng != null) {
      const startLat = customDestination.originLat || preset.origin.lat;
      const startLng = customDestination.originLng || preset.origin.lng;
      const destLat = customDestination.lat;
      const destLng = customDestination.lng;
      const destName = customDestination.name || "Destination";

      const p1Lat = startLat + (destLat - startLat) * 0.33;
      const p1Lng = startLng + (destLng - startLng) * 0.33;
      const p2Lat = startLat + (destLat - startLat) * 0.66;
      const p2Lng = startLng + (destLng - startLng) * 0.66;

      route = [
        { lat: startLat, lng: startLng, name: "Departure Point", instruction: `Head towards ${destName}` },
        { lat: p1Lat, lng: p1Lng, name: "Midway Waypoint", instruction: `Continue along highway to ${destName}` },
        { lat: p2Lat, lng: p2Lng, name: "Approach Waypoint", instruction: `In 2 km, prepare for arrival` },
        { lat: destLat, lng: destLng, name: destName, instruction: `Arrive at ${destName}` }
      ];

      origin = { name: "Start Point", lat: startLat, lng: startLng };
      destination = { name: destName, lat: destLat, lng: destLng };
    }

    const room = {
      code: rideCode,
      id: rideCode,
      name: name || (customDestination ? `Ride to ${customDestination.name}` : preset.name),
      status: status || "LOBBY", // LOBBY -> ACTIVE -> COMPLETED
      createdAt: new Date().toISOString(),
      creatorId: creatorSocketId,
      origin,
      destination,
      route,
      steps,
      totalDistanceMeters: totalDistanceMeters || 0,
      totalDurationSeconds: totalDurationSeconds || 0,
      travelMode: travelMode || "driving",
      routeSummary: routeSummary || "",
      isRealRoute: isRealRoute !== false,
      currentStepIndex: 0,
      safetySettings: {
        maxSeparationMeters: safetySettings.maxSeparationMeters || 2000,
        staleThresholdSeconds: safetySettings.staleThresholdSeconds || 30
      },
      riders: new Map(), // socketId -> Rider Object
      simulationActive: false,
      sosActive: false,
      sosRider: null,
      alerts: [] // Recent group safety alerts
    };

    this.rooms.set(rideCode, room);
    return room;
  }

  getRoom(rideCode) {
    if (!rideCode) return null;
    return this.rooms.get(rideCode.toString().trim());
  }

  getAllRooms() {
    return Array.from(this.rooms.values()).map(r => ({
      code: r.code,
      id: r.code,
      name: r.name,
      status: r.status,
      destination: r.destination?.name || "Destination",
      riderCount: r.riders.size,
      createdAt: r.createdAt
    }));
  }

  addRider(rideCode, socketId, riderData) {
    let room = this.getRoom(rideCode);
    if (!room) {
      room = this.createRoom({ code: rideCode, name: riderData.rideName || "Group Ride" });
    }

    const isFirstRider = room.riders.size === 0;
    if (isFirstRider && !room.creatorId) {
      room.creatorId = socketId;
    }

    const startLocation = room.route && room.route.length > 0
      ? { lat: room.route[0].lat, lng: room.route[0].lng }
      : { lat: 32.2396, lng: 77.1887 };

    const rider = {
      id: socketId,
      name: riderData.name || `Rider ${room.riders.size + 1}`,
      role: room.creatorId === socketId ? "CREATOR" : "MEMBER",
      avatar: riderData.avatar || (isFirstRider ? "👑" : "🚴"),
      color: riderData.color || this._getRiderColor(room.riders.size),
      lat: riderData.lat || startLocation.lat,
      lng: riderData.lng || startLocation.lng,
      speed: riderData.speed || 0, // km/h
      heading: riderData.heading || 0, // degrees
      accuracy: riderData.accuracy || 5, // meters
      battery: riderData.battery || 95,
      isSharingLocation: riderData.isSharingLocation !== false,
      status: "ONLINE", // ONLINE, STALE, OFFLINE
      sos: false,
      lastUpdated: new Date().toISOString()
    };

    room.riders.set(socketId, rider);
    this.socketToRoom.set(socketId, room.code);

    return { room, rider };
  }

  removeRider(socketId) {
    const rideCode = this.socketToRoom.get(socketId);
    if (!rideCode) return null;

    const room = this.getRoom(rideCode);
    if (!room) return null;

    const rider = room.riders.get(socketId);
    room.riders.delete(socketId);
    this.socketToRoom.delete(socketId);

    // Reassign creator if creator leaves and riders remain
    if (room.creatorId === socketId && room.riders.size > 0) {
      const nextHost = room.riders.values().next().value;
      room.creatorId = nextHost.id;
      nextHost.role = "CREATOR";
    }

    return { room, rider };
  }

  startRide(rideCode) {
    const room = this.getRoom(rideCode);
    if (!room) return null;
    room.status = "ACTIVE";
    return room;
  }

  updateRiderLocation(socketId, locationData) {
    const rideCode = this.socketToRoom.get(socketId);
    if (!rideCode) return null;

    const room = this.getRoom(rideCode);
    if (!room) return null;

    const rider = room.riders.get(socketId);
    if (!rider) return null;

    rider.lat = Number(locationData.lat);
    rider.lng = Number(locationData.lng);
    rider.speed = locationData.speed != null ? Math.round(locationData.speed) : rider.speed;
    rider.heading = locationData.heading != null ? Math.round(locationData.heading) : rider.heading;
    rider.accuracy = locationData.accuracy || rider.accuracy;
    rider.battery = locationData.battery != null ? locationData.battery : rider.battery;
    rider.isSharingLocation = locationData.isSharingLocation !== false;
    rider.status = "ONLINE";
    rider.lastUpdated = new Date().toISOString();

    // Check group distance alerts
    this._checkGroupSafety(room, rider);

    return { room, rider };
  }

  setDestination(rideCode, destination, customRoute = null, routeMeta = {}) {
    const room = this.getRoom(rideCode);
    if (!room) return null;

    room.destination = destination;
    if (customRoute && customRoute.length > 0) {
      room.route = customRoute;
    } else if (destination.lat && destination.lng) {
      // Direct waypoint addition
      const startPt = room.route && room.route.length > 0 ? room.route[0] : { lat: 32.2396, lng: 77.1887, name: "Current Position" };
      room.route = [
        startPt,
        { lat: destination.lat, lng: destination.lng, name: destination.name || "Target", instruction: `Navigate to ${destination.name || "Destination"}` }
      ];
    }

    if (Array.isArray(routeMeta.steps)) room.steps = routeMeta.steps;
    if (routeMeta.totalDistanceMeters != null) room.totalDistanceMeters = routeMeta.totalDistanceMeters;
    if (routeMeta.totalDurationSeconds != null) room.totalDurationSeconds = routeMeta.totalDurationSeconds;
    if (routeMeta.travelMode) room.travelMode = routeMeta.travelMode;
    if (routeMeta.routeSummary != null) room.routeSummary = routeMeta.routeSummary;
    if (routeMeta.isRealRoute != null) room.isRealRoute = routeMeta.isRealRoute;

    return room;
  }

  toggleSOS(socketId, status) {
    const rideCode = this.socketToRoom.get(socketId);
    if (!rideCode) return null;

    const room = this.getRoom(rideCode);
    if (!room) return null;

    const rider = room.riders.get(socketId);
    if (!rider) return null;

    rider.sos = status;
    room.sosActive = Array.from(room.riders.values()).some(r => r.sos);
    room.sosRider = room.sosActive ? rider.name : null;

    if (status) {
      room.alerts.unshift({
        type: "SOS",
        message: `🚨 EMERGENCY: ${rider.name} sent an SOS distress signal!`,
        riderName: rider.name,
        timestamp: new Date().toISOString()
      });
    }

    return { room, rider };
  }

  addGroupPing(socketId, { type = "info", message = "", lat = null, lng = null } = {}) {
    const rideCode = this.socketToRoom.get(socketId);
    if (!rideCode) return null;

    const room = this.getRoom(rideCode);
    if (!room) return null;

    const rider = room.riders.get(socketId);
    if (!rider) return null;

    const cleanMessage = (message || "").toString().trim().slice(0, 120);
    if (!cleanMessage) return null;

    const ping = {
      rideCode: room.code,
      riderId: rider.id,
      riderName: rider.name,
      avatar: rider.avatar,
      type,
      message: cleanMessage,
      lat: lat != null ? Number(lat) : rider.lat,
      lng: lng != null ? Number(lng) : rider.lng,
      timestamp: new Date().toISOString()
    };

    room.alerts.unshift({
      type: "PING",
      message: `${rider.avatar} ${rider.name}: ${cleanMessage}`,
      riderName: rider.name,
      timestamp: ping.timestamp
    });
    if (room.alerts.length > 20) room.alerts.pop();

    return { room, ping };
  }

  // Periodic health check for stale GPS updates across all active rooms
  checkStaleRiders() {
    const now = Date.now();
    const stateUpdates = [];

    for (const room of this.rooms.values()) {
      let roomChanged = false;
      const staleThresholdMs = (room.safetySettings.staleThresholdSeconds || 30) * 1000;

      for (const rider of room.riders.values()) {
        const lastUpdatedMs = new Date(rider.lastUpdated).getTime();
        const timeSinceUpdate = now - lastUpdatedMs;

        if (timeSinceUpdate > staleThresholdMs && rider.status === "ONLINE") {
          rider.status = "STALE";
          roomChanged = true;
          room.alerts.unshift({
            type: "STALE_GPS",
            message: `⚠️ ${rider.name}'s location hasn't updated for ${Math.round(timeSinceUpdate / 1000)} seconds.`,
            riderName: rider.name,
            timestamp: new Date().toISOString()
          });
        }
      }

      if (roomChanged) {
        stateUpdates.push(this.getRoomState(room.code));
      }
    }

    return stateUpdates;
  }

  _checkGroupSafety(room, activeRider) {
    if (room.riders.size < 2) return;
    const maxAllowed = room.safetySettings.maxSeparationMeters || 2000;

    for (const [otherId, otherRider] of room.riders.entries()) {
      if (otherId === activeRider.id || otherRider.status === "OFFLINE") continue;

      const dist = calculateDistanceMeters(activeRider.lat, activeRider.lng, otherRider.lat, otherRider.lng);
      if (dist > maxAllowed) {
        // Prevent duplicate spamming of same alert within 60s
        const recentAlert = room.alerts.find(
          a => a.type === "SEPARATION" && a.riderName === activeRider.name && (Date.now() - new Date(a.timestamp).getTime()) < 45000
        );

        if (!recentAlert) {
          const distKm = (dist / 1000).toFixed(1);
          room.alerts.unshift({
            type: "SEPARATION",
            message: `⚠️ ${activeRider.name} is ${distKm} km away from ${otherRider.name} (exceeds ${maxAllowed / 1000} km limit).`,
            riderName: activeRider.name,
            timestamp: new Date().toISOString()
          });
          // Limit alerts history
          if (room.alerts.length > 20) room.alerts.pop();
        }
      }
    }
  }

  _getRiderColor(index) {
    const colors = ["#00f2fe", "#10b981", "#f59e0b", "#a855f7", "#ec4899", "#3b82f6", "#14b8a6"];
    return colors[index % colors.length];
  }

  getRoomState(rideCode) {
    const room = this.getRoom(rideCode);
    if (!room) return null;

    const ridersArray = Array.from(room.riders.values());

    // Calculate relative distances between all riders
    const enrichedRiders = ridersArray.map(r => {
      // Calculate distance to all other riders
      const distances = {};
      ridersArray.forEach(other => {
        if (other.id !== r.id) {
          distances[other.id] = calculateDistanceMeters(r.lat, r.lng, other.lat, other.lng);
        }
      });

      return {
        ...r,
        distances
      };
    });

    return {
      code: room.code,
      id: room.code,
      name: room.name,
      status: room.status,
      createdAt: room.createdAt,
      creatorId: room.creatorId,
      origin: room.origin,
      destination: room.destination,
      route: room.route,
      steps: room.steps || [],
      totalDistanceMeters: room.totalDistanceMeters || 0,
      totalDurationSeconds: room.totalDurationSeconds || 0,
      travelMode: room.travelMode || "driving",
      routeSummary: room.routeSummary || "",
      isRealRoute: room.isRealRoute !== false,
      currentStepIndex: room.currentStepIndex,
      safetySettings: room.safetySettings,
      simulationActive: room.simulationActive,
      sosActive: room.sosActive,
      sosRider: room.sosRider,
      alerts: room.alerts.slice(0, 5),
      riders: enrichedRiders
    };
  }

  getPresetRoutes() {
    return PRESET_ROUTES;
  }
}

module.exports = new RoomManager();
