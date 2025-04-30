import 'package:flutter/material.dart';

class RatingBar extends StatelessWidget {
  final double rating;
  final double size;
  final bool isEditable;
  final Function(double)? onRatingChanged;
  final Color? activeColor;
  final Color? inactiveColor;

  const RatingBar({
    Key? key,
    required this.rating,
    this.size = 24.0,
    this.isEditable = false,
    this.onRatingChanged,
    this.activeColor,
    this.inactiveColor,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final Color _activeColor = activeColor ?? Colors.amber;
    final Color _inactiveColor = inactiveColor ?? Colors.grey[300]!;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (index) {
        return GestureDetector(
          onTap: isEditable ? () => onRatingChanged?.call(index + 1.0) : null,
          child: Icon(
            index < rating.floor()
                ? Icons.star
                : (index == rating.floor() && rating % 1 > 0)
                    ? Icons.star_half
                    : Icons.star_border,
            size: size,
            color: index < rating ? _activeColor : _inactiveColor,
          ),
        );
      }),
    );
  }
}

class RatingDialog extends StatefulWidget {
  final String title;
  final Function(double, String) onSubmitted;
  final double initialRating;
  final String? initialReview;

  const RatingDialog({
    Key? key,
    required this.title,
    required this.onSubmitted,
    this.initialRating = 0.0,
    this.initialReview,
  }) : super(key: key);

  @override
  _RatingDialogState createState() => _RatingDialogState();
}

class _RatingDialogState extends State<RatingDialog> {
  late double _rating;
  late TextEditingController _reviewController;

  @override
  void initState() {
    super.initState();
    _rating = widget.initialRating;
    _reviewController = TextEditingController(text: widget.initialReview ?? '');
  }

  @override
  void dispose() {
    _reviewController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              widget.title,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            
            
            RatingBar(
              rating: _rating,
              size: 40,
              isEditable: true,
              onRatingChanged: (rating) {
                setState(() {
                  _rating = rating;
                });
              },
            ),
            
            SizedBox(height: 20),
            
            
            TextField(
              controller: _reviewController,
              maxLines: 3,
              decoration: InputDecoration(
                hintText: 'Partagez votre avis (facultatif)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: EdgeInsets.all(16),
              ),
            ),
            
            SizedBox(height: 20),
            
            
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text('Annuler'),
                ),
                SizedBox(width: 16),
                ElevatedButton(
                  onPressed: _rating > 0 
                    ? () {
                        widget.onSubmitted(_rating, _reviewController.text.trim());
                        Navigator.pop(context);
                      }
                    : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: theme.colorScheme.primary,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                  ),
                  child: Text('Envoyer'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ReviewCard extends StatelessWidget {
  final String userName;
  final String? userPhoto;
  final double rating;
  final String comment;
  final String date;
  final bool isCurrentUser;

  const ReviewCard({
    Key? key,
    required this.userName,
    this.userPhoto,
    required this.rating,
    required this.comment,
    required this.date,
    this.isCurrentUser = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      margin: EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                
                CircleAvatar(
                  radius: 20,
                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  backgroundImage: userPhoto != null && userPhoto!.isNotEmpty
                      ? NetworkImage(userPhoto!)
                      : null,
                  child: userPhoto == null || userPhoto!.isEmpty
                      ? Icon(
                          Icons.person,
                          color: Theme.of(context).colorScheme.primary,
                        )
                      : null,
                ),
                
                SizedBox(width: 12),
                
                
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            userName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          if (isCurrentUser)
                            Container(
                              margin: EdgeInsets.only(left: 8),
                              padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Vous',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        date,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                
                
                RatingBar(
                  rating: rating,
                  size: 14,
                ),
              ],
            ),
            
            if (comment.isNotEmpty) ...[
              SizedBox(height: 12),
              Text(
                comment,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ],
            
            if (isCurrentUser) ...[
              SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton.icon(
                    onPressed: () {
                      
                    },
                    icon: Icon(Icons.edit, size: 16),
                    label: Text('Modifier'),
                    style: TextButton.styleFrom(
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                  
                  SizedBox(width: 8),
                  
                  TextButton.icon(
                    onPressed: () {
                      
                    },
                    icon: Icon(Icons.delete_outline, size: 16),
                    label: Text('Supprimer'),
                    style: TextButton.styleFrom(
                      foregroundColor: Colors.red,
                      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class ReviewsSection extends StatelessWidget {
  final List<Map<String, dynamic>> reviews;
  final Function() onAddReview;
  final bool hasUserReviewed;
  final String currentUserId;

  const ReviewsSection({
    Key? key,
    required this.reviews,
    required this.onAddReview,
    required this.hasUserReviewed,
    required this.currentUserId,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Avis (${reviews.length})',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (!hasUserReviewed)
              ElevatedButton.icon(
                onPressed: onAddReview,
                icon: Icon(Icons.rate_review, size: 16),
                label: Text('Donner mon avis'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                  padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                ),
              ),
          ],
        ),
        SizedBox(height: 16),
        
        if (reviews.isEmpty)
          Center(
            child: Column(
              children: [
                SizedBox(height: 16),
                Icon(
                  Icons.rate_review_outlined,
                  size: 48,
                  color: Colors.grey[400],
                ),
                SizedBox(height: 16),
                Text(
                  'Aucun avis pour le moment',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Soyez le premier à donner votre avis !',
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
                ),
                SizedBox(height: 16),
              ],
            ),
          )
        else
          ListView.builder(
            shrinkWrap: true,
            physics: NeverScrollableScrollPhysics(),
            itemCount: reviews.length,
            itemBuilder: (context, index) {
              final review = reviews[index];
              return ReviewCard(
                userName: review['userName'] ?? 'Utilisateur',
                userPhoto: review['userPhoto'],
                rating: review['rating']?.toDouble() ?? 0.0,
                comment: review['comment'] ?? '',
                date: review['date'] ?? 'Date inconnue',
                isCurrentUser: review['userId'] == currentUserId,
              );
            },
          ),
      ],
    );
  }
}
