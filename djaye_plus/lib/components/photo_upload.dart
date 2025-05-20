import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:djaye_plus/pages/add_lieu/add_lieu.dart';
import 'package:provider/provider.dart'; 
import 'package:djaye_shared_services/djaye_shared_services.dart';

class PhotoUpload extends StatefulWidget {
  final List<String>? initialImageUrls;
  final List<String>? initialVideoUrls;
  final int? initialCoverIndex;
  final Function(List<File>, List<File>, int?)? onMediaChanged;
  final bool isEditMode; 

  const PhotoUpload({
    super.key,
    this.initialImageUrls,
    this.initialVideoUrls,
    this.initialCoverIndex,
    this.onMediaChanged,
    this.isEditMode = false,
  });

  @override
  PhotoUploadState createState() => PhotoUploadState();
}

class PhotoUploadState extends State<PhotoUpload> {
  final List<File> _selectedImages = [];
  final List<File> _selectedVideos = [];
  List<String> _existingImageUrls = [];
  List<String> _existingVideoUrls = [];
  int? _coverImageIndex;
  bool _isLoading = false;

  List<File> get selectedImages => _selectedImages;
  List<File> get selectedVideos => _selectedVideos;
  List<String> get allImageUrls => [..._existingImageUrls];
  List<String> get allVideoUrls => [..._existingVideoUrls];
  int? get coverImageIndex => _coverImageIndex;

  Future<void> _pickImages() async {
    final ImagePicker picker = ImagePicker();
    final List<XFile> images = await picker.pickMultiImage(
      imageQuality: 85,
      maxWidth: 1920,
      maxHeight: 1080,
    );

    if (images.isNotEmpty) {
      setState(() {
        _selectedImages.addAll(images.map((xfile) => File(xfile.path)));
        if (_coverImageIndex == null &&
            (_existingImageUrls.isNotEmpty || _selectedImages.isNotEmpty)) {
          _coverImageIndex = 0;
        }
      });
      widget.onMediaChanged?.call(_selectedImages, _selectedVideos, _coverImageIndex);
    }
  }


Future<void> _pickVideos() async {
  final ImagePicker picker = ImagePicker();
  
  try {
    final XFile? video1 = await picker.pickVideo(source: ImageSource.gallery);
    
    if (video1 != null) {
      setState(() {
        _selectedVideos.add(File(video1.path));
      });
      
      if (_selectedVideos.length < 2) {
        final bool? addAnother = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Ajouter une autre vidéo?'),
            content: Text('Vous pouvez ajouter jusqu\'à 2 vidéos'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('Non'),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text('Oui'),
              ),
            ],
          ),
        );
        
        if (addAnother == true) {
          final XFile? video2 = await picker.pickVideo(source: ImageSource.gallery);
          if (video2 != null) {
            setState(() {
              _selectedVideos.add(File(video2.path));
            });
          }
        }
      }
      
