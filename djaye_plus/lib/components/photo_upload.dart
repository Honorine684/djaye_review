import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:djaye_plus/pages/add_lieu/add_lieu.dart';
import 'package:provider/provider.dart'; 
import 'package:djaye_shared_services/djaye_shared_services.dart';


class PhotoUpload extends StatefulWidget {
  final List<String>? initialImageUrls;
  final int? initialCoverIndex;
  final Function(List<File>, int?)? onImagesChanged;
  final bool isEditMode; 

  const PhotoUpload({
    super.key,
    this.initialImageUrls,
    this.initialCoverIndex,
    this.onImagesChanged,
    this.isEditMode = false,
  });

  @override
  PhotoUploadState createState() => PhotoUploadState();
}

class PhotoUploadState extends State<PhotoUpload> {
  final List<File> _selectedImages = [];
  List<String> _existingImageUrls = [];
  int? _coverImageIndex;
  bool _isLoading = false;

  List<File> get selectedImages => _selectedImages;
  List<String> get allImageUrls => [..._existingImageUrls];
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
      widget.onImagesChanged?.call(_selectedImages, _coverImageIndex);
    }
  }

  Future<List<String>> uploadSelectedImages() async {
    if (_selectedImages.isEmpty) {
      return [];
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final storageService = Provider.of<StorageService>(context, listen: false);
      final uploadedUrls = await storageService.uploadImages(_selectedImages);
      
      setState(() {
        _existingImageUrls.addAll(uploadedUrls);
        _selectedImages.clear(); 
        _isLoading = false;
      });
      
      return uploadedUrls;
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      print("Erreur lors du téléchargement des images: $e");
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

    setState(() {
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
    });
    
    widget.onImagesChanged?.call(_selectedImages, _coverImageIndex);
  }

  void _setCoverImage(int index, bool isExistingImage) {
    setState(() {
      if (isExistingImage) {
        _coverImageIndex = index;
      } else {
        _coverImageIndex = index + _existingImageUrls.length;
      }
    });
    
    widget.onImagesChanged?.call(_selectedImages, _coverImageIndex);
  }

  @override
  void initState() {
    super.initState();
    _existingImageUrls = widget.initialImageUrls ?? [];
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

  @override
  Widget build(BuildContext context) {
    final allImagesCount = _existingImageUrls.length + _selectedImages.length;

    return AnimatedCard(
      child: Form(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              'Photos',
              style: TextStyle(
                fontSize: 22, 
                fontWeight: FontWeight.bold,
                color: Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des images attrayantes de ce lieu',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            GestureDetector(
              onTap: _isLoading ? null : _pickImages,
              child: Container(
                height: 200,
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
                            size: 48,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Appuyez pour ajouter des photos',
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.primary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Formats acceptés: JPG, PNG',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
              ),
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
            const SizedBox(height: 20),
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
                Text(
                  'Cette image sera mise en avant dans les résultats de recherche',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 13,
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