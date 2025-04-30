import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class SharedItemBubble extends StatelessWidget {
  final Map<String, dynamic> shareData;
  final bool isFromCurrentUser;
  final String message;
  final String time;
  final VoidCallback onItemTap;

  const SharedItemBubble({
    Key? key,
    required this.shareData,
    required this.isFromCurrentUser,
    required this.message,
    required this.time,
    required this.onItemTap,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final itemType = shareData['itemType'];
    final itemName = shareData['itemName'];
    final imageUrl = shareData['imageUrl'];
    final isPlace = itemType == 'place';

    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    
    
    final alignment = isFromCurrentUser
        ? Alignment.centerRight
        : Alignment.centerLeft;
        
    
    final bubbleColor = isFromCurrentUser
        ? theme.colorScheme.primary.withOpacity(0.1)
        : (isDarkMode ? Colors.grey[800] : Colors.grey[200]);
        
    final textColor = isFromCurrentUser
        ? theme.colorScheme.primary
        : theme.textTheme.bodyMedium?.color;
        
    final borderRadius = BorderRadius.only(
      topLeft: Radius.circular(isFromCurrentUser ? 16 : 4),
      topRight: Radius.circular(isFromCurrentUser ? 4 : 16),
      bottomLeft: Radius.circular(16),
      bottomRight: Radius.circular(16),
    );

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.8,
        ),
        child: Container(
          margin: EdgeInsets.symmetric(vertical: 4, horizontal: 8),
          decoration: BoxDecoration(
            color: bubbleColor,
            borderRadius: borderRadius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: borderRadius,
              onTap: onItemTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (imageUrl.isNotEmpty)
                    ClipRRect(
                      borderRadius: BorderRadius.only(
                        topLeft: Radius.circular(isFromCurrentUser ? 16 : 4),
                        topRight: Radius.circular(isFromCurrentUser ? 4 : 16),
                      ),
                      child: CachedNetworkImage(
                        imageUrl: imageUrl,
                        height: 120,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Container(
                          height: 120,
                          color: Colors.grey[300],
                          child: Center(
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Container(
                          height: 120,
                          color: Colors.grey[300],
                          child: Icon(
                            isPlace ? Icons.place : Icons.event,
                            color: Colors.grey[600],
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  
                  
                  Padding(
                    padding: const EdgeInsets.all(12.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              isPlace ? Icons.place : Icons.event,
                              size: 16,
                              color: isPlace 
                                  ? Colors.red 
                                  : theme.colorScheme.secondary,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                isPlace ? 'Lieu partagé' : 'Événement partagé',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isPlace 
                                      ? Colors.red 
                                      : theme.colorScheme.secondary,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        
                        SizedBox(height: 8),
                        
                        Text(
                          itemName,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: textColor,
                          ),
                        ),
                        
                        if (message.isNotEmpty) ...[
                          SizedBox(height: 8),
                          Text(
                            message,
                            style: TextStyle(
                              color: textColor,
                            ),
                          ),
                        ],
                        
                        SizedBox(height: 4),
                        
                        Align(
                          alignment: Alignment.bottomRight,
                          child: Text(
                            time,
                            style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey[600],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