      widget.onMediaChanged?.call(_selectedImages, _selectedVideos, _coverImageIndex);
    }
  } catch (e) {
    print('Erreur lors de la sélection des vidéos: $e');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Erreur lors de la sélection des vidéos: $e')),
    );
  }
}

  Future<List<String>> uploadSelectedMedia() async {
    if (_selectedImages.isEmpty && _selectedVideos.isEmpty) {
      return [];
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final storageService = Provider.of<StorageService>(context, listen: false);
      final uploadedImageUrls = await storageService.uploadImages(_selectedImages);
      final uploadedVideoUrls = await storageService.uploadVideos(_selectedVideos);
      
      setState(() {
        _existingImageUrls.addAll(uploadedImageUrls);
        _existingVideoUrls.addAll(uploadedVideoUrls);
        _selectedImages.clear();
        _selectedVideos.clear();
        _isLoading = false;
      });
      
      return [...uploadedImageUrls, ...uploadedVideoUrls];
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print("Erreur lors du téléchargement des médias: $e");
      return [];
    }
  }

  void _removeImage(int index, bool isExistingImage) async {
    if (isExistingImage) {
      final imageUrl = _existingImageUrls[index];
      
      if (imageUrl.contains('firebase')) {
        try {
          final storageService = Provider.of<StorageService>(context, listen: false);
          await storageService.deleteImage(imageUrl);
        } catch (e) {
          print("Erreur lors de la suppression de l'image: $e");
        }
      }
      
      setState(() {
        _existingImageUrls.removeAt(index);
      });
    } else {
      setState(() {
        _selectedImages.removeAt(index);
      });
    }

    _updateCoverIndexAfterRemoval(index, isExistingImage);
    widget.onMediaChanged?.call(_selectedImages, _selectedVideos, _coverImageIndex);
  }

  void _removeVideo(int index, bool isExistingVideo) async {
    if (isExistingVideo) {
      final videoUrl = _existingVideoUrls[index];
      
      if (videoUrl.contains('firebase')) {
        try {
          final storageService = Provider.of<StorageService>(context, listen: false);
          await storageService.deleteVideo(videoUrl);
        } catch (e) {
          print("Erreur lors de la suppression de la vidéo: $e");
        }
      }
      
      setState(() {
        _existingVideoUrls.removeAt(index);
      });
    } else {
      setState(() {
        _selectedVideos.removeAt(index);
      });
    }

    widget.onMediaChanged?.call(_selectedImages, _selectedVideos, _coverImageIndex);
  }

  void _updateCoverIndexAfterRemoval(int index, bool isExistingImage) {
    if (_coverImageIndex != null) {
      final absoluteIndex = isExistingImage ? index : index + _existingImageUrls.length;
      
      if (_coverImageIndex == absoluteIndex) {
        if (_existingImageUrls.isEmpty && _selectedImages.isEmpty) {
          _coverImageIndex = null;
        } else {
          _coverImageIndex = 0;
        }
      } else if (_coverImageIndex! > absoluteIndex) {
        _coverImageIndex = _coverImageIndex! - 1;
      }
    }
  }

  void _setCoverImage(int index, bool isExistingImage) {
    setState(() {
      if (isExistingImage) {
        _coverImageIndex = index;
      } else {
        _coverImageIndex = index + _existingImageUrls.length;
      }
    });
    
    widget.onMediaChanged?.call(_selectedImages, _selectedVideos, _coverImageIndex);
  }

  @override
  void initState() {
    super.initState();
    _existingImageUrls = widget.initialImageUrls ?? [];
    _existingVideoUrls = widget.initialVideoUrls ?? [];
    _coverImageIndex = widget.initialCoverIndex;
    
    if (widget.isEditMode && _existingImageUrls.isEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final storageService = Provider.of<StorageService>(context, listen: false);
        storageService.fetchImages().then((_) {
          if (mounted) {
            setState(() {
              _existingImageUrls = storageService.imagesUrls;
              if (_existingImageUrls.isNotEmpty && _coverImageIndex == null) {
                _coverImageIndex = 0;
              }
            });
          }
        });
        storageService.fetchVideos().then((_) {
          if (mounted) {
            setState(() {
              _existingVideoUrls = storageService.videosUrls;
            });
          }
        });
      });
    }
  }

  bool _isCoverIndexValid() {
    if (_coverImageIndex == null) return false;
    
    final totalImages = _existingImageUrls.length + _selectedImages.length;
    return _coverImageIndex! < totalImages;
  }

  Widget _getCoverImageWidget() {
    if (!_isCoverIndexValid()) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.image_search,
              size: 36,
              color: Colors.grey[600],
            ),
            const SizedBox(height: 8),
            Text(
              'Aucune photo de couverture sélectionnée',
              style: TextStyle(
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    if (_coverImageIndex! < _existingImageUrls.length) {
      return Image.network(
        _existingImageUrls[_coverImageIndex!],
        fit: BoxFit.cover,
        width: double.infinity,
        errorBuilder: (context, error, stackTrace) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: const [
                Icon(Icons.broken_image, size: 48, color: Colors.red),
                SizedBox(height: 8),
                Text('Erreur de chargement'),
              ],
            ),
          );
        },
      );
    } else {
      final selectedIndex = _coverImageIndex! - _existingImageUrls.length;
      if (selectedIndex >= 0 && selectedIndex < _selectedImages.length) {
        return Image.file(
          _selectedImages[selectedIndex],
          fit: BoxFit.cover,
          width: double.infinity,
          errorBuilder: (context, error, stackTrace) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.broken_image, size: 48, color: Colors.red),
                  SizedBox(height: 8),
                  Text('Erreur de chargement'),
                ],
              ),
            );
          },
        );
      } else {
        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 36,
                color: Colors.grey[600],
              ),
              const SizedBox(height: 8),
              Text(
                'Index d\'image invalide',
                style: TextStyle(
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        );
      }
    }
  }

  Widget _buildVideoThumbnail(String videoUrl) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: Icon(Icons.videocam, size: 48, color: Colors.white),
          ),
        ),
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'VIDEO',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildLocalVideoThumbnail(File videoFile) {
    return Stack(
      children: [
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.grey[300],
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Center(
            child: Icon(Icons.videocam, size: 48, color: Colors.white),
          ),
        ),
        Positioned(
          bottom: 4,
          left: 4,
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: Colors.black54,
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Text(
              'NOUVEAU',
              style: TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final allImagesCount = _existingImageUrls.length + _selectedImages.length;
    final allVideosCount = _existingVideoUrls.length + _selectedVideos.length;

    return AnimatedCard(
      child: Form(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Médias',
              style: TextStyle(
                fontSize: 22, 
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des images et vidéos attrayantes de ce lieu',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            
            // Section pour ajouter des photos
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Photos',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _isLoading ? null : _pickImages,
                  child: Container(
                    height: 100,
                    decoration: BoxDecoration(
                      color: Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.grey[300]!,
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: _isLoading 
                      ? Center(child: CircularProgressIndicator())
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate,
                                size: 36,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Ajouter des photos',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            // Section pour ajouter des vidéos
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vidéos (max 2)',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: _isLoading || _selectedVideos.length >= 2 ? null : _pickVideos,
                  child: Container(
                    height: 100,
                    decoration: BoxDecoration(
                      color: _selectedVideos.length >= 2 ? Colors.grey[100] : Colors.grey[200],
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _selectedVideos.length >= 2 ? Colors.grey[300]! : Colors.grey[300]!,
                        width: 2,
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: _isLoading 
                      ? Center(child: CircularProgressIndicator())
                      : Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.video_library,
                                size: 36,
                                color: _selectedVideos.length >= 2 
                                    ? Colors.grey[500] 
                                    : Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                _selectedVideos.length >= 2 
                                    ? 'Maximum 2 vidéos atteint'
                                    : 'Ajouter des vidéos',
                                style: TextStyle(
                                  color: _selectedVideos.length >= 2 
                                      ? Colors.grey[500]
                                      : Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            if (allImagesCount > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Images ($allImagesCount)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: allImagesCount,
                      itemBuilder: (context, index) {
                        final isExistingImage = index < _existingImageUrls.length;
                        final imageIndex = isExistingImage
                            ? index
                            : index - _existingImageUrls.length;
                        
                        if ((isExistingImage && imageIndex >= _existingImageUrls.length) ||
                            (!isExistingImage && imageIndex >= _selectedImages.length)) {
                          return Container(); 
                        }
                        
                        final isCoverImage = _coverImageIndex == index;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Stack(
                            children: [
                              Container(
                                width: 120,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: isCoverImage
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.grey[400]!,
                                    width: isCoverImage ? 3 : 1,
                                  ),
                                ),
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(6),
                                  child: isExistingImage
                                      ? Image.network(
                                          _existingImageUrls[imageIndex],
                                          fit: BoxFit.cover,
                                          width: 120,
                                          height: 120,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey[300],
                                              child: const Center(
                                                child: Icon(
                                                  Icons.broken_image,
                                                  color: Colors.red,
                                                ),
                                              ),
                                            );
                                          },
                                        )
                                      : Image.file(
                                          _selectedImages[imageIndex],
                                          fit: BoxFit.cover,
                                          width: 120,
                                          height: 120,
                                          errorBuilder:
                                              (context, error, stackTrace) {
                                            return Container(
                                              color: Colors.grey[300],
                                              child: const Center(
                                                child: Icon(
                                                  Icons.broken_image,
                                                  color: Colors.red,
                                                ),
                                              ),
                                            );
                                          },
                                        ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () =>
                                      _removeImage(imageIndex, isExistingImage),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 4,
                                left: 4,
                                child: GestureDetector(
                                  onTap: () => _setCoverImage(
                                      imageIndex, isExistingImage),
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: isCoverImage
                                          ? Theme.of(context)
                                              .colorScheme
                                              .primary
                                          : Colors.white.withOpacity(0.8),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Icon(
                                      Icons.star,
                                      size: 16,
                                      color: isCoverImage
                                          ? Colors.white
                                          : Colors.grey[700],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            
            if (allVideosCount > 0)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 20),
                  Text(
                    'Vidéos ($allVideosCount)',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 120,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: allVideosCount,
                      itemBuilder: (context, index) {
                        final isExistingVideo = index < _existingVideoUrls.length;
                        final videoIndex = isExistingVideo
                            ? index
                            : index - _existingVideoUrls.length;
                        
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Stack(
                            children: [
                              Container(
                                width: 120,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: Colors.grey[400]!,
                                    width: 1,
                                  ),
                                ),
                                child: isExistingVideo
                                    ? _buildVideoThumbnail(_existingVideoUrls[videoIndex])
                                    : _buildLocalVideoThumbnail(_selectedVideos[videoIndex]),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: GestureDetector(
                                  onTap: () => _removeVideo(videoIndex, isExistingVideo),
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: const BoxDecoration(
                                      color: Colors.red,
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.close,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            
            const SizedBox(height: 20),
            
            // Section photo de couverture
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Photo de couverture',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Center(
                  child:Text(
                  'Cette image sera mise en avant dans les résultats de recherche',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
                  ),
                ),
                ),
                const SizedBox(height: 12),
                Container(
                  height: 180,
                  decoration: BoxDecoration(
                    color: Colors.grey[200],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.grey[300]!,
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: _isCoverIndexValid()
                        ? _getCoverImageWidget()
                        : Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.image_search,
                                  size: 36,
                                  color: Colors.grey[600],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Aucune photo de couverture sélectionnée',
                                  style: TextStyle(
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}