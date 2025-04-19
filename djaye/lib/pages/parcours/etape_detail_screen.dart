import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:mapbox_maps_flutter/mapbox_maps_flutter.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';
import 'dart:ui';

class EtapeDetailScreen extends StatefulWidget {
  final ParcoursEtape etape;
  final Parcours parcours;
  final int etapeIndex;

  const EtapeDetailScreen({
    Key? key,
    required this.etape,
    required this.parcours,
    required this.etapeIndex,
  }) : super(key: key);

  @override
  _EtapeDetailScreenState createState() => _EtapeDetailScreenState();
}

class _EtapeDetailScreenState extends State<EtapeDetailScreen>
    with SingleTickerProviderStateMixin {
  MapboxMap? _mapboxMap;

  final String _mapboxToken = dotenv.env['MAPBOX_ACCESS_TOKEN'] ?? '';
  final MapboxService _mapboxService = MapboxService();
  late AnimationController _animationController;
  bool _mapInitialized = false;
  ParcoursEtape? _nextEtape;
  String _estimatedTimeToNext = '';

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 800),
    );
    _animationController.forward();

    SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
    ));

    _checkForNextEtape();
  }

  void _checkForNextEtape() {
    if (widget.etapeIndex < widget.parcours.etapes.length - 1) {
      _nextEtape = widget.parcours.etapes[widget.etapeIndex + 1];
      _getEstimatedTime();
    }
  }

  Future<void> _getEstimatedTime() async {
    if (_nextEtape != null) {
      final time =
          await _mapboxService.getEstimatedTime(widget.etape, _nextEtape!);
      if (mounted) {
        setState(() {
          _estimatedTimeToNext = time;
        });
      }
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _mapboxMap?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _buildMapbox(),

          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: Offset(-1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: _animationController,
                curve: Curves.easeOutBack,
              )),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
            ),
          ),

          _buildDetailsPanel(),
        ],
      ),
    );
  }

  Widget _buildMapbox() {
  return SizedBox.expand(
    child: MapWidget(
      onMapCreated: _onMapCreated,
      styleUri: MapboxStyles.MAPBOX_STREETS,
      cameraOptions: CameraOptions(
        center: Point(
          coordinates: Position(
            widget.etape.longitude,
            widget.etape.latitude,
          ),
        ),
        zoom: 16.0,
      ),
    ),
  );
}

  Widget _buildDetailsPanel() {
    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: Offset(0, 1),
          end: Offset.zero,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeOutBack,
        )),
        child: Container(
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: Offset(0, -3),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: EdgeInsets.only(top: 12, bottom: 8),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 18,
                              color: DjayeColors.primary,
                            ),
                            SizedBox(width: 6),
                            Text(
                              widget.etape.heure,
                              style: TextStyle(
                                color: DjayeColors.primary,
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ],
                        ),
                        _buildPriceBadge(),
                      ],
                    ),
                    SizedBox(height: 12),

                    Text(
                      widget.etape.titre,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),

                    Row(
                      children: [
                        Icon(
                          widget.etape.icon ?? Icons.place,
                          size: 16,
                          color: Colors.grey[700],
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            widget.etape.lieu,
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey[800],
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),

                    Padding(
                      padding: const EdgeInsets.only(left: 22.0),
                      child: Text(
                        widget.etape.adresse,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ),

                    SizedBox(height: 16),
                    Divider(),
                    SizedBox(height: 16),

                    Text(
                      'Description',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      widget.etape.description,
                      style: TextStyle(
                        fontSize: 15,
                        color: Colors.grey[800],
                        height: 1.4,
                      ),
                    ),

                    SizedBox(height: 16),

                    if (widget.etape.tags.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: widget.etape.tags
                            .map((tag) => _buildTag(tag))
                            .toList(),
                      ),

                    SizedBox(height: 20),

                    if (_nextEtape != null) _buildNextEtapeInfo(),

                    SizedBox(height: 20),

                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            icon: Icon(Icons.navigation),
                            label: Text('Itinéraire'),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Navigation vers ${widget.etape.titre}')),
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: DjayeColors.primary,
                              side: BorderSide(color: DjayeColors.primary),
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: Icon(Icons.bookmark_outlined),
                            label: Text('Réserver'),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                    content: Text(
                                        'Réservation pour ${widget.etape.titre}')),
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: DjayeColors.primary,
                              foregroundColor: Colors.white,
                              padding: EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(30),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPriceBadge() {
    final bool gratuit = widget.etape.prix == 0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: gratuit
            ? Colors.green.withOpacity(0.1)
            : DjayeColors.secondary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: gratuit
              ? Colors.green.withOpacity(0.5)
              : DjayeColors.secondary.withOpacity(0.5),
        ),
      ),
      child: Text(
        gratuit ? "Gratuit" : "${widget.etape.prix.toStringAsFixed(0)} FCFA",
        style: TextStyle(
          color: gratuit ? Colors.green : DjayeColors.secondary,
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
      ),
    );
  }

  Widget _buildTag(String tag) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: DjayeColors.tertiary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: DjayeColors.tertiary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 12,
          color: DjayeColors.tertiary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildNextEtapeInfo() {
    if (_nextEtape == null) return SizedBox();

    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.grey.shade300,
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Prochaine étape',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[700],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: DjayeColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.directions_walk,
                      size: 14,
                      color: DjayeColors.primary,
                    ),
                    SizedBox(width: 4),
                    Text(
                      _estimatedTimeToNext.isEmpty
                          ? '...'
                          : _estimatedTimeToNext,
                      style: TextStyle(
                        fontSize: 12,
                        color: DjayeColors.primary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: DjayeColors.lightBackground,
                ),
                child: Center(
                  child: Text(
                    "${widget.etapeIndex + 2}",
                    style: TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _nextEtape!.titre,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 4),
                        Text(
                          _nextEtape!.heure,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                        SizedBox(width: 8),
                        Icon(
                          _nextEtape!.icon ?? Icons.place,
                          size: 12,
                          color: Colors.grey[600],
                        ),
                        SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            _nextEtape!.lieu,
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: _nextEtape!.prix == 0
                      ? Colors.green.withOpacity(0.1)
                      : DjayeColors.secondary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  _nextEtape!.prix == 0
                      ? "Gratuit"
                      : "${_nextEtape!.prix.toStringAsFixed(0)} FCFA",
                  style: TextStyle(
                    color: _nextEtape!.prix == 0
                        ? Colors.green
                        : DjayeColors.secondary,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 12),
          OutlinedButton.icon(
            icon: Icon(Icons.arrow_forward, size: 16),
            label: Text('Voir cette étape'),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => EtapeDetailScreen(
                    etape: _nextEtape!,
                    parcours: widget.parcours,
                    etapeIndex: widget.etapeIndex + 1,
                  ),
                ),
              );
            },
            style: OutlinedButton.styleFrom(
              foregroundColor: DjayeColors.primary,
              side: BorderSide(color: DjayeColors.primary),
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _onMapCreated(MapboxMap mapboxMap) {
    _mapboxMap = mapboxMap;
  }

  Future<void> _onStyleLoaded(StyleLoadedEventData styleLoadedEventData) async {
    setState(() {
      _mapInitialized = true;
    });

    if (_mapboxMap != null) {
      await _mapboxService.setupMapboxMap(_mapboxMap!);

      await _mapboxService.addMarker(
        mapboxMap: _mapboxMap!,
        id: widget.etape.id,
        latitude: widget.etape.latitude,
        longitude: widget.etape.longitude,
        color: widget.parcours.moodColor ?? DjayeColors.primary,
        text: "${widget.etapeIndex + 1}",
      );

      if (_nextEtape != null) {
        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "${_nextEtape!.id}-next",
          latitude: _nextEtape!.latitude,
          longitude: _nextEtape!.longitude,
          color: Colors.grey.shade700,
          text: "${widget.etapeIndex + 2}",
        );

        await _mapboxService.addRoute(
          mapboxMap: _mapboxMap!,
          id: "route-${widget.etape.id}-${_nextEtape!.id}",
          coordinates: [
            [widget.etape.longitude, widget.etape.latitude],
            [_nextEtape!.longitude, _nextEtape!.latitude],
          ],
          color: widget.parcours.moodColor ?? DjayeColors.primary,
          dashed: true,
        );

        await _mapboxService.fitBoundsForEtapes(
          mapboxMap: _mapboxMap!,
          etapes: [widget.etape, _nextEtape!],
          padding: 100.0,
        );
      } else {
        await _mapboxService.animateCameraTo(
          mapboxMap: _mapboxMap!,
          latitude: widget.etape.latitude,
          longitude: widget.etape.longitude,
          zoom: 16.0,
        );
      }
    }    
}

  Future<void> _onStyleLoadedp() async {
    setState(() {
      _mapInitialized = true;
    });

    if (_mapboxMap != null) {
      await _mapboxService.setupMapboxMap(_mapboxMap!);

      await _mapboxService.addMarker(
        mapboxMap: _mapboxMap!,
        id: widget.etape.id,
        latitude: widget.etape.latitude,
        longitude: widget.etape.longitude,
        color: widget.parcours.moodColor ?? DjayeColors.primary,
        text: "${widget.etapeIndex + 1}",
      );

      if (_nextEtape != null) {
        await _mapboxService.addMarker(
          mapboxMap: _mapboxMap!,
          id: "${_nextEtape!.id}-next",
          latitude: _nextEtape!.latitude,
          longitude: _nextEtape!.longitude,
          color: Colors.grey.shade700,
          text: "${widget.etapeIndex + 2}",
        );

        await _mapboxService.addRoute(
          mapboxMap: _mapboxMap!,
          id: "route-${widget.etape.id}-${_nextEtape!.id}",
          coordinates: [
            [widget.etape.longitude, widget.etape.latitude],
            [_nextEtape!.longitude, _nextEtape!.latitude],
          ],
          color: widget.parcours.moodColor ?? DjayeColors.primary,
          dashed: true,
        );

        await _mapboxService.fitBoundsForEtapes(
          mapboxMap: _mapboxMap!,
          etapes: [widget.etape, _nextEtape!],
          padding: 100.0,
        );
      } else {
        await _mapboxService.animateCameraTo(
          mapboxMap: _mapboxMap!,
          latitude: widget.etape.latitude,
          longitude: widget.etape.longitude,
          zoom: 16.0,
        );
      }
    }
  }
}
