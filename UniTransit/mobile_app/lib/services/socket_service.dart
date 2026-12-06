import 'package:socket_io_client/socket_io_client.dart' as io;

class SocketService {
  io.Socket? _socket;
  bool get isConnected => _socket?.connected ?? false;

  void connect({
    required String baseUrl,
    required void Function(dynamic data) onAlertsUpdated,
    required void Function(Map<String, dynamic> data) onBusLocation,
    required void Function(Map<String, dynamic> data) onBusOffline,
    void Function(List<dynamic> data)? onActiveTrips,
  }) {
    disconnect();

    _socket = io.io(
      baseUrl,
      io.OptionBuilder()
          .setTransports(['websocket', 'polling'])
          .disableAutoConnect()
          .build(),
    );

    _socket!.on('alerts:updated', (data) {
      onAlertsUpdated(data);
    });

    _socket!.on('bus:location', (data) {
      if (data is Map) {
        onBusLocation(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('bus:offline', (data) {
      if (data is Map) {
        onBusOffline(Map<String, dynamic>.from(data));
      }
    });

    _socket!.on('bus:activeTrips', (data) {
      if (data is List && onActiveTrips != null) {
        onActiveTrips(data);
      }
    });

    _socket!.connect();
  }

  void emitStartTrip(Map<String, dynamic> payload) {
    _socket?.emit('driver:startTrip', payload);
  }

  void emitLocationUpdate(Map<String, dynamic> payload) {
    _socket?.emit('driver:locationUpdate', payload);
  }

  void emitEndTrip(Map<String, dynamic> payload) {
    _socket?.emit('driver:endTrip', payload);
  }

  void disconnect() {
    _socket?.disconnect();
    _socket?.dispose();
    _socket = null;
  }
}
