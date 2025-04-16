import 'dart:io';
import 'package:djaye_pro/add_event/edit_event.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

class PhotoUpload extends StatefulWidget {
  final List<String>? initialImageUrls;
  final int? initialCoverIndex;

  const PhotoUpload({
    super.key,
    this.initialImageUrls,
    this.initialCoverIndex,
  });

  @override
  PhotoUploadState createState() => PhotoUploadState();
}

class PhotoUploadState extends State<PhotoUpload> {
  bool _isPickerActive = false;
  final List<File> _selectedImages = [];
  List<String> _existingImageUrls = [];
  int? _coverImageIndex;

  List<File> get selectedImages => _selectedImages;
List<String> get allImageUrls => [..._existingImageUrls];
int? get coverImageIndex => _coverImageIndex ?? 
  (_selectedImages.isNotEmpty || _existingImageUrls.isNotEmpty ? 0 : null);

  Future<void> _pickImages() async {
    // Protection contre les appels multiples
    if (_isPickerActive) return;
    
    setState(() => _isPickerActive = true);
    
    try {
      final ImagePicker picker = ImagePicker();
      final List<XFile> images = await picker.pickMultiImage(
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1080,
      );

      if (images.isNotEmpty && mounted) {
        setState(() {
          _selectedImages.addAll(images.map((xfile) => File(xfile.path)));
          if (_coverImageIndex == null &&
              (_existingImageUrls.isNotEmpty || _selectedImages.isNotEmpty)) {
            _coverImageIndex = 0;
          }
        });
      }
    } catch (e) {
      debugPrint('Erreur lors de la sélection d\'images: $e');
      // Optionnel: afficher un message d'erreur à l'utilisateur
    } finally {
      // Assurez-vous de toujours réinitialiser le flag, même en cas d'erreur
      if (mounted) {
        setState(() => _isPickerActive = false);
      }
    }
  }


  void _removeImage(int index, bool isExistingImage) {
    setState(() {
      if (isExistingImage) {
        _existingImageUrls.removeAt(index);
      } else {
        _selectedImages.removeAt(index);
      }

      if (_coverImageIndex == index && !isExistingImage) {
        _coverImageIndex = null;
      } else if (_coverImageIndex != null) {
        if (isExistingImage) {
          if (_coverImageIndex! < _existingImageUrls.length + _selectedImages.length) {
            if (index < _coverImageIndex!) {
              _coverImageIndex = _coverImageIndex! - 1;
            }
          } else {
            _coverImageIndex = null;
          }
        } else {
          if (_coverImageIndex! > index) {
            _coverImageIndex = _coverImageIndex! - 1;
          }
        }
      }

      if (_existingImageUrls.isEmpty && _selectedImages.isEmpty) {
        _coverImageIndex = null;
      }
    });
  }

  void _setCoverImage(int index, bool isExistingImage) {
    setState(() {
      _coverImageIndex =
          index + (isExistingImage ? 0 : _existingImageUrls.length);
    });
  }

  @override
void initState() {
  super.initState();
  _existingImageUrls = widget.initialImageUrls ?? [];
  _coverImageIndex = widget.initialCoverIndex;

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
              onTap: _pickImages,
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
                child: Center(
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
                        final isExistingImage =
                            index < _existingImageUrls.length;
                        final imageIndex = isExistingImage
                            ? index
                            : index - _existingImageUrls.length;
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
                  child: _coverImageIndex != null
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: _coverImageIndex! < _existingImageUrls.length
                              ? Image.network(
                                  _existingImageUrls[_coverImageIndex!],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder:
                                      (context, error, stackTrace) {
                                    return Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: const [
                                          Icon(Icons.broken_image,
                                              size: 48, color: Colors.red),
                                          SizedBox(height: 8),
                                          Text('Erreur de chargement'),
                                        ],
                                      ),
                                    );
                                  },
                                )
                              : Image.file(
                                  _selectedImages[_coverImageIndex! -
                                      _existingImageUrls.length],
                                  fit: BoxFit.cover,
                                  width: double.infinity,
                                  errorBuilder:
                                      (context, error, stackTrace) {
                                    return Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: const [
                                          Icon(Icons.broken_image,
                                              size: 48, color: Colors.red),
                                          SizedBox(height: 8),
                                          Text('Erreur de chargement'),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        )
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
              ],
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
