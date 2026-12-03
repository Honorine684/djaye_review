# Djaye

Trois applications Flutter : une pour découvrir des lieux et des événements, une pour les partenaires, une pour l'administration.

![Aperçu de Djaye](docs/screenshot.png)

## Les applications

| Dossier | Rôle |
|---|---|
| `djaye` | Application utilisateur : découverte de lieux et d'événements |
| `djaye_pro` | Application partenaire : gestion de son établissement |
| `djaye_plus` | Application d'administration : lieux, événements, partenaires |
| `djaye_shared_services` | Package Dart partagé (Firebase, Cloudinary, notifications, Mapbox) |

## Fonctionnalités

- Recommandations selon l'humeur et le budget : l'utilisateur choisit son humeur, l'app propose des lieux adaptés
- Parcours générés à partir d'une demande vocale : reconnaissance vocale et API OpenAI
- Billetterie : achat de tickets, paiement Kkiapay, QR code, puis scan du ticket dans l'app partenaire
- Espace partenaire : fiche établissement, menu, produits, promotions, statistiques et revenus
- Administration : ajout de lieux et d'événements sur carte, gestion des partenaires, tableau de bord
- Notifications push et messagerie entre partenaires et administration

## Stack technique

- Flutter, Dart, Provider
- Firebase : Authentication, Cloud Firestore, Cloud Messaging
- Cloudinary pour les médias
- Mapbox et flutter_map pour les cartes
- Kkiapay pour le paiement mobile
- OpenAI pour la génération de parcours
- fl_chart pour les statistiques

## Installation

Prérequis : Flutter (Dart 3.6 ou plus) et un projet Firebase.

```bash
git clone https://github.com/Honorine684/djaye_review.git
cd djaye_review/djaye        # ou djaye_pro, djaye_plus
flutter pub get
```

Créer un fichier `.env` à la racine de l'application :

```
MAPBOX_ACCESS_TOKEN=...
KKIAPAY_PUBLIC_KEY=...
OPENAI_API_KEY=...
```

Puis lancer :

```bash
flutter run
```

## Équipe

Projet réalisé en équipe de quatre développeurs.

Mon rôle : développement de l'application partenaire (`djaye_pro`).
