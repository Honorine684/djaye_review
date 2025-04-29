import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart' as gl;
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart' as mp;

class MapBoxScreen extends StatefulWidget {
  const MapBoxScreen({super.key});

  @override
  State<MapBoxScreen> createState() => _MapBoxScreenState();
}

class _MapBoxScreenState extends State<MapBoxScreen> {
  mp.MapboxMap? mapboxMapController;

  StreamSubscription? userPositionStream;

  @override
  void initState() {
    super.initState();
    _setupPositionTracking();
  }

  @override
  void dispose() {
    userPositionStream?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: mp.MapWidget(
        onMapCreated: _onMapCreated,
        // styleUri: mp.MapboxStyles.SATELLITE,
      ),
    );
  }

  void _onMapCreated(
    mp.MapboxMap controller,
  ) async{
    setState(() {
      mapboxMapController = controller;
    });

    mapboxMapController?.location.updateSettings(mp.LocationComponentSettings(
      enabled: true,
      pulsingEnabled: true,
    ));

    /* final pointAnnotationManager = await mapboxMapController?.annotations.createPointAnnotationManager();
    final Uint8List imageData = await  loadHQMarkerImage();
    mp.PointAnnotationOptions pointAnnotationOptions = mp.PointAnnotationOptions(
      image: imageData,
      iconSize: 0.3,
      geometry: mp.Point(coordinates: mp.Position(
        6.4877714,
        2.3543335
      ))
    );

    pointAnnotationManager?.create(
      pointAnnotationOptions,
    ); */
  }

  Future<void> _setupPositionTracking() async {
    bool serviceEnabled;
    gl.LocationPermission permission;

    serviceEnabled = await gl.Geolocator.isLocationServiceEnabled();

    if (!serviceEnabled) {
      return Future.error('Location services are disabled.');
    }

    permission = await gl.Geolocator.checkPermission();
    if (permission == gl.LocationPermission.denied) {
      permission = await gl.Geolocator.requestPermission();
      if (permission == gl.LocationPermission.denied) {
        return Future.error("Location permissions are denied");
      }
    }

    if (permission == gl.LocationPermission.deniedForever) {
      return Future.error(
          "Location permissions are permantly denied, we cannot request permissions.");
    }

    gl.LocationSettings locationSettings = gl.LocationSettings(
      accuracy: gl.LocationAccuracy.high,
      distanceFilter: 100,
    );

    userPositionStream?.cancel();
    userPositionStream =
        gl.Geolocator.getPositionStream(locationSettings: locationSettings)
            .listen((gl.Position? position) {
      if (position != null && mapboxMapController != null) {
        mapboxMapController?.setCamera(mp.CameraOptions(
          zoom: 15,
            center: mp.Point(
                coordinates:
                    mp.Position(position.longitude, position.latitude))));
      }
    });
  }

  Future<Uint8List> loadHQMarkerImage() async{
    var byteData = await rootBundle.load("assets/images/clock.png");
    return byteData.buffer.asUint8List();
  }
}
