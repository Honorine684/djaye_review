import 'package:djaye/providers/theme_constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:djaye_shared_services/djaye_shared_services.dart';

class EtapeCard extends StatelessWidget {
  final ParcoursEtape etape;
  final int index;
  final bool isActive;
  final VoidCallback onTap;
  final bool showFullDetails;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;
  final VoidCallback? onEdit;  
  final VoidCallback? onDelete;  

  const EtapeCard({
    super.key,
    required this.etape,
    required this.index,
    required this.isActive,
    required this.onTap,
    this.showFullDetails = false,
    this.onMoveUp,
    this.onMoveDown,
    this.onEdit,  
    this.onDelete,  
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      margin: EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: isActive
            ? DjayeColors.primary.withOpacity(0.1)
            : Theme.of(context).cardTheme.color,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isActive ? DjayeColors.primary : Colors.grey.withOpacity(0.2),
          width: isActive ? 2 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          splashColor: DjayeColors.primary.withOpacity(0.1),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                // Première ligne: heure et boutons
                Row(
                  children: [
                    SizedBox(width: 48),
                    // Heure
                    Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          size: 12,
                          color: DjayeColors.primary,
                        ),
                        SizedBox(width: 4),
                        Text(
                          etape.heure,
                          style: TextStyle(
                            color: DjayeColors.primary,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),

                    Spacer(),

                    // Boutons d'action
                    if (onEdit != null || onDelete != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onEdit != null)
                            IconButton(
                              icon: Icon(Icons.edit, size: 18, color: Colors.blue),
                              onPressed: onEdit,
                              tooltip: 'Modifier',
                              padding: EdgeInsets.all(4),
                              constraints: BoxConstraints(),
                            ),
                          SizedBox(width: 8),
                          if (onDelete != null)
                            IconButton(
                              icon: Icon(Icons.delete, size: 18, color: Colors.red),
                              onPressed: onDelete,
                              tooltip: 'Supprimer',
                              padding: EdgeInsets.all(4),
                              constraints: BoxConstraints(),
                            ),
                        ],
                      ),

                    // Boutons de réorganisation
                    if (onMoveUp != null || onMoveDown != null)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (onMoveUp != null)
                            _buildReorderButton(
                              icon: Icons.arrow_upward,
                              onPressed: onMoveUp,
                            ),
                          SizedBox(width: 8),
                          if (onMoveDown != null)
                            _buildReorderButton(
                              icon: Icons.arrow_downward,
                              onPressed: onMoveDown,
                            ),
                        ],
                      ),
                  ],
                ),

                // Deuxième ligne: numéro, titre et prix
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Numéro d'étape
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: _buildEtapeNumber(),
                    ),

                    // Détails de l'étape (titre, lieu)
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.only(left: 12.0, top: 8.0),
                        child: _buildEtapeDetails(context),
                      ),
                    ),

                    // Prix
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: _buildEtapePrice(context),
                    ),
                  ],
                ),

                // Détails étendus (si actif ou si showFullDetails est true)
                if (showFullDetails || isActive)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: _buildExpandedDetails(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    ).animate(target: isActive ? 1 : 0).scale(
        begin: Offset(1, 1),
        end: Offset(1.02, 1.02),
        duration: 300.ms,
        curve: Curves.easeOutQuad);
  }

  Widget _buildReorderButton({
    required IconData icon,
    VoidCallback? onPressed,
  }) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: onPressed != null
            ? DjayeColors.primary.withOpacity(0.1)
            : Colors.grey.withOpacity(0.1),
        shape: BoxShape.circle,
        border: Border.all(
          color: onPressed != null
              ? DjayeColors.primary.withOpacity(0.3)
              : Colors.grey.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: IconButton(
        icon: Icon(
          icon,
          color: onPressed != null
              ? DjayeColors.primary
              : Colors.grey.withOpacity(0.5),
          size: 14,
        ),
        padding: EdgeInsets.zero,
        onPressed: onPressed,
      ),
    );
  }

  Widget _buildEtapeNumber() {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isActive ? DjayeColors.primary : DjayeColors.lightBackground,
        boxShadow: isActive
            ? [
                BoxShadow(
                  color: DjayeColors.primary.withOpacity(0.3),
                  blurRadius: 8,
                  spreadRadius: 1,
                )
              ]
            : null,
      ),
      child: Center(
        child: Text(
          "${index + 1}",
          style: TextStyle(
            color: isActive ? Colors.white : Colors.black87,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildEtapeDetails(BuildContext context) {
    final isDarkMode = Theme.of(context).brightness == Brightness.dark;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          etape.titre,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: isActive
                ? DjayeColors.primary
                : (isDarkMode ? DjayeColors.lightText : DjayeColors.darkText),
          ),
        ),
        SizedBox(height: 4),
        Row(
          children: [
            Icon(
              etape.icon ?? Icons.place,
              size: 12,
              color: Colors.grey.shade600,
            ),
            SizedBox(width: 4),
            Expanded(
              child: Text(
                etape.lieu,
                style: TextStyle(
                  color: Colors.grey.shade700,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildEtapePrice(BuildContext context) {
    final bool gratuit = etape.prix == 0;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: gratuit
            ? Colors.green.withOpacity(0.1)
            : isActive
                ? DjayeColors.secondary.withOpacity(0.2)
                : DjayeColors.secondary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        gratuit ? "Gratuit" : "${etape.prix.toStringAsFixed(0)} FCFA",
        style: TextStyle(
          color: gratuit ? Colors.green : DjayeColors.secondary,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildExpandedDetails(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on,
                size: 14,
                color: Colors.grey.shade700,
              ),
              SizedBox(width: 4),
              Expanded(
                child: Text(
                  etape.adresse,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade800,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 6),
          if (etape.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 6.0),
              child: Text(
                etape.description,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (etape.tags.isNotEmpty)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: etape.tags.map((tag) => _buildTag(tag)).toList(),
            ),
          SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              _buildActionButton(
                icon: Icons.navigation,
                label: "Itinéraire",
                onTap: () {
                  // Navigation
                },
                primary: true,
              ),
              /* SizedBox(width: 8),
              _buildActionButton(
                icon: Icons.bookmark_outline,
                label: "Réserver",
                onTap: () {
                  // Réservation
                },
                primary: true,
              ), */
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String tag) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: DjayeColors.tertiary.withOpacity(0.1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: DjayeColors.tertiary.withOpacity(0.3),
          width: 1,
        ),
      ),
      child: Text(
        tag,
        style: TextStyle(
          fontSize: 10,
          color: DjayeColors.tertiary,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool primary = false,
  }) {
    return Material(
      color: primary ? DjayeColors.primary : Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: primary
                ? null
                : Border.all(color: DjayeColors.primary, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: primary ? Colors.white : DjayeColors.primary,
              ),
              SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: primary ? Colors.white : DjayeColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
